import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';
import '../widgets/kpi_card.dart';
import '../widgets/sales_chart_card.dart';
import '../widgets/status_badge.dart';
import 'order_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<String> onOpenOrdersWithFilter;
  final VoidCallback onOpenCatalogLowStock;
  final VoidCallback onOpenPartners;

  const DashboardScreen({
    super.key,
    required this.onOpenOrdersWithFilter,
    required this.onOpenCatalogLowStock,
    required this.onOpenPartners,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardData? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _data == null;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.getDashboard();
      if (!mounted) return;
      setState(() {
        _data = res;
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
    final adminName = ApiClient.instance.currentAdmin?.name ?? 'Admin';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(2),
              child: ClipOval(
                child: Image.asset('assets/images/mandal_logo.png', fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Mandal Variety', style: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8))),
                  Text(
                    'Hello, $adminName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Dashboard',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppTheme.greenPrimary,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _data == null
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 60),
                      const Icon(Icons.cloud_off_rounded, size: 54, color: AppTheme.textSecondary),
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  )
                : _buildDashboardBody(_data!),
      ),
    );
  }

  Widget _buildDashboardBody(DashboardData data) {
    final kpis = data.kpis;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.24,
          children: [
            KpiCard(
              title: 'Total Revenue',
              value: '₹${kpis.totalRevenue.toStringAsFixed(0)}',
              subtitle: 'Today: ₹${kpis.todaySales.toStringAsFixed(0)}',
              icon: Icons.currency_rupee_rounded,
              gradientColors: const [Color(0xFF009B55), Color(0xFF059669)],
              onTap: () => widget.onOpenOrdersWithFilter('delivered'),
            ),
            KpiCard(
              title: 'Pending Orders',
              value: '${kpis.pendingOrders}',
              subtitle: 'Today Orders: ${kpis.todayOrders}',
              icon: Icons.pending_actions_rounded,
              gradientColors: const [Color(0xFFD97706), Color(0xFFF59E0B)],
              onTap: () => widget.onOpenOrdersWithFilter('pending'),
            ),
            KpiCard(
              title: 'Total Orders',
              value: '${kpis.totalOrders}',
              subtitle: 'Delivered: ${kpis.deliveredOrders}',
              icon: Icons.shopping_bag_rounded,
              gradientColors: const [Color(0xFF071733), Color(0xFF1E3A8A)],
              onTap: () => widget.onOpenOrdersWithFilter('all'),
            ),
            KpiCard(
              title: 'Low / Out Stock',
              value: '${kpis.lowStockProducts} / ${kpis.outOfStockProducts}',
              subtitle: 'Products: ${kpis.totalProducts}',
              icon: Icons.inventory_2_rounded,
              gradientColors: const [Color(0xFF4F46E5), Color(0xFF6366F1)],
              onTap: widget.onOpenCatalogLowStock,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: widget.onOpenPartners,
                    child: _miniStat(
                      icon: Icons.two_wheeler_rounded,
                      color: AppTheme.greenPrimary,
                      label: 'Riders Online',
                      value: '${kpis.onlineDeliveryBoys}/${kpis.totalDeliveryBoys}',
                    ),
                  ),
                ),
                Container(width: 1, height: 34, color: AppTheme.borderLight),
                Expanded(
                  child: InkWell(
                    onTap: () => widget.onOpenOrdersWithFilter('out_for_delivery'),
                    child: _miniStat(
                      icon: Icons.local_shipping_outlined,
                      color: const Color(0xFF0284C7),
                      label: 'Active Delivery',
                      value: '${kpis.activeDeliveryOrders}',
                    ),
                  ),
                ),
                Container(width: 1, height: 34, color: AppTheme.borderLight),
                Expanded(
                  child: _miniStat(
                    icon: Icons.people_alt_outlined,
                    color: const Color(0xFF7C3AED),
                    label: 'Customers',
                    value: '${kpis.totalCustomers}',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SalesChartCard(points: data.salesChart),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Orders',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            TextButton(
              onPressed: () => widget.onOpenOrdersWithFilter('all'),
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (data.recentOrders.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No orders placed yet.', textAlign: TextAlign.center),
            ),
          )
        else
          ...data.recentOrders.map(
            (order) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () async {
                    final updated = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
                    );
                    if (updated == true) _load();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.greenSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.receipt_long_rounded, color: AppTheme.greenPrimary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '#${order.orderNumber}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                order.customerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₹${order.grandTotal.toStringAsFixed(0)}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            const SizedBox(height: 5),
                            StatusBadge(label: order.status, statusKey: order.status),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _miniStat({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 5),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
