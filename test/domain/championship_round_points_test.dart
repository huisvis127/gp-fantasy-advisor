import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/domain/models/championship_round_points.dart';
import 'package:gp_fantasy_advisor/domain/models/race_result.dart';

void main() {
  test(
    'combines race and sprint points by driver and constructor per round',
    () {
      final race = [
        _result(round: 1, driver: 'driver-a', team: 'team-a', points: 25),
        _result(round: 1, driver: 'driver-b', team: 'team-a', points: 18),
        _result(round: 2, driver: 'driver-a', team: 'team-b', points: 15),
      ];
      final sprint = [
        _result(round: 1, driver: 'driver-a', team: 'team-a', points: 8),
      ];

      final rounds = ChampionshipRoundPoints.fromResults(
        [1, 2, 3],
        race,
        sprint,
      );

      expect(rounds, hasLength(3));
      expect(rounds[0].drivers, {'driver-a': 33, 'driver-b': 18});
      expect(rounds[0].constructors, {'team-a': 51});
      expect(rounds[1].drivers, {'driver-a': 15});
      expect(rounds[2].drivers, isEmpty);
    },
  );
}

RaceResult _result({
  required int round,
  required String driver,
  required String team,
  required double points,
}) => RaceResult(
  season: 2026,
  round: round,
  driverId: driver,
  constructorId: team,
  gridPosition: 1,
  finishPosition: 1,
  status: 'Finished',
  points: points,
);
