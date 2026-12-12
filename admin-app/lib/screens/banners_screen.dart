import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';
import '../widgets/status_badge.dart';

class BannersScreen extends StatefulWidget {
  const BannersScreen({super.key});

  @override
  State<BannersScreen> createState() => _BannersScreenState();
}

class _BannersScreenState extends State<BannersScreen> {
  List<BannerModel> _banners = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _banners.isEmpty;
      _error = null;
    });
    try {
      final list = await ApiClient.instance.getBanners();
      if (!mounted) return;
      setState(() {
        _banners = list;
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

  Future<void> _openBannerSheet({BannerModel? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subtitleCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final btnTextCtrl = TextEditingController(text: existing?.buttonText ?? 'Shop Now');
    final btnLinkCtrl = TextEditingController(text: existing?.buttonLink ?? '');
    final sortCtrl = TextEditingController(text: (existing?.sortOrder ?? 0).toString());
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
                Text(existing != null ? 'Edit Banner' : 'Add Home Banner', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () async {
                    final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
                    if (f != null) setSheetState(() => pickedImage = f);
                  },
                  child: Container(
                    height: 130,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: pickedImage != null
                        ? Image.file(File(pickedImage!.path), fit: BoxFit.cover)
                        : (existing != null && existing.imageUrl.isNotEmpty)
                            ? Image.network(existing.imageUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.image))
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate_outlined, size: 34, color: AppTheme.greenPrimary),
                                  SizedBox(height: 6),
                                  Text('Select Banner Image *', style: TextStyle(fontWeight: FontWeight.w700)),
                                ],
                              ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Banner Title *')),
                const SizedBox(height: 10),
                TextField(controller: subtitleCtrl, decoration: const InputDecoration(labelText: 'Subtitle (optional)')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: btnTextCtrl, decoration: const InputDecoration(labelText: 'Button Text'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: sortCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sort Order'))),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: btnLinkCtrl, decoration: const InputDecoration(labelText: 'Action Link / Route')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active Banner', style: TextStyle(fontWeight: FontWeight.w700)),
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
                            await ApiClient.instance.saveBanner(
                              id: existing?.id,
                              title: titleCtrl.text.trim(),
                              subtitle: subtitleCtrl.text.trim(),
                              buttonText: btnTextCtrl.text.trim(),
                              buttonLink: btnLinkCtrl.text.trim(),
                              isActive: isActive,
                              sortOrder: int.tryParse(sortCtrl.text.trim()) ?? 0,
                              imagePath: pickedImage?.path,
                            );
                            if (!mounted || !ctx.mounted) return;
                            Navigator.pop(ctx);
                            _load();
                          } catch (e) {
                            setSheetState(() => saving = false);
                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                  child: saving
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Text('Save Banner'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Home Banners (${_banners.length})'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Text(_error!))
                : _banners.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(32),
                        children: const [
                          SizedBox(height: 60),
                          Icon(Icons.photo_size_select_actual_outlined, size: 54, color: AppTheme.textSecondary),
                          SizedBox(height: 10),
                          Text('No home banners added yet', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                        itemCount: _banners.length,
                        itemBuilder: (ctx, idx) {
                          final b = _banners[idx];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Card(
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    height: 140,
                                    width: double.infinity,
                                    child: b.imageUrl.isNotEmpty
                                        ? Image.network(b.imageUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined))
                                        : const Icon(Icons.image_outlined),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(child: Text(b.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
                                            StatusBadge(label: b.isActive ? 'Active' : 'Hidden', statusKey: b.isActive ? 'active' : 'cancelled', showDot: false),
                                          ],
                                        ),
                                        if (b.subtitle.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(b.subtitle, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                                        ],
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            TextButton.icon(
                                              onPressed: () => _openBannerSheet(existing: b),
                                              icon: const Icon(Icons.edit_outlined, size: 17),
                                              label: const Text('Edit'),
                                            ),
                                            TextButton.icon(
                                              onPressed: () async {
                                                await ApiClient.instance.toggleBanner(b.id);
                                                _load();
                                              },
                                              icon: Icon(b.isActive ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 17),
                                              label: Text(b.isActive ? 'Hide' : 'Show'),
                                            ),
                                            const Spacer(),
                                            IconButton(
                                              onPressed: () async {
                                                await ApiClient.instance.deleteBanner(b.id);
                                                _load();
                                              },
                                              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFB91C1C)),
                                            ),
                                          ],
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
        onPressed: () => _openBannerSheet(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Banner', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}
