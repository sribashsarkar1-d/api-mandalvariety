import 'package:flutter/material.dart';
import 'core/api_client.dart';
import 'core/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.instance.init();
  final initialDark = await ApiClient.instance.getDarkMode();
  final restoredAdmin = await ApiClient.instance.restoreSession();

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
