import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/fantasy_standings_provider.dart';
import 'package:gp_fantasy_advisor/core/weekend_provider.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_api.dart';
import 'package:gp_fantasy_advisor/data/sources/jolpica_api.dart';
import 'package:gp_fantasy_advisor/data/sources/openf1_api.dart';

void main() {
  test(
    'full season pagination reaches the completed Mexico round',
    () async {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 25),
        ),
      );
      addTearDown(dio.close);
      final api = JolpicaApi(dio, baseUrl: 'https://api.jolpi.ca/ergast/f1');
      final results = await api.getSeasonResults(2026);
      final qualifying = await api.getSeasonQualifying(2026);
      expect(results.any((row) => row.round == 19), isTrue);
      expect(qualifying.any((row) => row.round == 19), isTrue);
      expect(results.length, greaterThan(100));
      expect(qualifying.length, greaterThan(100));
      debugPrint(
        'seasonResults=${results.length}; MexicoResults=${results.where((row) => row.round == 19).length}; seasonQualifying=${qualifying.length}',
      );
    },
    skip: !const bool.fromEnvironment('PUBLIC_SOURCE_CHECK'),
    timeout: const Timeout(Duration(minutes: 3)),
  );
  test(
    'published Mexico practices flow through the production loader',
    () async {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 25),
        ),
      );
      addTearDown(dio.close);
      final races = await JolpicaApi(
        dio,
        baseUrl: 'https://api.jolpi.ca/ergast/f1',
      ).getSeasonCalendar(2026);
      final race = races.singleWhere((race) => race.round == 19);
      final assets = await FantasyApi(
        dio,
        publicBaseUrl: 'https://fantasy.formula1.com',
      ).getGameDayAssets(19);
      final catalog = <String, FantasyAssetInfo>{};
      for (final row in assets) {
        final id = row['canonical_id'].toString();
        catalog[id] = FantasyAssetInfo(
          id: id,
          name: '${row['display_name']}',
          teamName: '${row['team_name']}',
          position: 1,
          seasonPoints: 0,
          wins: 0,
          priceMillions: 10,
          expectedPoints: 0,
          kind: row['is_constructor'] == true
              ? FantasyAssetKind.constructor
              : FantasyAssetKind.driver,
        );
      }
      final data = await loadWeekendData(
        api: OpenF1Api(dio, baseUrl: 'https://api.openf1.org/v1'),
        race: race,
        now: DateTime.utc(2026, 11, 2),
        catalog: catalog,
      );
      expect(data.sessions, containsAll(['fp1', 'fp2']));
      expect(data.byDriverId.length, greaterThanOrEqualTo(18));
      for (final entry in data.coverage.entries) {
        // Public counts only; no authenticated account data enters this test.
        debugPrint(
          '${entry.key}: ${entry.value.mappedDrivers}/${entry.value.expectedDrivers} source=${entry.value.source}',
        );
      }
      debugPrint('sessions=${data.stageLabel}; warning=${data.error}');
    },
    skip: !const bool.fromEnvironment('PUBLIC_SOURCE_CHECK'),
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
