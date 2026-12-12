import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'core/api_client.dart';
import 'core/app_theme.dart';
import 'core/notification_service.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (_) {}

  await ApiClient.instance.init();
  final initialDark = await ApiClient.instance.getDarkMode();
  final restoredAdmin = await ApiClient.instance.restoreSession();

  try {
    await NotificationService.instance.init(rootNavigatorKey);
  } catch (_) {}

  runApp(MandalVarietyAdminApp(
    initialDarkMode: initialDark,
    isLoggedIn: restoredAdmin != null,
  ));
}

class MandalVarietyAdminApp extends StatefulWidget {
  final bool initialDarkMode;
  final bool isLoggedIn;

  const MandalVarietyAdminApp({
    super.key,
    required this.initialDarkMode,
    required this.isLoggedIn,
  });

  @override
  State<MandalVarietyAdminApp> createState() => _MandalVarietyAdminAppState();
}

class _MandalVarietyAdminAppState extends State<MandalVarietyAdminApp> {
  late bool _isDarkMode;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
  }

  Future<void> _toggleTheme(bool value) async {
    setState(() => _isDarkMode = value);
    await ApiClient.instance.setDarkMode(value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: 'Mandal Variety Admin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: widget.isLoggedIn
          ? MainShell(isDarkMode: _isDarkMode, onToggleTheme: _toggleTheme)
          : LoginScreen(isDarkMode: _isDarkMode, onToggleTheme: _toggleTheme),
    );
  }
}
