import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/circuit_lap_provider.dart';
import 'package:gp_fantasy_advisor/data/sources/openf1_api.dart';
import 'package:gp_fantasy_advisor/domain/lap_ghosts.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';

final _start = DateTime.utc(2025, 9, 6, 15);

/// Vuelta circular de radio 1000 recorrida a velocidad constante, con
/// 4 muestras por segundo como OpenF1 `location`.
List<Map<String, dynamic>> circleLap(double seconds, {double offset = 0}) => [
  for (var i = 0; i <= (seconds * 4).round(); i++)
    () {
      final t = i / 4;
      final angle = 2 * math.pi * t / seconds + offset;
      return {
        'date': _start
            .add(Duration(microseconds: (t * 1e6).round()))
            .toIso8601String(),
        'x': 1000 * math.cos(angle),
        'y': 1000 * math.sin(angle),
      };
    }(),
];

Map<String, dynamic> lap(
  int driver,
  int number,
  double? seconds, {
  bool pitOut = false,
}) => {
  'driver_number': driver,
  'lap_number': number,
  'lap_duration': seconds,
  'date_start': _start.add(Duration(minutes: number)).toIso8601String(),
  'is_pit_out_lap': pitOut,
};

class _FakeOpenF1 extends OpenF1Api {
  _FakeOpenF1(this.sessions, this.laps)
    : super(Dio(), baseUrl: 'https://openf1.test');

  final Map<int, List<Map<String, dynamic>>> sessions;
  final Map<int, List<Map<String, dynamic>>> laps;
  final requestedYears = <int>[];

  @override
  Future<List<Map<String, dynamic>>> getSessions({
    required int year,
    String? countryName,
  }) async {
    requestedYears.add(year);
    return sessions[year] ?? const [];
  }

  @override
  Future<List<Map<String, dynamic>>> getLaps(int sessionKey) async =>
      laps[sessionKey] ?? const [];

  @override
  Future<List<Map<String, dynamic>>> getSessionDrivers(int sessionKey) async =>
      [
        {
          'driver_number': 1,
          'full_name': 'Max Verstappen',
          'name_acronym': 'VER',
          'team_name': 'Red Bull Racing',
        },
        {
          'driver_number': 4,
          'full_name': 'Lando Norris',
          'name_acronym': 'NOR',
          'team_name': 'McLaren',
        },
      ];
}

Map<String, dynamic> session(
  int key,
  String name,
  DateTime start, {
  int circuit = 39,
}) => {
  'session_key': key,
  'session_name': name,
  'circuit_key': circuit,
  'date_start': start.toIso8601String(),
  'date_end': start.add(const Duration(hours: 1)).toIso8601String(),
};

final _race = Race(
  season: 2026,
  round: 16,
  raceName: 'Italian Grand Prix',
  circuitId: 'monza',
  circuitName: 'Monza',
  country: 'Italy',
  date: DateTime.utc(2026, 9, 6, 13),
);

void main() {
  group('best laps', () {
    test('fastest valid lap per driver, sorted, ignoring pit-out laps', () {
      final best = bestLapsBySpeed([
        lap(1, 1, 82.1),
        lap(1, 2, 80.5),
        lap(4, 3, 79.9, pitOut: true),
        lap(4, 4, 80.2),
        lap(16, 5, null),
        lap(16, 6, 12),
      ]);
      expect([for (final b in best) b.driverNumber], [4, 1]);
      expect(best.first.seconds, 80.2);
      expect(best.last.lapNumber, 2);
    });
  });

  group('lap trace', () {
    test('interpolates position and progress through the lap', () {
      final trace = LapTrace.fromLocation(
        circleLap(80),
        lapStart: _start,
        lapSeconds: 80,
      )!;
      final (x, y) = trace.positionAt(20);
      expect(x, closeTo(0, 5));
      expect(y, closeTo(1000, 5));
      expect(trace.progressAt(40), closeTo(.5, .01));
      expect(trace.timeAtProgress(.75), closeTo(60, .3));
    });

    test('ignores (0, 0) rows and needs enough points', () {
      final rows = [
        ...circleLap(80),
        {'date': _start.toIso8601String(), 'x': 0, 'y': 0},
      ];
      expect(
        LapTrace.fromLocation(
          rows,
          lapStart: _start,
          lapSeconds: 80,
        )!.points.any((p) => p.x == 0 && p.y == 0),
        isFalse,
      );
      expect(
        LapTrace.fromLocation(
          circleLap(80).take(10).toList(),
          lapStart: _start,
          lapSeconds: 80,
        ),
        isNull,
      );
    });

    test('live gap grows through the lap and ends at the real difference', () {
      final lead = LapTrace.fromLocation(
        circleLap(80),
        lapStart: _start,
        lapSeconds: 80,
      )!;
      final back = LapTrace.fromLocation(
        circleLap(80.4),
        lapStart: _start,
        lapSeconds: 80.4,
      )!;
      // A mitad de vuelta, la mitad de la diferencia (±1 muestra de 0,25 s).
      expect(liveGap(lead, back, 40), closeTo(.2, .1));
      expect(liveGap(lead, back, 80), closeTo(.4, 1e-9));
    });

    test('lap time format', () {
      expect(formatLapTime(80.123), '1:20.123');
      expect(formatLapTime(65.5), '1:05.500');
    });
  });

  group('session choice', () {
    final now = DateTime.utc(2026, 9, 7);

    test('prefers the GP qualifying over practice', () {
      final api = _FakeOpenF1(
        {
          2026: [
            session(10, 'Practice 3', DateTime.utc(2026, 9, 5, 10)),
            session(11, 'Qualifying', DateTime.utc(2026, 9, 5, 14)),
            session(12, 'Race', DateTime.utc(2026, 9, 6, 13)),
          ],
        },
        {
          10: [lap(1, 1, 81), lap(4, 2, 81.2)],
          11: [lap(1, 1, 79.5), lap(4, 2, 79.4)],
        },
      );
      return loadCircuitLapSession(api: api, race: _race, now: now).then((s) {
        expect(s!.sessionKey, 11);
        expect(s.isPreviousYear, isFalse);
        expect(s.drivers.first.acronym, 'NOR');
        expect(api.requestedYears, [2026]);
      });
    });

    test('before the GP, uses last year qualifying at the same circuit', () {
      final api = _FakeOpenF1(
        {
          2026: [session(20, 'Practice 1', DateTime.utc(2026, 9, 4, 11))],
          2025: [
            session(
              30,
              'Qualifying',
              DateTime.utc(2025, 5, 17, 14),
              circuit: 6,
            ),
            session(31, 'Qualifying', DateTime.utc(2025, 9, 6, 14)),
          ],
        },
        {
          31: [lap(1, 1, 78.8), lap(4, 2, 78.9)],
        },
      );
      return loadCircuitLapSession(
        api: api,
        race: _race,
        now: DateTime.utc(2026, 9, 1),
      ).then((s) {
        expect(s!.sessionKey, 31);
        expect(s.year, 2025);
        expect(s.isPreviousYear, isTrue);
      });
    });

    test('no comparison without two drivers with laps', () {
      final api = _FakeOpenF1(
        {
          2026: [session(11, 'Qualifying', DateTime.utc(2026, 9, 5, 14))],
        },
        {
          11: [lap(1, 1, 79.5)],
        },
      );
      return loadCircuitLapSession(
        api: api,
        race: _race,
        now: now,
      ).then((s) => expect(s, isNull));
    });
  });
}
