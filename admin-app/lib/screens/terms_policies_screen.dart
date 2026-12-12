import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';
import '../widgets/status_badge.dart';

class TermsPoliciesScreen extends StatefulWidget {
  const TermsPoliciesScreen({super.key});

  @override
  State<TermsPoliciesScreen> createState() => _TermsPoliciesScreenState();
}

class _TermsPoliciesScreenState extends State<TermsPoliciesScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  List<TermModel> _terms = [];
  List<PolicyModel> _policies = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.instance.getTerms(),
        ApiClient.instance.getPolicies(),
      ]);
      if (!mounted) return;
      setState(() {
        _terms = results[0] as List<TermModel>;
        _policies = results[1] as List<PolicyModel>;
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

  Future<void> _openTermSheet({TermModel? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    final orderCtrl = TextEditingController(text: (existing?.sectionOrder ?? 0).toString());
    bool isActive = existing?.isActive ?? true;
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(existing != null ? 'Edit Term' : 'Add Terms & Condition', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title *')),
                const SizedBox(height: 10),
                TextField(controller: contentCtrl, maxLines: 5, decoration: const InputDecoration(labelText: 'Content *')),
                const SizedBox(height: 10),
                TextField(controller: orderCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Section Order')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active', style: TextStyle(fontWeight: FontWeight.w700)),
                  value: isActive,
                  activeThumbColor: AppTheme.greenPrimary,
                  onChanged: (v) => setSheetState(() => isActive = v),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            await ApiClient.instance.saveTerm(
                              id: existing?.id,
                              title: titleCtrl.text.trim(),
                              content: contentCtrl.text.trim(),
                              sectionOrder: int.tryParse(orderCtrl.text.trim()) ?? 0,
                              isActive: isActive,
                            );
                            if (!mounted || !ctx.mounted) return;
                            Navigator.pop(ctx);
                            _load();
                          } catch (e) {
                            setSheetState(() => saving = false);
                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                  child: saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save Term'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPolicySheet({PolicyModel? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final shortCtrl = TextEditingController(text: existing?.shortDescription ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    String type = existing?.type ?? 'privacy_policy';
    bool saving = false;

    const policyTypes = [
      'privacy_policy',
      'terms_conditions',
      'refund_policy',
      'shipping_policy',
      'cancellation_policy',
      'about_us',
      'contact_us',
      'faq',
      'custom',
    ];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(existing != null ? 'Edit Policy' : 'Add Store Policy', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: policyTypes.contains(type) ? type : 'custom',
                  decoration: const InputDecoration(labelText: 'Policy Type'),
                  items: policyTypes.map((t) => DropdownMenuItem(value: t, child: Text(AppTheme.formatLabel(t)))).toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => type = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title *')),
                const SizedBox(height: 10),
                TextField(controller: shortCtrl, decoration: const InputDecoration(labelText: 'Short Description')),
                const SizedBox(height: 10),
                TextField(controller: contentCtrl, maxLines: 5, decoration: const InputDecoration(labelText: 'Content *')),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            await ApiClient.instance.savePolicy(
                              id: existing?.id,
                              title: titleCtrl.text.trim(),
                              type: type,
                              shortDescription: shortCtrl.text.trim(),
                              content: contentCtrl.text.trim(),
                            );
                            if (!mounted || !ctx.mounted) return;
                            Navigator.pop(ctx);
                            _load();
                          } catch (e) {
                            setSheetState(() => saving = false);
                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                  child: saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save Policy'),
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
        title: const Text('Terms & Policies'),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppTheme.greenPrimary,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'Terms (${_terms.length})'),
            Tab(text: 'Policies (${_policies.length})'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _buildTermsTab(),
                    _buildPoliciesTab(),
                  ],
                ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.greenPrimary,
        foregroundColor: Colors.white,
        onPressed: () {
          if (_tabCtrl.index == 0) {
            _openTermSheet();
          } else {
            _openPolicySheet();
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(_tabCtrl.index == 0 ? 'Add Term' : 'Add Policy', style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildTermsTab() {
    if (_terms.isEmpty) {
      return const Center(child: Text('No terms found. Tap + to add.'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: _terms.length,
        itemBuilder: (ctx, idx) {
          final t = _terms[idx];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                        StatusBadge(label: t.isActive ? 'Active' : 'Hidden', statusKey: t.isActive ? 'active' : 'cancelled', showDot: false),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(t.content, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.textSecondary)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton.icon(onPressed: () => _openTermSheet(existing: t), icon: const Icon(Icons.edit_outlined, size: 17), label: const Text('Edit')),
                        TextButton.icon(
                          onPressed: () async {
                            await ApiClient.instance.toggleTerm(t.id);
                            _load();
                          },
                          icon: Icon(t.isActive ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 17),
                          label: Text(t.isActive ? 'Disable' : 'Enable'),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () async {
                            await ApiClient.instance.deleteTerm(t.id);
                            _load();
                          },
                          icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFB91C1C)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPoliciesTab() {
    if (_policies.isEmpty) {
      return const Center(child: Text('No policies found. Tap + to add.'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: _policies.length,
        itemBuilder: (ctx, idx) {
          final p = _policies[idx];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(p.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                        StatusBadge(label: p.type, statusKey: 'confirmed', showDot: false),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(p.content, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.textSecondary)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton.icon(onPressed: () => _openPolicySheet(existing: p), icon: const Icon(Icons.edit_outlined, size: 17), label: const Text('Edit')),
                        const Spacer(),
                        IconButton(
                          onPressed: () async {
                            await ApiClient.instance.deletePolicy(p.id);
                            _load();
                          },
                          icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFB91C1C)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
