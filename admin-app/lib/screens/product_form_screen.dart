import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';

class ProductFormScreen extends StatefulWidget {
  final ProductModel? product;

  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _discountCtrl;
  late final TextEditingController _stockQtyCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _descCtrl;

  // Attributes
  late final TextEditingController _brandCtrl;
  late final TextEditingController _sizeCtrl;
  late final TextEditingController _expiryCtrl;
  String _foodType = '';

  // Offer System
  late final TextEditingController _offerNameCtrl;
  late final TextEditingController _offerValueCtrl;
  late final TextEditingController _priorityCtrl;
  late final TextEditingController _offerStartCtrl;
  late final TextEditingController _offerEndCtrl;
  String _offerType = 'none';
  String _offerTarget = 'product';

  bool _isActive = true;
  bool _saving = false;
  bool _stockTouched = false;

  List<CategoryItemModel> _parentCategories = [];
  int _selectedParentId = 0;
  int? _selectedSubId;

  final List<({String filename, String url})> _existingImages = [];
  final List<XFile> _newImages = [];

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _priceCtrl = TextEditingController(text: p != null ? p.price.toStringAsFixed(2) : '');
    _discountCtrl = TextEditingController(text: p?.discountPrice != null ? p!.discountPrice!.toStringAsFixed(2) : '');
    _stockQtyCtrl = TextEditingController(text: p != null ? p.stockQuantity.toString() : '10');
    _stockCtrl = TextEditingController(text: p != null ? p.stock.toString() : '10');
    _weightCtrl = TextEditingController(text: p?.weight != null ? p!.weight.toString() : '');
    _descCtrl = TextEditingController(text: p?.description ?? '');

    _brandCtrl = TextEditingController(text: p?.attrBrand ?? '');
    _sizeCtrl = TextEditingController(text: p?.attrSize ?? '');
    _expiryCtrl = TextEditingController(text: p?.attrExpiry ?? '');
    _foodType = p?.attrFoodType ?? '';

    _offerNameCtrl = TextEditingController(text: p?.offerName ?? '');
    _offerValueCtrl = TextEditingController(text: p?.offerValue != null ? p!.offerValue!.toString() : '');
    _priorityCtrl = TextEditingController(text: (p?.priority ?? 0).toString());
    _offerStartCtrl = TextEditingController(text: p?.offerStart ?? '');
    _offerEndCtrl = TextEditingController(text: p?.offerEnd ?? '');
    _offerType = (p?.offerType.isNotEmpty ?? false) ? p!.offerType : 'none';
    _offerTarget = (p?.offerTarget.isNotEmpty ?? false) ? p!.offerTarget : 'product';

    _isActive = p?.isActive ?? true;
    _selectedParentId = p?.parentCategoryId ?? 0;
    _selectedSubId = p?.subcategoryId;

    if (p != null) {
      for (int i = 0; i < p.imageFiles.length; i++) {
        final fn = p.imageFiles[i];
        final url = i < p.images.length ? p.images[i] : p.imageUrl;
        _existingImages.add((filename: fn, url: url));
      }
    }

