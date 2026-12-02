import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/product.dart';

class ShareButton extends StatelessWidget {
  final Product product;
  final VoidCallback? onShared;
  final bool showLabel;

  const ShareButton({
    super.key,
    required this.product,
    this.onShared,
    this.showLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = TextButton.icon(
      onPressed: () => _shareProduct(context),
      icon: const Icon(Icons.share_outlined),
      label: const Text('Partager'),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    if (showLabel) return label;

    return IconButton(
      tooltip: 'Partager le produit',
      onPressed: () => _shareProduct(context),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 38, height: 38),
      visualDensity: VisualDensity.compact,
      icon: const Icon(
        Icons.share_outlined,
        size: 18,
        color: AppColors.textPrimary,
      ),
    );
  }

  Future<void> _shareProduct(BuildContext context) async {
    final renderObject = context.findRenderObject();
    final shareOrigin = renderObject is RenderBox && renderObject.hasSize
        ? renderObject.localToGlobal(Offset.zero) & renderObject.size
        : null;
    final productUrl = Uri.https('shoppro.cd', '/product/${product.slug}');
    final shareText = [
      'Découvrez ${product.name} sur ShopPro.',
      'Prix : ${product.formattedCurrentPrice}',
      if (product.seller?.shopName.isNotEmpty == true)
        'Vendu par ${product.seller!.shopName}',
      if (product.shortDescription?.trim().isNotEmpty == true)
        product.shortDescription!.trim(),
      productUrl.toString(),
    ].join('\n\n');

    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          title: 'Découvrez ${product.name} sur ShopPro',
          subject: '${product.name} sur ShopPro',
          text: shareText,
          sharePositionOrigin: shareOrigin,
        ),
      );

      if (!context.mounted) return;
      if (result.status == ShareResultStatus.unavailable) {
        _showMessage(
          context,
          'Le partage n’est pas disponible sur cet appareil.',
        );
      } else if (result.status == ShareResultStatus.success) {
        onShared?.call();
      }
    } catch (_) {
      if (!context.mounted) return;
      _showMessage(context, 'Impossible de partager ce produit. Réessayez.');
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }
}
