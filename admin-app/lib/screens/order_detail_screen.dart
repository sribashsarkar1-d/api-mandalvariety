import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';
import '../widgets/status_badge.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  OrderDetails? _order;
  bool _loading = true;
  bool _didMutate = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _order == null;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.getOrderDetails(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = res;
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

  Future<void> _launchExternal(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open external app')),
        );
      }
    }
  }

  Future<void> _openUpdateSheet() async {
    final order = _order;
    if (order == null) return;

    List<DeliveryPartner> partners = [];
    try {
      partners = await ApiClient.instance.getDeliveryPartners();
    } catch (_) {}

    if (!mounted) return;

    String selectedStatus = order.status;
    String selectedTracking = order.trackingStatus;
    String selectedPayment = order.paymentStatus;
    int? selectedPartnerId = order.deliveryPartnerId;
    final remarkCtrl = TextEditingController(text: order.adminRemark);
    bool saving = false;

    const statuses = ['pending', 'confirmed', 'processing', 'preparing', 'shipped', 'out_for_delivery', 'delivered', 'cancelled'];
    const trackings = ['ordered', 'packed', 'shipped', 'on_the_way', 'out_for_delivery', 'delivered', 'cancelled'];
    const payments = ['pending', 'paid', 'failed', 'refunded'];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Update #${order.orderNumber}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: statuses.contains(selectedStatus) ? selectedStatus : statuses.first,
                      decoration: const InputDecoration(labelText: 'Order Status'),
                      items: statuses
                          .map((s) => DropdownMenuItem(value: s, child: Text(AppTheme.formatLabel(s))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => selectedStatus = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: trackings.contains(selectedTracking) ? selectedTracking : trackings.first,
                      decoration: const InputDecoration(labelText: 'Tracking Status'),
                      items: trackings
                          .map((s) => DropdownMenuItem(value: s, child: Text(AppTheme.formatLabel(s))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => selectedTracking = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: payments.contains(selectedPayment) ? selectedPayment : payments.first,
                      decoration: const InputDecoration(labelText: 'Payment Status'),
                      items: payments
                          .map((s) => DropdownMenuItem(value: s, child: Text(AppTheme.formatLabel(s))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => selectedPayment = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      initialValue: partners.any((p) => p.id == selectedPartnerId) ? selectedPartnerId : null,
                      decoration: const InputDecoration(labelText: 'Assign Delivery Partner'),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('Unassigned')),
                        ...partners.map(
                          (p) => DropdownMenuItem<int?>(
                            value: p.id,
                            child: Text('${p.name} (${p.isAvailable ? 'Online' : 'Offline'})'),
                          ),
                        ),
                      ],
                      onChanged: (v) => setSheetState(() => selectedPartnerId = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: remarkCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Admin Remark (optional)'),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              setSheetState(() => saving = true);
                              try {
                                final updated = await ApiClient.instance.updateOrder(
                                  orderId: order.id,
                                  status: selectedStatus,
                                  trackingStatus: selectedTracking,
                                  paymentStatus: selectedPayment,
                                  adminRemark: remarkCtrl.text.trim(),
                                  assignedDeliveryId: selectedPartnerId,
                                );
                                if (!mounted || !ctx.mounted) return;
                                setState(() {
                                  _order = updated;
                                  _didMutate = true;
                                });
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Order updated & synced!')),
                                );
                              } catch (e) {
                                setSheetState(() => saving = false);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(e.toString())),
                                  );
                                }
                              }
                            },
                      child: saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : const Text('Save & Sync Changes'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_didMutate);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_order != null ? '#${_order!.orderNumber}' : 'Order Details'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(_didMutate),
          ),
          actions: [
            if (_order != null)
              IconButton(
                onPressed: () => _launchExternal(ApiClient.instance.invoiceDownloadUrl(_order!.id)),
                icon: const Icon(Icons.picture_as_pdf_rounded),
                tooltip: 'Download Invoice PDF',
              ),
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          ElevatedButton(onPressed: _load, child: const Text('Retry')),
                        ],
                      ),
                    ),
                  )
                : _buildDetails(_order!),
        bottomNavigationBar: _order == null
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                  child: ElevatedButton.icon(
                    onPressed: _openUpdateSheet,
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('Update Status & Assign Rider'),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildDetails(OrderDetails order) {
    final mapDest = (order.latitude != null && order.longitude != null)
        ? '${order.latitude},${order.longitude}'
        : Uri.encodeComponent('${order.shippingAddress} ${order.shippingPincode}'.trim());
    final mapUrl = 'https://www.google.com/maps/dir/?api=1&destination=$mapDest&travelmode=driving';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '#${order.orderNumber}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    StatusBadge(label: order.status, statusKey: order.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Placed: ${order.createdAt}',
                  style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusBadge(label: 'Tracking: ${order.trackingStatus}', statusKey: order.trackingStatus),
                    StatusBadge(label: 'Payment: ${order.paymentStatus}', statusKey: order.paymentStatus),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Customer Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(order.customerName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          if (order.customerPhone.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(order.customerPhone, style: const TextStyle(color: AppTheme.textSecondary)),
                          ],
                          if (order.customerEmail.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(order.customerEmail, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12.5)),
                          ],
                        ],
                      ),
                    ),
                    if (order.customerPhone.isNotEmpty) ...[
                      IconButton.filledTonal(
                        onPressed: () => _launchExternal('tel:${order.customerPhone}'),
                        icon: const Icon(Icons.call_rounded, color: Color(0xFF2563EB)),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        onPressed: () {
                          final digits = order.customerPhone.replaceAll(RegExp(r'\D'), '');
                          _launchExternal('https://wa.me/91$digits');
                        },
                        icon: const Icon(Icons.chat_rounded, color: AppTheme.greenPrimary),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Delivery Address', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                    if (order.shippingAddress.isNotEmpty || (order.latitude != null && order.longitude != null))
                      TextButton.icon(
                        onPressed: () => _launchExternal(mapUrl),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Open Map'),
                      ),
                  ],
                ),
                Text(
                  order.shippingAddress.isNotEmpty ? order.shippingAddress : 'No address provided',
                  style: const TextStyle(height: 1.4, color: AppTheme.textSecondary),
                ),
                if (order.shippingPincode.isNotEmpty && order.shippingPincode != '000000') ...[
                  const SizedBox(height: 4),
                  Text('PIN: ${order.shippingPincode}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                ],
                const Divider(height: 22),
                Row(
                  children: [
                    const Icon(Icons.two_wheeler_rounded, color: AppTheme.greenPrimary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        order.deliveryPartnerName.isNotEmpty
                            ? 'Assigned Rider: ${order.deliveryPartnerName}'
                            : 'No delivery partner assigned yet',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (order.deliveryPartnerPhone.isNotEmpty)
                      IconButton(
                        onPressed: () => _launchExternal('tel:${order.deliveryPartnerPhone}'),
                        icon: const Icon(Icons.phone_in_talk_rounded, color: AppTheme.greenPrimary, size: 20),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ordered Items (${order.items.length} · Qty ${order.totalQty})',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
                const SizedBox(height: 12),
                ...order.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.borderLight),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: item.imageUrl.isNotEmpty
                              ? Image.network(
                                  item.imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(Icons.inventory_2_outlined, size: 22),
                                )
                              : const Icon(Icons.inventory_2_outlined, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(
                                'Qty: ${item.quantity} × ₹${item.unitPrice.toStringAsFixed(0)}',
                                style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '₹${item.lineTotal.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                _amountRow('Items Subtotal', '₹${order.itemsSubtotal.toStringAsFixed(2)}'),
                _amountRow('Delivery Charge', '₹${order.deliveryCharge.toStringAsFixed(2)}'),
                if (order.taxAmount > 0) _amountRow('Tax', '₹${order.taxAmount.toStringAsFixed(2)}'),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Grand Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(
                      '₹${order.grandTotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.greenPrimary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (order.adminRemark.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Admin Remark', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(order.adminRemark, style: const TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _amountRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