    _priceCtrl.addListener(_recalculateDiscountPrice);
    _offerValueCtrl.addListener(_recalculateDiscountPrice);
    _loadCategories();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _priceCtrl.dispose();
    _discountCtrl.dispose();
    _stockQtyCtrl.dispose();
    _stockCtrl.dispose();
    _weightCtrl.dispose();
    _descCtrl.dispose();
    _brandCtrl.dispose();
    _sizeCtrl.dispose();
    _expiryCtrl.dispose();
    _offerNameCtrl.dispose();
    _offerValueCtrl.dispose();
    _priorityCtrl.dispose();
    _offerStartCtrl.dispose();
    _offerEndCtrl.dispose();
    super.dispose();
  }

  void _recalculateDiscountPrice() {
    if (_offerType == 'none') return;
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    final offerVal = double.tryParse(_offerValueCtrl.text.trim()) ?? 0;
    if (price <= 0 || offerVal <= 0) {
      _discountCtrl.text = '';
      return;
    }
    double discounted = price;
    if (_offerType == 'flat') {
      discounted = price - offerVal;
    } else if (_offerType == 'percent') {
      discounted = price - ((price * offerVal) / 100.0);
    }
    if (discounted < 0) discounted = 0;
    _discountCtrl.text = discounted.toStringAsFixed(2);
  }

  Future<void> _loadCategories() async {
    try {
      final res = await ApiClient.instance.getCategories();
      if (!mounted) return;
      setState(() {
        _parentCategories = res.parents;
        if (_selectedParentId <= 0 && _parentCategories.isNotEmpty) {
          _selectedParentId = _parentCategories.first.id;
        }
      });
    } catch (_) {}
  }

  List<CategoryItemModel> get _currentChildren {
    final parent = _parentCategories.where((c) => c.id == _selectedParentId).firstOrNull;
    return parent?.children ?? [];
  }

  Future<void> _pickFromCamera() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (file != null && mounted) {
        setState(() => _newImages.add(file));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Camera error: $e')),
        );
      }
    }
  }

  Future<void> _pickMultipleFromGallery() async {
    try {
      final files = await _picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (files.isNotEmpty && mounted) {
        setState(() => _newImages.addAll(files));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gallery error: $e')),
        );
      }
    }
  }

  Future<void> _pickDate(TextEditingController ctrl) async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(ctrl.text.trim()) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      ctrl.text = '${picked.year.toString().padLeft(4, '0')}-'
          '${picked.month.toString().padLeft(2, '0')}-'
          '${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_offerType != 'none' && _offerNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offer Name is required when Offer Type is selected.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ApiClient.instance.saveProduct(
        id: widget.product?.id,
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        price: double.parse(_priceCtrl.text.trim()),
        discountPrice: _discountCtrl.text.trim().isEmpty ? null : double.tryParse(_discountCtrl.text.trim()),
        stockQuantity: int.tryParse(_stockQtyCtrl.text.trim()) ?? 0,
        stock: int.tryParse(_stockCtrl.text.trim()),
        parentCategoryId: _selectedParentId,
        subcategoryId: _selectedSubId,
        sku: _skuCtrl.text.trim(),
        weight: _weightCtrl.text.trim().isEmpty ? null : double.tryParse(_weightCtrl.text.trim()),
        isActive: _isActive,
        attrBrand: _brandCtrl.text.trim(),
        attrSize: _sizeCtrl.text.trim(),
        attrFoodType: _foodType,
        attrExpiry: _expiryCtrl.text.trim(),
        offerName: _offerNameCtrl.text.trim(),
        offerType: _offerType,
        offerValue: _offerValueCtrl.text.trim().isEmpty ? null : double.tryParse(_offerValueCtrl.text.trim()),
        offerTarget: _offerTarget,
        priority: int.tryParse(_priorityCtrl.text.trim()) ?? 0,
        offerStart: _offerStartCtrl.text.trim(),
        offerEnd: _offerEndCtrl.text.trim(),
        existingImages: _isEditing ? _existingImages.map((e) => e.filename).toList() : null,
        imagePaths: _newImages.map((e) => e.path).toList(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEditing ? 'Product updated successfully!' : 'Product created successfully!')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _delete() async {
    if (!_isEditing) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product?'),
        content: Text('Delete "${widget.product!.name}" permanently?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB91C1C)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiClient.instance.deleteProduct(widget.product!.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final children = _currentChildren;
    final validSubId = children.any((c) => c.id == _selectedSubId) ? _selectedSubId : null;
    final totalImageCount = _existingImages.length + _newImages.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Product' : 'Add New Product'),
        actions: [
          if (_isEditing)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: 'Delete Product',
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          children: [
            // 1. MULTI-IMAGE & CAMERA SECTION
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Product Images ($totalImageCount)', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const Text('JPG / PNG / WEBP', style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickFromCamera,
                            icon: const Icon(Icons.camera_alt_outlined, color: AppTheme.navyPrimary),
                            label: const Text('Camera', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickMultipleFromGallery,
                            icon: const Icon(Icons.photo_library_outlined, color: AppTheme.greenPrimary),
                            label: const Text('Gallery (Multi)', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                    if (totalImageCount > 0) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 104,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            ..._existingImages.asMap().entries.map((entry) {
                              return _imageThumb(
                                child: Image.network(entry.value.url, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined)),
                                onRemove: () => setState(() => _existingImages.removeAt(entry.key)),
                              );
                            }),
                            ..._newImages.asMap().entries.map((entry) {
                              return _imageThumb(
                                child: Image.file(File(entry.value.path), fit: BoxFit.cover),
                                onRemove: () => setState(() => _newImages.removeAt(entry.key)),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2. BASIC DETAILS & CATEGORY / SUB-CATEGORY
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Basic Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Product Name *'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Product name is required' : null,
                    ),
                    const SizedBox(height: 12),
                    if (_parentCategories.isNotEmpty)
                      DropdownButtonFormField<int>(
                        initialValue: _parentCategories.any((c) => c.id == _selectedParentId)
                            ? _selectedParentId
                            : _parentCategories.first.id,
                        decoration: const InputDecoration(labelText: 'Parent Category *'),
                        items: _parentCategories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _selectedParentId = v;
                              _selectedSubId = null;
                            });
                          }
                        },
                      ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      key: ValueKey('sub_${_selectedParentId}_$validSubId'),
                      initialValue: validSubId,
                      decoration: InputDecoration(
                        labelText: children.isEmpty ? 'Sub Category (None for this parent)' : 'Sub Category',
                      ),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('None / Optional')),
                        ...children.map((sc) => DropdownMenuItem<int?>(value: sc.id, child: Text(sc.name))),
                      ],
                      onChanged: children.isEmpty ? null : (v) => setState(() => _selectedSubId = v),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _skuCtrl,
                      decoration: const InputDecoration(labelText: 'SKU (Auto-generated if empty)'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Product Description'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 3. PRICING & INVENTORY
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pricing & Inventory', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _priceCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Regular Price (₹) *'),
                            validator: (v) => double.tryParse(v ?? '') == null ? 'Valid price required' : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _discountCtrl,
                            readOnly: _offerType != 'none',
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: _offerType == 'none' ? 'Discount Price (₹)' : 'Discount (Auto)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _stockQtyCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (v) {
                              if (!_stockTouched) _stockCtrl.text = v;
                            },
                            decoration: const InputDecoration(labelText: 'Stock Quantity *'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _stockCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => _stockTouched = true,
                            decoration: const InputDecoration(labelText: 'Stock'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _weightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Weight (kg)'),
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active (Visible in Store)', style: TextStyle(fontWeight: FontWeight.w700)),
                      value: _isActive,
                      activeThumbColor: AppTheme.greenPrimary,
                      onChanged: (v) => setState(() => _isActive = v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 4. PRODUCT ATTRIBUTES
            Card(
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                title: const Text('Product Attributes (Optional)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                children: [
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _brandCtrl, decoration: const InputDecoration(labelText: 'Brand'))),
                      const SizedBox(width: 10),
                      Expanded(child: TextField(controller: _sizeCtrl, decoration: const InputDecoration(labelText: 'Size / Variants'))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: ['', 'Veg', 'Non-Veg', 'Vegan'].contains(_foodType) ? _foodType : '',
                          decoration: const InputDecoration(labelText: 'Food Type'),
                          items: const [
                            DropdownMenuItem(value: '', child: Text('N/A')),
                            DropdownMenuItem(value: 'Veg', child: Text('Vegetarian')),
                            DropdownMenuItem(value: 'Non-Veg', child: Text('Non-Vegetarian')),
                            DropdownMenuItem(value: 'Vegan', child: Text('Vegan')),
                          ],
                          onChanged: (v) => setState(() => _foodType = v ?? ''),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _expiryCtrl,
                          readOnly: true,
                          onTap: () => _pickDate(_expiryCtrl),
                          decoration: const InputDecoration(
                            labelText: 'Expiry Date',
                            suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 5. OFFER SYSTEM
            Card(
              child: ExpansionTile(
                initiallyExpanded: _offerType != 'none' || _offerNameCtrl.text.isNotEmpty,
                tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                title: const Text('Offer System', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                children: [
                  TextField(
                    controller: _offerNameCtrl,
                    decoration: const InputDecoration(labelText: 'Offer Name (e.g. Summer Sale)'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: ['none', 'flat', 'percent'].contains(_offerType) ? _offerType : 'none',
                          decoration: const InputDecoration(labelText: 'Offer Type'),
                          items: const [
                            DropdownMenuItem(value: 'none', child: Text('None')),
                            DropdownMenuItem(value: 'flat', child: Text('Flat (₹)')),
                            DropdownMenuItem(value: 'percent', child: Text('Percent (%)')),
                          ],
                          onChanged: (v) {
                            setState(() {
                              _offerType = v ?? 'none';
                              if (_offerType == 'none') {
                                _discountCtrl.text = '';
                              } else {
                                _recalculateDiscountPrice();
                              }
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _offerValueCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Offer Value'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: ['product', 'category'].contains(_offerTarget) ? _offerTarget : 'product',
                          decoration: const InputDecoration(labelText: 'Offer Target'),
                          items: const [
                            DropdownMenuItem(value: 'product', child: Text('Specific Product')),
                            DropdownMenuItem(value: 'category', child: Text('Entire Category')),
                          ],
                          onChanged: (v) => setState(() => _offerTarget = v ?? 'product'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _priorityCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Priority'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _offerStartCtrl,
                          readOnly: true,
                          onTap: () => _pickDate(_offerStartCtrl),
                          decoration: const InputDecoration(
                            labelText: 'Start Date',
                            suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _offerEndCtrl,
                          readOnly: true,
                          onTap: () => _pickDate(_offerEndCtrl),
                          decoration: const InputDecoration(
                            labelText: 'End Date',
                            suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text(_isEditing ? 'Update Product' : 'Create Product'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imageThumb({required Widget child, required VoidCallback onRemove}) {
    return Container(
      width: 96,
      height: 96,
      margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderLight),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(
            top: 4,
            right: 4,
            child: InkWell(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Color(0xFFB91C1C), shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
