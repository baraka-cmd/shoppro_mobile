import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_governance_api.dart';
import '../widgets/admin_scaffold.dart';

class AdminFaqScreen extends StatefulWidget {
  const AdminFaqScreen({super.key});

  @override
  State<AdminFaqScreen> createState() => _AdminFaqScreenState();
}

class _AdminFaqScreenState extends State<AdminFaqScreen> {
  final _api = AdminGovernanceApi();
  var _tab = 0;
  var _loading = true;
  var _reordering = false;
  String? _error;
  List<Map<String, dynamic>> _faqs = [];
  List<Map<String, dynamic>> _categories = [];
  Map<String, dynamic> _stats = {};

  List<Map<String, dynamic>> get _activeCategories =>
      _categories.where((item) => item['is_active'] == true).toList();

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
      final values = await Future.wait([
        _api.getFaqs(),
        _api.getFaqCategories(),
        _api.getFaqStats(),
      ]);
      if (!mounted) return;
      setState(() {
        _faqs = values[0] as List<Map<String, dynamic>>;
        _categories = values[1] as List<Map<String, dynamic>>;
        _stats = values[2] as Map<String, dynamic>;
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
  Widget build(BuildContext context) => AdminScaffold(
    title: 'FAQ & assistance',
    subtitle: 'Contenu publié par audience',
    currentRoute: AppRoutes.adminFaq,
    onNavigate: (route) {
      if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
    },
    onNotificationsTap: () {
      Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
    },
    onLogout: () {},
    child: _body(),
  );

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            OutlinedButton(onPressed: _load, child: const Text('Réessayer')),
          ],
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  _stat('${_stats['published_count'] ?? 0}', 'Publiées'),
                  _stat('${_stats['draft_count'] ?? 0}', 'Brouillons'),
                  _stat('${_stats['views_count'] ?? 0}', 'Vues'),
                  _stat('${_stats['helpful_count'] ?? 0}', 'Utiles'),
                ],
              ),
              const SizedBox(height: 10),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Questions')),
                  ButtonSegment(value: 1, label: Text('Catégories')),
                  ButtonSegment(value: 2, label: Text('Statistiques')),
                ],
                selected: {_tab},
                onSelectionChanged: (value) =>
                    setState(() => _tab = value.first),
              ),
            ],
          ),
        ),
        Expanded(
          child: switch (_tab) {
            0 => _faqList(),
            1 => _categoryList(),
            _ => _statsView(),
          },
        ),
      ],
    );
  }

  Widget _stat(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    ),
  );

  Widget _faqList() => RefreshIndicator(
    onRefresh: _load,
    child: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _activeCategories.isEmpty ? null : _createFaq,
            icon: const Icon(Icons.add),
            label: const Text('Nouvelle FAQ'),
          ),
        ),
        const SizedBox(height: 8),
        if (_faqs.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: Text('Aucune question enregistrée.')),
          )
        else
          ..._faqs.map(_faqCard),
      ],
    ),
  );

  Widget _faqCard(Map<String, dynamic> faq) {
    final id = (faq['id'] as num?)?.toInt();
    final published = faq['is_active'] == true;
    final user = context.watch<AuthProvider>().user;
    final canPublish =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.faq.publish') == true;
    final category = faq['category'];
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(
          '${faq['question'] ?? ''}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${category is Map ? category['name'] ?? '' : ''} · ${faq['audience'] ?? 'all'} · ${published ? 'Publiée' : 'Brouillon'}',
          style: const TextStyle(fontSize: 11),
        ),
        trailing: id == null
            ? null
            : Wrap(
                spacing: 0,
                children: [
                  if (!published)
                    IconButton(
                      tooltip: 'Modifier',
                      onPressed: _activeCategories.isEmpty
                          ? null
                          : () => _editFaq(faq),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  if (canPublish)
                    IconButton(
                      tooltip: published ? 'Dépublier' : 'Publier',
                      onPressed: () => _setFaqPublished(id, !published),
                      icon: Icon(
                        published
                            ? Icons.visibility_off_outlined
                            : Icons.publish_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                  if (!published)
                    IconButton(
                      tooltip: 'Archiver',
                      onPressed: () => _archiveFaq(id),
                      icon: const Icon(Icons.archive_outlined),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _categoryList() => RefreshIndicator(
    onRefresh: _load,
    child: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _createCategory,
            icon: const Icon(Icons.add),
            label: const Text('Nouvelle catégorie'),
          ),
        ),
        const SizedBox(height: 8),
        if (_categories.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: Text('Aucune catégorie enregistrée.')),
          )
        else
          ..._categories.asMap().entries.map((entry) {
            final index = entry.key;
            final category = entry.value;
            final id = (category['id'] as num?)?.toInt();
            final active = category['is_active'] == true;
            final user = context.watch<AuthProvider>().user;
            final canPublish =
                user?.isAdmin == true ||
                user?.permissions.contains('admin.faq.publish') == true;
            return Card(
              color: AppColors.surface,
              child: ListTile(
                title: Text('${category['name'] ?? ''}'),
                subtitle: Text(
                  '${category['faqs_count'] ?? 0} questions · ${active ? 'Active' : 'Inactive'}',
                ),
                trailing: id == null
                    ? null
                    : Wrap(
                        spacing: 0,
                        children: [
                          IconButton(
                            tooltip: 'Modifier',
                            onPressed: _reordering
                                ? null
                                : () => _editCategory(category),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Monter',
                            onPressed: index == 0 || _reordering
                                ? null
                                : () => _moveCategory(index, -1),
                            icon: const Icon(Icons.arrow_upward),
                          ),
                          IconButton(
                            tooltip: 'Descendre',
                            onPressed:
                                index == _categories.length - 1 || _reordering
                                ? null
                                : () => _moveCategory(index, 1),
                            icon: const Icon(Icons.arrow_downward),
                          ),
                          if (canPublish)
                            IconButton(
                              tooltip: active ? 'Désactiver' : 'Activer',
                              onPressed: () =>
                                  _setCategoryPublished(id, !active),
                              icon: Icon(
                                active
                                    ? Icons.toggle_on_outlined
                                    : Icons.toggle_off_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                          if (!active)
                            IconButton(
                              tooltip: 'Archiver',
                              onPressed: () => _archiveCategory(id),
                              icon: const Icon(Icons.archive_outlined),
                            ),
                        ],
                      ),
              ),
            );
          }),
      ],
    ),
  );

  Widget _statsView() {
    final mostViewed = _stats['most_viewed'];
    final leastHelpful = _stats['least_helpful'];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Les plus consultées',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (mostViewed is List)
          ...mostViewed.whereType<Map>().map(
            (faq) => ListTile(
              title: Text('${faq['question'] ?? ''}'),
              subtitle: Text('${faq['views_count'] ?? 0} consultations'),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          'À améliorer (peu de votes utiles)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (leastHelpful is List)
          ...leastHelpful.whereType<Map>().map(
            (faq) => ListTile(
              title: Text('${faq['question'] ?? ''}'),
              subtitle: Text(
                '${faq['helpful_count'] ?? 0} votes utiles sur ${faq['views_count'] ?? 0} vues',
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _moveCategory(int index, int offset) async {
    final reordered = [..._categories];
    final destination = index + offset;
    final item = reordered.removeAt(index);
    reordered.insert(destination, item);
    setState(() => _reordering = true);
    try {
      await _api.reorderFaqCategories([
        for (var order = 0; order < reordered.length; order++)
          {
            'id': reordered[order]['id'],
            'sort_order': order + 1,
          },
      ]);
      if (!mounted) return;
      setState(() => _categories = reordered);
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) setState(() => _reordering = false);
    }
  }

  Future<void> _createFaq() => _editFaq();

  Future<void> _editFaq([Map<String, dynamic>? faq]) async {
    final question = TextEditingController(text: '${faq?['question'] ?? ''}');
    final answer = TextEditingController(text: '${faq?['answer'] ?? ''}');
    final formKey = GlobalKey<FormState>();
    final existingCategoryId = (faq?['faq_category_id'] as num?)?.toInt();
    var categoryId =
        _activeCategories.any(
          (item) => (item['id'] as num?)?.toInt() == existingCategoryId,
        )
        ? existingCategoryId!
        : (_activeCategories.first['id'] as num).toInt();
    var audience = '${faq?['audience'] ?? 'all'}';
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(faq == null ? 'Créer une FAQ' : 'Modifier la FAQ'),
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: question,
                    decoration: const InputDecoration(labelText: 'Question'),
                    validator: _required,
                  ),
                  TextFormField(
                    controller: answer,
                    decoration: const InputDecoration(labelText: 'Réponse'),
                    minLines: 3,
                    maxLines: 6,
                    validator: _required,
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: categoryId,
                    decoration: const InputDecoration(
                      labelText: 'Catégorie active',
                    ),
                    items: _activeCategories
                        .map(
                          (item) => DropdownMenuItem(
                            value: (item['id'] as num).toInt(),
                            child: Text('${item['name']}'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => categoryId = value);
                      }
                    },
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: audience,
                    decoration: const InputDecoration(labelText: 'Audience'),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('Tous')),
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
                      if (value != null) {
                        setDialogState(() => audience = value);
                      }
                    },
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
              child: const Text('Enregistrer brouillon'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      try {
        await _api.saveFaq(
          id: (faq?['id'] as num?)?.toInt(),
          categoryId: categoryId,
          question: question.text.trim(),
          answer: answer.text.trim(),
          audience: audience,
        );
        await _load();
        _message(
          faq == null ? 'FAQ créée comme brouillon.' : 'FAQ mise à jour.',
        );
      } catch (error) {
        _message(error.toString());
      }
    }
    question.dispose();
    answer.dispose();
  }

  Future<void> _createCategory() async {
    await _editCategory();
  }

  Future<void> _editCategory([Map<String, dynamic>? category]) async {
    final name = TextEditingController();
    final slug = TextEditingController();
    name.text = '${category?['name'] ?? ''}';
    slug.text = '${category?['slug'] ?? ''}';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          category == null ? 'Nouvelle catégorie' : 'Modifier la catégorie',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            TextField(
              controller: slug,
              decoration: const InputDecoration(labelText: 'Slug'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              name.text.trim().isNotEmpty && slug.text.trim().isNotEmpty,
            ),
            child: const Text('Créer'),
          ),
        ],
      ),
    );
    if (saved == true) {
      try {
        await _api.saveFaqCategory(
          id: (category?['id'] as num?)?.toInt(),
          name: name.text.trim(),
          slug: slug.text.trim(),
          icon: category?['icon'] as String?,
          description: category?['description'] as String?,
          sortOrder: (category?['sort_order'] as num?)?.toInt(),
        );
        await _load();
        _message(
          category == null
              ? 'Catégorie créée en état inactif.'
              : 'Catégorie mise à jour.',
        );
      } catch (error) {
        _message(error.toString());
      }
    }
    name.dispose();
    slug.dispose();
  }

  Future<void> _setFaqPublished(int id, bool published) async {
    try {
      await _api.setFaqPublished(id, published);
      await _load();
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _setCategoryPublished(int id, bool published) async {
    try {
      await _api.setFaqCategoryPublished(id, published);
      await _load();
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _archiveFaq(int id) async {
    if (!await _confirmArchive('Archiver cette FAQ ?')) return;
    try {
      await _api.archiveFaq(id);
      await _load();
      _message('FAQ archivée.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _archiveCategory(int id) async {
    if (!await _confirmArchive('Archiver cette catégorie ?')) return;
    try {
      await _api.archiveFaqCategory(id);
      await _load();
      _message('Catégorie archivée.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<bool> _confirmArchive(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Archiver'),
            ),
          ],
        ),
      ) ??
      false;

  String? _required(String? value) =>
      value?.trim().isNotEmpty == true ? null : 'Ce champ est obligatoire.';

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}
