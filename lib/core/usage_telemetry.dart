import 'dart:async';
import 'dart:io';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final usageTelemetryProvider = Provider<UsageTelemetry>(
  (ref) => UsageTelemetry(),
);

final usageTelemetryStatusProvider =
    AsyncNotifierProvider<UsageTelemetryStatusNotifier, UsageTelemetryStatus>(
      UsageTelemetryStatusNotifier.new,
    );

class UsageTelemetryStatusNotifier extends AsyncNotifier<UsageTelemetryStatus> {
  @override
  Future<UsageTelemetryStatus> build() =>
      ref.read(usageTelemetryProvider).initialize();

  Future<void> setAnalyticsEnabled(bool enabled) async {
    state = AsyncData(
      await ref.read(usageTelemetryProvider).setAnalyticsEnabled(enabled),
    );
  }

  Future<void> setCrashReportsEnabled(bool enabled) async {
    state = AsyncData(
      await ref.read(usageTelemetryProvider).setCrashReportsEnabled(enabled),
    );
  }
}

class UsageTelemetryStatus {
  const UsageTelemetryStatus({
    required this.available,
    required this.analyticsEnabled,
    required this.crashReportsEnabled,
  });

  final bool available;
  final bool analyticsEnabled;
  final bool crashReportsEnabled;
}

/// Small seam around Firebase so policy and privacy behavior can be tested
/// without initializing Firebase or contacting its native SDKs.
abstract interface class UsageTelemetryBackend {
  Future<bool> initialize();
  Future<void> setConsent({required bool analytics});
  Future<void> setAnalyticsCollectionEnabled(bool enabled);
  Future<void> resetAnalyticsData();
  Future<void> deleteUnsentCrashReports();
  Future<void> setCrashCollectionEnabled(bool enabled);
  Future<void> logEvent(String name, Map<String, Object> parameters);
  Future<void> recordError({required String reason, required bool fatal});
}

