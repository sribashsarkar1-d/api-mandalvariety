import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';
import '../widgets/status_badge.dart';

class PartnersScreen extends StatefulWidget {
  const PartnersScreen({super.key});

  @override
  State<PartnersScreen> createState() => _PartnersScreenState();
}

class _PartnersScreenState extends State<PartnersScreen> {
  List<DeliveryPartner> _partners = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _partners.isEmpty;
      _error = null;
    });
    try {
      final list = await ApiClient.instance.getDeliveryPartners();
      if (!mounted) return;
      setState(() {
        _partners = list;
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

  Future<void> _toggleActive(DeliveryPartner partner) async {
    try {
      await ApiClient.instance.toggleDeliveryPartnerActive(partner.id);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${partner.name} status updated')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _openAddPartnerSheet() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final vehicleCtrl = TextEditingController(text: 'Bike');
    final vehicleNoCtrl = TextEditingController();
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
                const Text('Add Delivery Partner', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name *')),
                const SizedBox(height: 10),
                TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone Number *')),
                const SizedBox(height: 10),
                TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email (optional)')),
                const SizedBox(height: 10),
                TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Login Password *')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: vehicleCtrl, decoration: const InputDecoration(labelText: 'Vehicle Type'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: vehicleNoCtrl, decoration: const InputDecoration(labelText: 'Vehicle No'))),
                  ],
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            await ApiClient.instance.createDeliveryPartner(
                              name: nameCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                              email: emailCtrl.text.trim(),
                              password: passCtrl.text,
                              vehicleType: vehicleCtrl.text.trim(),
                              vehicleNumber: vehicleNoCtrl.text.trim(),
                            );
                            if (!mounted || !ctx.mounted) return;
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Delivery partner added!')),
                            );
                            _load();
                          } catch (e) {
                            setSheetState(() => saving = false);
                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                  child: saving
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Text('Save Partner'),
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
    final onlineCount = _partners.where((p) => p.isAvailable && p.isActive).length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Delivery Partners ($onlineCount Online)'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _partners.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 50),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  )
                : _partners.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(32),
                        children: const [
                          SizedBox(height: 60),
                          Icon(Icons.two_wheeler_outlined, size: 54, color: AppTheme.textSecondary),
                          SizedBox(height: 10),
                          Text(
                            'No delivery partners found',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _partners.length,
                        itemBuilder: (context, idx) {
                          final p = _partners[idx];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(15),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 23,
                                          backgroundColor: AppTheme.greenSoft,
                                          child: Text(
                                            p.name.isNotEmpty ? p.name[0].toUpperCase() : 'R',
                                            style: const TextStyle(
                                              color: AppTheme.greenPrimary,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 18,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      p.name,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  StatusBadge(
                                                    label: p.isAvailable ? 'Online' : 'Offline',
                                                    statusKey: p.isAvailable ? 'online' : 'pending',
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${p.phone}${p.vehicleType.isNotEmpty ? ' · ${p.vehicleType}' : ''}',
                                                style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (p.phone.isNotEmpty)
                                          IconButton.filledTonal(
                                            onPressed: () {
                                              final uri = Uri.tryParse('tel:${p.phone}');
                                              if (uri != null) launchUrl(uri);
                                            },
                                            icon: const Icon(Icons.call_rounded, color: AppTheme.greenPrimary),
                                          ),
                                      ],
                                    ),
                                    const Divider(height: 22),
                                    Row(
                                      children: [
                                        Text(
                                          'Active: ${p.activeOrdersCount}   ·   Completed: ${p.completedOrdersCount}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          p.isActive ? 'Enabled' : 'Disabled',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: p.isActive ? AppTheme.greenPrimary : const Color(0xFFB91C1C),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Switch(
                                          value: p.isActive,
                                          activeThumbColor: AppTheme.greenPrimary,
                                          onChanged: (_) => _toggleActive(p),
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
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.greenPrimary,
        foregroundColor: Colors.white,
        onPressed: _openAddPartnerSheet,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Partner', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}
