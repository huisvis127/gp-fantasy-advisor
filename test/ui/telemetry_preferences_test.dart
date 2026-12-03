import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gp_fantasy_advisor/core/usage_telemetry.dart';
import 'package:gp_fantasy_advisor/ui/widgets/telemetry_preferences_card.dart';

class _Backend implements UsageTelemetryBackend {
  _Backend({this.available = true});
  final bool available;
  bool analytics = false;
  bool crashes = false;
  @override
  Future<bool> initialize() async => available;
  @override
  Future<void> setConsent({required bool analytics}) async {}
  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) async {
    analytics = enabled;
  }

  @override
  Future<void> setCrashCollectionEnabled(bool enabled) async {
    crashes = enabled;
  }

  @override
  Future<void> resetAnalyticsData() async {}
  @override
  Future<void> deleteUnsentCrashReports() async {}
  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) async {}
  @override
  Future<void> recordError({
    required String reason,
    required bool fatal,
  }) async {}
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'separate opt-ins start off, can revoke and read privacy offline',
    (tester) async {
      final backend = _Backend();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            usageTelemetryProvider.overrideWithValue(
              UsageTelemetry(backend: backend),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: TelemetryPreferencesCard()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(backend.analytics, false);
      expect(backend.crashes, false);
      await tester.tap(find.text('Compartir estadísticas de uso'));
      await tester.pumpAndSettle();
      expect(backend.analytics, true);
      expect(backend.crashes, false);
      await tester.tap(find.text('Compartir estadísticas de uso'));
      await tester.pumpAndSettle();
      expect(backend.analytics, false);
      await tester.ensureVisible(find.text('Leer política de privacidad'));
      await tester.tap(find.text('Leer política de privacidad'));
      await tester.pumpAndSettle();
      expect(find.text('Política de privacidad'), findsOneWidget);
      expect(find.byType(SelectableText), findsOneWidget);
      final policy = tester
          .widget<SelectableText>(find.byType(SelectableText))
          .data!;
      expect(policy, contains('mayorprietoarenal@gmail.com'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('unconfigured build cannot falsely enable transmission', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          usageTelemetryProvider.overrideWithValue(
            UsageTelemetry(backend: _Backend(available: false)),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: TelemetryPreferencesCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final switches = tester.widgetList<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(switches.length, 2);
    for (final control in switches) {
      expect(control.onChanged, isNull);
      expect(control.value, false);
    }
    expect(
      find.text('El envío de estadísticas no está disponible en esta versión.'),
      findsOneWidget,
    );
  });
}
