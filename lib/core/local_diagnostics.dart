import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'usage_telemetry.dart';

final localDiagnosticsProvider = Provider<LocalDiagnostics>(
  (ref) => LocalDiagnostics(),
);
final localDiagnosticsEnabledProvider =
    AsyncNotifierProvider<LocalDiagnosticsEnabledNotifier, bool>(
      LocalDiagnosticsEnabledNotifier.new,
    );
final localDiagnosticsRevisionProvider = StateProvider<int>((ref) => 0);

class LocalDiagnosticsEnabledNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.read(localDiagnosticsProvider).enabled;

  Future<void> setEnabled(bool enabled) async {
    await ref.read(localDiagnosticsProvider).setEnabled(enabled);
    state = AsyncData(enabled);
  }
}

class LocalDiagnostics {
  LocalDiagnostics({this.telemetry});

  final UsageTelemetry? telemetry;
  static const _enabledKey = 'local_diagnostics_enabled';
  static const _dataKey = 'local_diagnostics_data_v1';
  static const maxErrors = 20;
  Future<void> _mutationTail = Future<void>.value();

  Future<bool> get enabled async =>
      (await SharedPreferences.getInstance()).getBool(_enabledKey) ?? false;

  Future<void> setEnabled(bool value) async {
    await _mutate(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, value);
      if (!value) await prefs.remove(_dataKey);
    });
  }

  Future<Map<String, dynamic>> read() async {
    await _mutationTail;
    return _readUnlocked();
  }

  Future<Map<String, dynamic>> _readUnlocked() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_dataKey);
    if (raw == null) return {'counts': <String, int>{}, 'errors': <dynamic>[]};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {'counts': <String, int>{}, 'errors': <dynamic>[]};
    }
  }

  Future<Map<String, dynamic>> snapshot() async {
    final data = await read();
    _flushActive(data);
    return data;
  }

  Future<void> recordTab(String tabId) async {
    await telemetry?.recordScreen(tabId);
    await _mutate(() => _recordTabUnlocked(tabId));
  }

  Future<void> startSession(String initialTab) async {
    await _mutate(() async {
      if (!await _isEnabled()) return;
      final data = await _readUnlocked();
      data.remove('activeTab');
      data.remove('activeTabStartedAt');
      await _write(data);
      await _recordTabUnlocked(initialTab);
    });
  }

  Future<void> pauseActiveTab() async {
    await _mutate(() async {
      if (!await _isEnabled()) return;
      final data = await _readUnlocked();
      _flushActive(data);
      data.remove('activeTab');
      data.remove('activeTabStartedAt');
      await _write(data);
    });
  }

  Future<void> resumeLastTab() async {
    await _mutate(() async {
      if (!await _isEnabled()) return;
      final data = await _readUnlocked();
      final tab = data['lastTab'];
      if (tab is! String || tab.isEmpty || data['activeTab'] != null) return;
      data['activeTab'] = tab;
      data['activeTabStartedAt'] = DateTime.now().toIso8601String();
      await _write(data);
    });
  }

  Future<void> recordError(
    String source,
    Object error, {
    bool fatal = false,
  }) async {
    await telemetry?.recordError(source, error, fatal: fatal);
    await _mutate(() async {
      if (!await _isEnabled()) return;
      final data = await _readUnlocked();
      final errors = List<dynamic>.from(data['errors'] as List? ?? []);
      final safeSource = source.replaceAll(RegExp(r'[^a-zA-Z0-9 _-]'), '');
      errors.add({
        'source': safeSource.substring(
          0,
          safeSource.length.clamp(0, 40).toInt(),
        ),
        'at': DateTime.now().toIso8601String(),
        'message': _safeErrorLabel(error),
      });
      data['errors'] = errors.length > maxErrors
          ? errors.sublist(errors.length - maxErrors)
          : errors;
      await _write(data);
    });
  }

  /// Capture only allowlisted stages and numeric coverage, never the session,
  /// raw API error, manager IDs or roster contents from the bridge payload.
  Future<void> recordFantasyCaptureFailure(Map<dynamic, dynamic> message) =>
      recordError('f1-capture', _FantasyCaptureFailure(message));

  /// Successful and partial operations are useful evidence too. Only numeric,
  /// allowlisted metadata is stored locally; this never uploads a payload.
  Future<void> recordDataStatus(String source, Map<String, int> counts) async {
    const sources = {'openf1', 'f1-capture', 'sync'};
    const fields = {
      'season',
      'round',
      'sessions',
      'drivers',
      'partial',
      'expectedTeams',
      'currentTeams',
      'completedTeams',
      'standingsTeams',
      'retainedTeams',
      'durationMs',
      'httpStatus',
    };
    if (!sources.contains(source)) return;
    await _mutate(() async {
      if (!await _isEnabled()) return;
      final data = await _readUnlocked();
      final statuses = List<dynamic>.from(data['dataStatus'] as List? ?? []);
      statuses.add({
        'source': source,
        'at': DateTime.now().toIso8601String(),
        'counts': {
          for (final entry in counts.entries)
            if (fields.contains(entry.key))
              entry.key: entry.value.clamp(0, 1000000),
        },
      });
      data['dataStatus'] = statuses.length > maxErrors
          ? statuses.sublist(statuses.length - maxErrors)
          : statuses;
      await _write(data);
    });
  }

  Future<String> exportText() async {
    final data = await snapshot();
    Map<dynamic, dynamic>? buildInfo;
    try {
      buildInfo = await const MethodChannel(
        'gpfantasyadvisor/build_info',
      ).invokeMapMethod<dynamic, dynamic>('read');
    } on MissingPluginException {
      // Windows and test runners do not have the Android package manager.
    } on PlatformException {
      // Diagnostics must remain exportable even if platform metadata fails.
    }
    final counts = Map<String, dynamic>.from(data['counts'] as Map? ?? {});
    final lines = <String>[
      'Polewise car — diagnóstico local',
      if (buildInfo != null)
        'Versión instalada: ${buildInfo['version']} (${buildInfo['code']}) · ${buildInfo['package']}',
      'Se guarda solo en este dispositivo. No se envía a ningún servidor.',
      '',
      'Pestañas abiertas:',
      if (counts.isEmpty)
        'Sin datos registrados.'
      else ...[
        ...counts.entries.map((e) => '- ${e.key}: ${e.value} aperturas'),
        ...Map<String, dynamic>.from(data['seconds'] as Map? ?? {}).entries.map(
          (e) => '- ${e.key}: ${_formatDuration((e.value as num).toInt())}',
        ),
      ],
      if (data['lastTabAt'] != null)
        'Última pestaña: ${data['lastTab']} (${data['lastTabAt']})',
      '',
      'Estado de datos:',
      for (final item in (data['dataStatus'] as List? ?? []))
        '- ${item['at']} [${item['source']}] ${item['counts']}',
      '',
      'Errores recientes:',
      if ((data['errors'] as List? ?? []).isEmpty)
        'Sin errores guardados.'
      else
        ...((data['errors'] as List).map(
          (item) => '- ${item['at']} [${item['source']}] ${item['message']}',
        )),
    ];
    return lines.join('\n');
  }

  Future<void> clear() async {
    await _mutate(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_dataKey);
    });
  }

  Future<void> _recordTabUnlocked(String tabId) async {
    if (!await _isEnabled()) return;
    final data = await _readUnlocked();
    _flushActive(data);
    final counts = Map<String, dynamic>.from(data['counts'] as Map? ?? {});
    counts[tabId] = ((counts[tabId] as num?)?.toInt() ?? 0) + 1;
    data['counts'] = counts;
    data['lastTab'] = tabId;
    data['activeTab'] = tabId;
    data['activeTabStartedAt'] = DateTime.now().toIso8601String();
    data['lastTabAt'] = data['activeTabStartedAt'];
    await _write(data);
  }

  Future<bool> _isEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_enabledKey) ?? false;

  Future<T> _mutate<T>(Future<T> Function() operation) {
    final result = Completer<T>();
    _mutationTail = _mutationTail
        .then<void>((_) async {
          try {
            result.complete(await operation());
          } catch (error, stackTrace) {
            result.completeError(error, stackTrace);
          }
        })
        .catchError((Object _) {});
    return result.future;
  }

  Future<void> _write(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dataKey, jsonEncode(data));
  }

  static void _flushActive(Map<String, dynamic> data) {
    final tab = data['activeTab'];
    final rawStart = data['activeTabStartedAt'];
    final started = rawStart is String ? DateTime.tryParse(rawStart) : null;
    if (tab is! String || started == null) return;
    final elapsed = DateTime.now()
        .difference(started)
        .inSeconds
        .clamp(0, 86400);
    final seconds = Map<String, dynamic>.from(data['seconds'] as Map? ?? {});
    seconds[tab] = ((seconds[tab] as num?)?.toInt() ?? 0) + elapsed;
    data['seconds'] = seconds;
  }

  static String _formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final minutes = seconds ~/ 60;
    return minutes < 60 ? '${minutes}m' : '${minutes ~/ 60}h ${minutes % 60}m';
  }

  static String _safeErrorLabel(Object error) {
    if (error is _FantasyCaptureFailure) return error.label;
    final raw = error.toString().toLowerCase();
    final type = error.runtimeType.toString();
    final httpStatus = RegExp(
      r'\b(?:status(?:code)?\s*[:=]?\s*|http\s+)([1-5]\d\d)\b',
    ).firstMatch(raw)?.group(1);
    if (httpStatus != null) return '$type · HTTP $httpStatus';
    if (raw.contains('timeout') || raw.contains('timed out')) {
      return '$type · timeout';
    }
    if (raw.contains('socket') || raw.contains('network')) {
      return '$type · network';
    }
    if (raw.contains('permission')) return '$type · permission';
    return type.substring(0, type.length.clamp(0, 80).toInt());
  }
}