class UsageTelemetry {
  UsageTelemetry({
    UsageTelemetryBackend? backend,
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _backend = backend ?? _FirebaseUsageTelemetryBackend(),
       _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  static const _analyticsKey = 'usage_telemetry_analytics_opt_in_v1';
  static const _crashKey = 'usage_telemetry_crash_opt_in_v1';

  static const _screens = <String>{
    'summary',
    'analysis',
    'fantasy',
    'circuit',
    'league',
    'championship',
    'settings',
    'fantasy.ideal',
    'fantasy.my_team',
    'fantasy.market',
    'fantasy.plan',
    'fantasy.live',
    'fantasy.history',
  };

  static const _actions = <String, Set<String>>{
    'league_capture': {'success', 'failure'},
    'gp_details': {},
    'championship_view': {'drivers', 'constructors'},
    'ideal_generate': {'success', 'failure'},
  };

  final UsageTelemetryBackend _backend;
  final Future<SharedPreferences> Function() _preferencesLoader;
  Future<UsageTelemetryStatus>? _initializing;
  UsageTelemetryStatus _status = const UsageTelemetryStatus(
    available: false,
    analyticsEnabled: false,
    crashReportsEnabled: false,
  );
  Future<void> _settingsTail = Future<void>.value();
  Future<UsageTelemetryStatus> initialize() async {
    _initializing ??= _initialize();
    await _initializing;
    return _status;
  }

  Future<UsageTelemetryStatus> _initialize() async {
    try {
      if (!await _backend.initialize()) return _setStatus(available: false);
      final prefs = await _preferencesLoader();
      final analytics = prefs.getBool(_analyticsKey) ?? false;
      final crashes = prefs.getBool(_crashKey) ?? false;
      await _backend.setConsent(analytics: analytics);
      if (!crashes) await _backend.deleteUnsentCrashReports();
      await _backend.setAnalyticsCollectionEnabled(analytics);
      await _backend.setCrashCollectionEnabled(crashes);
      return _setStatus(
        available: true,
        analyticsEnabled: analytics,
        crashReportsEnabled: crashes,
      );
    } catch (_) {
      return _setStatus(available: false);
    }
  }

  Future<UsageTelemetryStatus> setAnalyticsEnabled(bool enabled) =>
      _queueSettings(() => _setAnalyticsEnabled(enabled));

  Future<UsageTelemetryStatus> _setAnalyticsEnabled(bool enabled) async {
    final current = await initialize();
    if (!current.available) return current;
    if (!enabled) {
      _setStatus(
        available: true,
        analyticsEnabled: false,
        crashReportsEnabled: current.crashReportsEnabled,
      );
    }
    try {
      final prefs = await _preferencesLoader();
      // Persist the user's choice before SDK calls: a failed revoke must not
      // silently restore permission on the next launch.
      await prefs.setBool(_analyticsKey, enabled);
      if (!enabled) {
        await _backend.setAnalyticsCollectionEnabled(false);
        await _backend.setConsent(analytics: false);
        if (current.analyticsEnabled) await _backend.resetAnalyticsData();
      } else {
        await _backend.setConsent(analytics: true);
        await _backend.setAnalyticsCollectionEnabled(true);
      }
      return _setStatus(
        available: true,
        analyticsEnabled: enabled,
        crashReportsEnabled: current.crashReportsEnabled,
      );
    } catch (_) {
      await _disableAnalyticsSafely();
      return _setStatus(available: false);
    }
  }

  Future<UsageTelemetryStatus> setCrashReportsEnabled(bool enabled) =>
      _queueSettings(() => _setCrashReportsEnabled(enabled));

  Future<UsageTelemetryStatus> _setCrashReportsEnabled(bool enabled) async {
    final current = await initialize();
    if (!current.available) return current;
    if (!enabled) {
      _setStatus(
        available: true,
        analyticsEnabled: current.analyticsEnabled,
        crashReportsEnabled: false,
      );
    }
    try {
      final prefs = await _preferencesLoader();
      await prefs.setBool(_crashKey, enabled);
      if (enabled) {
        await _backend.deleteUnsentCrashReports();
        await _backend.setCrashCollectionEnabled(true);
      } else {
        await _backend.setCrashCollectionEnabled(false);
        await _backend.deleteUnsentCrashReports();
      }
      return _setStatus(
        available: true,
        analyticsEnabled: current.analyticsEnabled,
        crashReportsEnabled: enabled,
      );
    } catch (_) {
      try {
        await _backend.setCrashCollectionEnabled(false);
      } catch (_) {}
      try {
        await _backend.deleteUnsentCrashReports();
      } catch (_) {}
      return _setStatus(available: false);
    }
  }

  Future<void> _disableAnalyticsSafely() async {
    try {
      await _backend.setAnalyticsCollectionEnabled(false);
    } catch (_) {}
    try {
      await _backend.setConsent(analytics: false);
    } catch (_) {}
  }

  Future<void> recordScreen(String screen) async {
    final status = await initialize();
    if (!status.available ||
        !status.analyticsEnabled ||
        !_screens.contains(screen)) {
      return;
    }
    try {
      await _backend.logEvent('screen_view', {'screen_name': screen});
    } catch (_) {}
  }

  /// Convenience name matching the existing local diagnostics tab hook.
  Future<void> recordTab(String screen) => recordScreen(screen);

  /// Records a fixed action. [value] is accepted only when it matches the
  /// action's finite value allowlist; arbitrary strings are never transmitted.
  Future<void> recordAction(String action, {String? value}) async {
    final allowedValues = _actions[action];
    final status = await initialize();
    if (!status.available ||
        !status.analyticsEnabled ||
        allowedValues == null ||
        (allowedValues.isEmpty && value != null) ||
        (allowedValues.isNotEmpty && !allowedValues.contains(value))) {
      return;
    }
    final parameters = <String, Object>{};
    if (allowedValues.isNotEmpty && value != null) {
      parameters['result'] = value;
    }
    try {
      await _backend.logEvent(action, parameters);
    } catch (_) {}
  }

  /// Crash reports contain a fixed reason and an empty stack. Neither the
  /// exception message nor its stack can contain URLs, tokens, or identifiers.
  Future<void> recordError(
    String source,
    Object error, {
    bool fatal = false,
  }) async {
    final status = await initialize();
    if (!status.available || !status.crashReportsEnabled) return;
    const sources = {
      'league_capture': 'league_capture',
      'f1-capture': 'league_capture',
      'gp_details': 'gp_details',
      'flutter': 'flutter',
      'async': 'async',
      'provider': 'provider',
      'reminders': 'reminders',
      'ideal_generate': 'ideal_generate',
    };
    final safeSource = sources[source];
    if (safeSource == null) return;
    try {
      await _backend.recordError(
        reason: 'telemetry_error:$safeSource:${_errorCategory(error)}',
        fatal: fatal,
      );
    } catch (_) {}
  }

  UsageTelemetryStatus _setStatus({
    required bool available,
    bool analyticsEnabled = false,
    bool crashReportsEnabled = false,
  }) {
    _status = UsageTelemetryStatus(
      available: available,
      analyticsEnabled: analyticsEnabled,
      crashReportsEnabled: crashReportsEnabled,
    );
    return _status;
  }

  Future<UsageTelemetryStatus> _queueSettings(
    Future<UsageTelemetryStatus> Function() operation,
  ) {
    final result = Completer<UsageTelemetryStatus>();
    _settingsTail = _settingsTail
        .then((_) async {
          try {
            result.complete(await operation());
          } catch (error, stackTrace) {
            result.completeError(error, stackTrace);
          }
        })
        .catchError((Object _) {});
    return result.future;
  }

  static String _errorCategory(Object error) {
    if (error is TimeoutException) return 'timeout';
    if (error is Exception) return 'exception';
    if (error is Error) return 'runtime_error';
    return 'unknown';
  }
}

class _FirebaseUsageTelemetryBackend implements UsageTelemetryBackend {
  FirebaseAnalytics? _analytics;
  FirebaseCrashlytics? _crashlytics;

  @override
  Future<bool> initialize() async {
    // FlutterFire Analytics and Crashlytics do not provide a supported
    // Windows implementation. Report telemetry as unavailable instead of
    // invoking missing platform channels on desktop.
    if (Platform.isWindows) return false;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      _analytics = FirebaseAnalytics.instance;
      _crashlytics = FirebaseCrashlytics.instance;
      return true;
    } catch (_) {
      _analytics = null;
      _crashlytics = null;
      return false;
    }
  }

  FirebaseAnalytics get _a => _analytics!;
  FirebaseCrashlytics get _c => _crashlytics!;

  @override
  Future<void> setConsent({required bool analytics}) => _a.setConsent(
    adStorageConsentGranted: false,
    adUserDataConsentGranted: false,
    adPersonalizationSignalsConsentGranted: false,
    analyticsStorageConsentGranted: analytics,
    functionalityStorageConsentGranted: false,
    personalizationStorageConsentGranted: false,
    securityStorageConsentGranted: false,
  );

  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) =>
      _a.setAnalyticsCollectionEnabled(enabled);

  @override
  Future<void> resetAnalyticsData() => _a.resetAnalyticsData();

  @override
  Future<void> deleteUnsentCrashReports() => _c.deleteUnsentReports();

  @override
  Future<void> setCrashCollectionEnabled(bool enabled) =>
      _c.setCrashlyticsCollectionEnabled(enabled);

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) =>
      _a.logEvent(name: name, parameters: parameters);

  @override
  Future<void> recordError({required String reason, required bool fatal}) =>
      _c.recordError(
        const _SanitizedTelemetryException(),
        StackTrace.empty,
        reason: reason,
        fatal: fatal,
      );
}

class _SanitizedTelemetryException implements Exception {
  const _SanitizedTelemetryException();

  @override
  String toString() => 'Telemetry error';
}
