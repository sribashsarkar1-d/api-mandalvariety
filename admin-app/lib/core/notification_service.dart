import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../screens/order_detail_screen.dart';
import '../widgets/new_order_alert_dialog.dart';
import 'api_client.dart';

const String kOrderChannelId = 'mandal_new_orders_default';
const String kOrderChannelName = 'New Order Alerts';
const String kOrderChannelDesc = 'Instant default notification and pop-up alerts for new customer orders.';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}

  // If FCM message has no notification block (data-only), show local notification with mobile's default sound
  if (message.notification == null && message.data.isNotEmpty) {
    final plugin = FlutterLocalNotificationsPlugin();
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await plugin.initialize(initSettings);

    final orderNo = (message.data['order_number'] ?? message.data['order_id'] ?? '').toString();
    final customer = (message.data['customer_name'] ?? 'Customer').toString();
    final amount = (message.data['amount'] ?? '').toString();

    await plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'New Order #$orderNo',
      '$customer · ₹$amount',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          kOrderChannelId,
          kOrderChannelName,
          channelDescription: kOrderChannelDesc,
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  GlobalKey<NavigatorState>? _navigatorKey;
  bool _initialized = false;
  bool _dialogShowing = false;
  String? currentFcmToken;
  void Function(int orderId)? onOrderAlertReceived;

  Future<void> init(GlobalKey<NavigatorState> navigatorKey) async {
    _navigatorKey = navigatorKey;
    if (_initialized) return;

    if (Firebase.apps.isEmpty) {
      return;
    }
    _initialized = true;

    const channel = AndroidNotificationChannel(
      kOrderChannelId,
      kOrderChannelName,
      description: kOrderChannelDesc,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    // Remove previous custom-sound channel so Android uses the fresh default-sound channel
    try {
      await androidPlugin?.deleteNotificationChannel('mandal_new_orders_v1');
    } catch (_) {}
    await androidPlugin?.createNotificationChannel(channel);
    await androidPlugin?.requestNotificationsPermission();

    await _localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        _handlePayloadString(response.payload);
      },
    );

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    try {
      currentFcmToken = await messaging.getToken();
      if (currentFcmToken != null && ApiClient.instance.token != null) {
        await ApiClient.instance.syncFcmToken(currentFcmToken!);
      }
    } catch (_) {}

    messaging.onTokenRefresh.listen((newToken) {
      currentFcmToken = newToken;
      if (ApiClient.instance.token != null) {
        ApiClient.instance.syncFcmToken(newToken);
      }
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      await _handleForegroundMessage(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _navigateFromData(message.data);
    });

    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateFromData(initialMessage.data);
      });
    }
  }

  Future<void> syncTokenNow() async {
    if (Firebase.apps.isEmpty) return;
    try {
      final t = currentFcmToken ?? await FirebaseMessaging.instance.getToken();
      currentFcmToken = t;
      if (t != null && t.isNotEmpty && ApiClient.instance.token != null) {
        await ApiClient.instance.syncFcmToken(t);
      }
    } catch (_) {}
  }

  Future<void> triggerTestOrderNotification() async {
    try {
      if (_initialized) {
        await _localNotifications.show(
          DateTime.now().millisecondsSinceEpoch ~/ 1000,
          'New Order #TEST-BELL',
          'Test Order Notification · ₹499.00',
          const NotificationDetails(
            android: AndroidNotificationDetails(
              kOrderChannelId,
              kOrderChannelName,
              channelDescription: kOrderChannelDesc,
              importance: Importance.max,
              priority: Priority.max,
              playSound: true,
              enableVibration: true,
            ),
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final data = message.data;
    final orderId = int.tryParse((data['order_id'] ?? '0').toString()) ?? 0;
    final orderNumber = (data['order_number'] ?? (orderId > 0 ? '$orderId' : 'NEW')).toString();
    final customerName = (data['customer_name'] ?? 'Customer').toString();
    final amount = (data['amount'] ?? '0').toString();
    final itemsSummary = (data['items_summary'] ?? message.notification?.body ?? '').toString();

    // Show system notification using the device's default notification bell sound
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      message.notification?.title ?? 'New Order #$orderNumber',
      message.notification?.body ?? '$customerName · ₹$amount',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          kOrderChannelId,
          kOrderChannelName,
          channelDescription: kOrderChannelDesc,
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
        ),
      ),
      payload: jsonEncode(data),
    );

    onOrderAlertReceived?.call(orderId);

    if (orderId > 0) {
      showNewOrderPopup(
        orderId: orderId,
        orderNumber: orderNumber,
        customerName: customerName,
        amount: amount,
        itemsSummary: itemsSummary,
      );
    }
  }

  void showNewOrderPopup({
    required int orderId,
    required String orderNumber,
    required String customerName,
    required String amount,
    required String itemsSummary,
  }) {
    final ctx = _navigatorKey?.currentContext;
    if (ctx == null || _dialogShowing) return;

    _dialogShowing = true;
    showDialog<void>(
      context: ctx,
      barrierDismissible: true,
      builder: (dialogCtx) => NewOrderAlertDialog(
        orderId: orderId,
        orderNumber: orderNumber,
        customerName: customerName,
        amount: amount,
        itemsSummary: itemsSummary,
        onDismiss: () {
          Navigator.of(dialogCtx).pop();
        },
        onViewOrder: () {
          Navigator.of(dialogCtx).pop();
          if (orderId > 0) {
            _navigatorKey?.currentState?.push(
              MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: orderId)),
            );
          }
        },
      ),
    ).whenComplete(() => _dialogShowing = false);
  }

  void _handlePayloadString(String? payload) {
    if (payload == null || payload.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        _navigateFromData(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
  }

  void _navigateFromData(Map<String, dynamic> data) {
    final orderId = int.tryParse((data['order_id'] ?? '0').toString()) ?? 0;
    if (orderId > 0) {
      _navigatorKey?.currentState?.push(
        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: orderId)),
      );
    }
  }
}