class _FantasyCaptureFailure {
  _FantasyCaptureFailure(Map<dynamic, dynamic> message) {
    const stages = {
      'session',
      'schedule',
      'teams',
      'leagues',
      'league',
      'completed-teams',
    };
    final stage = stages.contains(message['errorStage'])
        ? message['errorStage']
        : 'unknown';
    final root = message['leagueCaptureCoverage'];
    final values = root is Map
        ? root.values.whereType<Map>().take(20)
        : <Map>[];
    final totals = <String, int>{};
    void add(String key, dynamic value) {
      final count = value is num
          ? value.toInt()
          : int.tryParse(value?.toString() ?? '');
      if (count != null && count >= 0) {
        totals[key] = (totals[key] ?? 0) + count.clamp(0, 10000);
      }
    }

    for (final coverage in values) {
      for (final key in [
        'expectedTeams',
        'currentTeams',
        'completedTeams',
        'completedGameDay',
        'unrecognizedTeams',
      ]) {
        add(key, coverage[key]);
      }
      final failures = coverage['failures'];
      if (failures is Map) {
        for (final bucket in ['current', 'completed']) {
          final counts = failures[bucket];
          if (counts is Map) {
            for (final key in [
              'request_failed',
              'empty_roster',
              'partial_roster',
            ]) {
              add('$bucket.$key', counts[key]);
            }
          }
        }
      }
    }
    label =
        'etapa=$stage${totals.entries.map((entry) => '; ${entry.key}=${entry.value}').join()}';
  }
  late final String label;
}
