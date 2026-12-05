import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/admin_notification_campaign_model.dart';
import '../../data/sources/admin_notification_campaign_api.dart';
import '../../domain/entities/admin_notification_campaign.dart';
import '../widgets/admin_scaffold.dart';

class AdminNotificationCampaignsScreen extends StatefulWidget {
  const AdminNotificationCampaignsScreen({super.key});

  @override
  State<AdminNotificationCampaignsScreen> createState() =>
      _AdminNotificationCampaignsScreenState();
}

class _AdminNotificationCampaignsScreenState
    extends State<AdminNotificationCampaignsScreen> {
  final _api = AdminNotificationCampaignApi();
  List<AdminNotificationCampaignModel> _campaigns = [];
  bool _loading = true;
  String? _error;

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
      final campaigns = await _api.getCampaigns();
      if (!mounted) return;
      setState(() {
        _campaigns = campaigns;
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
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Campagnes',
      subtitle: 'Notifications intégrées à l’application',
      currentRoute: AppRoutes.adminNotificationCampaigns,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      onLogout: () {},
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text('Réessayer')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Créer une campagne',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Le public est résolu côté serveur. Les notifications push, e-mail et SMS ne sont pas activées sur cette installation.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _createDraft,
                      icon: const Icon(Icons.add),
                      label: const Text('Nouveau brouillon'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_campaigns.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('Aucune campagne enregistrée.')),
            )
          else
            ..._campaigns.map(_campaignCard),
        ],
      ),
    );
  }

  Widget _campaignCard(AdminNotificationCampaign campaign) {
    final user = context.watch<AuthProvider>().user;
    final canBroadcast =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.notifications.broadcast') == true;
    final canSend = canBroadcast && campaign.status == 'draft';
    final canCancel =
        campaign.status == 'draft' || campaign.status == 'scheduled';
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    campaign.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                _statusBadge(campaign.status),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              campaign.body,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_audienceLabel(campaign.audience)} · ${campaign.sentCount}/${campaign.totalRecipients} envoyées · ${campaign.failedCount} échecs'
              '${campaign.scheduledAt == null ? '' : ' · ${_formatDate(campaign.scheduledAt!)}'}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textTertiary,
              ),
            ),
            if (canSend || canCancel)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (canSend)
                      TextButton.icon(
                        onPressed: () => _send(campaign.id),
                        icon: const Icon(Icons.send_outlined, size: 18),
                        label: const Text('Envoyer'),
                      ),
                    if (canSend)
                      TextButton.icon(
                        onPressed: () => _schedule(campaign.id),
                        icon: const Icon(Icons.schedule, size: 18),
                        label: const Text('Programmer'),
                      ),
                    if (canCancel)
                      TextButton.icon(
                        onPressed: () => _cancel(campaign.id),
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: const Text('Annuler'),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    final isDone = status == 'sent';
    final isFailed = status == 'failed' || status == 'cancelled';
    final color = isDone
        ? AppColors.success
        : isFailed
        ? AppColors.error
        : AppColors.warning;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Text(
          _statusLabel(status),
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Future<void> _createDraft() async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final bodyController = TextEditingController();
    var audience = 'all';
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nouvelle campagne'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Titre'),
                    maxLength: 255,
                    validator: (value) => (value?.trim().length ?? 0) < 3
                        ? 'Saisissez au moins 3 caractères.'
                        : null,
                  ),
                  TextFormField(
                    controller: bodyController,
                    decoration: const InputDecoration(labelText: 'Message'),
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 10000,
                    validator: (value) => value?.trim().isEmpty == true
                        ? 'Le message est requis.'
                        : null,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: audience,
                    decoration: const InputDecoration(
                      labelText: 'Destinataires',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text('Clients, vendeurs et livreurs'),
                      ),
                      DropdownMenuItem(value: 'client', child: Text('Clients')),
                      DropdownMenuItem(
                        value: 'seller',
                        child: Text('Vendeurs'),
                      ),
                      DropdownMenuItem(
                        value: 'delivery_driver',
                        child: Text('Livreurs'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setDialogState(() => audience = value);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Fermer'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Créer le brouillon'),
            ),
          ],
        ),
      ),
    );
    if (created != true) {
      titleController.dispose();
      bodyController.dispose();
      return;
    }
    try {
      await _api.createDraft(
        title: titleController.text.trim(),
        body: bodyController.text.trim(),
        audience: audience,
      );
      await _load();
      _showMessage('Brouillon créé.');
    } catch (error) {
      _showMessage(error.toString());
    } finally {
      titleController.dispose();
      bodyController.dispose();
    }
  }

  Future<void> _send(int id) async {
    if (!await _confirm(
      'Envoyer cette campagne aux destinataires sélectionnés ?',
    )) {
      return;
    }
    try {
      await _api.send(id);
      await _load();
      _showMessage('Campagne mise en file d’attente.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _schedule(int id) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
      initialDate: now.add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (time == null || !mounted) return;
    final scheduledAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!scheduledAt.isAfter(DateTime.now())) {
      _showMessage('Choisissez une date et une heure futures.');
      return;
    }
    try {
      await _api.schedule(id, scheduledAt);
      await _load();
      _showMessage('Campagne programmée.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _cancel(int id) async {
    if (!await _confirm('Annuler cette campagne ?')) return;
    try {
      await _api.cancel(id);
      await _load();
      _showMessage('Campagne annulée.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<bool> _confirm(String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Retour'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirmer'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _audienceLabel(String audience) => switch (audience) {
    'client' => 'Clients',
    'seller' => 'Vendeurs',
    'delivery_driver' => 'Livreurs',
    _ => 'Clients, vendeurs et livreurs',
  };

  String _statusLabel(String status) => switch (status) {
    'scheduled' => 'Programmée',
    'processing' => 'En cours',
    'sent' => 'Envoyée',
    'partial' => 'Partielle',
    'failed' => 'Échec',
    'cancelled' => 'Annulée',
    _ => 'Brouillon',
  };

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}
