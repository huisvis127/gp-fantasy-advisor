import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/fantasy_standings_provider.dart';
import 'package:gp_fantasy_advisor/core/home_insights_provider.dart';
import 'package:gp_fantasy_advisor/core/league_current_board_provider.dart';
import 'package:gp_fantasy_advisor/core/providers.dart';
import 'package:gp_fantasy_advisor/core/season.dart';
import 'package:gp_fantasy_advisor/data/db/database.dart';
import 'package:gp_fantasy_advisor/data/repositories/data_repository.dart';
import 'package:gp_fantasy_advisor/data/repositories/league_board_refresh.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_api.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_auth_service.dart';
import 'package:gp_fantasy_advisor/data/sources/jolpica_api.dart';
import 'package:gp_fantasy_advisor/data/sources/openf1_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _board(Map<String, num> points) => {
  'Value': {
    'leaderboard': [
      for (final e in points.entries)
        {
          'user_guid': e.key,
          'team_no': 1,
          'team_name': e.key,
          'cur_rank': 1,
          'cur_points': e.value,
        },
    ],
  },
};

/// Liga capturada al final de 2026: Qatar (22) y Abu Dabi (23).
Map<String, dynamic> _snapshot2026() => {
  'season': 2026,
  'capturedAt': '2026-12-07T20:00:00Z',
  'gameDay': 23,
  'leagues': {
    'leagues': [
      {'league_id': 'liga', 'name': 'Mi liga', 'league_type': 'private'},
    ],
  },
  'leagueAccess': {
    'liga': {'teamCount': 2, 'blocked': false},
  },
  'leagueEvents': [
    {'gameDayId': 22, 'label': 'Qatar Grand Prix', 'isComplete': true},
    {'gameDayId': 23, 'label': 'Abu Dhabi Grand Prix', 'isComplete': true},
  ],
  'leaderboards': {
    'liga': _board({'Luispeed': 4955, 'Rival': 5626}),
  },
  'leagueHistory': {
    'liga': {
      '22': _board({'Luispeed': 212, 'Rival': 195}),
      '23': _board({'Luispeed': 306, 'Rival': 191}),
    },
  },
};

class _Auth extends FantasyAuthService {
  _Auth(this.snapshot) : super(Dio(), loginBaseUrl: 'https://example.test');
  Map<String, dynamic> snapshot;
  var writes = 0;

  @override
  Future<String?> readSessionSnapshot() async => jsonEncode(snapshot);

  @override
  Future<void> updateSessionSnapshot(
    Map<String, dynamic>? Function(Map<String, dynamic> snapshot) transform,
  ) async {
    final updated = transform(
      jsonDecode(jsonEncode(snapshot)) as Map<String, dynamic>,
    );
    if (updated == null) return;
    writes++;
    snapshot = updated;
  }
}

/// Feeds públicos del Fantasy ya abiertos en la temporada [season].
class _Api extends FantasyApi {
  _Api(this.season) : super(Dio(), publicBaseUrl: 'https://example.test');
  final int season;

  @override
  Future<({int? season, List<Map<String, dynamic>> events})>
  getLeagueEvents() async => (
    season: season,
    events: [
      {'gameDayId': 1, 'label': 'Australian Grand Prix', 'isComplete': false},
    ],
  );

  @override
  Future<Map<String, dynamic>> getPrivateLeagueStandings(String id) async =>
      _board({'Luispeed': 0, 'Rival': 0});

  @override
  Future<Map<String, dynamic>> getPrivateLeagueGameDayStandings(
    String id,
    int day,
  ) async => _board({'Luispeed': 0, 'Rival': 0});

  @override
  Future<List<Map<String, dynamic>>> getGameDayAssets(int day) =>
      throw StateError('No debe pedir puntos de otra temporada');
}

void main() {
  test('la temporada cambia el 1 de febrero', () {
    expect(seasonForDate(DateTime(2026, 12, 7)), 2026);
    expect(seasonForDate(DateTime(2027, 1, 31, 23, 59)), 2026);
    expect(seasonForDate(DateTime(2027, 2, 1)), 2027);
    expect(seasonForDate(DateTime(2027, 11, 30)), 2027);
  });

  test('una clasificación de Jolpica sin filas no cuenta', () {
    Map<String, dynamic> table(List lists) => {
      'MRData': {
        'StandingsTable': {'StandingsLists': lists},
      },
    };
    expect(hasStandings(table([])), isFalse);
    expect(
      hasStandings(
        table([
          {'DriverStandings': []},
        ]),
      ),
      isFalse,
    );
    expect(
      hasStandings(
        table([
          {
            'ConstructorStandings': [
              {'position': '1'},
            ],
          },
        ]),
      ),
      isTrue,
    );
  });

  test('la temporada de una captura antigua sale de su fecha', () {
    expect(snapshotSeason({'season': 2026}), 2026);
    expect(snapshotSeason({'capturedAt': '2025-12-08T10:00:00Z'}), 2025);
    expect(snapshotSeason({}), isNull);
  });

  test('con el Fantasy en otra temporada no se mezcla la liga', () async {
    final auth = _Auth(_snapshot2026());
    final container = ProviderContainer(
      overrides: [
        fantasyApiProvider.overrideWithValue(_Api(2027)),
        fantasyAuthServiceProvider.overrideWithValue(auth),
      ],
    );
    addTearDown(container.dispose);

    expect(
      await container.read(leagueBoardsRefreshProvider('liga').future),
      isFalse,
    );
    expect(auth.writes, 0);
    expect(auth.snapshot['leagueHistory']['liga']['23'], isNotNull);
  });

  test('en la misma temporada sí se refresca la liga', () async {
    final auth = _Auth(_snapshot2026());
    final container = ProviderContainer(
      overrides: [
        fantasyApiProvider.overrideWithValue(_Api(2026)),
        fantasyAuthServiceProvider.overrideWithValue(auth),
      ],
    );
    addTearDown(container.dispose);

    expect(
      await container.read(leagueBoardsRefreshProvider('liga').future),
      isTrue,
    );
    expect(auth.writes, 1);
  });

  test(
    'Resumen enseña el último GP de la temporada anterior con su año',
    () async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final api = _Api(2027);
      final container = ProviderContainer(
        overrides: [
          currentSeasonProvider.overrideWithValue(2027),
          fantasyApiProvider.overrideWithValue(api),
          fantasyAuthServiceProvider.overrideWithValue(_Auth(_snapshot2026())),
          dataRepositoryProvider.overrideWithValue(
            DataRepository(
              db: db,
              jolpica: JolpicaApi(Dio(), baseUrl: 'https://example.test'),
              openF1: OpenF1Api(Dio(), baseUrl: 'https://example.test'),
              fantasyApi: api,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final insights = await container.read(homeInsightsProvider.future);

      expect(insights.leagueEventLabel, 'Abu Dhabi Grand Prix 2026');
      expect(insights.leaguePendingNote, isNull);
      expect(insights.leagueRows.map((r) => '${r.name} ${r.points}'), [
        'Luispeed 306.0',
        'Rival 191.0',
      ]);
      expect(insights.driverPicksAvailable, isFalse);
      expect(insights.leagueAvailabilityMessage, contains('es de 2026'));
      expect(insights.leagueAvailabilityMessage, contains('Fantasy de 2027'));
    },
  );
}
