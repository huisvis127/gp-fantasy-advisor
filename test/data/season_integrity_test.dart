import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/data/db/database.dart';
import 'package:gp_fantasy_advisor/data/repositories/data_repository.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_api.dart';
import 'package:gp_fantasy_advisor/data/sources/jolpica_api.dart';
import 'package:gp_fantasy_advisor/data/sources/openf1_api.dart';
import 'package:gp_fantasy_advisor/domain/models/my_team.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';

class _LocalFeed implements HttpClientAdapter {
  bool reverse = false;
  bool complete = true;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final day = RegExp(r'/(\d+)_en.json$').firstMatch(options.path)?.group(1);
    final file = day == null ? 'calendario' : 'jornadas/${day.padLeft(2, '0')}';
    final data = jsonDecode(await File('datos/fantasy/2026/raw/$file.json').readAsString());
    if (day == null && !complete) {
      data['Data']['fixtures'].last['MatchStatus'] = '2';
    }
    if (day != null && reverse) {
      data['Data']['Value'] = (data['Data']['Value'] as List).reversed.toList();
    }
    return ResponseBody.fromString(jsonEncode(data), 200, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  const base = 'https://example.test';
  late _LocalFeed adapter;
  late FantasyApi api;
  late AppDatabase db;
  late DataRepository repo;
  late DateTime clock;

  setUp(() {
    adapter = _LocalFeed();
    api = FantasyApi(Dio()..httpClientAdapter = adapter, publicBaseUrl: base);
    db = AppDatabase.forTesting(NativeDatabase.memory());
    clock = DateTime.utc(2026, 3, 5);
    repo = DataRepository(
      db: db, fantasyApi: api, now: () => clock,
      jolpica: JolpicaApi(Dio(), baseUrl: base),
      openF1: OpenF1Api(Dio(), baseUrl: base),
      archiveLoader: () => File('assets/fantasy_2026.json').readAsString(),
    );
  });
  tearDown(() => db.close());

  test('the original lineup sets the budget only after all seven prices arrive', () {
    const team = MyTeam(driverIds: ['a','b','c','d','e'],
        constructorIds: ['f','g'], remainingBudgetMillions: 2);
    final prices = <String, double>{for (final id in 'abcdef'.split('')) id: 15};
    expect(team.availableBudget(prices), isNull);
    prices['g'] = 15;
    expect(team.availableBudget(prices), 107);
    prices['extra'] = 20;
    expect(team.availableBudget(prices), 107);
    prices['a'] = 16;
    expect(team.availableBudget(prices), 108);
  });

  test('active entries are independent of feed order and team changes', () async {
    for (final reverse in [true, false]) {
      adapter.reverse = reverse;
      final rows = await api.getRecentRoundSnapshots(2026);
      expect(rows.last.isCurrent, isFalse);
      expect(rows.last.entries['lawson']?.player, '114');
      expect(rows.last.prices.singleWhere((a) => a.assetId == 'lawson').priceMillions, 12.1);
      expect((await api.closedRound(2026, 12)).entries['lawson']?.player, '116');
      final live = await api.getLiveSnapshot(2026);
      expect(live.assets.singleWhere((a) => a.assetId == 'lawson').points, 6);
    }
    adapter.complete = false;
    expect((await api.getRecentRoundSnapshots(2026)).last.isCurrent, isTrue);
  });

  test('reject a stale feed before writing prices or showing live scores', () async {
    await expectLater(api.getRecentRoundSnapshots(2027), throwsFormatException);
    await expectLater(api.getLiveSnapshot(2027), throwsFormatException);
    await expectLater(api.getPlayersRaw(2027), throwsFormatException);
  });

  test('replay all 23 rounds, including the final, with historical cutoffs', () async {
    await repo.restoreArchive();
    await repo.restoreArchive();
    for (var gp = 1; gp <= 23; gp++) {
      expect(await repo.pricesForRound(2026, gp), hasLength(33));
      expect(await repo.fantasyPointsForRound(2026, gp), hasLength(33));
    }
    expect((await repo.fantasyPointsForRound(2026, 23))
        .singleWhere((r) => r.assetId == 'lawson').points, 6);
    expect((await repo.recentPriceRows('gasly', isConstructor: false,
        season: 2026, round: 1)).single.priceMillions, 12);
    expect(await repo.recentFantasyPoints('gasly', isConstructor: false,
        season: 2026, beforeRound: 3), [20, 11]);
    expect(await repo.recentFantasyPoints('gasly', isConstructor: false,
        season: 2027, beforeRound: 2), isEmpty);
    final grid = await repo.buildDriverContexts(Race(season: 2026, round: 12,
        raceName: 'GP', circuitId: 'test', circuitName: 'Test',
        country: 'Test', date: DateTime(2026, 8)));
    expect(grid, hasLength(22));
    expect(grid.singleWhere((d) => d.driverId == 'lawson').constructorId, 'red_bull');
  });

  test('recover the newest legacy draft, then use a stable row', () async {
    for (final bank in [3.0, 7.0]) {
      await db.into(db.myTeamTable).insert(MyTeamTableCompanion.insert(
        driverIdsCsv: 'a,b,c,d,e', constructorIdsCsv: 'f,g',
        remainingBudgetMillions: bank, source: 'manual',
      ));
    }
    final restored = (await repo.loadMyTeam())!;
    expect(restored.remainingBudgetMillions, 7);
    await repo.saveMyTeam(restored.copyWith(remainingBudgetMillions: 5));
    await repo.saveMyTeam(restored.copyWith(remainingBudgetMillions: 6));
    expect((await db.loadMyTeam())!.id, 0);
    expect((await repo.loadMyTeam())!.remainingBudgetMillions, 6);
    expect(await db.select(db.myTeamTable).get(), hasLength(3));
  });

  test('editing after lock or offline leaves the historical team intact', () async {
    const team = MyTeam(driverIds: ['a','b','c','d','e'],
        constructorIds: ['f','g'], remainingBudgetMillions: 2);
    final cutoff = clock.add(const Duration(hours: 1));
    await repo.saveMyTeam(team, season: 2026, round: 1, deadline: cutoff);
    clock = cutoff;
    final draft = team.copyWith(remainingBudgetMillions: 4);
    await repo.saveMyTeam(draft, season: 2026, round: 1, deadline: cutoff);
    await repo.saveMyTeam(draft, season: 2026, round: 1);
    expect((await repo.teamSnapshots()).single.remainingBudgetMillions, 2);
    expect((await repo.loadMyTeam())!.remainingBudgetMillions, 4);
  });
}
