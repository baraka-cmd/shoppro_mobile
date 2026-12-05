import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../data/sources/admin_marketplace_api.dart';
import '../widgets/admin_scaffold.dart';

class AdminAccessScreen extends StatefulWidget {
  const AdminAccessScreen({super.key});

  @override
  State<AdminAccessScreen> createState() => _AdminAccessScreenState();
}

class _AdminAccessScreenState extends State<AdminAccessScreen> {
  final _api = AdminMarketplaceApi();
  final _staffSearchController = TextEditingController();
  List<Map<String, dynamic>> _permissions = [];
  List<Map<String, dynamic>> _roles = [];
  List<Map<String, dynamic>> _staff = [];
  final Set<String> _selected = {};
  int _assignedUsers = 0;
  bool _loading = true;
  bool _saving = false;
  bool _staffLoading = false;
  bool _staffHasMore = false;
  int _staffPage = 1;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _staffSearchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        _api.getManageablePermissions(),
        _api.getStaffRole(),
        _api.getAccessRoles(),
      ]);
      final role = values[1] as Map<String, dynamic>;
      final assignedPermissions = (role['permissions'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .map((item) => item['name'])
          .whereType<String>()
          .toSet();
      if (!mounted) return;
      setState(() {
        _permissions = values[0] as List<Map<String, dynamic>>;
        _selected
          ..clear()
          ..addAll(assignedPermissions);
        _assignedUsers = (role['assigned_users_count'] as num?)?.toInt() ?? 0;
        _roles = values[2] as List<Map<String, dynamic>>;
        _loading = false;
      });
      await _searchStaff();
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
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final permission in _permissions) {
      final group = permission['group'] as String? ?? 'other';
      grouped.putIfAbsent(group, () => []).add(permission);
    }

    return AdminScaffold(
      title: 'Droits du personnel',
      subtitle: 'Configurer le rôle administratif limité',
      currentRoute: AppRoutes.adminAccess,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onLogout: () {},
      child: DefaultTabController(
        length: 3,
        child: ColoredBox(
          color: AppColors.cream,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _message(_error!, action: 'Réessayer', onPressed: _load)
              : Column(
                children: [
                  const TabBar(
                    tabs: [
                      Tab(text: 'Personnel'),
                      Tab(text: 'Rôles personnalisés'),
                      Tab(text: 'Affectations'),
                    ],
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.textSecondary,
                    isScrollable: true,
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _staffRolePermissions(grouped),
                        _customRolesTab(),
                        _staffAssignmentsTab(),
                      ],
                    ),
                  ),
                ],
              ),
        ),
      ),
    );
  }

  Widget _staffRolePermissions(
    Map<String, List<Map<String, dynamic>>> grouped,
  ) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: AppColors.warningLight,
          padding: const EdgeInsets.all(14),
          child: Text(
            'Ces droits s’appliquent à l’ensemble des $_assignedUsers comptes du rôle « Personnel administratif ». Les administrateurs principaux conservent toujours tous les accès.',
            style: const TextStyle(
              color: AppColors.warningDark,
              fontSize: 12,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: grouped.entries.map((entry) {
              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _groupLabel(entry.key),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      ...entry.value.map(_permissionTile),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Enregistrer les droits'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _customRolesTab() {
    final customRoles = _roles
        .where((role) => (role['name'] as String? ?? '').startsWith('admin_custom_'))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Les rôles personnalisés regroupent les permissions attribuées à des membres précis du personnel.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              IconButton(
                tooltip: 'Créer un rôle',
                onPressed: () => _editRole(),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ),
        Expanded(
          child: customRoles.isEmpty
              ? _message('Aucun rôle personnalisé pour le moment.')
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: customRoles.length,
                  itemBuilder: (context, index) {
                    final role = customRoles[index];
                    final permissions = (role['permissions'] as List? ?? const [])
                        .whereType<Map>()
                        .length;
                    return Card(
                      color: Colors.white,
                      child: ListTile(
                        title: Text(role['display_name'] as String? ?? ''),
                        subtitle: Text(
                          '$permissions permission(s) · '
                          '${role['assigned_users_count'] ?? 0} membre(s)'
                          '${role['is_active'] == true ? '' : ' · inactif'}',
                        ),
                        leading: const Icon(Icons.admin_panel_settings_outlined),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') _editRole(role);
                            if (action == 'delete') _deleteRole(role);
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Modifier')),
                            PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _staffAssignmentsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _staffSearchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _searchStaff(),
            decoration: InputDecoration(
              hintText: 'Rechercher le personnel',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: _searchStaff,
                icon: const Icon(Icons.arrow_forward),
              ),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(
          child: _staffLoading
              ? const Center(child: CircularProgressIndicator())
              : _staff.isEmpty
              ? _message('Aucun membre du personnel administratif.')
              : ListView.builder(
                  itemCount: _staff.length + (_staffHasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _staff.length) {
                      return TextButton(
                        onPressed: _staffLoading
                            ? null
                            : () => _searchStaff(loadMore: true),
                        child: const Text('Charger plus de personnel'),
                      );
                    }
                    final staff = _staff[index];
                    final roles = (staff['roles'] as List? ?? const [])
                        .whereType<Map>()
                        .map((role) => role['display_name'] as String? ?? '')
                        .where((name) => name.isNotEmpty)
                        .join(', ');
                    return ListTile(
                      title: Text(staff['name'] as String? ?? ''),
                      subtitle: Text(
                        '${staff['email'] ?? ''}'
                        '${roles.isEmpty ? '' : '\n$roles'}',
                      ),
                      isThreeLine: roles.isNotEmpty,
                      trailing: IconButton(
                        tooltip: 'Gérer les rôles',
                        onPressed: () => _assignRoles(staff),
                        icon: const Icon(Icons.manage_accounts_outlined),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _permissionTile(Map<String, dynamic> permission) {
    final name = permission['name'] as String? ?? '';
    return CheckboxListTile(
      value: _selected.contains(name),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        permission['display_name'] as String? ?? name,
        style: const TextStyle(fontSize: 13),
      ),
      subtitle: Text(name, style: const TextStyle(fontSize: 10)),
      onChanged: (selected) {
        setState(() {
          if (selected == true) {
            _selected.add(name);
          } else {
            _selected.remove(name);
          }
        });
      },
    );
  }

  String _groupLabel(String group) {
    switch (group) {
      case 'sellers':
        return 'Vendeurs et boutiques';
      case 'kyc':
        return 'Conformité KYC';
      case 'users':
        return 'Utilisateurs';
      case 'audit':
        return 'Journal administratif';
      default:
        return group;
    }
  }

  Future<void> _searchStaff({bool loadMore = false}) async {
    setState(() => _staffLoading = true);
    try {
      final response = await _api.getAdminStaff(
        search: _staffSearchController.text,
        page: loadMore ? _staffPage + 1 : 1,
      );
      final records = response['data'];
      if (records is! List) {
        throw const FormatException('Format de liste du personnel invalide.');
      }
      final staff = records
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      if (mounted) {
        setState(() {
          _staff = loadMore ? [..._staff, ...staff] : staff;
          _staffPage = (response['current_page'] as num?)?.toInt() ?? 1;
          _staffHasMore =
              (response['current_page'] as num?)?.toInt() !=
              (response['last_page'] as num?)?.toInt();
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Recherche impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _staffLoading = false);
    }
  }

  Future<void> _editRole([Map<String, dynamic>? role]) async {
    final displayNameController = TextEditingController(
      text: role?['display_name'] as String? ?? '',
    );
    final descriptionController = TextEditingController(
      text: role?['description'] as String? ?? '',
    );
    final slugController = TextEditingController();
    final selected = (role?['permissions'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => item['name'])
        .whereType<String>()
        .toSet();
    var active = role?['is_active'] as bool? ?? true;

    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(role == null ? 'Créer un rôle' : 'Modifier le rôle'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: displayNameController,
                    decoration: const InputDecoration(labelText: 'Nom du rôle'),
                  ),
                  if (role == null)
                    TextField(
                      controller: slugController,
                      decoration: const InputDecoration(
                        labelText: 'Identifiant (ex. gestion-commandes)',
                      ),
                    ),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(labelText: 'Description'),
                    maxLines: 2,
                  ),
                  if (role != null)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Rôle actif'),
                      value: active,
                      onChanged: (value) =>
                          setDialogState(() => active = value),
                    ),
                  const Divider(),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Permissions',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  SizedBox(
                    height: 280,
                    child: ListView(
                      shrinkWrap: true,
                      children: _permissions.map((permission) {
                        final name = permission['name'] as String? ?? '';
                        return CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: selected.contains(name),
                          title: Text(
                            permission['display_name'] as String? ?? name,
                            style: const TextStyle(fontSize: 13),
                          ),
                          onChanged: (value) => setDialogState(() {
                            if (value == true) {
                              selected.add(name);
                            } else {
                              selected.remove(name);
                            }
                          }),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                final value = <String, dynamic>{
                  'display_name': displayNameController.text.trim(),
                  'description': descriptionController.text.trim(),
                  'permission_names': selected.toList()..sort(),
                };
                if (role == null) {
                  value['slug'] = slugController.text.trim();
                } else {
                  value['is_active'] = active;
                }
                Navigator.pop(context, value);
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    displayNameController.dispose();
    descriptionController.dispose();
    slugController.dispose();
    if (payload == null) return;

    setState(() => _saving = true);
    try {
      if (role == null) {
        await _api.createAccessRole(payload);
      } else {
        await _api.updateAccessRole(role['id'] as int, payload);
      }
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Enregistrement impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteRole(Map<String, dynamic> role) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce rôle ?'),
        content: Text(
          'Le rôle « ${role['display_name']} » sera supprimé définitivement '
          'de la liste des rôles disponibles.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _api.deleteAccessRole(role['id'] as int);
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Suppression impossible : $error')),
        );
      }
    }
  }

  Future<void> _assignRoles(Map<String, dynamic> staff) async {
    final customRoles = _roles
        .where(
          (role) =>
              (role['name'] as String? ?? '').startsWith('admin_custom_') &&
              role['is_active'] == true,
        )
        .toList();
    final selected = (staff['roles'] as List? ?? const [])
        .whereType<Map>()
        .map((role) => role['name'])
        .whereType<String>()
        .toSet();
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Rôles de ${staff['name']}'),
          content: SizedBox(
            width: 420,
            child: customRoles.isEmpty
                ? const Text('Créez d’abord un rôle personnalisé.')
                : ListView(
                    shrinkWrap: true,
                    children: customRoles.map((role) {
                      final name = role['name'] as String;
                      return CheckboxListTile(
                        value: selected.contains(name),
                        title: Text(role['display_name'] as String? ?? name),
                        onChanged: (value) => setDialogState(() {
                          if (value == true) {
                            selected.add(name);
                          } else {
                            selected.remove(name);
                          }
                        }),
                      );
                    }).toList(),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, selected),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;

    try {
      await _api.updateAdminStaffRoles(
        staff['id'] as int,
        result.toList()..sort(),
      );
      await _searchStaff();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Affectation impossible : $error')),
        );
      }
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await _api.updateStaffPermissions(_selected.toList()..sort());
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Droits du personnel enregistrés.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Enregistrement impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _message(String message, {String? action, VoidCallback? onPressed}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onPressed, child: Text(action)),
            ],
          ],
        ),
      ),
    );
  }
}
