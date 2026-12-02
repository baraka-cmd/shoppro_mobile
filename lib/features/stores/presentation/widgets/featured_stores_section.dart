import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../providers/store_provider.dart';
import 'store_card.dart';

class FeaturedStoresSection extends StatelessWidget {
  const FeaturedStoresSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<StoreProvider>(
      builder: (context, provider, _) {
        if (provider.storesStatus == StoreLoadStatus.loaded &&
            provider.stores.isEmpty) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Boutiques à découvrir',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.stores),
                      child: const Text(
                        'Voir tout',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (provider.storesStatus == StoreLoadStatus.loading &&
                  provider.stores.isEmpty)
                const SizedBox(
                  height: 198,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2,
                    ),
                  ),
                )
              else if (provider.storesStatus == StoreLoadStatus.error &&
                  provider.stores.isEmpty)
                _buildError(context, provider)
              else
                SizedBox(
                  height: 210,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: provider.stores.take(8).length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final store = provider.stores[index];
                      return SizedBox(
                        width: 215,
                        child: StoreCard(
                          store: store,
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.storeDetail,
                            arguments: {'slug': store.shopSlug},
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildError(BuildContext context, StoreProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.storefront_outlined, color: AppColors.error),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  provider.storesError ??
                      'Impossible de charger les boutiques.',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: AppColors.errorDark,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Réessayer',
                onPressed: () => provider.loadStores(refresh: true),
                icon: const Icon(Icons.refresh, color: AppColors.error),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
