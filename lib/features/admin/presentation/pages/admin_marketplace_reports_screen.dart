import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_marketplace_report_api.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_scaffold.dart';

enum _MarketplaceReport {
  sellers('Vendeurs', 'sellers'),
  products('Produits', 'products'),
  customers('Clients', 'customers'),
  operations('Opérations', 'operations');

  const _MarketplaceReport(this.label, this.endpoint);

  final String label;
  final String endpoint;
}

class AdminMarketplaceReportsScreen extends StatefulWidget {
  const AdminMarketplaceReportsScreen({super.key, this._api});

  final AdminMarketplaceReportApi? _api;

  @override
  State<AdminMarketplaceReportsScreen> createState() =>
      _AdminMarketplaceReportsScreenState();
}

class _AdminMarketplaceReportsScreenState
    extends State<AdminMarketplaceReportsScreen> {
  late final AdminMarketplaceReportApi _api =
      widget._api ?? AdminMarketplaceReportApi();
  _MarketplaceReport _selected = _MarketplaceReport.sellers;
  DateTimeRange _period = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 29)),
    end: DateTime.now(),
  );
  Map<String, dynamic>? _data;
  Object? _error;
  bool _loading = true;
  int _requestId = 0;
  int _page = 1;
  int _lastPage = 1;
  int _totalRows = 0;
  List<_MarketplaceReport> _availableReports = _MarketplaceReport.values;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      final available = <_MarketplaceReport>[
        if (user?.isAdmin == true ||
            user?.permissions.contains('admin.reports.financial') == true) ...[
          _MarketplaceReport.sellers,
          _MarketplaceReport.products,
          _MarketplaceReport.customers,
        ],
        if (user?.isAdmin == true ||
            user?.permissions.contains('admin.reports.view') == true)
          _MarketplaceReport.operations,
      ];
      setState(() {
        _availableReports = available;
        if (!available.contains(_selected) && available.isNotEmpty) {
          _selected = available.first;
        }
      });
      _load();
    });
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getReport(
        report: _selected.endpoint,
        startDate: _period.start,
        endDate: _period.end,
        page: _page,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _data = data;
        final paginator = data['rows'];
        if (paginator is Map) {
          _page = (paginator['current_page'] as num?)?.toInt() ?? _page;
          _lastPage = (paginator['last_page'] as num?)?.toInt() ?? 1;
          _totalRows = (paginator['total'] as num?)?.toInt() ?? 0;
        } else {
          _page = 1;
          _lastPage = 1;
          _totalRows = 0;
        }
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Rapports marketplace',
      subtitle: 'Analyse par vendeur, produit, client et opérations',
      currentRoute: AppRoutes.adminMarketplaceReports,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () =>
          Navigator.of(context).pushNamed(AppRoutes.adminNotifications),
      onLogout: () {},
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_loading && _data == null) {
      return const Center(
        child: AdminLoadingState(type: AdminLoadingType.list, itemCount: 4),
      );
    }
    if (_error != null && _data == null) {
      return AdminErrorState(message: '$_error', onRetry: _load);
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildPeriodControl(),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<_MarketplaceReport>(
              segments: _availableReports
                  .map(
                    (report) =>
                        ButtonSegment(value: report, label: Text(report.label)),
                  )
                  .toList(),
              selected: {_selected},
              showSelectedIcon: false,
              onSelectionChanged: (selection) {
                setState(() {
                  _selected = selection.first;
                  _data = null;
                  _page = 1;
                });
                _load();
              },
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const LinearProgressIndicator()
          else if (_error != null)
            AdminErrorState(message: '$_error', onRetry: _load)
          else if (_data != null)
            _buildReport(_selected, _data!),
        ],
      ),
    );
  }

  Widget _buildPeriodControl() {
    return OutlinedButton.icon(
      onPressed: _choosePeriod,
      icon: const Icon(Icons.date_range_outlined),
      label: Text(
        '${_formatDate(_period.start)} – ${_formatDate(_period.end)}',
      ),
    );
  }

  Future<void> _choosePeriod() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2018),
      lastDate: DateTime.now(),
      initialDateRange: _period,
      helpText: 'Période du rapport (366 jours maximum)',
    );
    if (selected == null || !mounted) return;
    if (selected.end.difference(selected.start).inDays > 366) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La période ne peut pas dépasser 366 jours.'),
        ),
      );
      return;
    }
    setState(() {
      _period = selected;
      _page = 1;
      _data = null;
    });
    _load();
  }

  Widget _buildReport(_MarketplaceReport report, Map<String, dynamic> data) {
    switch (report) {
      case _MarketplaceReport.sellers:
      case _MarketplaceReport.products:
        final paginator = data['rows'];
        final rows = paginator is Map && paginator['data'] is List
            ? (paginator['data'] as List)
                  .whereType<Map>()
                  .map((row) => Map<String, dynamic>.from(row))
                  .toList()
            : <Map<String, dynamic>>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              report == _MarketplaceReport.sellers
                  ? 'Performance vendeurs'
                  : 'Performance produits',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              const _EmptyReport(
                message: 'Aucune vente payée sur cette période.',
              )
            else
              ...rows.map((row) => _buildRowCard(report, row)),
            if (rows.isNotEmpty) _buildPagination(),
            _metaNote(data),
          ],
        );
      case _MarketplaceReport.customers:
        return Column(
          children: [
            _metricGrid([
              ('Clients', _value(data['total_customers'])),
              ('Nouveaux', _value(data['new_customers'])),
              ('Actifs', _value(data['active_customers'])),
              ('Récurrents', _value(data['repeat_customers'])),
              ('Taux de fidélité', '${_value(data['repeat_customer_rate'])} %'),
              (
                'Valeur brute des commandes payées',
                _money(data['paid_order_value'], data['currency']),
              ),
            ]),
            _metaNote(data),
          ],
        );
      case _MarketplaceReport.operations:
        return Column(
          children: [
            _metricGrid([
              ('Commandes à traiter', _value(data['pending_orders'])),
              ('Livraisons en retard', _value(data['overdue_deliveries'])),
              ('Tickets ouverts', _value(data['open_support_tickets'])),
              (
                'Dossiers KYC en attente',
                _value(data['pending_kyc_submissions']),
              ),
            ]),
            _metaNote(data),
            if (data['captured_at'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'État capturé le ${data['captured_at']}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        );
    }
  }

  Widget _buildRowCard(_MarketplaceReport report, Map<String, dynamic> row) {
    final title = report == _MarketplaceReport.sellers
        ? (row['shop_name'] ?? row['seller_name'] ?? 'Vendeur').toString()
        : (row['product_name'] ?? 'Produit').toString();
    final subtitle = report == _MarketplaceReport.sellers
        ? '${_value(row['paid_orders'])} commandes · ${_value(row['items_sold'])} articles'
        : '${row['seller_name'] ?? 'ShopPro'} · ${_value(row['items_sold'])} vendus';
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('$subtitle\nRetours : ${_value(row['returned_items'])}'),
        isThreeLine: true,
        trailing: Text(
          _money(row['gross_sales'], dataCurrency),
          textAlign: TextAlign.end,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  String get dataCurrency => (_data?['currency'] as String?) ?? 'FCFA';

  Widget _metricGrid(List<(String, String)> metrics) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.65,
      ),
      itemBuilder: (context, index) {
        final (label, value) = metrics[index];
        return Card(
          color: AppColors.surface,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _metaNote(Map<String, dynamic> data) {
    final meta = data['meta'];
    final note = meta is Map ? meta['amount_basis'] : data['basis'];
    if (note == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        note.toString(),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }

  Widget _buildPagination() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('$_totalRows résultats · page $_page / $_lastPage'),
          Row(
            children: [
              IconButton(
                tooltip: 'Page précédente',
                onPressed: _page > 1 ? () => _changePage(_page - 1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Page suivante',
                onPressed: _page < _lastPage
                    ? () => _changePage(_page + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _changePage(int page) {
    setState(() {
      _page = page;
      _data = null;
    });
    _load();
  }

  String _value(Object? value) => value?.toString() ?? '0';

  String _money(Object? value, Object? currency) {
    final amount = value is num
        ? value.toStringAsFixed(value % 1 == 0 ? 0 : 2)
        : '0';
    return '$amount ${currency ?? 'FCFA'}';
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

class _EmptyReport extends StatelessWidget {
  const _EmptyReport({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surface,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Center(child: Text(message)),
    ),
  );
}
