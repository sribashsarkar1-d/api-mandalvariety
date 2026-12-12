import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/notification_service.dart';
import '../models/admin_models.dart';
import 'banners_screen.dart';
import 'categories_screen.dart';
import 'login_screen.dart';
import 'reviews_screen.dart';
import 'settings_screen.dart';
import 'terms_policies_screen.dart';

class MoreScreen extends StatelessWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onToggleTheme;

  const MoreScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to sign out of Mandal Variety Admin?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB91C1C)),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ApiClient.instance.logout();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(isDarkMode: isDarkMode, onToggleTheme: onToggleTheme),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = ApiClient.instance.currentAdmin;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              padding: const EdgeInsets.all(2),
              child: ClipOval(
                child: Image.asset('assets/images/mandal_logo.png', fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 10),
            const Text('Mandal Variety Store'),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    padding: const EdgeInsets.all(2),
                    child: ClipOval(
                      child: Image.asset('assets/images/mandal_logo.png', fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          admin?.name ?? 'Admin User',
                          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          admin?.email ?? '',
                          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.greenSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Verified Store Admin',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.greenPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Commerce & Content Management',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.9,
            children: [
              _moduleTile(
                context,
                icon: Icons.category_outlined,
                color: const Color(0xFF6D28D9),
                title: 'Categories',
                subtitle: 'Parent & Sub',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CategoriesScreen())),
              ),
              _moduleTile(
                context,
                icon: Icons.photo_library_outlined,
                color: const Color(0xFF059669),
                title: 'Banners',
                subtitle: 'Home Sliders',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BannersScreen())),
              ),
              _moduleTile(
                context,
                icon: Icons.people_outline_rounded,
                color: const Color(0xFF0284C7),
                title: 'Customers',
                subtitle: 'Users & Spend',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomersScreen())),
              ),
              _moduleTile(
                context,
                icon: Icons.rate_review_outlined,
                color: const Color(0xFFD97706),
                title: 'Reviews',
                subtitle: 'Approve/Reject',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReviewsScreen())),
              ),
              _moduleTile(
                context,
                icon: Icons.description_outlined,
                color: const Color(0xFF4F46E5),
                title: 'Terms & Policies',
                subtitle: 'Legal Pages',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TermsPoliciesScreen())),
              ),
              _moduleTile(
                context,
                icon: Icons.verified_user_outlined,
                color: const Color(0xFF0F766E),
                title: 'Age Verify',
                subtitle: 'Customer KYC',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AgeVerificationsScreen())),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'System & Preferences',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.storefront_outlined, color: AppTheme.greenPrimary),
                  title: const Text('Store Settings', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Delivery fee, tax, COD, maintenance mode'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StoreSettingsScreen())),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Switch app appearance theme'),
                  value: isDarkMode,
                  activeThumbColor: AppTheme.greenPrimary,
                  onChanged: onToggleTheme,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined, color: AppTheme.greenPrimary),
                  title: const Text('Test Order Alert Notification', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Preview mobile default sound and popup'),
                  trailing: const Icon(Icons.play_arrow_rounded, color: AppTheme.greenPrimary),
                  onTap: () {
                    NotificationService.instance.triggerTestOrderNotification();
                    NotificationService.instance.showNewOrderPopup(
                      orderId: 0,
                      orderNumber: 'TEST-BELL',
                      customerName: 'Test Order Notification',
                      amount: '499.00',
                      itemsSummary: 'Default mobile notification sound & alert preview',
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.open_in_browser_rounded, color: Color(0xFF0284C7)),
                  title: const Text('Open Web Admin Panel', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Manage full dashboard in browser', maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 20),
                  onTap: () {
                    final uri = Uri.tryParse(ApiClient.webAdminUrl);
                    if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => _logout(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB91C1C),
              side: const BorderSide(color: Color(0xFFFECACA)),
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _moduleTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _searchCtrl = TextEditingController();
  List<CustomerModel> _customers = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.getCustomers(search: _searchCtrl.text);
      if (!mounted) return;
      setState(() {
        _customers = res.customers;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Customers (${_customers.length})')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Search customer name, email, phone...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(onPressed: _load, icon: const Icon(Icons.arrow_forward_rounded)),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: _customers.length,
                        itemBuilder: (ctx, idx) {
                          final c = _customers[idx];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppTheme.greenSoft,
                                  child: Text(
                                    c.name.isNotEmpty ? c.name[0].toUpperCase() : 'C',
                                    style: const TextStyle(color: AppTheme.greenPrimary, fontWeight: FontWeight.w800),
                                  ),
                                ),
                                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text(
                                  '${c.phone.isNotEmpty ? c.phone : c.email}\n${c.totalOrders} orders · ₹${c.totalSpent.toStringAsFixed(0)} spent',
                                ),
                                isThreeLine: true,
                                trailing: c.phone.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.call_rounded, color: AppTheme.greenPrimary),
                                        onPressed: () {
                                          final uri = Uri.tryParse('tel:${c.phone}');
                                          if (uri != null) launchUrl(uri);
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
