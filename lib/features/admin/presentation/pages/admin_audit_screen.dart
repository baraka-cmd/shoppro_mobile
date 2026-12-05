import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/file_download_service.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_governance_api.dart';
import '../widgets/admin_scaffold.dart';

class AdminAuditScreen extends StatefulWidget {
  const AdminAuditScreen({super.key});

  @override
  State<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends State<AdminAuditScreen> {
  final _api = AdminGovernanceApi();
  var _section = 'logs';
  var _loading = true;
  var _exporting = false;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  final _searchController = TextEditingController();
  DateTimeRange? _dateRange;
  String? _module;
  String? _severity;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _api.getAuditLogs(
        _section,
        filters: {
          if (_section == 'logs' && _module != null) 'module': _module,
          if (_section == 'logs' && _searchController.text.trim().isNotEmpty)
            'search': _searchController.text.trim(),
          if (_section == 'security' &&
              _searchController.text.trim().isNotEmpty)
            'event_type': _searchController.text.trim(),
          if (_section == 'security' && _severity != null)
            'severity': _severity,
          if (_section != 'technical' && _dateRange != null) ...{
            'from': _formatDate(_dateRange!.start),
            'to': _formatDate(_dateRange!.end),
          },
        },
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canExport =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.audit.export') == true;
    return AdminScaffold(
      title: 'Centre d’audit',
      subtitle: 'Journaux en lecture seule',
      currentRoute: AppRoutes.adminAudit,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      onLogout: () {},
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'logs', label: Text('Activité')),
                ButtonSegment(value: 'security', label: Text('Sécurité')),
                ButtonSegment(value: 'technical', label: Text('Technique')),
              ],
              selected: {_section},
              onSelectionChanged: (value) {
                setState(() => _section = value.first);
                _load();
              },
            ),
          ),
          if (_section != 'technical') _buildFilters(),
          if (_section == 'logs' && canExport)
            Padding(
              padding: const EdgeInsets.only(right: 12, bottom: 8),
              child: Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: _exporting ? null : _export,
                  icon: _exporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.file_download_outlined),
                  label: const Text('Exporter CSV'),
                ),
              ),
            ),
          Expanded(child: _content()),
        ],
      ),
    );
  }

  Widget _buildFilters() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    child: Column(
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            labelText: _section == 'security'
                ? 'Type d’événement exact'
                : 'Rechercher description ou cible',
            prefixIcon: const Icon(Icons.search),
            isDense: true,
          ),
          onSubmitted: (_) => _load(),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _chooseDateRange,
                icon: const Icon(Icons.date_range_outlined),
                label: Text(
                  _dateRange == null
                      ? 'Période'
                      : '${_formatDate(_dateRange!.start)} – ${_formatDate(_dateRange!.end)}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (_section == 'logs')
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: _module,
                  decoration: const InputDecoration(
                    labelText: 'Module',
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Tous')),
                    DropdownMenuItem(value: 'users', child: Text('Utilisateurs')),
                    DropdownMenuItem(value: 'sellers', child: Text('Vendeurs')),
                    DropdownMenuItem(value: 'orders', child: Text('Commandes')),
                    DropdownMenuItem(value: 'products', child: Text('Produits')),
                    DropdownMenuItem(value: 'settings', child: Text('Paramètres')),
                    DropdownMenuItem(value: 'faq', child: Text('FAQ')),
                    DropdownMenuItem(value: 'legal', child: Text('Légal')),
                  ],
                  onChanged: (value) => setState(() => _module = value),
                ),
              ),
            if (_section == 'security')
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: _severity,
                  decoration: const InputDecoration(
                    labelText: 'Gravité',
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Toutes')),
                    DropdownMenuItem(value: 'info', child: Text('Info')),
                    DropdownMenuItem(value: 'warning', child: Text('Alerte')),
                    DropdownMenuItem(value: 'critical', child: Text('Critique')),
                  ],
                  onChanged: (value) => setState(() => _severity = value),
                ),
              ),
            IconButton(
              tooltip: 'Appliquer les filtres',
              onPressed: _load,
              icon: const Icon(Icons.filter_alt_outlined),
            ),
          ],
        ),
      ],
    ),
  );

  Future<void> _chooseDateRange() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2018),
      lastDate: now,
      initialDateRange: _dateRange,
    );
    if (selected == null || !mounted) return;
    setState(() => _dateRange = selected);
    _load();
  }

  Widget _content() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _load, child: const Text('Réessayer')),
          ],
        ),
      );
    }

    if (_items.isEmpty) {
      return const Center(child: Text('Aucun événement pour cette vue.'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = _items[index];
          final title =
              item['description'] ??
              item['event_type'] ??
              (item['action'] ?? 'Événement technique');
          final date = item['created_at'] ?? item['failed_at'] ?? '';
          return Card(
            color: AppColors.surface,
            child: ListTile(
              leading: Icon(
                _section == 'security'
                    ? Icons.shield_outlined
                    : _section == 'technical'
                    ? Icons.build_outlined
                    : Icons.history,
                color: AppColors.primary,
              ),
              title: Text(
                '$title',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                [
                  if (item['actor'] != null) 'Par ${item['actor']}',
                  if (item['severity'] != null) 'Niveau ${item['severity']}',
                  if (item['module'] != null) 'Module ${item['module']}',
                  if ('$date'.isNotEmpty) '$date',
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
              onTap: () => _showEventDetails(item),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showEventDetails(Map<String, dynamic> item) async {
    final oldData = item['old_data'];
    final newData = item['new_data'];
    final metadata = item['metadata'];
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '${item['description'] ?? item['event_type'] ?? item['action'] ?? 'Événement'}',
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detail('Acteur', item['actor']),
                _detail('Action', item['action'] ?? item['event_type']),
                _detail('Module', item['module']),
                _detail('Cible', item['target_type']),
                _detail('Identifiant cible', item['target_id']),
                _detail('IP', item['ip_address']),
                _detail('Date', item['created_at'] ?? item['failed_at']),
                if (oldData is Map) _detail('Avant', jsonEncode(oldData)),
                if (newData is Map) _detail('Après', jsonEncode(newData)),
                if (metadata is Map) _detail('Détails', jsonEncode(metadata)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, Object? value) {
    if (value == null || value.toString().isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SelectableText('$label : $value'),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final bytes = await _api.exportAuditLogs();
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}${Platform.pathSeparator}audit-shoppro-${DateTime.now().millisecondsSinceEpoch}.csv',
      );
      await file.writeAsBytes(bytes, flush: true);
      final shared = await FileDownloadService().shareFile(
        file: file,
        subject: 'Export du journal d’audit ShopPro',
      );
      if (!shared) _message('Le partage du fichier a été annulé.');
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}
