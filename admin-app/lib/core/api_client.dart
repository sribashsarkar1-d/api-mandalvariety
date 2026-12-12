import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/admin_models.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, {this.statusCode = 500});

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const String defaultProductionUrl = 'https://api.mandal-variety.com';
  static const String webAdminUrl = 'https://admin.mandal-variety.com';
  static const String localEmulatorUrl = 'http://10.0.2.2/auth-api/api';

  static const String _tokenKey = 'admin_bearer_token';
  static const String _baseUrlKey = 'admin_base_url';
  static const String _darkModeKey = 'admin_dark_mode';

  String _baseUrl = defaultProductionUrl;
  String? _token;
  AdminUser? currentAdmin;
  void Function()? onUnauthorized;

  String get baseUrl => _baseUrl;
  String? get token => _token;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    var saved = prefs.getString(_baseUrlKey) ?? defaultProductionUrl;
    if (saved == 'https://admin.mandal-variety.com' || saved == 'https://admin.mandal-variety.com/') {
      saved = defaultProductionUrl;
      await prefs.setString(_baseUrlKey, saved);
    }
    _baseUrl = saved;
    _token = prefs.getString(_tokenKey);
  }

  Future<void> setBaseUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (clean.isEmpty) return;
    _baseUrl = clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, clean);
  }

  Future<bool> getDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_darkModeKey) ?? false;
  }

  Future<void> setDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, value);
  }

  Uri buildEndpointUri(String endpoint, [Map<String, String>? query]) {
    final cleanBase = _baseUrl.replaceAll(RegExp(r'/+$'), '');
    final cleanEnd = endpoint.replaceAll(RegExp(r'^/+'), '');
    final lowerBase = cleanBase.toLowerCase();
    final isDirectApiRoot = lowerBase.contains('://api.') || lowerBase.endsWith('/api');
    final prefix = isDirectApiRoot ? '$cleanBase/admin' : '$cleanBase/api/admin';
    final uri = Uri.parse('$prefix/$cleanEnd');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Uri _buildUri(String endpoint, [Map<String, String>? query]) =>
      buildEndpointUri(endpoint, query);

  Map<String, String> _headers() {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_token != null && _token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $_token';
      h['X-Admin-Token'] = _token!;
    }
    return h;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String endpoint, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = _buildUri(endpoint, query);
    late http.Response res;

    try {
      if (method == 'GET') {
        res = await http.get(uri, headers: _headers()).timeout(const Duration(seconds: 20));
      } else {
        res = await http
            .post(
              uri,
              headers: _headers(),
              body: jsonEncode(body ?? {}),
            )
            .timeout(const Duration(seconds: 20));
      }
    } catch (e) {
      throw ApiException('Network error: Please check your internet connection and server URL.');
    }

    Map<String, dynamic> decoded;
    try {
      decoded = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (_) {
      throw ApiException('Unexpected server response (${res.statusCode}).', statusCode: res.statusCode);
    }

    if (res.statusCode == 401) {
      await clearSession();
      onUnauthorized?.call();
      throw ApiException(decoded['message']?.toString() ?? 'Session expired. Please login again.', statusCode: 401);
    }

    if (res.statusCode >= 400 || decoded['success'] != true) {
      throw ApiException(
        decoded['message']?.toString() ?? 'Request failed (${res.statusCode})',
        statusCode: res.statusCode,
      );
    }

    return decoded;
  }

  Future<void> clearSession() async {
    _token = null;
    currentAdmin = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<AdminUser> login(String email, String password, {String? fcmToken}) async {
    final body = <String, dynamic>{
      'email': email.trim(),
      'password': password,
      'device_name': 'Mandal Variety Admin Flutter App',
    };
    if (fcmToken != null && fcmToken.trim().isNotEmpty) {
      body['fcm_token'] = fcmToken.trim();
    }

    final res = await _request('POST', 'auth/login.php', body: body);

    final data = Map<String, dynamic>.from(res['data'] as Map);
    _token = data['token']?.toString();
    currentAdmin = AdminUser.fromJson(Map<String, dynamic>.from(data['admin'] as Map));

    final prefs = await SharedPreferences.getInstance();
    if (_token != null) {
      await prefs.setString(_tokenKey, _token!);
    }

    return currentAdmin!;
  }

  Future<void> syncFcmToken(String fcmToken) async {
    final clean = fcmToken.trim();
    if (_token == null || _token!.isEmpty || clean.isEmpty) return;
    await _request('POST', 'auth/update_fcm.php', body: {
      'fcm_token': clean,
    });
  }

  Future<AdminUser?> restoreSession() async {
    if (_token == null || _token!.isEmpty) return null;
    try {
      final res = await _request('GET', 'auth/me.php');
      final data = Map<String, dynamic>.from(res['data'] as Map);
      currentAdmin = AdminUser.fromJson(Map<String, dynamic>.from(data['admin'] as Map));
      return currentAdmin;
    } catch (_) {
      return null;
    }
  }

  Future<void> logout() async {
    try {
      await _request('POST', 'auth/logout.php');
    } catch (_) {
      // Clear local session even if server unreachable
    } finally {
      await clearSession();
    }
  }

  Future<DashboardData> getDashboard() async {
    final res = await _request('GET', 'dashboard.php');
    return DashboardData.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<({List<OrderSummary> orders, int page, int totalPages, int total})> getOrders({
    String search = '',
    String status = '',
    String payment = '',
    int page = 1,
    int limit = 20,
  }) async {
    final query = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (search.trim().isNotEmpty) query['search'] = search.trim();
    if (status.trim().isNotEmpty && status != 'all') query['status'] = status.trim();
    if (payment.trim().isNotEmpty && payment != 'all') query['payment'] = payment.trim();

    final res = await _request('GET', 'orders/list.php', query: query);
    final data = Map<String, dynamic>.from(res['data'] as Map);
    final pag = Map<String, dynamic>.from(data['pagination'] as Map? ?? {});
    final list = (data['orders'] as List? ?? [])
        .map((e) => OrderSummary.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return (
      orders: list,
      page: (pag['page'] as num?)?.toInt() ?? 1,
      totalPages: (pag['total_pages'] as num?)?.toInt() ?? 1,
      total: (pag['total'] as num?)?.toInt() ?? list.length,
    );
  }

  Future<OrderDetails> getOrderDetails(int orderId) async {
    final res = await _request('GET', 'orders/view.php', query: {'id': orderId.toString()});
    final data = Map<String, dynamic>.from(res['data'] as Map);
    return OrderDetails.fromJson(Map<String, dynamic>.from(data['order'] as Map));
  }

  Future<OrderDetails> updateOrder({
    required int orderId,
    required String status,
    required String trackingStatus,
    required String paymentStatus,
    required String adminRemark,
    int? assignedDeliveryId,
  }) async {
    final res = await _request('POST', 'orders/update_status.php', body: {
      'order_id': orderId,
      'status': status,
      'tracking_status': trackingStatus,
      'payment_status': paymentStatus,
      'admin_remark': adminRemark,
      'assigned_delivery_id': assignedDeliveryId,
    });
    final data = Map<String, dynamic>.from(res['data'] as Map);
    return OrderDetails.fromJson(Map<String, dynamic>.from(data['order'] as Map));
  }

  Future<({List<ProductModel> products, int page, int totalPages, int total})> getProducts({
    String search = '',
    String status = '',
    int page = 1,
    int limit = 20,
  }) async {
    final query = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (search.trim().isNotEmpty) query['search'] = search.trim();
    if (status.trim().isNotEmpty && status != 'all') query['status'] = status.trim();

    final res = await _request('GET', 'products/list.php', query: query);
    final data = Map<String, dynamic>.from(res['data'] as Map);
    final pag = Map<String, dynamic>.from(data['pagination'] as Map? ?? {});
    final list = (data['products'] as List? ?? [])
        .map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return (
      products: list,
      page: (pag['page'] as num?)?.toInt() ?? 1,
      totalPages: (pag['total_pages'] as num?)?.toInt() ?? 1,
      total: (pag['total'] as num?)?.toInt() ?? list.length,
    );
  }

  Future<void> quickUpdateProduct({
    required int productId,
    required int stockQuantity,
    required double price,
    double? discountPrice,
    required bool isActive,
  }) async {
    await _request('POST', 'products/quick_update.php', body: {
      'product_id': productId,
      'stock_quantity': stockQuantity,
      'price': price,
      'discount_price': discountPrice,
      'is_active': isActive ? 1 : 0,
    });
  }

  Future<List<DeliveryPartner>> getDeliveryPartners({String search = ''}) async {
    final query = <String, String>{};
    if (search.trim().isNotEmpty) query['search'] = search.trim();
    final res = await _request('GET', 'delivery-boys/list.php', query: query);
    final data = Map<String, dynamic>.from(res['data'] as Map);
    return (data['delivery_boys'] as List? ?? [])
        .map((e) => DeliveryPartner.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<bool> toggleDeliveryPartnerActive(int id) async {
    final res = await _request('POST', 'delivery-boys/toggle_active.php', body: {'id': id});
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    return data['is_active'] == true;
  }

  Future<({List<CustomerModel> customers, int page, int totalPages, int total})> getCustomers({
    String search = '',
    int page = 1,
  }) async {
    final query = <String, String>{'page': page.toString(), 'limit': '25'};
    if (search.trim().isNotEmpty) query['search'] = search.trim();
    final res = await _request('GET', 'customers/list.php', query: query);
    final data = Map<String, dynamic>.from(res['data'] as Map);
    final pag = Map<String, dynamic>.from(data['pagination'] as Map? ?? {});
    final list = (data['customers'] as List? ?? [])
        .map((e) => CustomerModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return (
      customers: list,
      page: (pag['page'] as num?)?.toInt() ?? 1,
      totalPages: (pag['total_pages'] as num?)?.toInt() ?? 1,
      total: (pag['total'] as num?)?.toInt() ?? list.length,
    );
  }

  String invoiceDownloadUrl(int orderId) {
    return _buildUri('orders/invoice.php', {
      'id': orderId.toString(),
      'token': _token ?? '',
    }).toString();
  }

  Future<Map<String, dynamic>> _multipartRequest(
    String endpoint, {
    required Map<String, String> fields,
    String? fileField,
    String? filePath,
    Map<String, List<String>>? multiFiles,
  }) async {
    final uri = _buildUri(endpoint);
    final req = http.MultipartRequest('POST', uri);
    if (_token != null && _token!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $_token';
      req.headers['X-Admin-Token'] = _token!;
    }
    req.headers['Accept'] = 'application/json';
    req.fields.addAll(fields);

    if (fileField != null && filePath != null && filePath.isNotEmpty) {
      req.files.add(await http.MultipartFile.fromPath(fileField, filePath));
    }

    if (multiFiles != null) {
      for (final entry in multiFiles.entries) {
        for (final path in entry.value) {
          if (path.isNotEmpty) {
            req.files.add(await http.MultipartFile.fromPath(entry.key, path));
          }
        }
      }
    }

    late http.Response res;
    try {
      final streamed = await req.send().timeout(const Duration(seconds: 45));
      res = await http.Response.fromStream(streamed);
    } catch (_) {
      throw ApiException('Network error while uploading. Check connection.');
    }

    Map<String, dynamic> decoded;
    try {
      decoded = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (_) {
      throw ApiException('Unexpected server response (${res.statusCode}).', statusCode: res.statusCode);
    }

    if (res.statusCode == 401) {
      await clearSession();
      onUnauthorized?.call();
      throw ApiException(decoded['message']?.toString() ?? 'Session expired.', statusCode: 401);
    }

    if (res.statusCode >= 400 || decoded['success'] != true) {
      throw ApiException(decoded['message']?.toString() ?? 'Request failed', statusCode: res.statusCode);
    }
    return decoded;
  }

  // PRODUCTS FULL CRUD (100% Web Admin parity)
  Future<void> saveProduct({
    int? id,
    required String name,
    required String description,
    required double price,
    double? discountPrice,
    required int stockQuantity,
    int? stock,
    required int parentCategoryId,
    int? subcategoryId,
    String sku = '',
    double? weight,
    bool isActive = true,
    String attrBrand = '',
    String attrSize = '',
    String attrFoodType = '',
    String attrExpiry = '',
    String offerName = '',
    String offerType = 'none',
    double? offerValue,
    String offerTarget = 'product',
    int priority = 0,
    String offerStart = '',
    String offerEnd = '',
    List<String>? existingImages,
    List<String> imagePaths = const [],
  }) async {
    final fields = <String, String>{
      if (id != null && id > 0) 'id': id.toString(),
      'name': name,
      'description': description,
      'price': price.toString(),
      if (discountPrice != null) 'discount_price': discountPrice.toString(),
      'stock_quantity': stockQuantity.toString(),
      'stock': (stock ?? stockQuantity).toString(),
      'parent_category_id': parentCategoryId.toString(),
      if (subcategoryId != null && subcategoryId > 0) 'subcategory_id': subcategoryId.toString(),
      'sku': sku,
      if (weight != null) 'weight': weight.toString(),
      'is_active': isActive ? '1' : '0',
      'attr_brand': attrBrand,
      'attr_size': attrSize,
      'attr_food_type': attrFoodType,
      'attr_expiry': attrExpiry,
      'offer_name': offerName,
      'offer_type': offerType,
      if (offerValue != null) 'offer_value': offerValue.toString(),
      'offer_target': offerTarget,
      'priority': priority.toString(),
      'offer_start': offerStart,
      'offer_end': offerEnd,
      if (existingImages != null) 'existing_images': jsonEncode(existingImages),
    };
    await _multipartRequest(
      'products/save.php',
      fields: fields,
      multiFiles: imagePaths.isNotEmpty ? {'images[]': imagePaths} : null,
    );
  }

  Future<void> deleteProduct(int id) async {
    await _request('POST', 'products/delete.php', body: {'id': id});
  }

  // CATEGORIES
  Future<({List<CategoryItemModel> parents, List<LegacyCategoryModel> legacy})> getCategories() async {
    final res = await _request('GET', 'categories/list.php');
    final data = Map<String, dynamic>.from(res['data'] as Map);
    final parents = (data['parent_categories'] as List? ?? [])
        .map((e) => CategoryItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final legacy = (data['legacy_categories'] as List? ?? [])
        .map((e) => LegacyCategoryModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return (parents: parents, legacy: legacy);
  }

  Future<void> saveCategory({
    int? id,
    String type = 'parent',
    int? parentCategoryId,
    required String name,
    String description = '',
    bool isActive = true,
    int sortOrder = 0,
    String? imagePath,
  }) async {
    final fields = <String, String>{
      if (id != null && id > 0) 'id': id.toString(),
      'type': type,
      if (parentCategoryId != null && parentCategoryId > 0) 'parent_category_id': parentCategoryId.toString(),
      'name': name,
      'description': description,
      'is_active': isActive ? '1' : '0',
      'sort_order': sortOrder.toString(),
    };
    await _multipartRequest(
      'categories/save.php',
      fields: fields,
      fileField: imagePath != null && imagePath.isNotEmpty ? 'image' : null,
      filePath: imagePath,
    );
  }

  Future<void> deleteCategory(int id, {String type = 'parent'}) async {
    await _request('POST', 'categories/delete.php', body: {'id': id, 'type': type});
  }

  // BANNERS
  Future<List<BannerModel>> getBanners() async {
    final res = await _request('GET', 'banners/list.php');
    final data = Map<String, dynamic>.from(res['data'] as Map);
    return (data['banners'] as List? ?? [])
        .map((e) => BannerModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveBanner({
    int? id,
    required String title,
    String subtitle = '',
    String description = '',
    String buttonText = '',
    String buttonLink = '',
    bool isActive = true,
    int sortOrder = 0,
    String? imagePath,
  }) async {
    await _multipartRequest(
      'banners/save.php',
      fields: {
        if (id != null && id > 0) 'id': id.toString(),
        'title': title,
        'subtitle': subtitle,
        'description': description,
        'button_text': buttonText,
        'button_link': buttonLink,
        'is_active': isActive ? '1' : '0',
        'sort_order': sortOrder.toString(),
      },
      fileField: imagePath != null && imagePath.isNotEmpty ? 'image' : null,
      filePath: imagePath,
    );
  }

  Future<void> toggleBanner(int id) async {
    await _request('POST', 'banners/toggle.php', body: {'id': id});
  }

  Future<void> deleteBanner(int id) async {
    await _request('POST', 'banners/delete.php', body: {'id': id});
  }

  // REVIEWS
  Future<List<ReviewModel>> getReviews({String status = '', String search = ''}) async {
    final q = <String, String>{};
    if (status.isNotEmpty && status != 'all') q['status'] = status;
    if (search.isNotEmpty) q['search'] = search;
    final res = await _request('GET', 'reviews/list.php', query: q);
    final data = Map<String, dynamic>.from(res['data'] as Map);
    return (data['reviews'] as List? ?? [])
        .map((e) => ReviewModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> moderateReview(int id, String action) async {
    await _request('POST', 'reviews/moderate.php', body: {'id': id, 'action': action});
  }

  // TERMS & CONDITIONS
  Future<List<TermModel>> getTerms() async {
    final res = await _request('GET', 'terms/list.php');
    final data = Map<String, dynamic>.from(res['data'] as Map);
    return (data['terms'] as List? ?? [])
        .map((e) => TermModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveTerm({
    int? id,
    required String title,
    required String content,
    int sectionOrder = 0,
    String status = 'published',
    bool isActive = true,
  }) async {
    await _request('POST', 'terms/save.php', body: {
      if (id != null && id > 0) 'id': id,
      'title': title,
      'content': content,
      'section_order': sectionOrder,
      'status': status,
      'is_active': isActive ? 1 : 0,
    });
  }

  Future<void> toggleTerm(int id) async {
    await _request('POST', 'terms/toggle.php', body: {'id': id});
  }

  Future<void> deleteTerm(int id) async {
    await _request('POST', 'terms/delete.php', body: {'id': id});
  }

  // POLICIES
  Future<List<PolicyModel>> getPolicies() async {
    final res = await _request('GET', 'policies/list.php');
    final data = Map<String, dynamic>.from(res['data'] as Map);
    return (data['policies'] as List? ?? [])
        .map((e) => PolicyModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> savePolicy({
    int? id,
    required String title,
    required String type,
    String shortDescription = '',
    required String content,
    String status = 'published',
    String visibility = 'public',
    int displayOrder = 0,
  }) async {
    await _request('POST', 'policies/save.php', body: {
      if (id != null && id > 0) 'id': id,
      'title': title,
      'type': type,
      'short_description': shortDescription,
      'content': content,
      'status': status,
      'visibility': visibility,
      'display_order': displayOrder,
    });
  }

  Future<void> deletePolicy(int id) async {
    await _request('POST', 'policies/delete.php', body: {'id': id});
  }

  // STORE SETTINGS (with live operating status & logo/favicon upload)
  Future<({Map<String, String> settings, Map<String, dynamic> liveStatus})> getSettingsData() async {
    final res = await _request('GET', 'settings/index.php');
    final data = Map<String, dynamic>.from(res['data'] as Map);
    final raw = Map<String, dynamic>.from(data['settings'] as Map? ?? {});
    final live = Map<String, dynamic>.from(data['live_status'] as Map? ?? {});
    return (
      settings: raw.map((k, v) => MapEntry(k, (v ?? '').toString())),
      liveStatus: live,
    );
  }

  Future<({Map<String, String> settings, Map<String, dynamic> liveStatus})> saveSettingsData(
    Map<String, String> settings, {
    String? logoPath,
    String? faviconPath,
  }) async {
    final files = <String, List<String>>{};
    if (logoPath != null && logoPath.isNotEmpty) files['logo'] = [logoPath];
    if (faviconPath != null && faviconPath.isNotEmpty) files['favicon'] = [faviconPath];

    final res = files.isNotEmpty
        ? await _multipartRequest('settings/index.php', fields: settings, multiFiles: files)
        : await _request('POST', 'settings/index.php', body: settings);

    final data = Map<String, dynamic>.from(res['data'] as Map);
    final raw = Map<String, dynamic>.from(data['settings'] as Map? ?? {});
    final live = Map<String, dynamic>.from(data['live_status'] as Map? ?? {});
    return (
      settings: raw.map((k, v) => MapEntry(k, (v ?? '').toString())),
      liveStatus: live,
    );
  }

  Future<Map<String, String>> getSettings() async => (await getSettingsData()).settings;
  Future<Map<String, String>> saveSettings(Map<String, String> settings) async =>
      (await saveSettingsData(settings)).settings;

  // AGE VERIFICATION
  Future<List<AgeVerificationModel>> getAgeVerifications({String status = ''}) async {
    final q = <String, String>{};
    if (status.isNotEmpty && status != 'all') q['status'] = status;
    final res = await _request('GET', 'age-verify/list.php', query: q);
    final data = Map<String, dynamic>.from(res['data'] as Map);
    return (data['age_verifications'] as List? ?? [])
        .map((e) => AgeVerificationModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> updateAgeVerification(int id, String status, {String notes = ''}) async {
    await _request('POST', 'age-verify/update.php', body: {
      'id': id,
      'status': status,
      'review_notes': notes,
    });
  }

  // DELIVERY PARTNER CREATE
  Future<void> createDeliveryPartner({
    required String name,
    required String phone,
    String email = '',
    required String password,
    String vehicleType = 'Bike',
    String vehicleNumber = '',
  }) async {
    await _request('POST', 'delivery-boys/create.php', body: {
      'name': name,
      'phone': phone,
      'email': email,
      'password': password,
      'vehicle_type': vehicleType,
      'vehicle_number': vehicleNumber,
    });
  }
}
