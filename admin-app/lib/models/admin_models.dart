class AdminUser {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String profileImage;

  AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.profileImage,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? 'Admin').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      role: (json['role'] ?? 'admin').toString(),
      profileImage: (json['profile_image'] ?? '').toString(),
    );
  }
}

class KpiStats {
  final int totalOrders;
  final int todayOrders;
  final int pendingOrders;
  final int confirmedOrders;
  final int processingOrders;
  final int activeDeliveryOrders;
  final int deliveredOrders;
  final int cancelledOrders;
  final int paidOrders;
  final double totalRevenue;
  final double todaySales;
  final int totalProducts;
  final int lowStockProducts;
  final int outOfStockProducts;
  final int totalCustomers;
  final int totalCategories;
  final int totalDeliveryBoys;
  final int onlineDeliveryBoys;

  KpiStats({
    required this.totalOrders,
    required this.todayOrders,
    required this.pendingOrders,
    required this.confirmedOrders,
    required this.processingOrders,
    required this.activeDeliveryOrders,
    required this.deliveredOrders,
    required this.cancelledOrders,
    required this.paidOrders,
    required this.totalRevenue,
    required this.todaySales,
    required this.totalProducts,
    required this.lowStockProducts,
    required this.outOfStockProducts,
    required this.totalCustomers,
    required this.totalCategories,
    required this.totalDeliveryBoys,
    required this.onlineDeliveryBoys,
  });

