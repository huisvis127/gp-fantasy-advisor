import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';

void main() {
  test('parses and orders published weekend sessions in device local time', () {
    final race = Race.fromJolpica({
      'season': '2026',
      'round': '1',
      'raceName': 'Example Grand Prix',
      'date': '2026-03-08',
      'time': '06:00:00Z',
      'Circuit': {
        'circuitId': 'example',
        'circuitName': 'Example Circuit',
        'Location': {'country': 'Example'},
      },
      'FirstPractice': {'date': '2026-03-06', 'time': '01:30:00Z'},
      'Qualifying': {'date': '2026-03-07', 'time': '06:00:00Z'},
      'Race': {'date': '2026-03-08', 'time': '06:00:00Z'},
    });

    expect(race.sessions.map((session) => session.name), [
      'Entrenamiento 1',
      'Clasificación',
      'Carrera',
    ]);
    expect(
      race.sessions.every((session) => session.localDateTime != null),
      isTrue,
    );
  });
}
