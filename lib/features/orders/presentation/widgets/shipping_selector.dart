// ============================================
// SÉLECTEUR DE MODE DE LIVRAISON - PREMIUM
// ============================================
// Permet de choisir entre différentes méthodes
// avec animations et états. Design ShopPro.
// ============================================

import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/shipping_method_quote.dart';

class ShippingSelector extends StatefulWidget {
  final List<ShippingMethodQuote> methods;
  final ShippingMethodQuote? selectedMethod;
  final ValueChanged<ShippingMethodQuote?>? onMethodSelected;

  const ShippingSelector({
    super.key,
    required this.methods,
    this.selectedMethod,
    this.onMethodSelected,
  });

  @override
  State<ShippingSelector> createState() => _ShippingSelectorState();
}

class _ShippingSelectorState extends State<ShippingSelector> {
  ShippingMethodQuote? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.selectedMethod;
  }

  @override
  void didUpdateWidget(ShippingSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedMethod != oldWidget.selectedMethod) {
      _selected = widget.selectedMethod;
    }
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Titre
        const Text(
          'MODE DE LIVRAISON',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
            letterSpacing: 1.5,
          ),
        ),

        const SizedBox(height: 10),
        const Text(
          'Le mode choisi s’applique à tous les colis ; les frais sont calculés par boutique.',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),

        // Liste des méthodes
        ...widget.methods.map((method) {
          final isSelected = _selected?.id == method.id;
          return _buildShippingCard(method, isSelected);
        }),
      ],
    );
  }

  // ============================================
  // CARTE DE MÉTHODE DE LIVRAISON
  // ============================================

  Widget _buildShippingCard(ShippingMethodQuote method, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selected = method;
        });
        widget.onMethodSelected?.call(method);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.05)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.borderColor,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 6,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            // Radio
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.textLight,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Container(
                      margin: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary,
                      ),
                    )
                  : null,
            ),

            const SizedBox(width: 10),

            // Icône
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                method.code == 'express'
                    ? Icons.flash_on
                    : method.code == 'pickup'
                    ? Icons.store
                    : Icons.local_shipping,
                size: 20,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
            ),

            const SizedBox(width: 10),

            // Informations
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method.name,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${method.deliveryTimeLabel} • ${method.groups.length} colis',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Prix
            Text(
              method.formattedShippingFee,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: method.shippingFee == 0
                    ? AppColors.success
                    : AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
