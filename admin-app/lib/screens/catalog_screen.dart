import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';
import '../widgets/status_badge.dart';
import 'product_form_screen.dart';

class CatalogScreen extends StatefulWidget {
  final String initialFilter;

  const CatalogScreen({super.key, this.initialFilter = 'all'});

  @override
  State<CatalogScreen> createState() => CatalogScreenState();
}

class CatalogScreenState extends State<CatalogScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  static const List<({String key, String label})> _filters = [
    (key: 'all', label: 'All'),
    (key: 'lowstock', label: 'Low Stock'),
    (key: 'outstock', label: 'Out of Stock'),
    (key: 'active', label: 'Active'),
    (key: 'inactive', label: 'Inactive'),
  ];

  late String _selectedFilter;
  List<ProductModel> _products = [];
  int _page = 1;
  int _totalPages = 1;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
    _fetch(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void applyFilter(String filter) {
    setState(() => _selectedFilter = filter);
    _fetch(reset: true);
  }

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
      final res = await ApiClient.instance.getProducts(
        search: _searchCtrl.text,
        status: _selectedFilter,
        page: _page,
      );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _products = res.products;
        } else {
          _products.addAll(res.products);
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

  Future<void> _openQuickEdit(ProductModel product) async {
    final stockCtrl = TextEditingController(text: product.stockQuantity.toString());
    final priceCtrl = TextEditingController(text: product.price.toStringAsFixed(2));
    final discountCtrl = TextEditingController(
      text: product.discountPrice != null ? product.discountPrice!.toStringAsFixed(2) : '',
    );
    bool isActive = product.isActive;
    bool saving = false;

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
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stock Quantity',
                        prefixIcon: Icon(Icons.inventory_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: priceCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Price (₹)'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: discountCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Offer Price (₹)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Product Active (Visible in App)', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: isActive,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setSheetState(() => isActive = v),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              final qty = int.tryParse(stockCtrl.text.trim()) ?? product.stockQuantity;
                              final pr = double.tryParse(priceCtrl.text.trim()) ?? product.price;
                              final discText = discountCtrl.text.trim();
                              final disc = discText.isEmpty ? null : double.tryParse(discText);

                              setSheetState(() => saving = true);
                              try {
                                await ApiClient.instance.quickUpdateProduct(
                                  productId: product.id,
                                  stockQuantity: qty,
                                  price: pr,
                                  discountPrice: disc,
                                  isActive: isActive,
                                );
                                if (!mounted || !ctx.mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Product stock & price updated!')),
                                );
                                _fetch(reset: true);
                              } catch (e) {
                                setSheetState(() => saving = false);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                                }
                              }
                            },
                      child: saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : const Text('Update Product'),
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
    return Scaffold(
      appBar: AppBar(
        title: Text('Catalog ($_total)'),
        actions: [
          IconButton(onPressed: () => _fetch(reset: true), icon: const Icon(Icons.refresh_rounded)),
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
                  onChanged: (_) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 350), () => _fetch(reset: true));
                  },
                  decoration: const InputDecoration(
                    hintText: 'Search product name or SKU...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final f = _filters[idx];
                      final selected = _selectedFilter == f.key;
                      return ChoiceChip(
                        label: Text(f.label),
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
                        onSelected: (_) => applyFilter(f.key),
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
                  : _error != null && _products.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 50),
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 14),
                            ElevatedButton(onPressed: () => _fetch(reset: true), child: const Text('Retry')),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: _products.length + (_page < _totalPages ? 1 : 0),
                          itemBuilder: (context, idx) {
                            if (idx == _products.length) {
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
                                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                      : const Text('Load More Products'),
                                ),
                              );
                            }

                            final p = _products[idx];
                            final stockColor = p.stockQuantity <= 0
                                ? const Color(0xFFB91C1C)
                                : (p.stockQuantity <= 5 ? const Color(0xFFB45309) : AppTheme.greenPrimary);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => _openQuickEdit(p),
                                  child: Padding(
                                    padding: const EdgeInsets.all(13),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 56,
                                          height: 56,
                                          decoration: BoxDecoration(
                                            color: AppTheme.surfaceBg,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: AppTheme.borderLight),
                                          ),
                                          clipBehavior: Clip.antiAlias,
                                          child: p.imageUrl.isNotEmpty
                                              ? Image.network(
                                                  p.imageUrl,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, _, _) => const Icon(Icons.inventory_2_outlined),
                                                )
                                              : const Icon(Icons.inventory_2_outlined),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                p.categoryName,
                                                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                              ),
                                              const SizedBox(height: 6),
                                              Row(
                                                children: [
                                                  Text(
                                                    'Stock: ${p.stockQuantity}',
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight: FontWeight.w800,
                                                      color: stockColor,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  StatusBadge(
                                                    label: p.isActive ? 'Active' : 'Hidden',
                                                    statusKey: p.isActive ? 'active' : 'cancelled',
                                                    showDot: false,
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '₹${(p.discountPrice ?? p.price).toStringAsFixed(0)}',
                                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                                            ),
                                            if (p.discountPrice != null && p.discountPrice! < p.price)
                                              Text(
                                                '₹${p.price.toStringAsFixed(0)}',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppTheme.textSecondary,
                                                  decoration: TextDecoration.lineThrough,
                                                ),
                                              ),
                                            const SizedBox(height: 6),
                                            InkWell(
                                              onTap: () async {
                                                final changed = await Navigator.of(context).push<bool>(
                                                  MaterialPageRoute(builder: (_) => ProductFormScreen(product: p)),
                                                );
                                                if (changed == true) _fetch(reset: true);
                                              },
                                              child: const Padding(
                                                padding: EdgeInsets.all(4),
                                                child: Icon(Icons.edit_outlined, size: 18, color: AppTheme.greenPrimary),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.greenPrimary,
        foregroundColor: Colors.white,
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const ProductFormScreen()),
          );
          if (created == true) _fetch(reset: true);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Product', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}
