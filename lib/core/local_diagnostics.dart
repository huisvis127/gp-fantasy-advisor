import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  Future<void> recordError(String source, Object error) async {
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

  Future<String> exportText() async {
    final data = await snapshot();
    final counts = Map<String, dynamic>.from(data['counts'] as Map? ?? {});
    final lines = <String>[
      'GP Fantasy Advisor — diagnóstico local',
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
