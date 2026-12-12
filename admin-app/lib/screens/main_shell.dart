import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/notification_service.dart';
import 'catalog_screen.dart';
import 'dashboard_screen.dart';
import 'login_screen.dart';
import 'more_screen.dart';
import 'orders_screen.dart';
import 'partners_screen.dart';

class MainShell extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onToggleTheme;

  const MainShell({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  final _ordersKey = GlobalKey<OrdersScreenState>();
  final _catalogKey = GlobalKey<CatalogScreenState>();

  @override
  void initState() {
    super.initState();
    NotificationService.instance.syncTokenNow();
    NotificationService.instance.onOrderAlertReceived = (_) {
      _ordersKey.currentState?.refresh();
    };
    ApiClient.instance.onUnauthorized = () {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            isDarkMode: widget.isDarkMode,
            onToggleTheme: widget.onToggleTheme,
          ),
        ),
        (_) => false,
      );
    };
  }

  @override
  void dispose() {
    NotificationService.instance.onOrderAlertReceived = null;
    super.dispose();
  }

  void _openOrdersWithFilter(String status) {
    setState(() => _currentIndex = 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ordersKey.currentState?.applyStatusFilter(status);
    });
  }

  void _openCatalogLowStock() {
    setState(() => _currentIndex = 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _catalogKey.currentState?.applyFilter('lowstock');
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        onOpenOrdersWithFilter: _openOrdersWithFilter,
        onOpenCatalogLowStock: _openCatalogLowStock,
        onOpenPartners: () => setState(() => _currentIndex = 3),
      ),
      OrdersScreen(key: _ordersKey),
      CatalogScreen(key: _catalogKey),
      const PartnersScreen(),
      MoreScreen(
        isDarkMode: widget.isDarkMode,
        onToggleTheme: widget.onToggleTheme,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        indicatorColor: AppTheme.greenSoft,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded, color: AppTheme.greenPrimary),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded, color: AppTheme.greenPrimary),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded, color: AppTheme.greenPrimary),
            label: 'Catalog',
          ),
          NavigationDestination(
            icon: Icon(Icons.two_wheeler_outlined),
            selectedIcon: Icon(Icons.two_wheeler_rounded, color: AppTheme.greenPrimary),
            label: 'Partners',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded, color: AppTheme.greenPrimary),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
