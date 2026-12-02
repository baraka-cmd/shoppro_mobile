// ============================================
// ÉCRAN DE PAIEMENT (CHECKOUT) - VERSION PREMIUM
// ============================================
// Processus complet : adresse → livraison → paiement → confirmation.
// La commande est créée côté serveur Laravel avec les items.
// Design conforme à la vision ShopPro.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../orders/presentation/providers/order_provider.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';
import '../../../notifications/domain/entities/app_notification.dart';
import '../../../addresses/presentation/providers/address_provider.dart';
import '../../domain/entities/shipping_method_quote.dart';
import '../widgets/address_selector.dart';
import '../widgets/shipping_selector.dart';
import '../widgets/payment_selector.dart';
import '../../../cart/presentation/widgets/cart_summary.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  AddressData? _selectedAddress;
  ShippingMethodQuote? _selectedShipping;
  PaymentMethodData? _selectedPayment;
  bool _isProcessing = false;
  bool _isLoadingShippingQuotes = false;
  String? _shippingQuoteError;

  List<AddressData> _addresses = const [];
  List<ShippingMethodQuote> _shippingMethods = const [];

  final List<PaymentMethodData> _paymentMethods = const [
    PaymentMethodData(
      id: 1,
      name: 'Paiement à la livraison',
      code: 'cash_on_delivery',
      description: 'Payez en espèces à la réception',
      icon: Icons.payments,
      color: AppColors.success,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAddresses();
    });
  }

  // ============================================
  // CHARGEMENT DES ADRESSES
  // ============================================

  Future<void> _loadAddresses() async {
    final addressProvider = context.read<AddressProvider>();
    await addressProvider.loadAddresses();

    if (mounted) {
      setState(() {
        _addresses = addressProvider.addresses.map((a) {
          return AddressData(
            id: a.id,
            fullName: a.fullName,
            phone: a.phone,
            addressLine1: a.addressLine1,
            addressLine2: a.addressLine2,
            city: a.city,
            state: a.state,
            country: a.country,
            type: a.type,
            isDefault: a.isDefault,
          );
        }).toList();

        if (_selectedAddress == null && _addresses.isNotEmpty) {
          _selectedAddress = _addresses.firstWhere(
            (a) => a.isDefault,
            orElse: () => _addresses.first,
          );
        }
      });
      await _loadShippingQuotes();
    }
  }

  Future<void> _loadShippingQuotes() async {
    final address = _selectedAddress;
    final cartProvider = context.read<CartProvider>();
    final items = _buildQuoteItems(cartProvider);

    if (address == null || items.isEmpty) {
      setState(() {
        _shippingMethods = const [];
        _selectedShipping = null;
        _shippingQuoteError = null;
        _isLoadingShippingQuotes = false;
      });
      return;
    }

    setState(() {
      _isLoadingShippingQuotes = true;
      _shippingQuoteError = null;
      _shippingMethods = const [];
      _selectedShipping = null;
    });

    try {
      final methods = await context.read<OrderProvider>().getShippingQuotes(
        shippingAddressId: address.id,
        items: items,
      );
      if (!mounted || _selectedAddress?.id != address.id) return;
      if (methods.any((method) => method.quoteToken.isEmpty)) {
        throw StateError('Le serveur a retourné un devis incomplet.');
      }
      setState(() {
        _shippingMethods = methods;
        _selectedShipping = methods.isEmpty ? null : methods.first;
        _isLoadingShippingQuotes = false;
        if (methods.isEmpty) {
          _shippingQuoteError = 'Aucun mode de livraison disponible.';
        }
      });
    } catch (error) {
      if (!mounted || _selectedAddress?.id != address.id) return;
      setState(() {
        _isLoadingShippingQuotes = false;
        _shippingQuoteError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  List<Map<String, dynamic>> _buildQuoteItems(CartProvider cartProvider) {
    return cartProvider.cart.activeItems
        .map(
          (item) => <String, dynamic>{
            'product_id': item.productId,
            'quantity': item.quantity,
            'variant_id': item.variantId,
          },
        )
        .toList(growable: false);
  }
  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();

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
          'Commande',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ============================================
            // ADRESSE
            // ============================================
            AddressSelector(
              addresses: _addresses,
              selectedAddress: _selectedAddress,
              onAddressSelected: (address) {
                setState(() {
                  _selectedAddress = address;
                });
                _loadShippingQuotes();
              },
              onAddAddress: () {
                Navigator.of(context).pushNamed(AppRoutes.addressForm).then((
                  result,
                ) {
                  if (result == true && mounted) {
                    _loadAddresses();
                  }
                });
              },
            ),

            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 15),

            // ============================================
            // LIVRAISON
            // ============================================
            if (_isLoadingShippingQuotes)
              const Center(child: CircularProgressIndicator())
            else if (_shippingQuoteError != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _shippingQuoteError!,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: AppColors.error,
                    ),
                  ),
                  TextButton(
                    onPressed: _loadShippingQuotes,
                    child: const Text('Recalculer le devis'),
                  ),
                ],
              )
            else
              ShippingSelector(
                methods: _shippingMethods,
                selectedMethod: _selectedShipping,
                onMethodSelected: (method) {
                  setState(() {
                    _selectedShipping = method;
                  });
                },
              ),

            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 15),

            // ============================================
            // PAIEMENT
            // ============================================
            PaymentSelector(
              methods: _paymentMethods,
              selectedMethod: _selectedPayment,
              onMethodSelected: (method) {
                setState(() {
                  _selectedPayment = method;
                });
              },
            ),

            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 15),

            // ============================================
            // RÉSUMÉ
            // ============================================
            CartSummary(
              cart: cartProvider.cart,
              shippingQuote: _selectedShipping,
              requireServerQuote: true,
            ),

            const SizedBox(height: 100),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedShipping == null ? 'TOTAL APRÈS DEVIS' : 'TOTAL',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      _selectedShipping?.formattedTotal ?? '—',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    if (_selectedShipping == null)
                      const Text(
                        'Devis serveur requis',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 9,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed:
                    _isProcessing ||
                        _selectedShipping == null ||
                        _selectedShipping!.quoteToken.isEmpty
                    ? null
                    : () => _showConfirmationDialog(cartProvider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 25,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                  shadowColor: AppColors.primary.withValues(alpha: 0.3),
                  disabledBackgroundColor: AppColors.borderColor,
                ),
                child: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'CONFIRMER',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================
  // DIALOG DE CONFIRMATION
  // ============================================

  void _showConfirmationDialog(CartProvider cartProvider) {
    final quote = _selectedShipping;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Confirmer la commande ?',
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
              Text(
                '${cartProvider.totalItems} article${cartProvider.totalItems > 1 ? 's' : ''}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Total confirmé : ${quote?.formattedTotal ?? 'À calculer'}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              if (quote != null) ...[
                const SizedBox(height: 5),
                ...quote.groups.map(
                  (group) => Text(
                    '${group.label} : ${quote.formatAmount(group.shippingFee)}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  quote.pricingNote,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 5),
              Text(
                'Livraison : ${quote?.name ?? 'Non sélectionnée'}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Modifier',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _confirmOrder(cartProvider);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'CONFIRMER',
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
  // CONFIRMATION DE LA COMMANDE
  // ============================================

  Future<void> _confirmOrder(CartProvider cartProvider) async {
    // ============================================
    // VALIDATIONS
    // ============================================
    if (_selectedAddress == null) {
      _showError('Veuillez sélectionner une adresse de livraison');
      return;
    }

    if (_selectedShipping == null) {
      _showError('Un devis de livraison doit être calculé avant la commande.');
      return;
    }
    if (_selectedShipping!.quoteToken.isEmpty) {
      _showError('Le devis de livraison est invalide. Recalculez-le.');
      await _loadShippingQuotes();
      return;
    }

    if (_selectedPayment == null) {
      _showError('Veuillez sélectionner un mode de paiement');
      return;
    }

    if (cartProvider.cart.activeItems.isEmpty) {
      _showError('Votre panier est vide');
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final orderProvider = context.read<OrderProvider>();

      // ============================================
      // CONSTRUIRE LA LISTE DES ITEMS POUR L'API
      // ============================================
      // Format attendu par Laravel : [{ product_id, quantity, variant_id? }]
      final items = _buildQuoteItems(cartProvider);

      // ============================================
      // CRÉER LA COMMANDE CÔTÉ SERVEUR
      // ============================================
      final order = await orderProvider.createOrder(
        shippingAddressId: _selectedAddress!.id,
        items: items,
        billingAddressId: _selectedAddress!.id,
        shippingMethod: _selectedShipping!.code,
        paymentMethod: _selectedPayment!.code,
        quoteToken: _selectedShipping!.quoteToken,
      );

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
      });

      if (order != null) {
        // ============================================
        // NOTIFICATION LOCALE
        // ============================================
        final notificationProvider = context.read<NotificationProvider>();
        await notificationProvider.addNotification(
          AppNotification(
            id: DateTime.now().millisecondsSinceEpoch,
            title: 'Commande confirmée !',
            body:
                'Votre commande ${order.orderNumber} a été enregistrée avec succès.',
            type: 'order',
            createdAt: DateTime.now(),
          ),
        );

        // ============================================
        // VIDER LE PANIER LOCAL
        // ============================================
        await cartProvider.clearCart();

        // ============================================
        // NAVIGUER VERS LE PAIEMENT
        // ============================================
        if (mounted) {
          Navigator.of(
            context,
          ).pushNamed(AppRoutes.payment, arguments: {'order': order});
        }
      } else {
        _showError(orderProvider.errorMessage ?? 'Erreur lors de la commande');
        await _loadShippingQuotes();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
      _showError(e.toString());
    }
  }

  // ============================================
  // AFFICHER UNE ERREUR
  // ============================================

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    );
  }
}
