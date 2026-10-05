import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/alert_settings.dart';

void main() {
  final deadline = DateTime(2026, 10, 10, 16);
  final now = DateTime(2026, 10, 9, 8);

  test(
    'relative reminders use chosen lead times and omit past occurrences',
    () {
      const config = AlertPreferences(leadHours: [24, 1]);
      expect(config.occurrences(deadline, now: now), [
        DateTime(2026, 10, 9, 16),
        DateTime(2026, 10, 10, 15),
      ]);
      expect(config.copyWith(leadHours: [3]).occurrences(deadline, now: now), [
        DateTime(2026, 10, 10, 13),
      ]);
    },
  );

  test('fixed time is placed before official deadline in local calendar', () {
    const config = AlertPreferences(
      mode: ReminderMode.localTime,
      hour: 9,
      minute: 30,
    );
    expect(config.occurrences(deadline, now: now), [
      DateTime(2026, 10, 10, 9, 30),
    ]);
    expect(config.occurrences(DateTime(2026, 10, 10, 8), now: now), [
      DateTime(2026, 10, 9, 9, 30),
    ]);
  });
}
