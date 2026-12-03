import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';
import 'package:gp_fantasy_advisor/ui/screens/home/home_screen.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets(
    'shows practice, qualifying and sprint times with pending hours',
    (tester) async {
      final day = DateTime(2026, 11, 1);
      final race = Race(
        season: 2026,
        round: 1,
        raceName: 'GP',
        circuitId: 'c',
        circuitName: 'Circuit',
        country: 'Country',
        date: day,
        sessions: [
          RaceSession('Entrenamiento 1', day, DateTime(2026, 11, 1, 10)),
          RaceSession('Clasificación sprint', day, DateTime(2026, 11, 1, 14)),
          RaceSession('Sprint', day, null),
          RaceSession('Clasificación', day, DateTime(2026, 11, 1, 16)),
          RaceSession('Carrera', day, DateTime(2026, 11, 1, 18)),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: RaceWeekendSchedule(race: race)),
        ),
      );
      expect(find.text('Entrenamiento 1'), findsOneWidget);
      expect(find.text('Clasificación sprint'), findsOneWidget);
      expect(find.text('Sprint'), findsOneWidget);
      expect(find.text('Clasificación'), findsOneWidget);
      expect(find.textContaining('hora pendiente'), findsOneWidget);
      expect(find.text('Carrera'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
