import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';
import '../widgets/status_badge.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  final String initialStatus;

  const OrdersScreen({super.key, this.initialStatus = 'all'});

  @override
  State<OrdersScreen> createState() => OrdersScreenState();
}

class OrdersScreenState extends State<OrdersScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  static const List<({String key, String label})> _statusTabs = [
    (key: 'all', label: 'All'),
    (key: 'pending', label: 'Pending'),
    (key: 'confirmed', label: 'Confirmed'),
    (key: 'processing', label: 'Processing'),
    (key: 'shipped', label: 'Shipped'),
    (key: 'out_for_delivery', label: 'Out for Delivery'),
    (key: 'delivered', label: 'Delivered'),
    (key: 'cancelled', label: 'Cancelled'),
  ];

  late String _selectedStatus;
  List<OrderSummary> _orders = [];
  int _page = 1;
  int _totalPages = 1;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.initialStatus;
    _fetch(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void applyStatusFilter(String status) {
    if (_selectedStatus == status) {
      _fetch(reset: true);
      return;
    }
    setState(() => _selectedStatus = status);
    _fetch(reset: true);
  }

  void refresh() => _fetch(reset: true);

  Future<void> _fetch({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
      });
    } else {
      setState(() => _loadingMore = true);
    }

    try {
      final res = await ApiClient.instance.getOrders(
        search: _searchCtrl.text,
        status: _selectedStatus,
        page: _page,
      );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _orders = res.orders;
        } else {
          _orders.addAll(res.orders);
        }
        _totalPages = res.totalPages;
        _total = res.total;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _fetch(reset: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Orders ($_total)'),
        actions: [
          IconButton(
            onPressed: () => _fetch(reset: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            color: Theme.of(context).cardTheme.color,
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search order #, customer, phone, PIN...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              _fetch(reset: true);
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _statusTabs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final tab = _statusTabs[idx];
                      final selected = _selectedStatus == tab.key;
                      return ChoiceChip(
                        label: Text(tab.label),
                        selected: selected,
                        selectedColor: AppTheme.greenPrimary,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : AppTheme.textSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        side: BorderSide(color: selected ? AppTheme.greenPrimary : AppTheme.borderLight),
                        showCheckmark: false,
                        onSelected: (_) => applyStatusFilter(tab.key),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _fetch(reset: true),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null && _orders.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 60),
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            ElevatedButton(onPressed: () => _fetch(reset: true), child: const Text('Retry')),
                          ],
                        )
                      : _orders.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.all(32),
                              children: const [
                                SizedBox(height: 60),
                                Icon(Icons.inbox_outlined, size: 54, color: AppTheme.textSecondary),
                                SizedBox(height: 10),
                                Text(
                                  'No orders match your filter',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                ),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                              itemCount: _orders.length + (_page < _totalPages ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index == _orders.length) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    child: OutlinedButton(
                                      onPressed: _loadingMore
                                          ? null
                                          : () {
                                              _page++;
                                              _fetch(reset: false);
                                            },
                                      child: _loadingMore
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(strokeWidth: 2),
                                            )
                                          : const Text('Load More Orders'),
                                    ),
                                  );
                                }

                                final order = _orders[index];
                                return _OrderCard(
                                  order: order,
                                  onTap: () async {
                                    final updated = await Navigator.of(context).push<bool>(
                                      MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
                                    );
                                    if (updated == true) _fetch(reset: true);
                                  },
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderSummary order;
  final VoidCallback onTap;

  const _OrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.navyPrimary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '#${order.orderNumber}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                    ),
                    const Spacer(),
                    StatusBadge(label: order.status, statusKey: order.status),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.person_outline_rounded, size: 17, color: AppTheme.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        order.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ),
                    if (order.totalItems > 0)
                      Text(
                        '${order.totalItems} item(s) · Qty ${order.totalQty}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.two_wheeler_outlined, size: 16, color: AppTheme.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        order.deliveryBoyName.isNotEmpty
                            ? 'Rider: ${order.deliveryBoyName}'
                            : 'Delivery Partner: Unassigned',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: order.deliveryBoyName.isNotEmpty ? AppTheme.greenPrimary : const Color(0xFFB45309),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  children: [
                    StatusBadge(label: 'Pay: ${order.paymentStatus}', statusKey: order.paymentStatus, showDot: false),
                    const SizedBox(width: 8),
                    StatusBadge(label: order.trackingStatus, statusKey: order.trackingStatus, showDot: false),
                    const Spacer(),
                    Text(
                      '₹${order.grandTotal.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
