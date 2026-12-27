import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'database.g.dart';

/// Base de datos SQLite local (paquete drift). Única fuente de verdad para
/// la UI a través de `DataRepository` (sección 3 del plan). Todas las clases
/// de fila generadas terminan en `Row` (ver tables.dart) para no chocar con
/// los modelos de dominio homónimos.
@DriftDatabase(
  tables: [
    Drivers,
    Constructors,
    Races,
    Results,
    QualifyingResults,
    SessionLaps,
    FantasyPrices,
    FantasyPointsTable,
    MyTeamTable,
    TeamSnapshots,
    PredictionsCache,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) async {
      await customStatement('CREATE TABLE IF NOT EXISTS fantasy_roster ('
          'season INTEGER, round INTEGER, asset TEXT, player TEXT, team TEXT, '
          'PRIMARY KEY (season, round, asset))');
    },
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(teamSnapshots);
      if (from < 3) {
        await m.addColumn(races, races.sessionScheduleJson);
        await m.addColumn(myTeamTable, myTeamTable.freeTransfersAvailable);
      }
    },
  );

  // ---- Helpers de lectura usados por DataRepository ----

  Future<List<DriverRow>> allDrivers() => select(drivers).get();

  Future<List<ConstructorRow>> allConstructors() => select(constructors).get();

  Future<List<ResultRow>> resultsForRound(int season, int round) => (select(
    results,
  )..where((row) => row.season.equals(season) & row.round.equals(round))).get();

  Future<List<RaceRow>> allRaces(int season) =>
      (select(races)..where((r) => r.season.equals(season))).get();

  Future<RaceRow?> nextRace(int season, DateTime after) async {
    final rows =
        await (select(races)
              ..where(
                (r) =>
                    r.season.equals(season) &
                    r.date.isBiggerOrEqualValue(after),
              )
              ..orderBy([(r) => OrderingTerm.asc(r.date)])
              ..limit(1))
            .get();
    return rows.isEmpty ? null : rows.first;
  }

  /// Filtro "estrictamente anterior al GP (beforeSeason, beforeRound)":
  /// permite predecir cualquier GP usando solo datos previos a él
  /// (sin mirar el futuro, como exige la sección 5.2 del plan).
  Expression<bool> _beforeCutoff(
    GeneratedColumn<int> season,
    GeneratedColumn<int> round,
    int beforeSeason,
    int beforeRound,
  ) {
    return season.isSmallerThanValue(beforeSeason) |
        (season.equals(beforeSeason) & round.isSmallerThanValue(beforeRound));
  }

  Future<List<ResultRow>> resultsForDriver(
    String driverId, {
    int limit = 8,
    int? beforeSeason,
    int? beforeRound,
  }) {
    final query = select(results)..where((r) => r.driverId.equals(driverId));
    if (beforeSeason != null && beforeRound != null) {
      query.where(
        (r) => _beforeCutoff(r.season, r.round, beforeSeason, beforeRound),
      );
    }
    query
      ..orderBy([
        (r) => OrderingTerm.desc(r.season),
        (r) => OrderingTerm.desc(r.round),
      ])
      ..limit(limit);
    return query.get();
  }

  Future<List<QualifyingResultRow>> qualifyingForDriver(
    String driverId, {
    int limit = 8,
    int? beforeSeason,
    int? beforeRound,
  }) {
    final query = select(qualifyingResults)
      ..where((r) => r.driverId.equals(driverId));
    if (beforeSeason != null && beforeRound != null) {
      query.where(
        (r) => _beforeCutoff(r.season, r.round, beforeSeason, beforeRound),
      );
    }
    query
      ..orderBy([
        (r) => OrderingTerm.desc(r.season),
        (r) => OrderingTerm.desc(r.round),
      ])
      ..limit(limit);
    return query.get();
  }

  /// Pilotos con algún resultado en la temporada dada (la parrilla real de
  /// esa temporada, para no predecir a pilotos retirados de años anteriores).
  Future<Set<String>> driverIdsWithResultsInSeason(int season) async {
    final query = selectOnly(results, distinct: true)
      ..addColumns([results.driverId])
      ..where(results.season.equals(season));
    final rows = await query.get();
    return rows.map((row) => row.read(results.driverId)!).toSet();
  }

  /// Rondas de una temporada que ya tienen resultados cacheados (para la
  /// sincronización incremental: no re-descargar lo que ya está).
  Future<Set<int>> roundsWithResults(int season) async {
    final query = selectOnly(results, distinct: true)
      ..addColumns([results.round])
      ..where(results.season.equals(season));
    final rows = await query.get();
    return rows.map((row) => row.read(results.round)!).toSet();
  }

  Future<Map<String, String>> roster(int year, int gp) async {
    final rows = await customSelect(
      'SELECT asset, team FROM fantasy_roster WHERE season = ? AND round = ?',
      variables: [Variable.withInt(year), Variable.withInt(gp)],
    ).get();
    return {for (final row in rows) row.read<String>('asset'): row.read<String>('team')};
  }

  Future<void> cacheRoster(int year, int gp,
      Map<String, ({String player, String team})> entries) async {
    if (entries.isEmpty) return;
    final old = await roster(year, gp);
    if (old.length > entries.length) {
      throw const FormatException('Parrilla de Fantasy incompleta');
    }
    await customStatement('DELETE FROM fantasy_roster WHERE season = ? AND round = ?', [year, gp]);
    for (final entry in entries.entries) {
      await customStatement('INSERT INTO fantasy_roster VALUES (?, ?, ?, ?, ?)',
          [year, gp, entry.key, entry.value.player, entry.value.team]);
    }
    // Remove obsolete entrants only when a complete catalogue is available.
    await (delete(fantasyPrices)..where((r) => r.season.equals(year) &
        r.round.equals(gp) & r.assetId.isNotIn(entries.keys))).go();
    await (delete(fantasyPointsTable)..where((r) => r.season.equals(year) &
        r.round.equals(gp) & r.assetId.isNotIn(entries.keys))).go();
  }

  Future<List<FantasyPriceRow>> recentPrices(
    String assetId, String assetType, {
    required int season, required int round, int limit = 3,
  }) => (select(fantasyPrices)
        ..where((r) => r.assetId.equals(assetId) & r.assetType.equals(assetType) &
            r.season.equals(season) & r.round.isSmallerOrEqualValue(round))
        ..orderBy([(r) => OrderingTerm.desc(r.round)])
        ..limit(limit)).get();

  Future<List<FantasyPointsRow>> recentFantasyPoints(
    String assetId, String assetType, {
    required int season, required int beforeRound, int limit = 2,
  }) => (select(fantasyPointsTable)
        ..where((r) => r.assetId.equals(assetId) & r.assetType.equals(assetType) &
            r.season.equals(season) & r.round.isSmallerThanValue(beforeRound))
        ..orderBy([(r) => OrderingTerm.desc(r.round)])
        ..limit(limit)).get();

  Future<List<ResultRow>> resultsForDriverAtCircuit(
    String driverId,
    String circuitId, {
    int limit = 4,
    int? beforeSeason,
    int? beforeRound,
  }) async {
    final query =
        select(results).join([
            innerJoin(
              races,
              races.season.equalsExp(results.season) &
                  races.round.equalsExp(results.round),
            ),
          ])
          ..where(
            results.driverId.equals(driverId) &
                races.circuitId.equals(circuitId),
          )
          ..orderBy([OrderingTerm.desc(races.season)])
          ..limit(limit);
    if (beforeSeason != null && beforeRound != null) {
      query.where(
        _beforeCutoff(results.season, results.round, beforeSeason, beforeRound),
      );
    }
    final rows = await query.get();
    return rows.map((r) => r.readTable(results)).toList();
  }

  Future<List<ResultRow>> resultsForConstructor(
    String constructorId, {
    int limit = 6,
    int? beforeSeason,
    int? beforeRound,
  }) {
    final query = select(results)
      ..where((r) => r.constructorId.equals(constructorId));
    if (beforeSeason != null && beforeRound != null) {
      query.where(
        (r) => _beforeCutoff(r.season, r.round, beforeSeason, beforeRound),
      );
    }
    query
      ..orderBy([
        (r) => OrderingTerm.desc(r.season),
        (r) => OrderingTerm.desc(r.round),
      ])
      ..limit(limit);
    return query.get();
  }

  Future<void> upsertDrivers(List<Insertable<DriverRow>> rows) async {
    await batch((b) => b.insertAllOnConflictUpdate(drivers, rows));
  }

  Future<void> updateDriverConstructors(
    Map<String, String> constructorByDriver,
  ) async {
    await batch((b) {
      for (final entry in constructorByDriver.entries) {
        b.update(
          drivers,
          DriversCompanion(constructorId: Value(entry.value)),
          where: (d) => d.id.equals(entry.key),
        );
      }
    });
  }

  Future<void> upsertConstructors(List<Insertable<ConstructorRow>> rows) async {
    await batch((b) => b.insertAllOnConflictUpdate(constructors, rows));
  }

  Future<void> upsertRaces(List<Insertable<RaceRow>> rows) async {
    await batch((b) => b.insertAllOnConflictUpdate(races, rows));
  }

  Future<void> upsertResults(List<Insertable<ResultRow>> rows) async {
    await batch((b) => b.insertAllOnConflictUpdate(results, rows));
  }

  Future<void> upsertQualifying(
    List<Insertable<QualifyingResultRow>> rows,
  ) async {
    await batch((b) => b.insertAllOnConflictUpdate(qualifyingResults, rows));
  }

  Future<void> upsertPrices(List<Insertable<FantasyPriceRow>> rows) async {
    await batch((b) => b.insertAllOnConflictUpdate(fantasyPrices, rows));
  }

  Future<void> upsertFantasyPoints(
    List<Insertable<FantasyPointsRow>> rows,
  ) async {
    await batch((b) => b.insertAllOnConflictUpdate(fantasyPointsTable, rows));
  }

  Future<void> saveMyTeam(MyTeamTableCompanion row) async {
    // INTEGER PRIMARY KEY aliases rowid. Omitting it allocates 1, 2, ...
    // even with a DEFAULT 0 clause. Always update the same draft.
    await into(myTeamTable).insertOnConflictUpdate(
      row.copyWith(id: const Value(0)),
    );
  }

  Future<void> saveTeamSnapshot(TeamSnapshotsCompanion row) async {
    await into(teamSnapshots).insertOnConflictUpdate(row);
  }

  Future<List<TeamSnapshotRow>> allTeamSnapshots() =>
      (select(teamSnapshots)..orderBy([
            (row) => OrderingTerm.desc(row.season),
            (row) => OrderingTerm.desc(row.round),
          ]))
          .get();

  Future<List<FantasyPointsRow>> fantasyPointsForRound(int season, int round) =>
      (select(fantasyPointsTable)..where(
            (row) => row.season.equals(season) & row.round.equals(round),
          ))
          .get();

  Future<List<FantasyPriceRow>> pricesForRound(int season, int round) =>
      (select(fantasyPrices)..where(
            (row) => row.season.equals(season) & row.round.equals(round),
          ))
          .get();

  Future<MyTeamRow?> loadMyTeam() async {
    final draft = await (select(myTeamTable)
          ..where((r) => r.id.equals(0)))
        .getSingleOrNull();
    if (draft != null) return draft;
    // Older builds created a new row on every save. Recover the most recent
    // without deleting any older draft or touching the per-GP snapshots.
    return (select(myTeamTable)
          ..orderBy([(r) => OrderingTerm.desc(r.id)])
          ..limit(1))
        .getSingleOrNull();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'gp_fantasy_advisor.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
