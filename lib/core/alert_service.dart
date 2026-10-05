import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class AlertService {
  AlertService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_gp'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await initialize();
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
      body:
          'Las notificaciones de GP Fantasy Advisor funcionan en este dispositivo.',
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
