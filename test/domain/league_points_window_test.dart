import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/domain/league_points_window.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';

Race race(int round, DateTime date, {List<RaceSession> sessions = const []}) =>
    Race(
      season: 2026,
      round: round,
      raceName: 'GP $round',
      circuitId: 'circuit$round',
      circuitName: 'Circuit $round',
      country: 'Spain',
      date: date,
      sessions: sessions,
    );

void main() {
  final previous = race(4, DateTime(2026, 6, 7));
  final qualifyingSaturday = race(
    5,
    DateTime(2026, 6, 14),
    sessions: [RaceSession('Clasificación', DateTime(2026, 6, 13), null)],
  );

  test('keeps latest completed points until Thursday local midnight', () {
    expect(
      leagueDisplayGameDay(
        races: [qualifyingSaturday, previous],
        now: DateTime(2026, 6, 10, 23, 59),
        completedGameDays: {4},
      ),
      4,
    );
    expect(
      leagueDisplayGameDay(
        races: [previous, qualifyingSaturday],
        now: DateTime(2026, 6, 11),
        completedGameDays: {4},
      ),
      5,
    );
  });

  test('uses qualifying date even when its time is unknown', () {
    expect(
      leaguePointsCutoffForRace(qualifyingSaturday),
      DateTime(2026, 6, 11),
    );
  });

  test('without completed rounds shows the pending round before lock', () {
    expect(
      leagueDisplayGameDay(
        races: [qualifyingSaturday],
        now: DateTime(2026, 6, 10),
        completedGameDays: const {},
      ),
      5,
    );
  });

  test('season end retains the last completed round', () {
    expect(
      leagueDisplayGameDay(
        races: [previous],
        now: DateTime(2027, 1, 1),
        completedGameDays: {4},
      ),
      4,
    );
  });

  test('partial snapshots do not send the display back to an older round', () {
    expect(
      leagueDisplayGameDay(
        races: [
          race(1, DateTime(2026, 3, 1)),
          race(2, DateTime(2026, 4, 1)),
          race(3, DateTime(2026, 5, 1)),
        ],
        now: DateTime(2026, 4, 29),
        completedGameDays: {2},
      ),
      3,
    );
  });

  test('missing qualifying date assumes the day before a Sunday race', () {
    expect(
      leaguePointsCutoffForRace(race(6, DateTime(2026, 6, 21))),
      DateTime(2026, 6, 18),
    );
  });

  test('empty calendar returns null', () {
    expect(
      leagueDisplayGameDay(
        races: const [],
        now: DateTime(2026, 6, 11),
        completedGameDays: const {},
      ),
      isNull,
    );
  });
}
