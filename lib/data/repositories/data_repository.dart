import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../../domain/engine/driver_context.dart';
import '../../domain/models/my_team.dart';
import '../../domain/models/fantasy_round_snapshot.dart';
import '../../domain/models/qualifying_result.dart';
import '../../domain/models/race.dart';
import '../../domain/models/race_result.dart';
import '../db/database.dart';
import '../sources/fantasy_api.dart';
import '../sources/jolpica_api.dart';
import '../sources/openf1_api.dart';
import 'sync_checkpoints.dart';

/// Informe de la última sincronización: qué se descargó y qué falló.
/// La UI lo muestra siempre (nada de fallos silenciosos).
class SyncReport {
  SyncReport();

  int racesSynced = 0;
  int resultsSynced = 0;
  int pricesSynced = 0;
  final List<String> errors = [];

  bool get isEmpty =>
      racesSynced == 0 && resultsSynced == 0 && pricesSynced == 0;
}

/// Puerta única entre la UI y los datos (sección 3 del plan). Política
/// stale-while-revalidate: se devuelve la caché al instante y se refresca
/// en segundo plano. La app debe funcionar 100% en modo lectura sin conexión
/// con los últimos datos cacheados.
class DataRepository {
  DataRepository({
    required AppDatabase db,
    required JolpicaApi jolpica,
    required OpenF1Api openF1,
    required FantasyApi fantasyApi,
    SyncCheckpoints? syncCheckpoints,
    this.archiveLoader,
    DateTime Function()? now,
  }) : _db = db,
       _jolpica = jolpica,
       _openF1 = openF1,
       _fantasyApi = fantasyApi,
       _syncCheckpoints = syncCheckpoints,
       _now = now ?? DateTime.now;

  final AppDatabase _db;
  final Future<String> Function()? archiveLoader;
  bool _archiveReady = false;

  Future<void> restoreArchive() async {
    if (_archiveReady || archiveLoader == null) return;
    if ((await _db.roster(2026, 23)).length != 33 ||
        (await _db.roster(2026, 1)).length != 33) {
      final snapshots = _fantasyApi.archive2026(await archiveLoader!());
      await _storeRounds(snapshots);
    }
    _archiveReady = true;
  }

  final JolpicaApi _jolpica;
  // ignore: unused_field
  final OpenF1Api _openF1;
  final FantasyApi _fantasyApi;
  final SyncCheckpoints? _syncCheckpoints;
  final DateTime Function() _now;

  /// Sincronización inicial (Fase 1, criterio de aceptación): calendario del
  /// año en curso, resultados de la temporada, 2 temporadas históricas y
  /// precios fantasy actuales. Se llama al abrir la app si hay red; los
  /// fallos individuales no deben interrumpir el resto de la sync.
  Future<SyncReport> syncAll({
    required int currentSeason,
    bool forceCurrent = true,
  }) async {
    final report = SyncReport();
    await _trySync(report, 'archivo 2026', restoreArchive);
    // Prioriza la temporada actual: el calendario visible no debe depender
    // de que terminen primero todas las descargas históricas.
    final seasonsToSync = [currentSeason, currentSeason - 1, currentSeason - 2];
    for (final season in seasonsToSync) {
      final historical = season < currentSeason;
      if ((historical || !forceCurrent) && _syncCheckpoints != null) {
        DateTime? last;
        try {
          last = await _syncCheckpoints.lastSuccessfulSeason(season);
        } catch (_) {
          // A cache optimization must never block the data sources.
        }
        // Una temporada pasada descargada completa después de terminar no
        // cambia: no se vuelve a pedir (Jolpica limita a ~500 peticiones por
        // hora). Si se guardó con la temporada aún en curso, se repasa una vez
        // al día; la actual, cada 5 minutos como mucho.
        final settled =
            historical && last != null && last.toUtc().year > season;
        if (last != null &&
            !_now().isBefore(last) &&
            (settled ||
                _now().difference(last) <
                    (historical
                        ? const Duration(days: 1)
                        : const Duration(minutes: 5))) &&
            (await _db.allRaces(season)).isNotEmpty &&
            (await _db.roundsWithResults(season)).isNotEmpty) {
          continue;
        }
      }
      final errorsBefore = report.errors.length;
      var complete = false;
      await _trySync(report, 'temporada $season', () async {
        complete = await _syncCalendarAndResults(season, report);
      });
      if (_syncCheckpoints != null &&
          complete &&
          report.errors.length == errorsBefore &&
          (await _db.allRaces(season)).isNotEmpty &&
          (await _db.roundsWithResults(season)).isNotEmpty) {
        try {
          await _syncCheckpoints.markSuccessfulSeason(season, _now());
        } catch (_) {
          // The next sync can download again if saving its checkpoint fails.
        }
      }
    }
    await _trySync(
      report,
      'precios fantasy',
      () => _syncPrices(currentSeason, report),
    );
    return report;
  }

