import 'race_result.dart';

class ChampionshipRoundPoints {
  const ChampionshipRoundPoints({
    required this.round,
    required this.drivers,
    required this.constructors,
  });

  final int round;
  final Map<String, double> drivers;
  final Map<String, double> constructors;

  static List<ChampionshipRoundPoints> fromResults(
    Iterable<int> roundNumbers,
    Iterable<RaceResult> raceResults,
    Iterable<RaceResult> sprintResults,
  ) {
    final byRoundDrivers = <int, Map<String, double>>{};
    final byRoundConstructors = <int, Map<String, double>>{};
    for (final result in [...raceResults, ...sprintResults]) {
      byRoundDrivers
          .putIfAbsent(result.round, () => {})
          .update(
            result.driverId,
            (value) => value + result.points,
            ifAbsent: () => result.points,
          );
      byRoundConstructors
          .putIfAbsent(result.round, () => {})
          .update(
            result.constructorId,
            (value) => value + result.points,
            ifAbsent: () => result.points,
          );
    }
    return roundNumbers
        .map(
          (round) => ChampionshipRoundPoints(
            round: round,
            drivers: Map.unmodifiable(byRoundDrivers[round] ?? const {}),
            constructors: Map.unmodifiable(
              byRoundConstructors[round] ?? const {},
            ),
          ),
        )
        .toList();
  }
}