  factory KpiStats.fromJson(Map<String, dynamic> json) {
    return KpiStats(
      totalOrders: (json['total_orders'] as num?)?.toInt() ?? 0,
      todayOrders: (json['today_orders'] as num?)?.toInt() ?? 0,
      pendingOrders: (json['pending_orders'] as num?)?.toInt() ?? 0,
      confirmedOrders: (json['confirmed_orders'] as num?)?.toInt() ?? 0,
      processingOrders: (json['processing_orders'] as num?)?.toInt() ?? 0,
      activeDeliveryOrders: (json['active_delivery_orders'] as num?)?.toInt() ?? 0,
      deliveredOrders: (json['delivered_orders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (json['cancelled_orders'] as num?)?.toInt() ?? 0,
      paidOrders: (json['paid_orders'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0,
      todaySales: (json['today_sales'] as num?)?.toDouble() ?? 0,
      totalProducts: (json['total_products'] as num?)?.toInt() ?? 0,
      lowStockProducts: (json['low_stock_products'] as num?)?.toInt() ?? 0,
      outOfStockProducts: (json['out_of_stock_products'] as num?)?.toInt() ?? 0,
      totalCustomers: (json['total_customers'] as num?)?.toInt() ?? 0,
      totalCategories: (json['total_categories'] as num?)?.toInt() ?? 0,
      totalDeliveryBoys: (json['total_delivery_boys'] as num?)?.toInt() ?? 0,
      onlineDeliveryBoys: (json['online_delivery_boys'] as num?)?.toInt() ?? 0,
    );
  }
}

class SalesPoint {
  final String date;
  final String label;
  final int orders;
  final double revenue;

  SalesPoint({
    required this.date,
    required this.label,
    required this.orders,
    required this.revenue,
  });

  factory SalesPoint.fromJson(Map<String, dynamic> json) {
    return SalesPoint(
      date: (json['date'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      orders: (json['orders'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
    );
  }
}

class OrderSummary {
  final int id;
  final String orderNumber;
  final String customerName;
  final String customerPhone;
  final String status;
  final String paymentStatus;
  final String trackingStatus;
  final double grandTotal;
  final int totalItems;
  final int totalQty;
  final int? assignedDeliveryId;
  final String deliveryBoyName;
  final String createdAt;
  final String pincode;

  OrderSummary({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.customerPhone,
    required this.status,
    required this.paymentStatus,
    required this.trackingStatus,
    required this.grandTotal,
    required this.totalItems,
    required this.totalQty,
    required this.assignedDeliveryId,
    required this.deliveryBoyName,
    required this.createdAt,
    required this.pincode,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> json) {
    return OrderSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      orderNumber: (json['order_number'] ?? '#${json['id']}').toString(),
      customerName: (json['user_name'] ?? json['customer_name'] ?? 'Customer').toString(),
      customerPhone: (json['user_phone'] ?? json['customer_phone'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      paymentStatus: (json['payment_status'] ?? 'pending').toString(),
      trackingStatus: (json['tracking_status'] ?? 'ordered').toString(),
      grandTotal: (json['grand_total'] as num?)?.toDouble() ??
          (json['total_amount'] as num?)?.toDouble() ??
          0,
      totalItems: (json['total_items'] as num?)?.toInt() ?? 0,
      totalQty: (json['total_qty'] as num?)?.toInt() ?? 0,
      assignedDeliveryId: (json['assigned_delivery_id'] as num?)?.toInt(),
      deliveryBoyName: (json['delivery_boy_name'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      pincode: (json['pincode'] ?? '').toString(),
    );
  }
}

class DashboardData {
  final KpiStats kpis;
  final List<SalesPoint> salesChart;
  final List<OrderSummary> recentOrders;

  DashboardData({
    required this.kpis,
    required this.salesChart,
    required this.recentOrders,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final chartList = (json['sales_chart'] as List? ?? [])
        .map((e) => SalesPoint.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final recentList = (json['recent_orders'] as List? ?? [])
        .map((e) => OrderSummary.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return DashboardData(
      kpis: KpiStats.fromJson(Map<String, dynamic>.from(json['kpis'] as Map? ?? {})),
      salesChart: chartList,
      recentOrders: recentList,
    );
  }
}

class OrderItemModel {
  final int id;
  final int productId;
  final String productName;
  final String sku;
  final String categoryName;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
  final String imageUrl;

  OrderItemModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.sku,
    required this.categoryName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    required this.imageUrl,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt() ?? 0,
      productName: (json['product_name'] ?? 'Product').toString(),
      sku: (json['sku'] ?? '').toString(),
      categoryName: (json['category_name'] ?? '').toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      lineTotal: (json['line_total'] as num?)?.toDouble() ?? 0,
      imageUrl: (json['image_url'] ?? '').toString(),
    );
  }
}

class DeliveryPartner {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String vehicleType;
  final String vehicleNumber;
  final bool isActive;
  final bool isAvailable;
  final int activeOrdersCount;
  final int completedOrdersCount;

  DeliveryPartner({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.vehicleType,
    required this.vehicleNumber,
    required this.isActive,
    required this.isAvailable,
    required this.activeOrdersCount,
    required this.completedOrdersCount,
  });

  factory DeliveryPartner.fromJson(Map<String, dynamic> json) {
    return DeliveryPartner(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      vehicleType: (json['vehicle_type'] ?? '').toString(),
      vehicleNumber: (json['vehicle_number'] ?? '').toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1,
      isAvailable: json['is_available'] == true || json['is_available'] == 1,
      activeOrdersCount: (json['active_orders_count'] as num?)?.toInt() ?? 0,
      completedOrdersCount: (json['completed_orders_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class OrderDetails {
  final int id;
  final String orderNumber;
  final String status;
  final String trackingStatus;
  final String paymentStatus;
  final String deliveryBoyStatus;
  final String adminRemark;
  final String notes;
  final String createdAt;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String shippingAddress;
  final String shippingPincode;
  final double? latitude;
  final double? longitude;
  final int? deliveryPartnerId;
  final String deliveryPartnerName;
  final String deliveryPartnerPhone;
  final double itemsSubtotal;
  final double deliveryCharge;
  final double taxAmount;
  final double grandTotal;
  final int totalQty;
  final List<OrderItemModel> items;

  OrderDetails({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.trackingStatus,
    required this.paymentStatus,
    required this.deliveryBoyStatus,
    required this.adminRemark,
    required this.notes,
    required this.createdAt,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.shippingAddress,
    required this.shippingPincode,
    required this.latitude,
    required this.longitude,
    required this.deliveryPartnerId,
    required this.deliveryPartnerName,
    required this.deliveryPartnerPhone,
    required this.itemsSubtotal,
    required this.deliveryCharge,
    required this.taxAmount,
    required this.grandTotal,
    required this.totalQty,
    required this.items,
  });

  factory OrderDetails.fromJson(Map<String, dynamic> json) {
    final cust = Map<String, dynamic>.from(json['customer'] as Map? ?? {});
    final ship = Map<String, dynamic>.from(json['shipping'] as Map? ?? {});
    final dp = json['delivery_partner'] is Map ? Map<String, dynamic>.from(json['delivery_partner'] as Map) : null;
    final sum = Map<String, dynamic>.from(json['summary'] as Map? ?? {});
    final rawItems = (json['items'] as List? ?? [])
        .map((e) => OrderItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return OrderDetails(
      id: (json['id'] as num?)?.toInt() ?? 0,
      orderNumber: (json['order_number'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      trackingStatus: (json['tracking_status'] ?? 'ordered').toString(),
      paymentStatus: (json['payment_status'] ?? 'pending').toString(),
      deliveryBoyStatus: (json['delivery_boy_status'] ?? '').toString(),
      adminRemark: (json['admin_remark'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      customerName: (cust['name'] ?? 'Customer').toString(),
      customerEmail: (cust['email'] ?? '').toString(),
      customerPhone: (cust['phone'] ?? '').toString(),
      shippingAddress: (ship['address'] ?? '').toString(),
      shippingPincode: (ship['pincode'] ?? '').toString(),
      latitude: (ship['latitude'] as num?)?.toDouble(),
      longitude: (ship['longitude'] as num?)?.toDouble(),
      deliveryPartnerId: (dp?['id'] as num?)?.toInt(),
      deliveryPartnerName: (dp?['name'] ?? '').toString(),
      deliveryPartnerPhone: (dp?['phone'] ?? '').toString(),
      itemsSubtotal: (sum['items_subtotal'] as num?)?.toDouble() ?? 0,
      deliveryCharge: (sum['delivery_charge'] as num?)?.toDouble() ?? 0,
      taxAmount: (sum['tax_amount'] as num?)?.toDouble() ?? 0,
      grandTotal: (sum['grand_total'] as num?)?.toDouble() ?? 0,
      totalQty: (sum['total_qty'] as num?)?.toInt() ?? 0,
      items: rawItems,
    );
  }
}

class ProductModel {
  final int id;
  final String name;
  final String sku;
  final String description;
  final double? weight;
  final int categoryId;
  final int parentCategoryId;
  final int? subcategoryId;
  final String categoryName;
  final String childCategoryName;
  final double price;
  final double? discountPrice;
  final int stockQuantity;
  final int stock;
  final bool isActive;
  final String imageUrl;
  final List<String> images;
  final List<String> imageFiles;
  final String attrBrand;
  final String attrSize;
  final String attrFoodType;
  final String attrExpiry;
  final String offerName;
  final String offerType;
  final double? offerValue;
  final String offerTarget;
  final int priority;
  final String offerStart;
  final String offerEnd;

  ProductModel({
    required this.id,
    required this.name,
    required this.sku,
    required this.description,
    required this.weight,
    required this.categoryId,
    required this.parentCategoryId,
    required this.subcategoryId,
    required this.categoryName,
    required this.childCategoryName,
    required this.price,
    required this.discountPrice,
    required this.stockQuantity,
    required this.stock,
    required this.isActive,
    required this.imageUrl,
    required this.images,
    required this.imageFiles,
    required this.attrBrand,
    required this.attrSize,
    required this.attrFoodType,
    required this.attrExpiry,
    required this.offerName,
    required this.offerType,
    required this.offerValue,
    required this.offerTarget,
    required this.priority,
    required this.offerStart,
    required this.offerEnd,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final attrs = Map<String, dynamic>.from(json['attributes'] as Map? ?? {});
    final offer = Map<String, dynamic>.from(json['offer'] as Map? ?? {});
    final imgs = (json['images'] as List? ?? []).map((e) => e.toString()).toList();
    final imgFiles = (json['image_files'] as List? ?? []).map((e) => e.toString()).toList();

    return ProductModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      weight: (json['weight'] as num?)?.toDouble(),
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      parentCategoryId: (json['parent_category_id'] as num?)?.toInt() ?? 0,
      subcategoryId: (json['subcategory_id'] as num?)?.toInt(),
      categoryName: (json['category_name'] ?? 'General').toString(),
      childCategoryName: (json['child_category_name'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      discountPrice: (json['discount_price'] as num?)?.toDouble(),
      stockQuantity: (json['stock_quantity'] as num?)?.toInt() ?? 0,
      stock: (json['stock'] as num?)?.toInt() ?? (json['stock_quantity'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] == true || json['is_active'] == 1,
      imageUrl: (json['image_url'] ?? '').toString(),
      images: imgs,
      imageFiles: imgFiles,
      attrBrand: (attrs['brand'] ?? '').toString(),
      attrSize: (attrs['size'] ?? '').toString(),
      attrFoodType: (attrs['food_type'] ?? '').toString(),
      attrExpiry: (attrs['expiry'] ?? '').toString(),
      offerName: (offer['offer_name'] ?? '').toString(),
      offerType: (offer['offer_type'] ?? 'none').toString(),
      offerValue: (offer['offer_value'] as num?)?.toDouble(),
      offerTarget: (offer['offer_target'] ?? 'product').toString(),
      priority: (offer['priority'] as num?)?.toInt() ?? 0,
      offerStart: (offer['start_date'] ?? '').toString(),
      offerEnd: (offer['end_date'] ?? '').toString(),
    );
  }
}

class CustomerModel {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String city;
  final String pincode;
  final bool isActive;
  final int totalOrders;
  final double totalSpent;

  CustomerModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.city,
    required this.pincode,
    required this.isActive,
    required this.totalOrders,
    required this.totalSpent,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? 'Customer').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      pincode: (json['pincode'] ?? '').toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1,
      totalOrders: (json['total_orders'] as num?)?.toInt() ?? 0,
      totalSpent: (json['total_spent'] as num?)?.toDouble() ?? 0,
    );
  }
}

class CategoryItemModel {
  final int id;
  final int? parentCategoryId;
  final String name;
  final String slug;
  final String description;
  final String imageUrl;
  final bool isActive;
  final int sortOrder;
  final List<CategoryItemModel> children;

  CategoryItemModel({
    required this.id,
    this.parentCategoryId,
    required this.name,
    required this.slug,
    required this.description,
    required this.imageUrl,
    required this.isActive,
    required this.sortOrder,
    this.children = const [],
  });

  factory CategoryItemModel.fromJson(Map<String, dynamic> json) {
    final childList = (json['children'] as List? ?? [])
        .map((e) => CategoryItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return CategoryItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      parentCategoryId: (json['parent_category_id'] as num?)?.toInt(),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      imageUrl: (json['image_url'] ?? '').toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      children: childList,
    );
  }
}

class LegacyCategoryModel {
  final int id;
  final String name;
  final bool isActive;

  LegacyCategoryModel({required this.id, required this.name, required this.isActive});

  factory LegacyCategoryModel.fromJson(Map<String, dynamic> json) {
    return LegacyCategoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1,
    );
  }
}

class BannerModel {
  final int id;
  final String title;
  final String subtitle;
  final String description;
  final String imageUrl;
  final String buttonText;
  final String buttonLink;
  final bool isActive;
  final int sortOrder;

  BannerModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.imageUrl,
    required this.buttonText,
    required this.buttonLink,
    required this.isActive,
    required this.sortOrder,
  });

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    return BannerModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      imageUrl: (json['image_url'] ?? '').toString(),
      buttonText: (json['button_text'] ?? '').toString(),
      buttonLink: (json['button_link'] ?? '').toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class ReviewModel {
  final int id;
  final int productId;
  final String productName;
  final String customerName;
  final int rating;
  final String title;
  final String comment;
  final String status;
  final String createdAt;

  ReviewModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.customerName,
    required this.rating,
    required this.title,
    required this.comment,
    required this.status,
    required this.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt() ?? 0,
      productName: (json['product_name'] ?? 'Product').toString(),
      customerName: (json['customer_name'] ?? 'Customer').toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      title: (json['title'] ?? '').toString(),
      comment: (json['comment'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}

class TermModel {
  final int id;
  final String title;
  final String content;
  final int sectionOrder;
  final String status;
  final bool isActive;

  TermModel({
    required this.id,
    required this.title,
    required this.content,
    required this.sectionOrder,
    required this.status,
    required this.isActive,
  });

  factory TermModel.fromJson(Map<String, dynamic> json) {
    return TermModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      sectionOrder: (json['section_order'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'published').toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1,
    );
  }
}

class PolicyModel {
  final int id;
  final String title;
  final String type;
  final String shortDescription;
  final String content;
  final String status;
  final String visibility;
  final int displayOrder;

  PolicyModel({
    required this.id,
    required this.title,
    required this.type,
    required this.shortDescription,
    required this.content,
    required this.status,
    required this.visibility,
    required this.displayOrder,
  });

  factory PolicyModel.fromJson(Map<String, dynamic> json) {
    return PolicyModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      type: (json['type'] ?? 'custom').toString(),
      shortDescription: (json['short_description'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      status: (json['status'] ?? 'published').toString(),
      visibility: (json['visibility'] ?? 'public').toString(),
      displayOrder: (json['display_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class AgeVerificationModel {
  final int id;
  final String fullName;
  final String email;
  final String phone;
  final String method;
  final String documentType;
  final int? verifiedAge;
  final String status;
  final String reviewNotes;
  final String createdAt;

  AgeVerificationModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.method,
    required this.documentType,
    required this.verifiedAge,
    required this.status,
    required this.reviewNotes,
    required this.createdAt,
  });

  factory AgeVerificationModel.fromJson(Map<String, dynamic> json) {
    return AgeVerificationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fullName: (json['full_name'] ?? 'Customer').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      method: (json['method'] ?? '').toString(),
      documentType: (json['document_type'] ?? '').toString(),
      verifiedAge: (json['verified_age'] as num?)?.toInt(),
      status: (json['status'] ?? 'pending').toString(),
      reviewNotes: (json['review_notes'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}