  Future<void> _trySync(
    SyncReport report,
    String label,
    Future<void> Function() task,
  ) async {
    try {
      await task();
    } catch (e) {
      // Fallo de red o de un endpoint puntual: se mantiene la caché existente
      // y se informa a la UI a través del SyncReport.
      report.errors.add('$label: ${_shortError(e)}');
    }
  }

  String _shortError(Object e) {
    final text = e.toString();
    return text.length > 120 ? '${text.substring(0, 120)}…' : text;
  }

  Future<bool> _syncCalendarAndResults(int season, SyncReport report) async {
    var nonEmpty = true;
    await _trySync(report, 'calendario $season', () async {
      final calendar = await _jolpica.getSeasonCalendar(season);
      nonEmpty = nonEmpty && calendar.isNotEmpty;
      await _db.upsertRaces(calendar.map(_raceToCompanion).toList());
      report.racesSynced += calendar.length;
    });

    await _trySync(report, 'pilotos $season', () async {
      final drivers = await _jolpica.getDrivers(season);
      nonEmpty = nonEmpty && drivers.isNotEmpty;
      await _db.upsertDrivers(
        drivers
            .map(
              (d) => DriversCompanion.insert(
                id: d.id,
                code: d.code,
                givenName: d.givenName,
                familyName: d.familyName,
                constructorId: d.constructorId,
                number: Value(d.number),
              ),
            )
            .toList(),
      );
    });

    await _trySync(report, 'constructores $season', () async {
      final constructorsList = await _jolpica.getConstructors(season);
      nonEmpty = nonEmpty && constructorsList.isNotEmpty;
      await _db.upsertConstructors(
        constructorsList
            .map(
              (c) => ConstructorsCompanion.insert(
                id: c.id,
                name: c.name,
                nationality: c.nationality,
              ),
            )
            .toList(),
      );
    });

    // Descargas agrupadas y paginadas por temporada, en lugar de dos
    // peticiones independientes por cada ronda.
    var raceResults = <RaceResult>[];
    await _trySync(report, 'resultados $season', () async {
      raceResults = await _jolpica.getSeasonResults(season);
      nonEmpty = nonEmpty && raceResults.isNotEmpty;
      if (raceResults.isNotEmpty) {
        await _db.upsertResults(raceResults.map(_resultToCompanion).toList());
        report.resultsSynced += raceResults.length;
      }
    });

    await _trySync(report, 'clasificación $season', () async {
      final qualifying = await _jolpica.getSeasonQualifying(season);
      nonEmpty = nonEmpty && qualifying.isNotEmpty;
      if (qualifying.isNotEmpty) {
        await _db.upsertQualifying(qualifying.map(_qualiToCompanion).toList());
      }
    });

    // Jolpica no da el constructorId en /drivers.json. Se completa con el
    // resultado más reciente de cada piloto.
    final latestConstructorByDriver = <String, String>{};
    for (final result in raceResults) {
      latestConstructorByDriver[result.driverId] = result.constructorId;
    }

    if (latestConstructorByDriver.isNotEmpty) {
      await _db.updateDriverConstructors(latestConstructorByDriver);
    }
    return nonEmpty;
  }

