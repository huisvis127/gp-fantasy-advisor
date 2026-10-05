import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models/championship_round_points.dart';
import '../domain/models/circuit_race_summary.dart';
import '../domain/models/race.dart';
import '../domain/models/race_result.dart';
import 'providers.dart';
import 'selected_gp.dart';

class CircuitCached<T> {
  const CircuitCached(this.value, {required this.isStale});

  final T value;
  final bool isStale;
}

typedef CircuitRaceKey = ({int season, int round});

Future<CircuitCached<T>> _fetchWithCache<T>({
  required String key,
  required Future<T> Function() fetch,
  required Object Function(T value) encode,
  required T Function(Object? value) decode,
}) async {
  final prefs = await SharedPreferences.getInstance();
  try {
    final value = await fetch();
    await prefs.setString(
      key,
      jsonEncode({
        'savedAt': DateTime.now().toIso8601String(),
        'value': encode(value),
      }),
    );
    return CircuitCached(value, isStale: false);
  } catch (_) {
    final cached = prefs.getString(key);
    if (cached == null) rethrow;
    try {
      final payload = jsonDecode(cached) as Map<String, dynamic>;
      return CircuitCached(decode(payload['value']), isStale: true);
    } catch (_) {
      rethrow;
    }
  }
}

/// The fresh and persisted calendars both retain published session times.
/// Offline reads are marked stale and this provider never changes the active GP.
final circuitCalendarProvider = FutureProvider<CircuitCached<List<Race>>>((
  ref,
) async {
  final api = ref.watch(jolpicaApiProvider);
  final season = ref.watch(selectedSeasonProvider);
  final repo = ref.watch(dataRepositoryProvider);
  try {
    final races = await api.getSeasonCalendar(season);
    races.sort((a, b) => a.round.compareTo(b.round));
    return CircuitCached(races, isStale: false);
  } catch (_) {
    final races = await repo.allRaces(season);
    if (races.isEmpty) rethrow;
    races.sort((a, b) => a.round.compareTo(b.round));
    return CircuitCached(races, isStale: true);
  }
});

final circuitWinnersProvider =
    FutureProvider.family<CircuitCached<List<CircuitRaceSummary>>, String>((
      ref,
      circuitId,
    ) {
      return _fetchWithCache(
        key: 'circuit.winners.v1.$circuitId',
        fetch: () => ref.watch(jolpicaApiProvider).getCircuitWinners(circuitId),
        encode: (winners) => winners
            .map(
              (winner) => {
                'season': winner.season,
                'round': winner.round,
                'raceName': winner.raceName,
                'date': winner.date.toIso8601String(),
                'driverId': winner.driverId,
                'constructorId': winner.constructorId,
              },
            )
            .toList(),
        decode: (raw) => (raw as List<dynamic>).map((item) {
          final row = item as Map<String, dynamic>;
          return CircuitRaceSummary(
            season: row['season'] as int,
            round: row['round'] as int,
            raceName: row['raceName'] as String,
            date: DateTime.parse(row['date'] as String),
            driverId: row['driverId'] as String,
            constructorId: row['constructorId'] as String,
          );
        }).toList(),
      );
    });

final championshipPointsProvider =
    FutureProvider<CircuitCached<List<ChampionshipRoundPoints>>>((ref) async {
      final season = ref.watch(selectedSeasonProvider);
      final api = ref.watch(jolpicaApiProvider);
      final races = await ref.watch(circuitCalendarProvider.future);
      return _fetchWithCache(
        key: 'circuit.championship.v1.$season',
        fetch: () async {
          final results = await api.getSeasonResults(season);
          final sprintResults = await api.getSeasonSprintResults(season);
          return ChampionshipRoundPoints.fromResults(
            races.value.map((race) => race.round),
            results,
            sprintResults,
          );
        },
        encode: (rounds) => rounds
            .map(
              (round) => {
                'round': round.round,
                'drivers': round.drivers,
                'constructors': round.constructors,
              },
            )
            .toList(),
        decode: (raw) => (raw as List<dynamic>).map((item) {
          final row = item as Map<String, dynamic>;
          final driverPoints = (row['drivers'] as Map<String, dynamic>).map(
            (id, points) => MapEntry(id, (points as num).toDouble()),
          );
          final constructorPoints =
              (row['constructors'] as Map<String, dynamic>).map(
                (id, points) => MapEntry(id, (points as num).toDouble()),
              );
          return ChampionshipRoundPoints(
            round: row['round'] as int,
            drivers: driverPoints,
            constructors: constructorPoints,
          );
        }).toList(),
      );
    });

final officialRaceResultsProvider =
    FutureProvider.family<CircuitCached<List<RaceResult>>, CircuitRaceKey>((
      ref,
      raceKey,
    ) {
      return _fetchWithCache(
        key: 'circuit.results.v1.${raceKey.season}.${raceKey.round}',
        fetch: () => ref
            .watch(jolpicaApiProvider)
            .getRaceResults(raceKey.season, raceKey.round),
        encode: (results) => results
            .map(
              (result) => {
                'season': result.season,
                'round': result.round,
                'driverId': result.driverId,
                'constructorId': result.constructorId,
                'gridPosition': result.gridPosition,
                'finishPosition': result.finishPosition,
                'status': result.status,
                'fastestLap': result.fastestLap,
                'points': result.points,
              },
            )
            .toList(),
        decode: (raw) => (raw as List<dynamic>).map((item) {
          final row = item as Map<String, dynamic>;
          return RaceResult(
            season: row['season'] as int,
            round: row['round'] as int,
            driverId: row['driverId'] as String,
            constructorId: row['constructorId'] as String,
            gridPosition: row['gridPosition'] as int,
            finishPosition: row['finishPosition'] as int?,
            status: row['status'] as String,
            fastestLap: row['fastestLap'] as bool? ?? false,
            points: (row['points'] as num?)?.toDouble() ?? 0,
          );
        }).toList(),
      );
    });
