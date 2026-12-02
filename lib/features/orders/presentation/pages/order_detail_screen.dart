// ============================================
// ÉCRAN DE DÉTAIL D'UNE COMMANDE - VERSION PREMIUM
// ============================================
// Affiche les informations complètes avec timeline,
// articles, résumé, actions et téléchargement de
// la facture PDF. Design ShopPro.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_item.dart';
import '../../domain/entities/order_shipment.dart';
import '../../domain/entities/order_seller_group.dart';
import '../../domain/repositories/order_repository.dart';
import '../providers/order_provider.dart';
import '../widgets/order_status_badge.dart';
import '../widgets/order_timeline.dart';
import '../widgets/invoice_button.dart';
import '../widgets/shipment_gps_tracking_card.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Order? _order;
  List<OrderTimelineEvent> _timeline = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadOrder();
    });
  }

  // ============================================
  // CHARGEMENT
  // ============================================

  Future<void> _loadOrder() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final provider = context.read<OrderProvider>();
    var order = provider.getOrderById(widget.orderId);

    if (order == null) {
      await provider.loadOrders();
      order = provider.getOrderById(widget.orderId);
    }

    if (order != null) {
      final timeline = await provider.getOrderTimeline(widget.orderId);

      if (mounted) {
        setState(() {
          _order = order;
          _timeline = timeline;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _errorMessage = 'Commande introuvable';
          _isLoading = false;
        });
      }
    }
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios,
            color: AppColors.textPrimary,
            size: 20,
          ),
        ),
        title: const Text(
          'Détails de la commande',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        // 👈 Bouton facture dans l'AppBar
        actions: [
          if (_order != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InvoiceButton(
                orderId: _order!.id,
                orderNumber: _order!.orderNumber,
                style: 'icon',
                autoOpen: false,
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _errorMessage != null
          ? Center(
              child: Text(
                _errorMessage!,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            )
          : _buildOrderDetails(),
    );
  }

  // ============================================
  // DÉTAILS DE LA COMMANDE
  // ============================================

  Widget _buildOrderDetails() {
    final order = _order!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============================================
          // EN-TÊTE : NUMÉRO + STATUT
          // ============================================
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.borderColor.withValues(alpha: 0.5),
              ),
              boxShadow: AppColors.softShadow,
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        order.orderNumber,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    OrderStatusBadge(status: order.displayStatus),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: AppColors.textLight,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      order.formattedDate,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 15),
                    const Icon(
                      Icons.payments,
                      size: 14,
                      color: AppColors.textLight,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      order.paymentStatusLabel,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: order.isPaid
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                    ),
                  ],
                ),
                if (order.shipmentProgressLabel case final progressLabel?) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.local_shipping_outlined,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '$progressLabel. Chaque colis est suivi séparément.',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ============================================
          // TIMELINE
          // ============================================
          if (order.shipments.isEmpty &&
              !order.hasMultipleSellerGroups &&
              _timeline.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.borderColor.withValues(alpha: 0.5),
                ),
                boxShadow: AppColors.softShadow,
              ),
              child: OrderTimeline(events: _timeline),
            ),

          const SizedBox(height: 20),

          // ============================================
          // ADRESSE
          // ============================================
          if (order.shippingMethod != null)
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.borderColor.withValues(alpha: 0.5),
                ),
                boxShadow: AppColors.softShadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 35,
                    height: 35,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.local_shipping_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'LIVRAISON',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                            letterSpacing: 1,
                          ),
                        ),
                        Text(
                          order.shippingMethod!,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (order.shipments.isEmpty &&
                            order.trackingNumber != null)
                          Text(
                            'Suivi : ${order.trackingNumber}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        if (order.hasEstimatedDelivery)
                          Text(
                            'Estimée : ${order.formattedEstimatedDelivery}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 20),

          // ============================================
          // ARTICLES
          // ============================================
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.borderColor.withValues(alpha: 0.5),
              ),
              boxShadow: AppColors.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ARTICLES',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                ...order.sellerGroups.map((group) {
                  return _buildOrderSellerGroup(
                    group,
                    order.currency,
                    order.id,
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ============================================
          // RÉSUMÉ DES MONTANTS
          // ============================================
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.borderColor.withValues(alpha: 0.5),
              ),
              boxShadow: AppColors.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RÉSUMÉ',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                _buildAmountRow('Sous-total', order.formattedSubtotal),
                if (order.discount > 0) ...[
                  const SizedBox(height: 6),
                  _buildAmountRow(
                    'Remise',
                    order.formattedDiscount,
                    isGreen: true,
                  ),
                ],
                if (order.couponDiscount > 0) ...[
                  const SizedBox(height: 6),
                  _buildAmountRow(
                    'Code promo (${order.couponCode})',
                    '- ${order.couponDiscount.toStringAsFixed(0)} FCFA',
                    isGreen: true,
                  ),
                ],
                const SizedBox(height: 6),
                _buildAmountRow(
                  'Livraison',
                  order.formattedShippingFee,
                  isGreen: order.shippingFee == 0,
                ),
                if (order.tax > 0) ...[
                  const SizedBox(height: 6),
                  _buildAmountRow('Taxes', order.formattedTax),
                ],
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.borderColor),
                const SizedBox(height: 8),
                _buildAmountRow('TOTAL', order.formattedTotal, isBold: true),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ============================================
          // 📄 FACTURE PDF
          // ============================================
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.borderColor.withValues(alpha: 0.5),
              ),
              boxShadow: AppColors.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 35,
                      height: 35,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.receipt_long_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FACTURE',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary,
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            'Téléchargez ou partagez votre facture',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 👈 BOUTON PRINCIPAL
                InvoiceButton(
                  orderId: order.id,
                  orderNumber: order.orderNumber,
                  style: 'primary',
                  autoOpen: true,
                  onSuccess: () {
                    debugPrint('✅ Facture téléchargée');
                  },
                  onError: (error) {
                    debugPrint('❌ Erreur : $error');
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ============================================
          // ACTIONS
          // ============================================
          if (order.canCancel) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _showCancelDialog(order),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.error),
                  ),
                ),
                child: const Text(
                  'ANNULER LA COMMANDE',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],

          if (order.canReorder) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _handleReorder(order),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text(
                  'COMMANDER À NOUVEAU',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ============================================
  // ITEM DE COMMANDE
  // ============================================

  Widget _buildOrderSellerGroup(
    OrderSellerGroup group,
    String currency,
    int orderId,
  ) {
    final seller = group.seller;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.storefront_outlined,
                  size: 17,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              group.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (seller?.isVerified == true) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified,
                              size: 13,
                              color: AppColors.primary,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        group.statusLabel,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${group.subtotal.toStringAsFixed(0)} $currency',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          if (group.shipments.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...group.shipments.map(
              (shipment) => _buildShipmentCard(shipment, group.items, currency),
            ),
          ],
          const SizedBox(height: 10),
          ...group.items.map((item) => _buildOrderItem(orderId, item)),
        ],
      ),
    );
  }

  Widget _buildShipmentCard(
    OrderShipment shipment,
    List<OrderItem> items,
    String currency,
  ) {
    final shipmentItems = items
        .where((item) => shipment.itemIds.contains(item.id))
        .toList(growable: false);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderColor.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  shipment.label,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                shipment.statusLabel,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Frais de livraison : ${shipment.shippingFee == 0 ? 'Gratuite' : '${shipment.shippingFee.toStringAsFixed(0)} $currency'}',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
          if (shipment.estimatedDeliveryAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Livraison estimée avant le ${shipment.estimatedDeliveryAt!.day}/${shipment.estimatedDeliveryAt!.month}/${shipment.estimatedDeliveryAt!.year}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (shipment.shippedAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Expédié le ${_formatShipmentDate(shipment.shippedAt!)}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (shipment.deliveredAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Livré le ${_formatShipmentDate(shipment.deliveredAt!)}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (shipmentItems.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Articles : ${shipmentItems.map((item) => item.productName).join(', ')}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (shipment.carrier != null || shipment.trackingNumber != null) ...[
            const SizedBox(height: 5),
            Text(
              [
                if (shipment.carrier != null) shipment.carrier!,
                if (shipment.trackingNumber != null)
                  'Suivi : ${shipment.trackingNumber}',
              ].join(' • '),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textPrimary,
              ),
            ),
          ],
          if (shipment.trackingUrl != null) ...[
            const SizedBox(height: 3),
            TextButton.icon(
              onPressed: () => _openShipmentTrackingUrl(shipment.trackingUrl!),
              icon: const Icon(Icons.open_in_new, size: 13),
              label: const Text('Suivre ce colis'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: AppColors.primary,
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          ShipmentGpsTrackingCard(
            orderId: widget.orderId,
            shipmentId: shipment.id,
            shipmentStatus: shipment.status,
          ),
        ],
      ),
    );
  }

  String _formatShipmentDate(DateTime date) =>
      '${date.day}/${date.month}/${date.year}';

  Future<void> _openShipmentTrackingUrl(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lien de suivi invalide.')));
      return;
    }

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir le lien de suivi.')),
      );
    }
  }

  Widget _buildOrderItem(int orderId, OrderItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child:
                      item.productImage != null && item.productImage!.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: item.productImage!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: AppColors.surface,
                            child: const Center(
                              child: SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: AppColors.surface,
                            child: const Icon(
                              Icons.image_outlined,
                              size: 25,
                              color: AppColors.textLight,
                            ),
                          ),
                        )
                      : Container(
                          color: AppColors.surface,
                          child: const Icon(
                            Icons.image_outlined,
                            size: 25,
                            color: AppColors.textLight,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.fullName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.quantity} x ${item.formattedPrice}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                item.formattedSubtotal,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (item.returnRequests.isNotEmpty) ...[
            const SizedBox(height: 5),
            ...item.returnRequests.map(
              (request) => Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  'Retour x${request.quantity} : ${request.statusLabel}'
                  ' — ${request.reason}'
                  '${request.reviewNote == null ? '' : ' — ${request.reviewNote}'}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
          if (item.refundDisplayLabel case final refundLabel?) ...[
            const SizedBox(height: 5),
            Text(
              refundLabel,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.success,
              ),
            ),
          ],
          if (item.canCancel || item.canReturn) ...[
            const SizedBox(height: 5),
            Wrap(
              spacing: 8,
              children: [
                if (item.canCancel)
                  TextButton(
                    onPressed: () => _showItemCancelDialog(orderId, item),
                    child: const Text('Annuler cet article'),
                  ),
                if (item.canReturn)
                  TextButton(
                    onPressed: () => _showItemReturnDialog(orderId, item),
                    child: Text(
                      'Demander un retour (${item.returnableQuantity})',
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ============================================
  // LIGNE DE MONTANT
  // ============================================

  Widget _buildAmountRow(
    String label,
    String value, {
    bool isBold = false,
    bool isGreen = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w400,
            color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: isBold ? 16 : 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: isGreen
                  ? AppColors.success
                  : isBold
                  ? AppColors.primary
                  : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================
  // RÉPÉTER LA COMMANDE
  // ============================================

  void _handleReorder(Order order) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Commande ${order.orderNumber} répétée ! (Fonctionnalité à venir)',
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    );
  }

  // ============================================
  // DIALOG D'ANNULATION
  // ============================================

  void _showCancelDialog(Order order) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Annuler la commande ?',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          content: const Text(
            'Cette action est irréversible. Vous pourrez commander à nouveau plus tard.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Retour',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final provider = context.read<OrderProvider>();
                final success = await provider.cancelOrder(
                  order.id,
                  'Annulation par le client',
                );
                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Commande annulée',
                        style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
                      ),
                      backgroundColor: AppColors.textPrimary,
                      behavior: SnackBarBehavior.floating,
                      margin: const EdgeInsets.all(20),
                      duration: const Duration(seconds: 3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      action: SnackBarAction(
                        label: 'ANNULER',
                        textColor: AppColors.error,
                        onPressed: () {
                          provider.undoLastAction();
                          _loadOrder();
                        },
                      ),
                    ),
                  );
                  await _loadOrder();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Confirmer',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ============================================
  // DIALOG D'ANNULATION D'UN ARTICLE
  // ============================================

  Future<void> _showItemCancelDialog(int orderId, OrderItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Annuler cet article ?',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          content: const Text(
            'Seul cet article sera annulé. Les autres articles et colis resteront inchangés.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Retour',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Annuler l’article',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<OrderProvider>();
    final success = await provider.cancelOrderItem(
      orderId,
      item.id,
      'Annulation demandée par le client',
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Article annulé.'
              : provider.errorMessage ?? 'Annulation impossible.',
        ),
      ),
    );
    if (success) await _loadOrder();
  }

  Future<void> _showItemReturnDialog(int orderId, OrderItem item) async {
    final reasonController = TextEditingController();
    var quantity = item.returnableQuantity;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Demander un retour',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Envoyez votre demande dans les 7 jours suivant la livraison. La boutique l’examinera ; aucun remboursement n’est déclenché automatiquement.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: quantity,
                decoration: const InputDecoration(labelText: 'Quantité'),
                items: List.generate(
                  item.returnableQuantity,
                  (index) => DropdownMenuItem(
                    value: index + 1,
                    child: Text('${index + 1}'),
                  ),
                ),
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => quantity = value);
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonController,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Motif du retour',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Retour'),
            ),
            ElevatedButton(
              onPressed: () async {
                final reason = reasonController.text.trim();
                if (reason.length < 3) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Veuillez préciser le motif du retour.'),
                    ),
                  );
                  return;
                }

                Navigator.of(dialogContext).pop();
                final provider = context.read<OrderProvider>();
                final success = await provider.returnOrderItem(
                  orderId,
                  item.id,
                  quantity: quantity,
                  reason: reason,
                );
                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Demande de retour transmise à la boutique.'
                          : provider.errorMessage ??
                                'Impossible de transmettre la demande.',
                    ),
                  ),
                );
                if (success) await _loadOrder();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.warning,
                foregroundColor: Colors.white,
              ),
              child: const Text('Envoyer la demande'),
            ),
          ],
        ),
      ),
    );
    reasonController.dispose();
  }
}