  Future<void> _syncPrices(int season, SyncReport report) async {
    final snapshots = await _fantasyApi.getRecentRoundSnapshots(season);
    if (snapshots.isEmpty) return;
    if (snapshots.any((r) => r.season != season)) {
      throw const FormatException('Temporada del Fantasy incorrecta');
    }
    await _storeRounds(snapshots);
    report.pricesSynced += snapshots.last.prices.length;
    // Repair older gaps, including advisor-only rounds. Isolate failed reads.
    for (var gp = snapshots.first.round - 1; gp > 0; gp--) {
      final cached = await _db.roster(season, gp);
      if (cached.isNotEmpty &&
          (await _db.fantasyPointsForRound(season, gp)).length == cached.length) {
        continue;
      }
      final round = gp;
      await _trySync(report, 'historial $season GP $round', () async {
        final old = await _fantasyApi.closedRound(season, round);
        await _storeRounds([old]);
      });
    }
  }

  Future<void> _storeRounds(List<FantasyRoundSnapshot> snapshots) =>
      _db.transaction(() async {
    for (final day in snapshots) {
      if (day.entries.isNotEmpty && day.entries.length < 7) {
        throw const FormatException('Catálogo de Fantasy incompleto');
      }
      await _db.cacheRoster(day.season, day.round, day.entries);
    }
    final prices = snapshots.expand((snapshot) => snapshot.prices).toList();
    await _db.upsertPrices(
      prices
          .map(
            (p) => FantasyPricesCompanion.insert(
              assetId: p.assetId,
              assetType: p.assetType.name,
              season: p.season,
              round: p.round,
              priceMillions: p.priceMillions,
            ),
          )
          .toList(),
    );
    final completedPoints = snapshots
        .where((snapshot) => !snapshot.isCurrent)
        .expand((snapshot) => snapshot.points)
        .map(
          (p) => FantasyPointsTableCompanion.insert(
            assetId: p.assetId,
            assetType: p.assetType.name,
            season: p.season,
            round: p.round,
            points: p.points,
          ),
        )
        .toList();
    await _db.upsertFantasyPoints(completedPoints);
  });

  // ---- Lecturas (siempre desde caché local; instantáneas) ----

  Future<Race?> nextRace(int season) async {
    final row = await _db.nextRace(season, DateTime.now());
    return row == null ? null : _raceRowToDomain(row);
  }

  Future<List<Race>> allRaces(int season) async {
    final rows = await _db.allRaces(season);
    return rows.map(_raceRowToDomain).toList();
  }

  Future<Map<String, String>> roster(int year, int round) =>
      _db.roster(year, round);

  Future<List<ResultRow>> resultsForRound(int season, int round) =>
      _db.resultsForRound(season, round);

  Future<List<FantasyPriceRow>> recentPriceRows(
    String assetId, {
    required bool isConstructor,
    required int season, required int round,
    int limit = 3,
  }) => _db.recentPrices(
    assetId,
    isConstructor ? 'constructor' : 'driver',
    season: season, round: round, limit: limit,
  );

  Future<List<int>> recentFantasyPoints(
    String assetId, {
    required bool isConstructor,
    required int season, required int beforeRound,
    int limit = 2,
  }) async {
    final rows = await _db.recentFantasyPoints(
      assetId,
      isConstructor ? 'constructor' : 'driver',
      season: season, beforeRound: beforeRound, limit: limit,
    );
    return rows.map((row) => row.points).toList();
  }

