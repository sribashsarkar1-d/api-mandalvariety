import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';
import '../widgets/status_badge.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<CategoryItemModel> _parents = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _parents.isEmpty;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.getCategories();
      if (!mounted) return;
      setState(() {
        _parents = res.parents;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openCategorySheet({CategoryItemModel? existing, String defaultType = 'parent', int? defaultParentId}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final sortCtrl = TextEditingController(text: (existing?.sortOrder ?? 0).toString());
    String type = existing?.parentCategoryId != null ? 'child' : defaultType;
    int? parentId = existing?.parentCategoryId ?? defaultParentId ?? (_parents.isNotEmpty ? _parents.first.id : null);
    bool isActive = existing?.isActive ?? true;
    XFile? pickedImage;
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing != null ? 'Edit Category' : 'New Category',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                if (existing == null) ...[
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'parent', label: Text('Parent Category')),
                      ButtonSegment(value: 'child', label: Text('Sub-Category')),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) => setSheetState(() => type = s.first),
                  ),
                  const SizedBox(height: 12),
                ],
                if (type == 'child' && _parents.isNotEmpty) ...[
                  DropdownButtonFormField<int>(
                    initialValue: _parents.any((p) => p.id == parentId) ? parentId : _parents.first.id,
                    decoration: const InputDecoration(labelText: 'Parent Category'),
                    items: _parents.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
                    onChanged: (v) => setSheetState(() => parentId = v),
                  ),
                  const SizedBox(height: 12),
                ],
                GestureDetector(
                  onTap: () async {
                    final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
                    if (f != null) setSheetState(() => pickedImage = f);
                  },
                  child: Container(
                    height: 95,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: pickedImage != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.file(File(pickedImage!.path), fit: BoxFit.cover, width: double.infinity),
                          )
                        : const Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate_outlined, color: AppTheme.greenPrimary),
                                SizedBox(width: 8),
                                Text('Tap to pick image (optional)', style: TextStyle(fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Category Name *')),
                const SizedBox(height: 10),
                TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description')),
                const SizedBox(height: 10),
                TextField(controller: sortCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sort Order')),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active', style: TextStyle(fontWeight: FontWeight.w700)),
                  value: isActive,
                  activeThumbColor: AppTheme.greenPrimary,
                  onChanged: (v) => setSheetState(() => isActive = v),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            await ApiClient.instance.saveCategory(
                              id: existing?.id,
                              type: type,
                              parentCategoryId: parentId,
                              name: nameCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              isActive: isActive,
                              sortOrder: int.tryParse(sortCtrl.text.trim()) ?? 0,
                              imagePath: pickedImage?.path,
                            );
                            if (!mounted || !ctx.mounted) return;
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Category saved!')),
                            );
                            _load();
                          } catch (e) {
                            setSheetState(() => saving = false);
                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                  child: saving
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Text('Save Category'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteCategory(CategoryItemModel item, String type) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Category?'),
        content: Text('Delete "${item.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB91C1C)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiClient.instance.deleteCategory(item.id, type: type);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Categories (${_parents.length})'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Text(_error!))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                    itemCount: _parents.length,
                    itemBuilder: (ctx, idx) {
                      final parent = _parents[idx];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            leading: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: AppTheme.greenSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: parent.imageUrl.isNotEmpty
                                  ? Image.network(parent.imageUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.category_outlined, color: AppTheme.greenPrimary))
                                  : const Icon(Icons.category_outlined, color: AppTheme.greenPrimary),
                            ),
                            title: Text(parent.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Row(
                              children: [
                                Text('${parent.children.length} sub-categories', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                                const SizedBox(width: 8),
                                StatusBadge(label: parent.isActive ? 'Active' : 'Inactive', statusKey: parent.isActive ? 'active' : 'cancelled', showDot: false),
                              ],
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        TextButton.icon(
                                          onPressed: () => _openCategorySheet(existing: parent, defaultType: 'parent'),
                                          icon: const Icon(Icons.edit_outlined, size: 17),
                                          label: const Text('Edit Parent'),
                                        ),
                                        TextButton.icon(
                                          onPressed: () => _openCategorySheet(defaultType: 'child', defaultParentId: parent.id),
                                          icon: const Icon(Icons.add_rounded, size: 18),
                                          label: const Text('Add Sub'),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          onPressed: () => _deleteCategory(parent, 'parent'),
                                          icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFB91C1C), size: 20),
                                        ),
                                      ],
                                    ),
                                    if (parent.children.isNotEmpty) const Divider(height: 8),
                                    ...parent.children.map(
                                      (child) => ListTile(
                                        dense: true,
                                        title: Text(child.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.edit_outlined, size: 18),
                                              onPressed: () => _openCategorySheet(existing: child, defaultType: 'child', defaultParentId: parent.id),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFB91C1C)),
                                              onPressed: () => _deleteCategory(child, 'child'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.greenPrimary,
        foregroundColor: Colors.white,
        onPressed: () => _openCategorySheet(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Category', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}
