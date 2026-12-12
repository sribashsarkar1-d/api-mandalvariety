import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mandal_variety_admin/core/api_client.dart';
import 'package:mandal_variety_admin/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Renders Admin Login Screen with logo and without server URL switcher', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MandalVarietyAdminApp(
        initialDarkMode: false,
        isLoggedIn: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mandal Variety Admin'), findsOneWidget);
    expect(find.text('Sign In to Admin Panel'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Live Server'), findsNothing);
    expect(find.textContaining('api.mandal-variety.com'), findsNothing);
  });

  test('Builds exact URLs for live API subdomain and local XAMPP', () async {
    SharedPreferences.setMockInitialValues({});
    await ApiClient.instance.setBaseUrl('https://api.mandal-variety.com');
    expect(
      ApiClient.instance.buildEndpointUri('auth/login.php').toString(),
      'https://api.mandal-variety.com/admin/auth/login.php',
    );

    await ApiClient.instance.setBaseUrl('http://10.0.2.2/auth-api/api');
    expect(
      ApiClient.instance.buildEndpointUri('orders/list.php', {'page': '1'}).toString(),
      'http://10.0.2.2/auth-api/api/admin/orders/list.php?page=1',
    );
  });
}
