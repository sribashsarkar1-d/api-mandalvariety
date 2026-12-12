import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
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
  final _picker = ImagePicker();

  // General & Identity
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _waCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _invoicePrefixCtrl = TextEditingController();
  final _footerTextCtrl = TextEditingController();

  // Store Hours & Off Days
  String _storeOrderStatus = 'auto';
  final _openTimeCtrl = TextEditingController();
  final _closeTimeCtrl = TextEditingController();
  final _closedMsgCtrl = TextEditingController();
  final _offDayMsgCtrl = TextEditingController();
  final Set<String> _offDays = {};

  // Currency, Tax & Shipping
  final _currencyCtrl = TextEditingController();
  final _symbolCtrl = TextEditingController();
  final _timezoneCtrl = TextEditingController();
  final _taxCtrl = TextEditingController();
  final _shipCtrl = TextEditingController();
  final _freeShipCtrl = TextEditingController();
  final _lowStockCtrl = TextEditingController();
  final _perPageCtrl = TextEditingController();

  // Payments & Checkout
  bool _codEnabled = true;
  bool _razorpayEnabled = false;
  final _rzpKeyCtrl = TextEditingController();
  final _rzpSecretCtrl = TextEditingController();
  bool _paypalEnabled = false;
  final _ppClientCtrl = TextEditingController();
  final _ppSecretCtrl = TextEditingController();
  bool _autoConfirm = false;
  bool _guestCheckout = true;

  // Notifications & SMTP
  bool _emailNotif = true;
  bool _orderNotif = true;
  bool _reviewNotif = true;
  bool _newUserNotif = true;
  final _smtpHostCtrl = TextEditingController();
  final _smtpPortCtrl = TextEditingController();
  final _smtpUserCtrl = TextEditingController();
  final _smtpPassCtrl = TextEditingController();
  String _smtpEnc = 'tls';

  // SEO, Social & Maintenance
  bool _maintenanceMode = false;
  final _maintMsgCtrl = TextEditingController();
  final _seoTitleCtrl = TextEditingController();
  final _seoKeywordsCtrl = TextEditingController();
  final _seoDescCtrl = TextEditingController();
  final _fbCtrl = TextEditingController();
  final _igCtrl = TextEditingController();
  final _twCtrl = TextEditingController();
  final _ytCtrl = TextEditingController();

  String _logoUrl = '';
  String _faviconUrl = '';
  XFile? _pickedLogo;
  XFile? _pickedFavicon;
  Map<String, dynamic> _liveStatus = {};

  bool _loading = true;
  bool _saving = false;

  static const List<String> _weekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl, _emailCtrl, _phoneCtrl, _waCtrl, _addrCtrl, _cityCtrl, _stateCtrl,
      _countryCtrl, _pinCtrl, _invoicePrefixCtrl, _footerTextCtrl, _openTimeCtrl,
      _closeTimeCtrl, _closedMsgCtrl, _offDayMsgCtrl, _currencyCtrl, _symbolCtrl,
      _timezoneCtrl, _taxCtrl, _shipCtrl, _freeShipCtrl, _lowStockCtrl, _perPageCtrl,
      _rzpKeyCtrl, _rzpSecretCtrl, _ppClientCtrl, _ppSecretCtrl, _smtpHostCtrl,
      _smtpPortCtrl, _smtpUserCtrl, _smtpPassCtrl, _maintMsgCtrl, _seoTitleCtrl,
      _seoKeywordsCtrl, _seoDescCtrl, _fbCtrl, _igCtrl, _twCtrl, _ytCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _applySettings(Map<String, String> s, Map<String, dynamic> live) {
    _nameCtrl.text = s['store_name'] ?? '';
    _emailCtrl.text = s['store_email'] ?? '';
    _phoneCtrl.text = s['store_phone'] ?? '';
    _waCtrl.text = s['store_whatsapp'] ?? '';
    _addrCtrl.text = s['store_address'] ?? '';
    _cityCtrl.text = s['store_city'] ?? '';
    _stateCtrl.text = s['store_state'] ?? '';
    _countryCtrl.text = s['store_country'] ?? 'India';
    _pinCtrl.text = s['store_pincode'] ?? '';
    _invoicePrefixCtrl.text = s['invoice_prefix'] ?? 'INV';
    _footerTextCtrl.text = s['footer_text'] ?? '';

    _storeOrderStatus = ['auto', 'open', 'closed'].contains(s['store_order_status']) ? s['store_order_status']! : 'auto';
    _openTimeCtrl.text = s['store_open_time'] ?? '07:00';
    _closeTimeCtrl.text = s['store_close_time'] ?? '20:00';
    _closedMsgCtrl.text = s['store_closed_message'] ?? '';
    _offDayMsgCtrl.text = s['store_off_day_message'] ?? '';
    _offDays
      ..clear()
      ..addAll((s['store_off_days'] ?? 'Monday')
          .split(',')
          .map((d) => d.trim())
          .where((d) => d.isNotEmpty));

    _currencyCtrl.text = s['store_currency'] ?? 'INR';
    _symbolCtrl.text = s['currency_symbol'] ?? '₹';
    _timezoneCtrl.text = s['timezone'] ?? 'Asia/Kolkata';
    _taxCtrl.text = s['tax_percent'] ?? '0';
    _shipCtrl.text = s['shipping_charge'] ?? '0';
    _freeShipCtrl.text = s['free_shipping_min_amount'] ?? '0';
    _lowStockCtrl.text = s['low_stock_limit'] ?? '5';
    _perPageCtrl.text = s['admin_per_page'] ?? '10';

    _codEnabled = s['cod_enabled'] == '1';
    _razorpayEnabled = s['razorpay_enabled'] == '1';
    _rzpKeyCtrl.text = s['razorpay_key_id'] ?? '';
    _rzpSecretCtrl.text = s['razorpay_key_secret'] ?? '';
    _paypalEnabled = s['paypal_enabled'] == '1';
    _ppClientCtrl.text = s['paypal_client_id'] ?? '';
    _ppSecretCtrl.text = s['paypal_secret'] ?? '';
    _autoConfirm = s['order_auto_confirm'] == '1';
    _guestCheckout = s['allow_guest_checkout'] == '1';

    _emailNotif = s['email_notifications'] == '1';
    _orderNotif = s['order_notifications'] == '1';
    _reviewNotif = s['review_notifications'] == '1';
    _newUserNotif = s['new_user_notifications'] == '1';
    _smtpHostCtrl.text = s['smtp_host'] ?? '';
    _smtpPortCtrl.text = s['smtp_port'] ?? '587';
    _smtpUserCtrl.text = s['smtp_username'] ?? '';
    _smtpPassCtrl.text = s['smtp_password'] ?? '';
    _smtpEnc = ['tls', 'ssl', 'none'].contains(s['smtp_encryption']) ? s['smtp_encryption']! : 'tls';

    _maintenanceMode = s['maintenance_mode'] == '1';
    _maintMsgCtrl.text = s['maintenance_message'] ?? '';
    _seoTitleCtrl.text = s['seo_meta_title'] ?? '';
    _seoKeywordsCtrl.text = s['seo_meta_keywords'] ?? '';
    _seoDescCtrl.text = s['seo_meta_description'] ?? '';
    _fbCtrl.text = s['facebook_url'] ?? '';
    _igCtrl.text = s['instagram_url'] ?? '';
    _twCtrl.text = s['twitter_url'] ?? '';
    _ytCtrl.text = s['youtube_url'] ?? '';

    _logoUrl = s['logo_url'] ?? '';
    _faviconUrl = s['favicon_url'] ?? '';
    _liveStatus = live;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance.getSettingsData();
      if (!mounted) return;
      setState(() {
        _applySettings(res.settings, res.liveStatus);
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _pickTime(TextEditingController ctrl) async {
    final parts = ctrl.text.split(':');
    final initial = TimeOfDay(
      hour: parts.length == 2 ? (int.tryParse(parts[0]) ?? 9) : 9,
      minute: parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      ctrl.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final res = await ApiClient.instance.saveSettingsData(
        {
          'store_name': _nameCtrl.text.trim(),
          'store_email': _emailCtrl.text.trim(),
          'store_phone': _phoneCtrl.text.trim(),
          'store_whatsapp': _waCtrl.text.trim(),
          'store_address': _addrCtrl.text.trim(),
          'store_city': _cityCtrl.text.trim(),
          'store_state': _stateCtrl.text.trim(),
          'store_country': _countryCtrl.text.trim(),
          'store_pincode': _pinCtrl.text.trim(),
          'invoice_prefix': _invoicePrefixCtrl.text.trim(),
          'footer_text': _footerTextCtrl.text.trim(),
          'store_order_status': _storeOrderStatus,
          'store_open_time': _openTimeCtrl.text.trim(),
          'store_close_time': _closeTimeCtrl.text.trim(),
          'store_off_days': _offDays.join(','),
          'store_closed_message': _closedMsgCtrl.text.trim(),
          'store_off_day_message': _offDayMsgCtrl.text.trim(),
          'store_currency': _currencyCtrl.text.trim(),
          'currency_symbol': _symbolCtrl.text.trim(),
          'timezone': _timezoneCtrl.text.trim(),
          'tax_percent': _taxCtrl.text.trim(),
          'shipping_charge': _shipCtrl.text.trim(),
          'free_shipping_min_amount': _freeShipCtrl.text.trim(),
          'low_stock_limit': _lowStockCtrl.text.trim(),
          'admin_per_page': _perPageCtrl.text.trim(),
          'cod_enabled': _codEnabled ? '1' : '0',
          'razorpay_enabled': _razorpayEnabled ? '1' : '0',
          'razorpay_key_id': _rzpKeyCtrl.text.trim(),
          'razorpay_key_secret': _rzpSecretCtrl.text.trim(),
          'paypal_enabled': _paypalEnabled ? '1' : '0',
          'paypal_client_id': _ppClientCtrl.text.trim(),
          'paypal_secret': _ppSecretCtrl.text.trim(),
          'order_auto_confirm': _autoConfirm ? '1' : '0',
          'allow_guest_checkout': _guestCheckout ? '1' : '0',
          'email_notifications': _emailNotif ? '1' : '0',
          'order_notifications': _orderNotif ? '1' : '0',
          'review_notifications': _reviewNotif ? '1' : '0',
          'new_user_notifications': _newUserNotif ? '1' : '0',
          'smtp_host': _smtpHostCtrl.text.trim(),
          'smtp_port': _smtpPortCtrl.text.trim(),
          'smtp_username': _smtpUserCtrl.text.trim(),
          'smtp_password': _smtpPassCtrl.text.trim(),
          'smtp_encryption': _smtpEnc,
          'maintenance_mode': _maintenanceMode ? '1' : '0',
          'maintenance_message': _maintMsgCtrl.text.trim(),
          'seo_meta_title': _seoTitleCtrl.text.trim(),
          'seo_meta_keywords': _seoKeywordsCtrl.text.trim(),
          'seo_meta_description': _seoDescCtrl.text.trim(),
          'facebook_url': _fbCtrl.text.trim(),
          'instagram_url': _igCtrl.text.trim(),
          'twitter_url': _twCtrl.text.trim(),
          'youtube_url': _ytCtrl.text.trim(),
        },
        logoPath: _pickedLogo?.path,
        faviconPath: _pickedFavicon?.path,
      );
      if (!mounted) return;
      setState(() {
        _applySettings(res.settings, res.liveStatus);
        _pickedLogo = null;
        _pickedFavicon = null;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All store settings saved & synced!')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOpen = _liveStatus['is_open'] == true;
    final currTime = (_liveStatus['current_time'] ?? '').toString();
    final currDay = (_liveStatus['current_day'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Store Settings'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                // LIVE OPERATING STATUS SUMMARY
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          isOpen ? Icons.storefront_rounded : Icons.lock_clock_rounded,
                          color: isOpen ? AppTheme.greenPrimary : const Color(0xFFB91C1C),
                          size: 30,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isOpen ? 'Store is Currently OPEN' : 'Store is Currently CLOSED',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: isOpen ? AppTheme.greenPrimary : const Color(0xFFB91C1C),
                                ),
                              ),
                              Text(
                                '$currTime IST ($currDay) · ${_openTimeCtrl.text} - ${_closeTimeCtrl.text}',
                                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 1. STORE HOURS & WEEKLY OFF-DAYS
                _sectionCard(
                  title: 'Store Hours & Weekly Off-Days',
                  icon: Icons.schedule_rounded,
                  initiallyExpanded: true,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _storeOrderStatus,
                      decoration: const InputDecoration(labelText: 'Order Taking Mode'),
                      items: const [
                        DropdownMenuItem(value: 'auto', child: Text('Automatic (Schedule & Off-Days)')),
                        DropdownMenuItem(value: 'open', child: Text('Always Open (Override)')),
                        DropdownMenuItem(value: 'closed', child: Text('Force Closed (Pause Orders)')),
                      ],
                      onChanged: (v) => setState(() => _storeOrderStatus = v ?? 'auto'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _openTimeCtrl,
                            readOnly: true,
                            onTap: () => _pickTime(_openTimeCtrl),
                            decoration: const InputDecoration(labelText: 'Open Time', suffixIcon: Icon(Icons.access_time, size: 18)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _closeTimeCtrl,
                            readOnly: true,
                            onTap: () => _pickTime(_closeTimeCtrl),
                            decoration: const InputDecoration(labelText: 'Close Time', suffixIcon: Icon(Icons.access_time, size: 18)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Weekly Off Days', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: _weekDays.map((day) {
                        final selected = _offDays.contains(day);
                        return FilterChip(
                          label: Text(day),
                          selected: selected,
                          selectedColor: AppTheme.greenSoft,
                          checkmarkColor: AppTheme.greenPrimary,
                          onSelected: (v) {
                            setState(() {
                              if (v) {
                                _offDays.add(day);
                              } else {
                                _offDays.remove(day);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: _closedMsgCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Closed Hours Message')),
                    const SizedBox(height: 10),
                    TextField(controller: _offDayMsgCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Weekly Off-Day Message')),
                  ],
                ),
                const SizedBox(height: 12),

                // 2. STORE IDENTITY & BRANDING
                _sectionCard(
                  title: 'Store Identity & Branding',
                  icon: Icons.store_outlined,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
                              if (f != null) setState(() => _pickedLogo = f);
                            },
                            icon: const Icon(Icons.image_outlined),
                            label: Text(_pickedLogo != null ? 'Logo Selected' : (_logoUrl.isNotEmpty ? 'Change Logo' : 'Upload Logo')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
                              if (f != null) setState(() => _pickedFavicon = f);
                            },
                            icon: const Icon(Icons.star_border_rounded),
                            label: Text(_pickedFavicon != null ? 'Icon Selected' : (_faviconUrl.isNotEmpty ? 'Change Icon' : 'Upload Icon')),
                          ),
                        ),
                      ],
                    ),
                    if (_pickedLogo != null || _logoUrl.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 60,
                        child: _pickedLogo != null
                            ? Image.file(File(_pickedLogo!.path), fit: BoxFit.contain)
                            : Image.network(_logoUrl, fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox()),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Store Name')),
                    const SizedBox(height: 10),
                    TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Support Email')),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Phone'))),
                        const SizedBox(width: 10),
                        Expanded(child: TextField(controller: _waCtrl, decoration: const InputDecoration(labelText: 'WhatsApp'))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: _addrCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Address')),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: _cityCtrl, decoration: const InputDecoration(labelText: 'City'))),
                        const SizedBox(width: 10),
                        Expanded(child: TextField(controller: _stateCtrl, decoration: const InputDecoration(labelText: 'State'))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: _countryCtrl, decoration: const InputDecoration(labelText: 'Country'))),
                        const SizedBox(width: 10),
                        Expanded(child: TextField(controller: _pinCtrl, decoration: const InputDecoration(labelText: 'PIN Code'))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: _invoicePrefixCtrl, decoration: const InputDecoration(labelText: 'Invoice Prefix'))),
                        const SizedBox(width: 10),
                        Expanded(child: TextField(controller: _footerTextCtrl, decoration: const InputDecoration(labelText: 'Footer Text'))),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 3. SHIPPING, TAX & INVENTORY
                _sectionCard(
                  title: 'Shipping, Tax & Inventory',
                  icon: Icons.local_shipping_outlined,
                  children: [
                    Row(
                      children: [
                        Expanded(child: TextField(controller: _currencyCtrl, decoration: const InputDecoration(labelText: 'Currency Code'))),
                        const SizedBox(width: 10),
                        Expanded(child: TextField(controller: _symbolCtrl, decoration: const InputDecoration(labelText: 'Symbol'))),
                        const SizedBox(width: 10),
                        Expanded(child: TextField(controller: _taxCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Tax %'))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: _shipCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Delivery Charge (₹)'))),
                        const SizedBox(width: 10),
                        Expanded(child: TextField(controller: _freeShipCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Free Delivery Min (₹)'))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: _lowStockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Low Stock Alert'))),
                        const SizedBox(width: 10),
                        Expanded(child: TextField(controller: _perPageCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Items Per Page'))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: _timezoneCtrl, decoration: const InputDecoration(labelText: 'Timezone')),
                  ],
                ),
                const SizedBox(height: 12),

                // 4. PAYMENTS & CHECKOUT
                _sectionCard(
                  title: 'Payments & Checkout',
                  icon: Icons.payments_outlined,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Cash on Delivery (COD)', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: _codEnabled,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setState(() => _codEnabled = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto Confirm Orders', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: _autoConfirm,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setState(() => _autoConfirm = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Allow Guest Checkout', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: _guestCheckout,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setState(() => _guestCheckout = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Razorpay Enabled', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: _razorpayEnabled,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setState(() => _razorpayEnabled = v),
                    ),
                    if (_razorpayEnabled) ...[
                      TextField(controller: _rzpKeyCtrl, decoration: const InputDecoration(labelText: 'Razorpay Key ID')),
                      const SizedBox(height: 8),
                      TextField(controller: _rzpSecretCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Razorpay Key Secret')),
                      const SizedBox(height: 8),
                    ],
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('PayPal Enabled', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: _paypalEnabled,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setState(() => _paypalEnabled = v),
                    ),
                    if (_paypalEnabled) ...[
                      TextField(controller: _ppClientCtrl, decoration: const InputDecoration(labelText: 'PayPal Client ID')),
                      const SizedBox(height: 8),
                      TextField(controller: _ppSecretCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'PayPal Secret')),
                    ],
                  ],
                ),
                const SizedBox(height: 12),

                // 5. NOTIFICATIONS & SMTP
                _sectionCard(
                  title: 'Notifications & SMTP Email',
                  icon: Icons.mark_email_read_outlined,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Email Notifications', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: _emailNotif,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setState(() => _emailNotif = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Order Alerts', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: _orderNotif,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setState(() => _orderNotif = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Review Alerts', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: _reviewNotif,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setState(() => _reviewNotif = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('New Customer Alerts', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: _newUserNotif,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setState(() => _newUserNotif = v),
                    ),
                    const Divider(),
                    Row(
                      children: [
                        Expanded(flex: 2, child: TextField(controller: _smtpHostCtrl, decoration: const InputDecoration(labelText: 'SMTP Host'))),
                        const SizedBox(width: 10),
                        Expanded(child: TextField(controller: _smtpPortCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Port'))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: _smtpUserCtrl, decoration: const InputDecoration(labelText: 'SMTP Username')),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: _smtpPassCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'SMTP Password'))),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _smtpEnc,
                            decoration: const InputDecoration(labelText: 'Encryption'),
                            items: const [
                              DropdownMenuItem(value: 'tls', child: Text('TLS')),
                              DropdownMenuItem(value: 'ssl', child: Text('SSL')),
                              DropdownMenuItem(value: 'none', child: Text('None')),
                            ],
                            onChanged: (v) => setState(() => _smtpEnc = v ?? 'tls'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 6. SEO, SOCIAL & MAINTENANCE
                _sectionCard(
                  title: 'SEO, Social & Maintenance',
                  icon: Icons.public_outlined,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Maintenance Mode', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('Pause customer store access temporarily'),
                      value: _maintenanceMode,
                      activeThumbColor: const Color(0xFFB91C1C),
                      onChanged: (v) => setState(() => _maintenanceMode = v),
                    ),
                    TextField(controller: _maintMsgCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Maintenance Message')),
                    const SizedBox(height: 10),
                    TextField(controller: _seoTitleCtrl, decoration: const InputDecoration(labelText: 'SEO Meta Title')),
                    const SizedBox(height: 10),
                    TextField(controller: _seoKeywordsCtrl, decoration: const InputDecoration(labelText: 'SEO Keywords')),
                    const SizedBox(height: 10),
                    TextField(controller: _seoDescCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'SEO Meta Description')),
                    const SizedBox(height: 10),
                    TextField(controller: _fbCtrl, decoration: const InputDecoration(labelText: 'Facebook URL')),
                    const SizedBox(height: 10),
                    TextField(controller: _igCtrl, decoration: const InputDecoration(labelText: 'Instagram URL')),
                    const SizedBox(height: 10),
                    TextField(controller: _twCtrl, decoration: const InputDecoration(labelText: 'Twitter / X URL')),
                    const SizedBox(height: 10),
                    TextField(controller: _ytCtrl, decoration: const InputDecoration(labelText: 'YouTube URL')),
                  ],
                ),
              ],
            ),
      bottomNavigationBar: _loading
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.save_rounded),
                  label: Text(_saving ? 'Saving...' : 'Save All Settings'),
                ),
              ),
            ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
    bool initiallyExpanded = false,
  }) {
    return Card(
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        leading: Icon(icon, color: AppTheme.greenPrimary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
        children: children,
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
