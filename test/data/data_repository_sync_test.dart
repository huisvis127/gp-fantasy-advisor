import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/data/db/database.dart';
import 'package:gp_fantasy_advisor/data/repositories/data_repository.dart';
import 'package:gp_fantasy_advisor/data/repositories/sync_checkpoints.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_api.dart';
import 'package:gp_fantasy_advisor/data/sources/jolpica_api.dart';
import 'package:gp_fantasy_advisor/data/sources/openf1_api.dart';
import 'package:gp_fantasy_advisor/domain/models/constructor_team.dart';
import 'package:gp_fantasy_advisor/domain/models/driver.dart';
import 'package:gp_fantasy_advisor/domain/models/fantasy_round_snapshot.dart';
import 'package:gp_fantasy_advisor/domain/models/qualifying_result.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';
import 'package:gp_fantasy_advisor/domain/models/race_result.dart';

class _PartialJolpica extends JolpicaApi {
  _PartialJolpica({this.failDrivers = true})
    : super(Dio(), baseUrl: 'https://example.test');
  final bool failDrivers;
  final calls = <String>[];
  @override
  Future<List<Race>> getSeasonCalendar(int season) async => [
    Race(
      season: season,
      round: 1,
      raceName: 'GP',
      circuitId: 'circuit',
      circuitName: 'Circuit',
      country: 'X',
      date: DateTime.utc(season, 3, 1),
    ),
  ];
  @override
  Future<List<Driver>> getDrivers(int season) async {
    if (failDrivers) throw StateError('HTTP 503');
    return const [
      Driver(
        id: 'driver',
        code: 'DRV',
        givenName: 'Test',
        familyName: 'Driver',
        constructorId: 'team',
        number: 1,
      ),
    ];
  }

  @override
  Future<List<ConstructorTeam>> getConstructors(int season) async {
    calls.add('constructors:$season');
    return const [ConstructorTeam(id: 'team', name: 'Team', nationality: 'X')];
  }

  @override
  Future<List<RaceResult>> getSeasonResults(int season) async {
    calls.add('results:$season');
    return [
      RaceResult(
        season: season,
        round: 1,
        driverId: 'driver',
        constructorId: 'team',
        gridPosition: 1,
        finishPosition: 1,
        status: 'Finished',
      ),
    ];
  }

  @override
  Future<List<QualifyingResult>> getSeasonQualifying(int season) async {
    calls.add('qualifying:$season');
    return [
      QualifyingResult(
        season: season,
        round: 1,
        driverId: 'driver',
        position: 1,
      ),
    ];
  }
}

class _Prices extends FantasyApi {
  _Prices() : super(Dio(), publicBaseUrl: 'https://example.test');
  bool called = false;
  @override
  Future<List<FantasyRoundSnapshot>> getRecentRoundSnapshots(
    int season, {
    int count = 3,
  }) async {
    called = true;
    return [];
  }
}

void main() {
  test(
    'automatic restart reuses current season briefly; manual refresh bypasses it',
    () async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      var now = DateTime.utc(2026, 11, 3);
      final api = _PartialJolpica(failDrivers: false);
      DataRepository repository() => DataRepository(
        db: db,
        jolpica: api,
        fantasyApi: _Prices(),
        openF1: OpenF1Api(Dio(), baseUrl: 'https://example.test'),
        syncCheckpoints: PreferencesSyncCheckpoints(),
        now: () => now,
      );
      await repository().syncAll(currentSeason: 2026, forceCurrent: false);
      api.calls.clear();
      expect(
        (await repository().syncAll(
          currentSeason: 2026,
          forceCurrent: false,
        )).errors,
        isEmpty,
      );
      expect(api.calls, isEmpty);
      await repository().syncAll(currentSeason: 2026);
      expect(api.calls, [
        'constructors:2026',
        'results:2026',
        'qualifying:2026',
      ]);
      api.calls.clear();
      now = now.add(const Duration(minutes: 5));
      await repository().syncAll(currentSeason: 2026, forceCurrent: false);
      expect(api.calls, [
        'constructors:2026',
        'results:2026',
        'qualifying:2026',
      ]);
    },
  );
  test(
    'a finished past season is kept; one saved mid-season is refreshed',
    () async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      var now = DateTime.utc(2026, 11, 3);
      final api = _PartialJolpica(failDrivers: false);
      DataRepository repository() => DataRepository(
        db: db,
        jolpica: api,
        fantasyApi: _Prices(),
        openF1: OpenF1Api(Dio(), baseUrl: 'https://example.test'),
        syncCheckpoints: PreferencesSyncCheckpoints(),
        now: () => now,
      );
      expect((await repository().syncAll(currentSeason: 2026)).errors, isEmpty);
      api.calls.clear();
      expect((await repository().syncAll(currentSeason: 2026)).errors, isEmpty);
      expect(api.calls, [
        'constructors:2026',
        'results:2026',
        'qualifying:2026',
      ]);
      // 2025 y 2024 se guardaron ya terminadas: no se vuelven a pedir.
      now = now.add(const Duration(days: 40));
      api.calls.clear();
      await repository().syncAll(currentSeason: 2026);
      expect(api.calls, isNot(contains('results:2025')));
      expect(api.calls, isNot(contains('qualifying:2024')));
      // Al empezar 2027, 2026 se guardó en curso: se repasa una vez más.
      now = DateTime.utc(2027, 3, 1);
      api.calls.clear();
      await repository().syncAll(currentSeason: 2027);
      expect(api.calls, contains('results:2026'));
      expect(api.calls, isNot(contains('results:2025')));
    },
  );
  test('partial historical sync never earns a successful checkpoint', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final cache = PreferencesSyncCheckpoints();
    final repo = DataRepository(
      db: db,
      jolpica: _PartialJolpica(),
      fantasyApi: _Prices(),
      openF1: OpenF1Api(Dio(), baseUrl: 'https://example.test'),
      syncCheckpoints: cache,
    );
    await repo.syncAll(currentSeason: 2026);
    expect(await cache.lastSuccessfulSeason(2025), isNull);
    expect(await cache.lastSuccessfulSeason(2024), isNull);
  });
  test(
    'one failed catalog never prevents results, qualifying or Fantasy sync',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final jolpica = _PartialJolpica();
      final fantasy = _Prices();
      final repo = DataRepository(
        db: db,
        jolpica: jolpica,
        fantasyApi: fantasy,
        openF1: OpenF1Api(Dio(), baseUrl: 'https://example.test'),
      );
      final report = await repo.syncAll(currentSeason: 2026);
      expect(report.racesSynced, 3);
      expect(report.resultsSynced, 3);
      expect(report.errors, hasLength(3));
      expect(report.errors, everyElement(contains('pilotos')));
      expect(
        jolpica.calls,
        containsAll(['constructors:2026', 'results:2026', 'qualifying:2026']),
      );
      expect(fantasy.called, isTrue);
      expect(await repo.resultsForRound(2026, 1), hasLength(1));
    },
  );
}
