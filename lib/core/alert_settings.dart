import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'alert_service.dart';
import 'app_providers.dart';
import 'local_diagnostics.dart';
import '../domain/models/prediction.dart';

enum ReminderMode { beforeDeadline, localTime }

class AlertPreferences {
  const AlertPreferences({
    this.enabled = false,
    this.mode = ReminderMode.beforeDeadline,
    this.leadHours = const [24, 1],
    this.hour = 9,
    this.minute = 0,
  });

  final bool enabled;
  final ReminderMode mode;
  final List<int> leadHours;
  final int hour;
  final int minute;

  AlertPreferences copyWith({
    bool? enabled,
    ReminderMode? mode,
    List<int>? leadHours,
    int? hour,
    int? minute,
  }) => AlertPreferences(
    enabled: enabled ?? this.enabled,
    mode: mode ?? this.mode,
    leadHours: leadHours ?? this.leadHours,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
  );

  List<DateTime> occurrences(DateTime deadline, {DateTime? now}) {
    final localDeadline = deadline.toLocal();
    final current = (now ?? DateTime.now()).toLocal();
    if (mode == ReminderMode.localTime) {
      var when = DateTime(
        localDeadline.year,
        localDeadline.month,
        localDeadline.day,
        hour,
        minute,
      );
      if (!when.isBefore(localDeadline)) {
        when = DateTime(
          localDeadline.year,
          localDeadline.month,
          localDeadline.day - 1,
          hour,
          minute,
        );
      }
      return when.isAfter(current) ? [when] : const [];
    }
    final sorted = [...leadHours]..sort((a, b) => b.compareTo(a));
    return sorted
        .map((hours) => localDeadline.subtract(Duration(hours: hours)))
        .where((when) => when.isAfter(current))
        .toList();
  }
}

final alertServiceProvider = Provider<AlertService>((ref) => AlertService());

final alertSettingsProvider =
    AsyncNotifierProvider<AlertSettingsNotifier, AlertPreferences>(
      AlertSettingsNotifier.new,
    );

class AlertSettingsNotifier extends AsyncNotifier<AlertPreferences> {
  static const _enabledKey = 'deadline_alerts_enabled';
  static const _modeKey = 'deadline_alert_mode';
  static const _leadsKey = 'deadline_alert_lead_hours';
  static const _hourKey = 'deadline_alert_hour';
  static const _minuteKey = 'deadline_alert_minute';

  @override
  Future<AlertPreferences> build() async {
    final prefs = await SharedPreferences.getInstance();
    var config = AlertPreferences(
      enabled: prefs.getBool(_enabledKey) ?? false,
      mode: ReminderMode.values.firstWhere(
        (mode) => mode.name == prefs.getString(_modeKey),
        orElse: () => ReminderMode.beforeDeadline,
      ),
      leadHours:
          prefs.getStringList(_leadsKey)?.map(int.parse).toList() ??
          const [24, 1],
      hour: prefs.getInt(_hourKey) ?? 9,
      minute: prefs.getInt(_minuteKey) ?? 0,
    );
    if (config.enabled) {
      if (ref.read(alertServiceProvider).canScheduleDeadlineAlerts) {
        await _scheduleCurrentDeadline(config);
      } else {
        config = config.copyWith(enabled: false);
        await prefs.setBool(_enabledKey, false);
      }
    }
    return config;
  }

  Future<bool> setEnabled(bool enabled) async {
    final current = state.valueOrNull ?? await future;
    final updated = current.copyWith(enabled: enabled);
    try {
      if (enabled) {
        final granted = await ref
            .read(alertServiceProvider)
            .requestPermission();
        if (!granted) return false;
        await _scheduleCurrentDeadline(updated);
      } else {
        await ref.read(alertServiceProvider).cancelDeadlineAlerts();
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, enabled);
      state = AsyncData(updated);
      return true;
    } catch (error) {
      await ref.read(localDiagnosticsProvider).recordError('reminders', error);
      return false;
    }
  }

  Future<void> updatePreferences(AlertPreferences config) async {
    final wasEnabled = (state.valueOrNull ?? await future).enabled;
    final updated = config.copyWith(enabled: wasEnabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modeKey, updated.mode.name);
    await prefs.setStringList(
      _leadsKey,
      updated.leadHours.map((e) => '$e').toList(),
    );
    await prefs.setInt(_hourKey, updated.hour);
    await prefs.setInt(_minuteKey, updated.minute);
    state = AsyncData(updated);
    if (updated.enabled) await _scheduleCurrentDeadline(updated);
  }

  Future<void> refreshSchedule() async {
    final config = state.valueOrNull ?? await future;
    if (config.enabled) await _scheduleCurrentDeadline(config);
  }

  Future<void> _scheduleCurrentDeadline(AlertPreferences config) async {
    try {
      final snapshot = await ref.read(liveFantasyProvider.future);
      final deadline = snapshot.deadline;
      if (deadline == null) return;
      await ref
          .read(alertServiceProvider)
          .scheduleDeadline(
            deadline: deadline,
            raceName: snapshot.meetingName,
            occurrences: config.occurrences(deadline),
          );
    } catch (error) {
      await ref.read(localDiagnosticsProvider).recordError('reminders', error);
      rethrow;
    }
  }

  Future<void> notifyIfRecommendationChanged(
    List<AssetPrediction> predictions,
    String stage,
  ) async {
    final enabled = (state.valueOrNull ?? await future).enabled;
    if (!enabled || predictions.isEmpty) return;
    final sorted = [...predictions]
      ..sort((a, b) => b.expectedPoints.compareTo(a.expectedPoints));
    final topId = sorted.first.assetId;
    final preferences = await SharedPreferences.getInstance();
    final previousId = preferences.getString('last_recommended_driver');
    final previousStage = preferences.getString('last_recommendation_stage');
    await preferences.setString('last_recommended_driver', topId);
    await preferences.setString('last_recommendation_stage', stage);
    if (previousId == null || previousId == topId || previousStage == stage) {
      return;
    }
    await ref
        .read(alertServiceProvider)
        .showRecommendationChanged(
          driverName: topId.replaceAll('_', ' '),
          stage: stage,
        );
  }
}
