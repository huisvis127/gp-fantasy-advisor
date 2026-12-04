import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sources/openf1_api.dart';
import '../domain/lap_ghosts.dart';
import '../domain/models/race.dart';
import 'providers.dart';

/// Piloto con mejor vuelta en la sesión de referencia.
class LapDriver {
  const LapDriver({
    required this.lap,
    required this.name,
    required this.acronym,
    required this.teamName,
  });

  final BestLap lap;
  final String name;
  final String acronym;
  final String teamName;
}

/// Sesión de la que salen el trazado y las vueltas comparadas.
class CircuitLapSession {
  const CircuitLapSession({
    required this.sessionKey,
    required this.sessionName,
    required this.year,
    required this.isPreviousYear,
    required this.drivers,
  });

  final int sessionKey;
  final String sessionName;
  final int year;

  /// true cuando el GP aún no tiene sesiones y se usa la clasificación del
  /// año anterior en el mismo circuito.
  final bool isPreviousYear;

  /// De la vuelta más rápida a la más lenta.
  final List<LapDriver> drivers;
}

const _sessionPreference = [
  'Qualifying',
  'Sprint Qualifying',
  'Sprint Shootout',
  'Practice 3',
  'Practice 2',
  'Practice 1',
];

const _countryNames = {
  'UK': 'United Kingdom',
  'USA': 'United States',
  'UAE': 'United Arab Emirates',
};

/// Busca la mejor sesión terminada del GP; si no hay, la clasificación del
/// año anterior en el mismo circuito. Null si no hay al menos dos pilotos
/// con vuelta válida: no se inventa una comparación.
Future<CircuitLapSession?> loadCircuitLapSession({
  required OpenF1Api api,
  required Race race,
  required DateTime now,
}) async {
  final country = _countryNames[race.country] ?? race.country;
  final sessions = await api.getSessions(
    year: race.season,
    countryName: country,
  );
  final windowStart = race.date.subtract(const Duration(days: 5));
  final windowEnd = race.date.add(const Duration(days: 1));
  final weekend = sessions.where((s) {
    final start = DateTime.tryParse('${s['date_start'] ?? ''}');
    return start != null &&
        !start.isBefore(windowStart) &&
        !start.isAfter(windowEnd);
  }).toList();

  bool ended(Map<String, dynamic> s) {
    final end = DateTime.tryParse('${s['date_end'] ?? ''}');
    return end != null && end.isBefore(now);
  }

  final candidates = [
    for (final name in _sessionPreference)
      ...weekend.where((s) => s['session_name'] == name && ended(s)),
  ];
  for (final session in candidates) {
    final loaded = await _load(api, session, race.season, false);
    if (loaded != null) return loaded;
  }

  final circuitKey = weekend
      .map((s) => s['circuit_key'])
      .firstWhere((k) => k != null, orElse: () => null);
  if (circuitKey == null) return null;
  final previous = await api.getSessions(year: race.season - 1);
  final reference =
      previous
          .where(
            (s) =>
                '${s['circuit_key']}' == '$circuitKey' &&
                s['session_name'] == 'Qualifying' &&
                ended(s),
          )
          .toList()
        ..sort((a, b) => '${b['date_start']}'.compareTo('${a['date_start']}'));
  if (reference.isEmpty) return null;
  return _load(api, reference.first, race.season - 1, true);
}

Future<CircuitLapSession?> _load(
  OpenF1Api api,
  Map<String, dynamic> session,
  int year,
  bool isPreviousYear,
) async {
  final key = int.tryParse('${session['session_key']}');
  if (key == null) return null;
  final best = bestLapsBySpeed(await api.getLaps(key));
  if (best.length < 2) return null;
  final drivers = {
    for (final d in await api.getSessionDrivers(key))
      if (int.tryParse('${d['driver_number']}') case final n?) n: d,
  };
  return CircuitLapSession(
    sessionKey: key,
    sessionName: '${session['session_name']}',
    year: year,
    isPreviousYear: isPreviousYear,
    drivers: [
      for (final lap in best)
        LapDriver(
          lap: lap,
          name:
              '${drivers[lap.driverNumber]?['full_name'] ?? '#${lap.driverNumber}'}',
          acronym:
              '${drivers[lap.driverNumber]?['name_acronym'] ?? lap.driverNumber}',
          teamName: '${drivers[lap.driverNumber]?['team_name'] ?? ''}',
        ),
    ],
  );
}

final circuitLapSessionProvider =
    FutureProvider.family<CircuitLapSession?, Race>((ref, race) {
      return loadCircuitLapSession(
        api: ref.watch(openF1ApiProvider),
        race: race,
        now: DateTime.now(),
      );
    });

/// Recorrido real de la mejor vuelta de un piloto.
final lapTraceProvider =
    FutureProvider.family<LapTrace?, ({int sessionKey, BestLap lap})>((
      ref,
      request,
    ) async {
      final lap = request.lap;
      final rows = await ref
          .watch(openF1ApiProvider)
          .getLocation(
            sessionKey: request.sessionKey,
            driverNumber: lap.driverNumber,
            from: lap.start.subtract(const Duration(milliseconds: 500)),
            to: lap.start.add(
              Duration(milliseconds: (lap.seconds * 1000).round() + 500),
            ),
          );
      return LapTrace.fromLocation(
        rows,
        lapStart: lap.start,
        lapSeconds: lap.seconds,
      );
    });