  /// Construye el contexto de features de todos los pilotos (sección 5.1)
  /// para el GP indicado, usando SOLO datos anteriores a ese GP. Así el
  /// selector de carrera funciona también para GPs pasados (modo backtest).
  Future<List<DriverContext>> buildDriverContexts(Race race, {Race? cutoff}) async {
    final cutSeason = cutoff?.season ?? race.season;
    final cutRound = cutoff?.round ?? race.round;

    // The entry list is known before the race. Never inspect a later GP.
    final entries = await _db.roster(cutSeason, cutRound);
    var ids = entries.keys.where((id) => entries[id] != id).toSet();
    if (ids.isEmpty) {
      final rounds = (await _db.roundsWithResults(cutSeason))
          .where((r) => r < cutRound).toList()..sort();
      final previous = rounds.isEmpty ? cutSeason - 1 : cutSeason;
      final prior = rounds.isEmpty
          ? ((await _db.roundsWithResults(previous)).toList()..sort())
          : rounds;
      if (prior.isNotEmpty) {
        ids = (await _db.resultsForRound(previous, prior.last))
            .map((r) => r.driverId).toSet();
      }
    }
    final driverIds = ids.toList()..sort();
    final gridSize = driverIds.isEmpty ? 20 : driverIds.length;
    const raceScoreByPosition = {
      1: 25,
      2: 18,
      3: 15,
      4: 12,
      5: 10,
      6: 8,
      7: 6,
      8: 4,
      9: 2,
      10: 1,
    };

    final contexts = <DriverContext>[];
    for (final driverId in driverIds) {
      final recent8 = await _db.resultsForDriver(
        driverId,
        limit: 8,
        beforeSeason: cutSeason,
        beforeRound: cutRound,
      );
      final recentQuali = await _db.qualifyingForDriver(
        driverId,
        limit: 8,
        beforeSeason: cutSeason,
        beforeRound: cutRound,
      );
      final circuitHistory = await _db.resultsForDriverAtCircuit(
        driverId,
        race.circuitId,
        limit: 4,
        beforeSeason: cutSeason,
        beforeRound: cutRound,
      );

      // Constructor vigente en el momento del corte (el del resultado más
      // reciente antes del GP), no el último conocido globalmente.
      final constructorId = entries[driverId] ?? recent8.firstOrNull?.constructorId ?? '';
      final constructorRecent = await _db.resultsForConstructor(
        constructorId,
        limit: 6,
        beforeSeason: cutSeason,
        beforeRound: cutRound,
      );

      final dnfCount = recent8.where((r) => r.finishPosition == null).length;

      contexts.add(
        DriverContext(
          driverId: driverId,
          constructorId: constructorId,
          // Se pasan las 8 (no solo 5): la feature de ritmo reciente usa solo
          // las 5 más recientes internamente (take(5)) y la de consistencia
          // usa las 8 (sección 5.1); DriverContext lleva la ventana más ancha.
          recentRaceFinishPositions: recent8
              .map((r) => r.finishPosition)
              .toList(),
          recentQualifyingPositions: recentQuali
              .map((q) => q.position)
              .toList(),
          // Aproximación sin OpenF1: 0 si tuvo la vuelta rápida, 1.5% si no.
          // Sustituir por el gap real de OpenF1 cuando haya sesión en curso.
          recentFastestLapGapPercent: recent8
              .map((r) => r.fastestLap ? 0.0 : 1.5)
              .toList(),
          circuitHistoryFinishPositions: circuitHistory
              .map((r) => r.finishPosition)
              .toList(),
          constructorRecentPoints: constructorRecent
              .map(
                (r) => (raceScoreByPosition[r.finishPosition] ?? 0).toDouble(),
              )
              .toList(),
          driverDnfRateLast2Seasons: recent8.isEmpty
              ? 0.1
              : dnfCount / recent8.length,
          constructorDnfRateLast2Seasons:
              0.1, // placeholder hasta agregarlo por constructor
          gridSize: gridSize,
        ),
      );
    }
    return contexts;
  }

  // ---- Mi equipo ----

