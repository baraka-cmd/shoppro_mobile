import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../providers/store_provider.dart';
import '../widgets/store_card.dart';

class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key});

  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<StoreProvider>().loadStores(query: '', refresh: true);
      }
    });
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        context.read<StoreProvider>().loadStores(query: value, refresh: true);
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients ||
        _scrollController.position.extentAfter > 350) {
      return;
    }
    context.read<StoreProvider>().loadMoreStores();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Boutiques',
          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              maxLength: 150,
              decoration: InputDecoration(
                hintText: 'Rechercher une boutique',
                prefixIcon: const Icon(Icons.search),
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: 'Effacer la recherche',
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                  icon: const Icon(Icons.close),
                ),
                filled: true,
                fillColor: AppColors.surfaceAlt,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: Consumer<StoreProvider>(
              builder: (context, provider, _) {
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => provider.loadStores(
                    query: _searchController.text,
                    refresh: true,
                  ),
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      if (provider.storesStatus == StoreLoadStatus.loading &&
                          provider.stores.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      else if (provider.stores.isEmpty &&
                          provider.storesStatus == StoreLoadStatus.error)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _buildMessage(
                            icon: Icons.cloud_off_outlined,
                            message:
                                provider.storesError ??
                                'Impossible de charger les boutiques.',
                            actionLabel: 'Réessayer',
                            onAction: () => provider.loadStores(
                              query: _searchController.text,
                              refresh: true,
                            ),
                          ),
                        )
                      else if (provider.stores.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _buildMessage(
                            icon: Icons.storefront_outlined,
                            message: _searchController.text.trim().isEmpty
                                ? 'Aucune boutique disponible pour le moment.'
                                : 'Aucune boutique ne correspond à votre recherche.',
                          ),
                        )
                      else ...[
                        if (provider.storesError != null)
                          SliverToBoxAdapter(
                            child: _buildInlineError(
                              provider.storesError!,
                              () => provider.loadStores(
                                query: _searchController.text,
                                refresh: true,
                              ),
                            ),
                          ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          sliver: SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 0.82,
                                ),
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final store = provider.stores[index];
                              return StoreCard(
                                store: store,
                                onTap: () => Navigator.of(context).pushNamed(
                                  AppRoutes.storeDetail,
                                  arguments: {'slug': store.shopSlug},
                                ),
                              );
                            }, childCount: provider.stores.length),
                          ),
                        ),
                        if (provider.isLoadingMoreStores)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        if (provider.storesMoreError != null)
                          SliverToBoxAdapter(
                            child: _buildInlineError(
                              provider.storesMoreError!,
                              () => provider.loadMoreStores(),
                            ),
                          ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInlineError(String message, VoidCallback onRetry) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Material(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(10),
        child: ListTile(
          dense: true,
          leading: const Icon(Icons.error_outline, color: AppColors.error),
          title: Text(
            message,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: AppColors.errorDark,
            ),
          ),
          trailing: IconButton(
            tooltip: 'Réessayer',
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, color: AppColors.error),
          ),
        ),
      ),
    );
  }
}
