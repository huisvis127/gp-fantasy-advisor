import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/usage_telemetry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('is opt-in and only sends allowlisted screens and actions', () async {
    final backend = _FakeTelemetryBackend();
    final telemetry = UsageTelemetry(backend: backend);

    final initial = await telemetry.initialize();
    expect(initial.available, isTrue);
    expect(initial.analyticsEnabled, isFalse);
    await telemetry.recordScreen('summary');
    expect(backend.events, isEmpty);

    await telemetry.setAnalyticsEnabled(true);
    await telemetry.recordScreen('summary');
    await telemetry.recordScreen('summary?token=secret');
    await telemetry.recordAction('league_capture', value: 'success');
    await telemetry.recordAction('league_capture', value: 'https://private');
    await telemetry.recordAction('arbitrary_event', value: 'private');

    expect(backend.events.map((event) => event.$1), [
      'screen_view',
      'league_capture',
    ]);
    expect(backend.events.map((event) => event.$2), [
      {'screen_name': 'summary'},
      {'result': 'success'},
    ]);
    expect(backend.deletedReports, 1); // Purge reports created before consent.
  });

  test('revoking analytics clears data and denies analytics consent', () async {
    final backend = _FakeTelemetryBackend();
    final telemetry = UsageTelemetry(backend: backend);
    await telemetry.initialize();
    await telemetry.setAnalyticsEnabled(true);
    await telemetry.setAnalyticsEnabled(false);

    expect(backend.resetCount, 1);
    expect(backend.consentValues, [false, true, false]);
    expect(backend.analyticsCollectionValues, [false, true, false]);
  });

  test(
    'saved opt-ins are restored on startup without clearing consented crashes',
    () async {
      SharedPreferences.setMockInitialValues({
        'usage_telemetry_analytics_opt_in_v1': true,
        'usage_telemetry_crash_opt_in_v1': true,
      });
      final backend = _FakeTelemetryBackend();

      final status = await UsageTelemetry(backend: backend).initialize();

      expect(status.analyticsEnabled, isTrue);
      expect(status.crashReportsEnabled, isTrue);
      expect(backend.analyticsCollectionValues, [true]);
      expect(backend.crashCollectionValues, [true]);
      expect(backend.deletedReports, 0);
    },
  );

  test(
    'crash reports are opt-in and error messages never reach backend',
    () async {
      final backend = _FakeTelemetryBackend();
      final telemetry = UsageTelemetry(backend: backend);
      await telemetry.initialize();
      await telemetry.recordError('gp_details', Exception('token=SECRET'));
      expect(backend.errors, isEmpty);

      await telemetry.setCrashReportsEnabled(true);
      await telemetry.recordError(
        'gp_details',
        Exception('https://example.test?token=SECRET user@example.test'),
        fatal: true,
      );
      await telemetry.recordError('provider', Exception('SECRET details'));
      await telemetry.recordError('secret-source', Exception('SECRET'));
      expect(backend.errors, [
        ('telemetry_error:gp_details:exception', true),
        ('telemetry_error:provider:exception', false),
      ]);
      expect(backend.deletedReports, 2);

      await telemetry.setCrashReportsEnabled(false);
      expect(backend.crashCollectionValues, [false, true, false]);
      expect(
        backend.deletedReports,
        3,
      ); // Revocation purges any queued reports.
    },
  );

  test('failed SDK revocation remains revoked on the next launch', () async {
    final backend = _FakeTelemetryBackend();
    final telemetry = UsageTelemetry(backend: backend);
    await telemetry.initialize();
    await telemetry.setAnalyticsEnabled(true);
    backend.failAnalyticsDisable = true;
    final revoked = await telemetry.setAnalyticsEnabled(false);
    expect(revoked.analyticsEnabled, false);
    expect(backend.consentValues.last, false);
    await telemetry.recordScreen('summary');
    expect(backend.events, isEmpty);
    final restored = await UsageTelemetry(
      backend: _FakeTelemetryBackend(),
    ).initialize();
    expect(restored.analyticsEnabled, false);
  });

  test('rapid consent changes serialize and retain the final choice', () async {
    final telemetry = UsageTelemetry(backend: _FakeTelemetryBackend());
    await telemetry.initialize();
    await Future.wait([
      telemetry.setAnalyticsEnabled(true),
      telemetry.setAnalyticsEnabled(false),
    ]);
    expect((await telemetry.initialize()).analyticsEnabled, false);
    final restored = await UsageTelemetry(
      backend: _FakeTelemetryBackend(),
    ).initialize();
    expect(restored.analyticsEnabled, false);
  });

  test('unconfigured Firebase disables collection and blocks opt-in', () async {
    final backend = _FakeTelemetryBackend(available: false);
    final telemetry = UsageTelemetry(backend: backend);

    final status = await telemetry.initialize();
    final afterAttempt = await telemetry.setAnalyticsEnabled(true);
    await telemetry.recordScreen('summary');

    expect(status.available, isFalse);
    expect(afterAttempt.analyticsEnabled, isFalse);
    expect(backend.events, isEmpty);
    expect(backend.analyticsCollectionValues, isEmpty);
  });

  test(
    'Firebase backend failures stay contained and cannot block app actions',
    () async {
      final backend = _FakeTelemetryBackend(throwsOnInitialize: true);
      final telemetry = UsageTelemetry(backend: backend);

      final status = await telemetry.initialize();
      await telemetry.recordScreen('summary');
      final afterOptIn = await telemetry.setAnalyticsEnabled(true);

      expect(status.available, isFalse);
      expect(afterOptIn.analyticsEnabled, isFalse);
      expect(backend.events, isEmpty);

      final loggingBackend = _FakeTelemetryBackend(throwsOnLog: true);
      final loggingTelemetry = UsageTelemetry(backend: loggingBackend);
      await loggingTelemetry.initialize();
      await loggingTelemetry.setAnalyticsEnabled(true);
      await expectLater(loggingTelemetry.recordScreen('summary'), completes);
    },
  );
}

class _FakeTelemetryBackend implements UsageTelemetryBackend {
  _FakeTelemetryBackend({
    this.available = true,
    this.throwsOnInitialize = false,
    this.throwsOnLog = false,
  });

  final bool available;
  final bool throwsOnInitialize;
  final bool throwsOnLog;
  bool failAnalyticsDisable = false;
  final events = <(String, Map<String, Object>)>[];
  final errors = <(String, bool)>[];
  final consentValues = <bool>[];
  final analyticsCollectionValues = <bool>[];
  final crashCollectionValues = <bool>[];
  int deletedReports = 0;
  int resetCount = 0;

  @override
  Future<bool> initialize() async {
    if (throwsOnInitialize) throw StateError('private test details');
    return available;
  }

  @override
  Future<void> setConsent({required bool analytics}) async {
    consentValues.add(analytics);
  }

  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) async {
    analyticsCollectionValues.add(enabled);
    if (!enabled && failAnalyticsDisable) throw StateError('SDK disabled test');
  }

  @override
  Future<void> resetAnalyticsData() async {
    resetCount++;
  }

  @override
  Future<void> deleteUnsentCrashReports() async {
    deletedReports++;
  }

  @override
  Future<void> setCrashCollectionEnabled(bool enabled) async {
    crashCollectionValues.add(enabled);
  }

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) async {
    if (throwsOnLog) throw StateError('private test details');
    events.add((name, Map<String, Object>.from(parameters)));
  }

  @override
  Future<void> recordError({
    required String reason,
    required bool fatal,
  }) async {
    errors.add((reason, fatal));
  }
}
