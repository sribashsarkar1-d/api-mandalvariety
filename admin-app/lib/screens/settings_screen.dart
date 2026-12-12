import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';
import '../widgets/status_badge.dart';

class StoreSettingsScreen extends StatefulWidget {
  const StoreSettingsScreen({super.key});

  @override
  State<StoreSettingsScreen> createState() => _StoreSettingsScreenState();
}

class _StoreSettingsScreenState extends State<StoreSettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _waCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  final _shipCtrl = TextEditingController();
  final _freeShipCtrl = TextEditingController();
  final _taxCtrl = TextEditingController();
  final _lowStockCtrl = TextEditingController();
  bool _codEnabled = true;
  bool _razorpayEnabled = false;
  bool _maintenanceMode = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _waCtrl.dispose();
    _addrCtrl.dispose();
    _shipCtrl.dispose();
    _freeShipCtrl.dispose();
    _taxCtrl.dispose();
    _lowStockCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final s = await ApiClient.instance.getSettings();
      if (!mounted) return;
      setState(() {
        _nameCtrl.text = s['store_name'] ?? '';
        _emailCtrl.text = s['store_email'] ?? '';
        _phoneCtrl.text = s['store_phone'] ?? '';
        _waCtrl.text = s['store_whatsapp'] ?? '';
        _addrCtrl.text = s['store_address'] ?? '';
        _shipCtrl.text = s['shipping_charge'] ?? '10';
        _freeShipCtrl.text = s['free_shipping_min_amount'] ?? '0';
        _taxCtrl.text = s['tax_percent'] ?? '0';
        _lowStockCtrl.text = s['low_stock_limit'] ?? '5';
        _codEnabled = s['cod_enabled'] == '1';
        _razorpayEnabled = s['razorpay_enabled'] == '1';
        _maintenanceMode = s['maintenance_mode'] == '1';
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiClient.instance.saveSettings({
        'store_name': _nameCtrl.text.trim(),
        'store_email': _emailCtrl.text.trim(),
        'store_phone': _phoneCtrl.text.trim(),
        'store_whatsapp': _waCtrl.text.trim(),
        'store_address': _addrCtrl.text.trim(),
        'shipping_charge': _shipCtrl.text.trim(),
        'free_shipping_min_amount': _freeShipCtrl.text.trim(),
        'tax_percent': _taxCtrl.text.trim(),
        'low_stock_limit': _lowStockCtrl.text.trim(),
        'cod_enabled': _codEnabled ? '1' : '0',
        'razorpay_enabled': _razorpayEnabled ? '1' : '0',
        'maintenance_mode': _maintenanceMode ? '1' : '0',
      });
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Store settings saved!')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Store Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Store Name')),
                const SizedBox(height: 12),
                TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Support Email')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Phone'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _waCtrl, decoration: const InputDecoration(labelText: 'WhatsApp'))),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: _addrCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Store Address')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _shipCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Delivery Charge (₹)'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _freeShipCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Free Delivery Min (₹)'))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _taxCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Tax (%)'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _lowStockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Low Stock Alert'))),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Cash on Delivery (COD)', style: TextStyle(fontWeight: FontWeight.w700)),
                        value: _codEnabled,
                        activeThumbColor: AppTheme.greenPrimary,
                        onChanged: (v) => setState(() => _codEnabled = v),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text('Razorpay Online Payment', style: TextStyle(fontWeight: FontWeight.w700)),
                        value: _razorpayEnabled,
                        activeThumbColor: AppTheme.greenPrimary,
                        onChanged: (v) => setState(() => _razorpayEnabled = v),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text('Maintenance Mode', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: const Text('Temporarily pause store checkout'),
                        value: _maintenanceMode,
                        activeThumbColor: const Color(0xFFB91C1C),
                        onChanged: (v) => setState(() => _maintenanceMode = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Text('Save Settings'),
                ),
              ],
            ),
    );
  }
}

class AgeVerificationsScreen extends StatefulWidget {
  const AgeVerificationsScreen({super.key});

  @override
  State<AgeVerificationsScreen> createState() => _AgeVerificationsScreenState();
}

class _AgeVerificationsScreenState extends State<AgeVerificationsScreen> {
  List<AgeVerificationModel> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await ApiClient.instance.getAgeVerifications();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Age Verifications (${_items.length})')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('No age verification requests found.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  itemBuilder: (ctx, idx) {
                    final v = _items[idx];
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
                                  Expanded(child: Text(v.fullName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                                  StatusBadge(label: v.status, statusKey: v.status == 'approved' ? 'paid' : v.status, showDot: false),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('${v.phone.isNotEmpty ? v.phone : v.email} · Method: ${AppTheme.formatLabel(v.method)}',
                                  style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  if (v.status != 'approved')
                                    TextButton.icon(
                                      onPressed: () async {
                                        await ApiClient.instance.updateAgeVerification(v.id, 'approved');
                                        _load();
                                      },
                                      icon: const Icon(Icons.check_circle_outline, color: AppTheme.greenPrimary, size: 18),
                                      label: const Text('Approve', style: TextStyle(color: AppTheme.greenPrimary)),
                                    ),
                                  if (v.status != 'rejected')
                                    TextButton.icon(
                                      onPressed: () async {
                                        await ApiClient.instance.updateAgeVerification(v.id, 'rejected');
                                        _load();
                                      },
                                      icon: const Icon(Icons.cancel_outlined, color: Color(0xFFB91C1C), size: 18),
                                      label: const Text('Reject', style: TextStyle(color: Color(0xFFB91C1C))),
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
