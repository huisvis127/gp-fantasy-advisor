import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/alert_service.dart';

void main() {
  test(
    'unpackaged Windows disables deadline reminders before plugin calls',
    () async {
      final service = AlertService(
        plugin: FlutterLocalNotificationsPlugin(),
        isWindows: () => true,
        hasWindowsPackageIdentity: () => false,
      );

      expect(service.canScheduleDeadlineAlerts, isFalse);
      expect(await service.requestPermission(), isFalse);
      await service.scheduleDeadline(
        deadline: DateTime(2027, 1, 1, 12),
        raceName: 'Test GP',
        occurrences: [DateTime(2027, 1, 1, 11)],
      );
      await service.cancelDeadlineAlerts();
    },
  );

  test('MSIX Windows and non-Windows builds allow deadline reminders', () {
    final msixService = AlertService(
      isWindows: () => true,
      hasWindowsPackageIdentity: () => true,
    );
    final mobileService = AlertService(
      isWindows: () => false,
      hasWindowsPackageIdentity: () => false,
    );

    expect(msixService.canScheduleDeadlineAlerts, isTrue);
    expect(mobileService.canScheduleDeadlineAlerts, isTrue);
  });

  test('missing Windows notification library fails closed', () {
    final service = AlertService(
      isWindows: () => true,
      hasWindowsPackageIdentity: () => throw ArgumentError('DLL unavailable'),
    );

    expect(service.canScheduleDeadlineAlerts, isFalse);
  });
}
