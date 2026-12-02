// ============================================
// RÉCAPITULATIF DU PANIER - VERSION PREMIUM
// ============================================
// Affiche sous-total, livraison, remises, taxes
// et total avec hiérarchie visuelle claire.
// Design ShopPro.
// ============================================

import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/cart.dart';
import '../../../orders/domain/entities/shipping_method_quote.dart';

class CartSummary extends StatelessWidget {
  final Cart cart;
  final ShippingMethodQuote? shippingQuote;
  final bool requireServerQuote;

  const CartSummary({
    super.key,
    required this.cart,
    this.shippingQuote,
    this.requireServerQuote = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
          // ============================================
          // TITRE
          // ============================================
          const Text(
            'RÉCAPITULATIF',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              letterSpacing: 1.5,
            ),
          ),

          const SizedBox(height: 15),

          // ============================================
          // SOUS-TOTAL
          // ============================================
          _buildSummaryRow(
            label: shippingQuote == null && requireServerQuote
                ? 'Sous-total estimé'
                : 'Sous-total',
            value:
                shippingQuote?.formattedSubtotal ??
                (requireServerQuote ? 'À vérifier' : cart.formattedSubtotal),
          ),

          const SizedBox(height: 8),

          // ============================================
          // REMISE PRODUITS
          // ============================================
          if (shippingQuote == null &&
              !requireServerQuote &&
              cart.itemsDiscount > 0) ...[
            _buildSummaryRow(
              label: 'Remise produits',
              value: '- ${_formatAmount(cart.itemsDiscount)}',
              valueColor: AppColors.success,
            ),
            const SizedBox(height: 8),
          ],

          // ============================================
          // REMISE COUPON
          // ============================================
          if (shippingQuote == null &&
              !requireServerQuote &&
              cart.couponDiscount > 0) ...[
            _buildSummaryRow(
              label: 'Code promo (${cart.couponCode})',
              value: '- ${_formatAmount(cart.couponDiscount)}',
              valueColor: AppColors.success,
            ),
            const SizedBox(height: 8),
          ],

          // ============================================
          // LIVRAISON
          // ============================================
          _buildSummaryRow(
            label: 'Livraison',
            value:
                shippingQuote?.formattedShippingFee ??
                (requireServerQuote ? 'À calculer' : cart.formattedShippingFee),
            valueColor:
                (shippingQuote != null && shippingQuote!.shippingFee == 0) ||
                    (!requireServerQuote &&
                        !cart.requiresShippingQuote &&
                        cart.effectiveShippingFee == 0)
                ? AppColors.success
                : AppColors.textPrimary,
          ),
          if (shippingQuote != null)
            ...shippingQuote!.groups.map(
              (group) => Padding(
                padding: const EdgeInsets.only(top: 5, left: 12),
                child: _buildSummaryRow(
                  label: 'Colis ${group.label}',
                  value: shippingQuote!.formatAmount(group.shippingFee),
                ),
              ),
            ),
          if (requireServerQuote && shippingQuote == null) ...[
            const SizedBox(height: 4),
            const Text(
              'Le total sera affiché après vérification des prix, du stock et des frais par boutique.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (shippingQuote != null) ...[
            const SizedBox(height: 4),
            Text(
              shippingQuote!.pricingNote,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (requireServerQuote && cart.hasCoupon) ...[
            const SizedBox(height: 4),
            const Text(
              'Le code promo n’est pas inclus dans le devis actuel.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],

          // ============================================
          // TAXES
          // ============================================
          if (!requireServerQuote && cart.taxes > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              label: 'Taxes',
              value: cart.formattedTaxes,
            ),
          ],

          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.borderColor),

          const SizedBox(height: 12),

          // ============================================
          // TOTAL
          // ============================================
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                requireServerQuote && shippingQuote == null
                    ? 'TOTAL APRÈS DEVIS'
                    : shippingQuote != null || !cart.requiresShippingQuote
                    ? 'TOTAL'
                    : 'TOTAL HORS LIVRAISON',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                shippingQuote?.formattedTotal ??
                    (requireServerQuote ? '—' : cart.formattedTotal),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================
  // LIGNE DE RÉSUMÉ
  // ============================================

  Widget _buildSummaryRow({
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
          ),
        ),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================
  // FORMATAGE
  // ============================================

  String _formatAmount(double amount) {
    final formatted = amount.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (int i = 0; i < formatted.length; i++) {
      buffer.write(formatted[i]);
      if ((formatted.length - 1 - i) % 3 == 0 && i != formatted.length - 1) {
        buffer.write(' ');
      }
    }
    return '$buffer FCFA';
  }
}
