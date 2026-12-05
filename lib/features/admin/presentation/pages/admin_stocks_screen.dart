// ============================================
// PAGE : AdminStocksScreen
// ============================================
// Écran de gestion des stocks administrés mobile.
// Design avec cartes verticales et alertes compactes.
//
// Structure :
// - AdminScaffold (AppBar + Drawer + BottomNavBar)
// - Bannière d'alertes
// - Filtres en chips
// - Liste de cartes stocks verticales
// ============================================

// ============================================
// IMPORTS
// ============================================

// Flutter
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Core
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';

// Providers (même feature admin)
import '../providers/admin_stock_provider.dart';

// Widgets (même feature admin)
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_empty_state.dart';

// ============================================
// PAGE PRINCIPALE
// ============================================

/// Écran de gestion des stocks mobile.
///
/// Affiche :
/// - Les alertes de stock
/// - Les stocks en cartes verticales
/// - Les actions d'ajustement
class AdminStocksScreen extends StatefulWidget {
  const AdminStocksScreen({super.key});

  @override
  State<AdminStocksScreen> createState() => _AdminStocksScreenState();
}

// ============================================
// STATE
// ============================================

class _AdminStocksScreenState extends State<AdminStocksScreen> {
  final TextEditingController _searchController = TextEditingController();

