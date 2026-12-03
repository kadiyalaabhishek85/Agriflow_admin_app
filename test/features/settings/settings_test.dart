import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agriflow_admin/core/network/api_client.dart';
import 'package:agriflow_admin/core/widgets/squircle_icon_button.dart';
import 'package:agriflow_admin/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_session.dart';
import 'package:agriflow_admin/features/auth/domain/entities/auth_user.dart';
import 'package:agriflow_admin/features/settings/data/notification_preferences.dart';
import 'package:agriflow_admin/features/settings/presentation/screens/settings_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpSettings(WidgetTester tester, {ApiClient? apiClient}) async {
    await tester.pumpWidget(
      MaterialApp(home: SettingsScreen(apiClient: apiClient)),
    );
    await tester.pumpAndSettle();
  }

  group('M10 Settings screen (AdminMobile UIUX #screen-settings)', () {
    testWidgets('Renders account-level SMS setting and version footer', (
      tester,
    ) async {
      final apiClient = _FakeApiClient();
      await pumpSettings(tester, apiClient: apiClient);

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Push notifications'), findsOneWidget);
      expect(find.text('Email alerts'), findsOneWidget);
      expect(find.text('SMS alerts for low seed stock'), findsOneWidget);
      expect(
        find.textContaining('active seed stock drops below 500 kg'),
        findsOneWidget,
      );
      expect(
        find.text('Sri Siva Sai Seeds Admin Console v1.0.0'),
        findsOneWidget,
      );

      final switches = find.byType(Switch);
      expect(switches, findsNWidgets(3));
      // HTML defaults: push ON, email ON, SMS OFF.
      expect(tester.widget<Switch>(switches.at(0)).value, isTrue);
      expect(tester.widget<Switch>(switches.at(1)).value, isTrue);
      expect(tester.widget<Switch>(switches.at(2)).value, isFalse);
      expect(apiClient.getCalls, 1);
    });

    testWidgets('SMS opt-in is saved to the authenticated account', (
      tester,
    ) async {
      final apiClient = _FakeApiClient();
      await pumpSettings(tester, apiClient: apiClient);

      final switches = find.byType(Switch);
      await tester.tap(switches.at(2)); // SMS: OFF -> ON
      await tester.pumpAndSettle();

      expect(apiClient.smsEnabled, isTrue);
      expect(apiClient.patchCalls, 1);
      final loaded = await NotificationPreferences.load();
      expect(loaded[NotificationPreferences.smsKey], isFalse);
      expect(tester.widget<Switch>(switches.at(2)).value, isTrue);

      await tester.tap(switches.at(0)); // Push: ON -> OFF
      await tester.pumpAndSettle();
      final reloaded = await NotificationPreferences.load();
      expect(reloaded[NotificationPreferences.pushKey], isFalse);
    });

    testWidgets('SMS switch is disabled until server delivery is configured', (
      tester,
    ) async {
      final apiClient = _FakeApiClient()..smsAvailable = false;
      await pumpSettings(tester, apiClient: apiClient);

      final smsSwitch = tester.widget<Switch>(find.byType(Switch).at(2));
      expect(smsSwitch.onChanged, isNull);
      expect(
        find.text('SMS delivery is not configured on the server yet.'),
        findsOneWidget,
      );
    });

    testWidgets('Failed SMS opt-in keeps the setting off and shows the error', (
      tester,
    ) async {
      final apiClient = _FakeApiClient()..failSmsSave = true;
      await pumpSettings(tester, apiClient: apiClient);

      await tester.tap(find.byType(Switch).at(2));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(find.byType(Switch).at(2)).value, isFalse);
      expect(find.text('SMS provider is not configured.'), findsOneWidget);
    });

    testWidgets('Terms of service row opens the static legal document', (
      tester,
    ) async {
      await pumpSettings(tester);

      await tester.tap(find.text('Terms of service'));
      await tester.pumpAndSettle();

      expect(find.text('Terms of Service'), findsOneWidget);
      expect(
        find.textContaining('authorized personnel of Sri Siva Sai Seeds'),
        findsOneWidget,
      );
      expect(find.textContaining('logged and auditable'), findsOneWidget);
    });

    testWidgets('Privacy policy row opens the static legal document', (
      tester,
    ) async {
      await pumpSettings(tester);

      await tester.tap(find.text('Privacy policy'));
      await tester.pumpAndSettle();

      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(
        find.textContaining('confidential and must not be shared'),
        findsOneWidget,
      );
    });

    testWidgets('Back button pops the pushed settings route', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
                child: const Text('open-settings'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open-settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);

      await tester.tap(find.byType(SquircleIconButton));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.text('open-settings'), findsOneWidget);
    });
  });
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(localDataSource: _NoopAuthLocalDataSource());

  bool smsEnabled = false;
  bool smsAvailable = true;
  bool failSmsSave = false;
  int getCalls = 0;
  int patchCalls = 0;

  Map<String, dynamic> _responseData() => {
    'sms_low_stock_alerts_enabled': smsEnabled,
    'sms_alerts_available': smsAvailable,
  };

  @override
  Future<http.Response> get(
    dynamic url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 25),
  }) async {
    getCalls++;
    return http.Response(
      jsonEncode({'success': true, 'data': _responseData()}),
      200,
      headers: {'content-type': 'application/json'},
    );
  }

  @override
  Future<http.Response> patch(
    dynamic url, {
    Map<String, String>? headers,
    Object? body,
    Duration timeout = const Duration(seconds: 25),
  }) async {
    patchCalls++;
    if (failSmsSave) {
      return http.Response(
        jsonEncode({
          'success': false,
          'error': {
            'code': 'SERVICE_UNAVAILABLE',
            'message': 'SMS provider is not configured.',
          },
        }),
        503,
        headers: {'content-type': 'application/json'},
      );
    }

    final request = jsonDecode(body! as String) as Map<String, dynamic>;
    smsEnabled = request['sms_low_stock_alerts_enabled'] as bool;
    return http.Response(
      jsonEncode({'success': true, 'data': _responseData()}),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

class _NoopAuthLocalDataSource implements AuthLocalDataSource {
  @override
  Future<void> clearSession() async {}

  @override
  Future<String?> getAccessToken() async => null;

  @override
  Future<String?> getRefreshToken() async => null;

  @override
  Future<AuthSession?> getSession() async => null;

  @override
  Future<bool> isRemembered() async => true;

  @override
  Future<void> saveSession(
    AuthSession session, {
    bool rememberMe = true,
  }) async {}

  @override
  Future<void> updateTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}

  @override
  Future<void> updateUser(AuthUser user) async {}
}
