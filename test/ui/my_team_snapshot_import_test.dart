import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/app_locale.dart';
import 'package:gp_fantasy_advisor/core/app_providers.dart';
import 'package:gp_fantasy_advisor/core/fantasy_standings_provider.dart';
import 'package:gp_fantasy_advisor/core/providers.dart';
import 'package:gp_fantasy_advisor/data/repositories/team_import_service.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_api.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_auth_service.dart';
import 'package:gp_fantasy_advisor/domain/models/my_team.dart';
import 'package:gp_fantasy_advisor/domain/models/prediction.dart';
import 'package:gp_fantasy_advisor/ui/screens/my_team/my_team_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SnapshotOnlyAuth extends FantasyAuthService {
  _SnapshotOnlyAuth()
    : super(
        Dio(),
        loginBaseUrl: 'https://example.test',
        storage: const FlutterSecureStorage(),
      );

  @override
  Future<String?> readStoredToken() async => null;

  @override
  Future<String?> readSessionSnapshot() async => '{"teamDetails":{"1":{}}}';
}

class _ImportStub extends TeamImportService {
  _ImportStub(this.result)
    : super(
        api: FantasyApi(Dio(), publicBaseUrl: 'https://example.test'),
        auth: _SnapshotOnlyAuth(),
      );

  final MyTeam result;
  var calls = 0;

  @override
  Future<MyTeam> importMyTeam({
    required int season,
    required Map<String, String> driverCatalog,
    required Map<String, String> constructorCatalog,
  }) async {
    calls++;
    return result;
  }
}

class _TeamNotifier extends MyTeamNotifier {
  static MyTeam? savedTeam;

  @override
  Future<MyTeam?> build() async => null;

  @override
  Future<void> save(MyTeam team) async {
    savedTeam = team;
    state = AsyncData(team);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('imports snapshot when WebView token is unreadable', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'app_locale': 'es'});
    const imported = MyTeam(
      driverIds: ['d1', 'd2', 'd3', 'd4', 'd5'],
      constructorIds: ['c1', 'c2'],
      remainingBudgetMillions: 2,
      source: MyTeamSource.importedApi,
    );
    final importer = _ImportStub(imported);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appLocaleProvider.overrideWith((ref) => AppLocaleController()),
          myTeamProvider.overrideWith(_TeamNotifier.new),
          weekendDataProvider.overrideWith((ref) async => const WeekendData()),
          driverPredictionsProvider.overrideWith(
            (ref) async => const <AssetPrediction>[],
          ),
          engineConstructorPredictionsProvider.overrideWith(
            (ref) async => const <AssetPrediction>[],
          ),
          fantasyAssetNameProvider.overrideWith(
            (ref) async => const <String, FantasyAssetInfo>{},
          ),
          teamDecisionCenterProvider.overrideWith((ref) async => null),
          fantasyAuthServiceProvider.overrideWithValue(_SnapshotOnlyAuth()),
          teamImportServiceProvider.overrideWithValue(importer),
        ],
        child: const MaterialApp(home: Scaffold(body: MyTeamScreen())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('IMPORTAR DEL FANTASY'));
    await tester.pumpAndSettle();

    expect(importer.calls, 1);
    expect(_TeamNotifier.savedTeam, same(imported));
    expect(find.text('No se pudo iniciar la sesión de Fantasy.'), findsNothing);
  });
}