  // ============================================
  // INIT
  // ============================================

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AdminStockProvider>();
      provider.loadStocks();
      provider.loadSellers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Stocks',
      subtitle: 'Gérez vos stocks',
      currentRoute: AppRoutes.adminStocks,
      onNavigate: (route) {
        if (route.isNotEmpty) {
          Navigator.of(context).pushNamed(route);
        }
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      onLogout: () {},
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateStockDialog,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      child: _buildContent(),
    );
  }

  // ============================================
  // CONTENU PRINCIPAL
  // ============================================

  Widget _buildContent() {
    return Consumer<AdminStockProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: AdminLoadingState(type: AdminLoadingType.list, itemCount: 6),
          );
        }

        if (provider.hasError) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AdminErrorState(
              message: provider.errorMessage ?? 'Erreur inconnue',
              onRetry: provider.loadStocks,
            ),
          );
        }

        return Column(
          children: [
            // ============================================
            // ALERTES DE STOCK (si présentes)
            // ============================================
            if (provider.hasAlerts)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _buildAlertsBanner(provider),
              ),

            // ============================================
            // FILTRES
            // ============================================
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _buildFilters(provider),
            ),

            // ============================================
            // LISTE DES STOCKS EN CARTES
            // ============================================
            Expanded(
              child: provider.isEmpty
                  ? AdminEmptyState(
                      icon: Icons.warehouse_outlined,
                      title: 'Aucun stock',
                      message: 'Les stocks apparaîtront ici.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: provider.filteredStocks.length,
                      itemBuilder: (context, index) {
                        final stock = provider.filteredStocks[index];
                        return _buildStockCard(stock, provider);
                      },
                    ),
            ),
            if (provider.hasMore)
              TextButton(
                onPressed: provider.loadMoreStocks,
                child: const Text('Charger plus'),
              ),
          ],
        );
      },
    );
  }

  // ============================================
  // BANNIÈRE D'ALERTES
  // ============================================

  Widget _buildAlertsBanner(AdminStockProvider provider) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.warning,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              size: 20,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${provider.alertCount} alerte(s)',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.warningDark,
                  ),
                ),
                Text(
                  '${provider.lowStocks} faible(s), ${provider.outOfStocks} rupture(s)',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AppColors.warningDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // FILTRES
  // ============================================

  Widget _buildFilters(AdminStockProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: provider.search,
          decoration: InputDecoration(
            hintText: 'Rechercher un produit ou un SKU',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _searchController.clear();
                      provider.search('');
                    },
                  ),
            isDense: true,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String?>(
          initialValue: provider.filterOwnerType,
          decoration: const InputDecoration(
            labelText: 'Propriétaire du stock',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem<String?>(
              value: null,
              child: Text('Tous les propriétaires'),
            ),
            DropdownMenuItem<String?>(
              value: 'platform',
              child: Text('Plateforme'),
            ),
            DropdownMenuItem<String?>(value: 'seller', child: Text('Vendeurs')),
          ],
          onChanged: provider.filterByOwnerType,
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<int?>(
          initialValue: provider.filterSellerId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: provider.isLoadingSellers
                ? 'Chargement des vendeurs…'
                : 'Vendeur',
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Tous les vendeurs'),
            ),
            ...provider.sellers.map(
              (seller) => DropdownMenuItem<int?>(
                value: seller.id,
                child: Text(seller.label, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged:
              provider.isLoadingSellers ||
                  provider.filterOwnerType == 'platform'
              ? null
              : provider.filterBySeller,
        ),
        if (provider.sellersError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Les vendeurs n’ont pas pu être chargés : ${provider.sellersError}',
              style: const TextStyle(fontSize: 11, color: AppColors.error),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildFilterChip(
              label: 'Faible',
              icon: Icons.warning_amber_rounded,
              isActive: provider.showLowStockOnly,
              onTap: provider.toggleLowStockFilter,
            ),
            const SizedBox(width: 6),
            _buildFilterChip(
              label: 'Rupture',
              icon: Icons.cancel_outlined,
              isActive: provider.showOutOfStockOnly,
              onTap: provider.toggleOutOfStockFilter,
            ),
            const Spacer(),
            Text(
              '${provider.stocksCount} stocks',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Chip de filtre compact.
  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isActive ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: isActive ? Colors.white : AppColors.textTertiary,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: isActive ? Colors.white : AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================
  // CARTE STOCK
  // ============================================

  Widget _buildStockCard(dynamic stock, AdminStockProvider provider) {
    final ownerLabel = stock.sellerId == null
        ? 'Catalogue plateforme'
        : stock.ownerName ?? 'Vendeur #${stock.sellerId}';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============================================
          // LIGNE 1 : Icône + Nom + Statut
          // ============================================
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  size: 20,
                  color: AppColors.textTertiary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  stock.productName ?? 'Produit',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _buildStockStatusBadge(stock),
            ],
          ),

          const SizedBox(height: 10),
          Text(
            '$ownerLabel · ${stock.warehouseName}',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: 10),

          // ============================================
          // LIGNE 2 : Quantités
          // ============================================
          Row(
            children: [
              _buildQuantityInfo(
                label: 'Quantité',
                value: stock.quantity,
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: 12),
              _buildQuantityInfo(
                label: 'Réservé',
                value: stock.reservedQuantity,
                color: AppColors.warning,
              ),
              const SizedBox(width: 12),
              _buildQuantityInfo(
                label: 'Disponible',
                value: stock.availableQuantity,
                color: AppColors.success,
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Séparateur
          Container(height: 1, color: AppColors.borderColor),

          const SizedBox(height: 8),

          // ============================================
          // LIGNE 3 : Actions
          // ============================================
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildActionButton(
                label: 'Ajuster',
                icon: Icons.edit_outlined,
                color: AppColors.info,
                onTap: () => _showAdjustDialog(stock, provider),
              ),
              const SizedBox(width: 6),
              _buildActionButton(
                label: 'Historique',
                icon: Icons.history,
                color: AppColors.textTertiary,
                onTap: () => _showHistory(stock, provider),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Info de quantité compacte.
  Widget _buildQuantityInfo({
    required String label,
    required dynamic value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w400,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Petit bouton d'action.
  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // BADGE DE STATUT
  // ============================================

  Widget _buildStockStatusBadge(dynamic stock) {
    Color bgColor;
    Color textColor;
    String label;

    if (stock.isOutOfStock == true || (stock.quantity ?? 0) <= 0) {
      bgColor = AppColors.errorLight;
      textColor = AppColors.errorDark;
      label = 'Rupture';
    } else if (stock.isLowStock == true ||
        (stock.quantity ?? 0) <= (stock.minQuantity ?? 5)) {
      bgColor = AppColors.warningLight;
      textColor = AppColors.warningDark;
      label = 'Faible';
    } else {
      bgColor = AppColors.successLight;
      textColor = AppColors.successDark;
      label = 'En stock';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  Future<void> _showCreateStockDialog() async {
    final provider = context.read<AdminStockProvider>();
    try {
      await provider.loadCreateOptions();
    } catch (e) {
      if (mounted) {
        _showMessage('Impossible de charger produits et entrepôts : $e', false);
      }
      return;
    }

    if (!mounted) return;
    if (provider.products.isEmpty || provider.warehouses.isEmpty) {
      _showMessage('Un produit et un entrepôt actif sont nécessaires.', false);
      return;
    }

    final formKey = GlobalKey<FormState>();
    final quantityController = TextEditingController(text: '0');
    final minimumController = TextEditingController(text: '5');
    final noteController = TextEditingController();
    int? productId;
    int? warehouseId;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Initialiser un stock'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: productId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Produit'),
                      items: provider.products
                          .map(
                            (product) => DropdownMenuItem<int>(
                              value: product.id,
                              child: Text(
                                '${product.name} · ${product.sku}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => productId = value),
                      validator: (value) =>
                          value == null ? 'Choisissez un produit' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: warehouseId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Entrepôt'),
                      items: provider.warehouses.map((warehouse) {
                        final id = warehouse['id'] as int;
                        final name =
                            warehouse['name']?.toString() ?? 'Entrepôt';
                        return DropdownMenuItem<int>(
                          value: id,
                          child: Text(name, overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (value) =>
                          setDialogState(() => warehouseId = value),
                      validator: (value) =>
                          value == null ? 'Choisissez un entrepôt' : null,
                    ),
                    TextFormField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Quantité initiale',
                      ),
                      validator: (value) {
                        final quantity = int.tryParse(value?.trim() ?? '');
                        return quantity == null || quantity < 0
                            ? 'Saisissez une quantité valide'
                            : null;
                      },
                    ),
                    TextFormField(
                      controller: minimumController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Seuil d’alerte',
                      ),
                      validator: (value) {
                        final minimum = int.tryParse(value?.trim() ?? '');
                        return minimum == null || minimum < 0
                            ? 'Saisissez un seuil valide'
                            : null;
                      },
                    ),
                    TextFormField(
                      controller: noteController,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Motif de l’entrée',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Le motif est obligatoire'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState?.validate() ?? false) {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: const Text('Créer'),
              ),
            ],
          ),
        ),
      );

      if (confirmed != true || !mounted) return;
      final success = await provider.createStock({
        'product_id': productId,
        'warehouse_id': warehouseId,
        'quantity': int.parse(quantityController.text.trim()),
        'min_quantity': int.parse(minimumController.text.trim()),
        'note': noteController.text.trim(),
      });
      if (mounted) {
        _showMessage(
          success
              ? 'Stock initialisé et produit synchronisé.'
              : provider.errorMessage ?? 'Échec de l’initialisation.',
          success,
        );
      }
    } finally {
      quantityController.dispose();
      minimumController.dispose();
      noteController.dispose();
    }
  }

  Future<void> _showAdjustDialog(
    dynamic stock,
    AdminStockProvider provider,
  ) async {
    final formKey = GlobalKey<FormState>();
    final quantityController = TextEditingController(text: '${stock.quantity}');
    final noteController = TextEditingController();

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Ajuster ${stock.productName}'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nouvelle quantité totale',
                  ),
                  validator: (value) {
                    final quantity = int.tryParse(value?.trim() ?? '');
                    if (quantity == null || quantity < stock.reservedQuantity) {
                      return 'Minimum : ${stock.reservedQuantity} (quantité réservée)';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: noteController,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Motif obligatoire',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Indiquez le motif de l’ajustement'
                      : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      );

      if (confirmed != true || !mounted) return;
      final success = await provider.adjustStock(
        stock.id,
        int.parse(quantityController.text.trim()),
        note: noteController.text.trim(),
      );
      if (mounted) {
        _showMessage(
          success
              ? 'Stock ajusté et synchronisé.'
              : provider.errorMessage ?? 'Échec de l’ajustement.',
          success,
        );
      }
    } finally {
      quantityController.dispose();
      noteController.dispose();
    }
  }

  Future<void> _showHistory(dynamic stock, AdminStockProvider provider) async {
    await provider.loadMovements(productId: stock.productId);
    if (!mounted) return;

    final movements = provider.movements
        .where((movement) => movement['warehouse_id'] == stock.warehouseId)
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.65,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Historique · ${stock.productName}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: movements.isEmpty
                    ? const Center(child: Text('Aucun mouvement enregistré.'))
                    : ListView.separated(
                        itemCount: movements.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final movement = movements[index];
                          return ListTile(
                            title: Text(
                              '${movement['type']} · ${movement['quantity']}',
                            ),
                            subtitle: Text(
                              '${movement['note'] ?? ''}\n${movement['created_at'] ?? ''}',
                            ),
                            isThreeLine: true,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMessage(String message, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? AppColors.success : AppColors.error,
      ),
    );
  }
}