  Future<void> saveMyTeam(MyTeam team, {
    int? season, int? round, DateTime? deadline,
  }) => _db.transaction(() async {
    await _db.saveMyTeam(
      MyTeamTableCompanion.insert(
        driverIdsCsv: team.driverIds.join(','),
        constructorIdsCsv: team.constructorIds.join(','),
        remainingBudgetMillions: team.remainingBudgetMillions,
        boostedDriverId: Value(team.boostedDriverId),
        source: team.source.name,
        chipsUsedCsv: Value(team.chipsUsed.join(',')),
        freeTransfersAvailable: Value(team.freeTransfersAvailable),
      ),
    );
    final savedAt = _now();
    if (season != null && round != null && deadline != null &&
        savedAt.isBefore(deadline) && team.isComplete) {
      await _db.saveTeamSnapshot(
        TeamSnapshotsCompanion.insert(
          season: season,
          round: round,
          driverIdsCsv: team.driverIds.join(','),
          constructorIdsCsv: team.constructorIds.join(','),
          remainingBudgetMillions: team.remainingBudgetMillions,
          boostedDriverId: Value(team.boostedDriverId),
          chipsUsedCsv: Value(team.chipsUsed.join(',')),
          savedAt: savedAt,
        ),
      );
    }
  });

  Future<List<TeamSnapshotRow>> teamSnapshots() => _db.allTeamSnapshots();

  Future<List<FantasyPointsRow>> fantasyPointsForRound(int season, int round) =>
      _db.fantasyPointsForRound(season, round);

  Future<List<FantasyPriceRow>> pricesForRound(int season, int round) =>
      _db.pricesForRound(season, round);

  Future<MyTeam?> loadMyTeam() async {
    final row = await _db.loadMyTeam();
    if (row == null) return null;
    return MyTeam(
      driverIds: row.driverIdsCsv
          .split(',')
          .where((s) => s.isNotEmpty)
          .toList(),
      constructorIds: row.constructorIdsCsv
          .split(',')
          .where((s) => s.isNotEmpty)
          .toList(),
      remainingBudgetMillions: row.remainingBudgetMillions,
      boostedDriverId: row.boostedDriverId,
      source: MyTeamSource.values.firstWhere(
        (s) => s.name == row.source,
        orElse: () => MyTeamSource.manual,
      ),
      chipsUsed: row.chipsUsedCsv.split(',').where((s) => s.isNotEmpty).toSet(),
      freeTransfersAvailable: row.freeTransfersAvailable,
    );
  }

  // ---- Mappers dominio <-> companions/rows drift ----

  Race _raceRowToDomain(RaceRow r) => Race(
    season: r.season,
    round: r.round,
    raceName: r.raceName,
    circuitId: r.circuitId,
    circuitName: r.circuitName,
    country: r.country,
    date: r.date,
    hasSprint: r.hasSprint,
    sessions: (jsonDecode(r.sessionScheduleJson) as List)
        .whereType<Map>()
        .map(
          (s) => RaceSession(
            s['name'] as String,
            DateTime.parse(s['date'] as String),
            s['at'] == null
                ? null
                : DateTime.parse(s['at'] as String).toLocal(),
          ),
        )
        .toList(),
  );

  RacesCompanion _raceToCompanion(Race r) => RacesCompanion.insert(
    season: r.season,
    round: r.round,
    raceName: r.raceName,
    circuitId: r.circuitId,
    circuitName: r.circuitName,
    country: r.country,
    date: r.date,
    hasSprint: Value(r.hasSprint),
    sessionScheduleJson: Value(
      jsonEncode([
        for (final session in r.sessions)
          {
            'name': session.name,
            'date': session.date.toIso8601String(),
            'at': session.localDateTime?.toUtc().toIso8601String(),
          },
      ]),
    ),
  );

  ResultsCompanion _resultToCompanion(RaceResult r) => ResultsCompanion.insert(
    season: r.season,
    round: r.round,
    driverId: r.driverId,
    constructorId: r.constructorId,
    gridPosition: r.gridPosition,
    finishPosition: Value(r.finishPosition),
    status: r.status,
    fastestLap: Value(r.fastestLap),
  );

  QualifyingResultsCompanion _qualiToCompanion(QualifyingResult q) =>
      QualifyingResultsCompanion.insert(
        season: q.season,
        round: q.round,
        driverId: q.driverId,
        position: q.position,
        q1Millis: Value(q.q1?.inMilliseconds),
        q2Millis: Value(q.q2?.inMilliseconds),
        q3Millis: Value(q.q3?.inMilliseconds),
      );
}
