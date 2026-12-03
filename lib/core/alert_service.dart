import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class AlertService {
  AlertService({
    FlutterLocalNotificationsPlugin? plugin,
    bool Function()? isWindows,
    bool Function()? hasWindowsPackageIdentity,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _isWindows = isWindows ?? (() => Platform.isWindows),
       _hasWindowsPackageIdentity =
           hasWindowsPackageIdentity ?? MsixUtils.hasPackageIdentity;

  final FlutterLocalNotificationsPlugin _plugin;
  final bool Function() _isWindows;
  final bool Function() _hasWindowsPackageIdentity;
  bool _initialized = false;

  /// Windows can replace and remove scheduled notifications only for an
  /// MSIX-installed app. Keep deadline alerts disabled for unpackaged builds
  /// so stale reminders cannot remain queued after the user changes settings.
  bool get canScheduleDeadlineAlerts {
    if (!_isWindows()) return true;
    try {
      return _hasWindowsPackageIdentity();
    } on Object {
      // Test runners and portable builds may not have the Windows plugin DLL.
      // Treat that as unavailable so a missing native library cannot crash UI.
      return false;
    }
  }

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_gp'),
      iOS: DarwinInitializationSettings(),
      windows: WindowsInitializationSettings(
        appName: 'Polewise car',
        appUserModelId: 'PolewiseCar.F1FantasyAdvisor',
        guid: '6bf5641c-ea86-41c4-9ca1-f5039f258019',
      ),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (!canScheduleDeadlineAlerts) return false;
    await initialize();
    // Windows exposes toast notification permission through system settings;
    // the plugin has no runtime permission prompt on that platform.
    if (_isWindows()) return true;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final androidGranted = await android?.requestNotificationsPermission();
    final iosGranted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    return androidGranted ?? iosGranted ?? true;
  }

  Future<void> scheduleDeadline({
    required DateTime deadline,
    required String raceName,
    required List<DateTime> occurrences,
  }) async {
    if (!canScheduleDeadlineAlerts) return;
    await initialize();
    await cancelDeadlineAlerts();
    final now = DateTime.now();
    final sorted = [...occurrences]..sort();
    for (var index = 0; index < sorted.length && index < 2; index++) {
      final when = sorted[index];
      if (!when.isAfter(now)) continue;
      final remaining = deadline.difference(when);
      final label = remaining.inHours >= 24
          ? 'Queda ${remaining.inDays} día${remaining.inDays == 1 ? '' : 's'}'
          : remaining.inMinutes >= 60
          ? 'Quedan ${remaining.inHours} horas'
          : 'Cierra pronto';
      await _plugin.zonedSchedule(
        id: index == 0 ? 7101 : 7102,
        title: '$label para cerrar tu equipo',
        body: '$raceName: revisa cambios, boost y chips antes del cierre.',
        scheduledDate: tz.TZDateTime.from(when, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'fantasy_deadlines',
            'Cierres de F1 Fantasy',
            channelDescription: 'Avisos antes del cierre de cada jornada',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'fantasy_deadline',
      );
    }
  }

  Future<void> showTestNotification() async {
    await initialize();
    await _plugin.show(
      id: 7104,
      title: 'Avisos activados',
      body: 'Las notificaciones de Polewise car funcionan en este dispositivo.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'fantasy_deadlines',
          'Cierres de F1 Fantasy',
          channelDescription: 'Avisos antes del cierre de cada jornada',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: 'notification_test',
    );
  }

  Future<void> cancelDeadlineAlerts() async {
    if (!canScheduleDeadlineAlerts) return;
    await _plugin.cancel(id: 7101);
    await _plugin.cancel(id: 7102);
  }

  Future<void> showRecommendationChanged({
    required String driverName,
    required String stage,
  }) async {
    await initialize();
    await _plugin.show(
      id: 7103,
      title: 'Ha cambiado el piloto recomendado',
      body: '$stage: $driverName es ahora la primera opción. Revisa tu plan.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'fantasy_strategy',
          'Cambios de estrategia',
          channelDescription: 'Avisos al cambiar una recomendación importante',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: 'strategy_changed',
    );
  }
}
