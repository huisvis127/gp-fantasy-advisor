import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gp_fantasy_advisor/core/advisor_history.dart';
import 'package:gp_fantasy_advisor/core/alert_settings.dart';
import 'package:gp_fantasy_advisor/core/alert_service.dart';
import 'package:gp_fantasy_advisor/core/app_providers.dart';
import 'package:gp_fantasy_advisor/core/circuit_championship_provider.dart';
import 'package:gp_fantasy_advisor/core/fantasy_standings_provider.dart';
import 'package:gp_fantasy_advisor/core/home_insights_provider.dart';
import 'package:gp_fantasy_advisor/core/league_current_board_provider.dart';
import 'package:gp_fantasy_advisor/core/league_team_details_provider.dart';
import 'package:gp_fantasy_advisor/core/providers.dart';
import 'package:gp_fantasy_advisor/core/published_prices_provider.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_auth_service.dart';
import 'package:gp_fantasy_advisor/domain/models/advisor_capture.dart';
import 'package:gp_fantasy_advisor/domain/models/circuit_race_summary.dart';
import 'package:gp_fantasy_advisor/domain/models/decision_review.dart';
import 'package:gp_fantasy_advisor/domain/models/fantasy_price.dart';
import 'package:gp_fantasy_advisor/domain/models/live_fantasy.dart';
import 'package:gp_fantasy_advisor/domain/models/my_team.dart';
import 'package:gp_fantasy_advisor/domain/models/price_forecast.dart';
import 'package:gp_fantasy_advisor/domain/models/published_price_movement.dart';
import 'package:gp_fantasy_advisor/domain/models/prediction.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';
import 'package:gp_fantasy_advisor/domain/models/strategy_plan.dart';
import 'package:gp_fantasy_advisor/domain/engine/team_optimizer.dart';
import 'package:gp_fantasy_advisor/ui/screens/circuit/circuit_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/championship/championship_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/fantasy/fantasy_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/fantasy/history_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/home/home_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/ideal/ideal_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/login/fantasy_login_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/league/league_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/live/live_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/market/market_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/my_team/manual_team_entry_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/my_team/my_team_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/predictions/predictions_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/root_shell.dart';
import 'package:gp_fantasy_advisor/ui/screens/settings/settings_screen.dart';
import 'package:gp_fantasy_advisor/ui/screens/strategy/strategy_screen.dart';
import 'package:gp_fantasy_advisor/ui/widgets/league_podium_duel.dart';
import 'package:gp_fantasy_advisor/ui/widgets/partial_league_standings.dart';
import 'package:gp_fantasy_advisor/ui/widgets/session_flip_card.dart';
import 'package:gp_fantasy_advisor/ui/widgets/ref_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery_support.dart';

class _StoredHistory extends AdvisorHistoryNotifier {
  @override
  Future<List<AdvisorCapture>> build() async => [];
}

class _SavedHistory extends AdvisorHistoryNotifier {
  @override
  Future<List<AdvisorCapture>> build() async => [capture];

  static final capture = AdvisorCapture(
    season: 2026,
    round: 1,
    raceName: 'Australian Grand Prix',
    stage: 'CON FP1 + FP2',
    savedAt: DateTime.utc(2026, 3, 6, 10),
    deadline: DateTime.utc(2026, 3, 7, 4),
    driverIds: const ['leclerc', 'hamilton', 'verstappen', 'norris', 'russell'],
    constructorIds: const ['ferrari', 'mercedes'],
    boostedDriverId: 'leclerc',
    bankMillions: 3.2,
    costMillions: 96.8,
    expectedPoints: 160.5,
    transfersIn: const [],
    transfersOut: const [],
    transferPenalty: 0,
  );
}

class _NoTeam extends MyTeamNotifier {
  @override
  Future<MyTeam?> build() async => null;
}

class _SavedTeam extends MyTeamNotifier {
  @override
  Future<MyTeam?> build() async => _demoTeam;
}

final _demoRace = Race(
  season: 2026,
  round: 1,
  raceName: 'Bahrain Grand Prix',
  circuitId: 'bahrain',
  circuitName: 'Bahrain International Circuit',
  country: 'Bahrain',
  date: DateTime(2026, 3, 8, 18),
);

final _demoRaces = [
  _demoRace,
  Race(
    season: 2026,
    round: 2,
    raceName: 'Saudi Arabian Grand Prix',
    circuitId: 'jeddah',
    circuitName: 'Jeddah Corniche Circuit',
    country: 'Saudi Arabia',
    date: DateTime(2026, 3, 15, 20),
  ),
  Race(
    season: 2026,
    round: 3,
    raceName: 'Australian Grand Prix',
    circuitId: 'albert_park',
    circuitName: 'Albert Park Grand Prix Circuit',
    country: 'Australia',
    date: DateTime(2026, 3, 22, 15),
  ),
];

final _demoCatalog = <String, FantasyAssetInfo>{
  'leclerc': _asset('leclerc', 'Charles Leclerc', 'Ferrari', 1, 31, 15.4),
  'hamilton': _asset('hamilton', 'Lewis Hamilton', 'Ferrari', 2, 26, 14.3),
  'max_verstappen': _asset(
    'max_verstappen',
    'Max Verstappen',
    'Red Bull Racing',
    3,
    24,
    15.8,
  ),
  'norris': _asset('norris', 'Lando Norris', 'McLaren', 4, 22, 14.7),
  'piastri': _asset('piastri', 'Oscar Piastri', 'McLaren', 5, 20, 13.9),
  'russell': _asset('russell', 'George Russell', 'Mercedes', 6, 19, 14.5),
  'ferrari': _asset(
    'ferrari',
    'Ferrari',
    'Ferrari',
    1,
    45,
    11.2,
    isDriver: false,
  ),
  'mclaren': _asset(
    'mclaren',
    'McLaren',
    'McLaren',
    2,
    41,
    10.6,
    isDriver: false,
  ),
};

FantasyAssetInfo _asset(
  String id,
  String name,
  String team,
  int position,
  double points,
  double price, {
  bool isDriver = true,
}) => FantasyAssetInfo(
  id: id,
  name: name,
  teamName: team,
  position: position,
  seasonPoints: points * 4,
  wins: position == 1 ? 1 : 0,
  priceMillions: price,
  expectedPoints: points,
  kind: isDriver ? FantasyAssetKind.driver : FantasyAssetKind.constructor,
);

final _demoPredictions = [
  _prediction('leclerc', 31, 15.4),
  _prediction('hamilton', 26, 14.3),
  _prediction('max_verstappen', 24, 15.8),
  _prediction('norris', 22, 14.7),
  _prediction('piastri', 20, 13.9),
  _prediction('russell', 19, 14.5),
];

AssetPrediction _prediction(String id, double points, double price) =>
    AssetPrediction(
      assetId: id,
      expectedPoints: points,
      winProbability: points / 100,
      podiumProbability: points / 50,
      top10Probability: .82,
      priceMillions: price,
      breakdown: const {
        'forma_2026': 82,
        'clasificacion_2026': 74,
        'circuito': 68,
        'equipo': 77,
        'riesgo_dnf': 12,
      },
      expectedQualifyingPosition: 3,
      expectedRacePosition: 4,
      qualifyingPoints: points * .25,
      racePoints: points * .75,
    );

final _demoConstructorPredictions = [
  _prediction('ferrari', 45, 11.2),
  _prediction('mclaren', 41, 10.6),
];

const _demoTeam = MyTeam(
  driverIds: ['leclerc', 'hamilton', 'max_verstappen', 'norris', 'piastri'],
  constructorIds: ['ferrari', 'mclaren'],
  remainingBudgetMillions: 4.1,
  boostedDriverId: 'leclerc',
  source: MyTeamSource.manual,
);

final _demoCombo = TeamCombo(
  driverIds: _demoTeam.driverIds,
  constructorIds: _demoTeam.constructorIds,
  totalCostMillions: 95.9,
  totalExpectedPoints: 209,
  boostedDriverId: 'leclerc',
  boostGain: 31,
);

final _demoOneChange = TeamCombo(
  driverIds: const [
    'leclerc',
    'hamilton',
    'max_verstappen',
    'norris',
    'russell',
  ],
  constructorIds: _demoTeam.constructorIds,
  totalCostMillions: 96.5,
  totalExpectedPoints: 217,
  boostedDriverId: 'leclerc',
  boostGain: 31,
);

final _demoDecisionCenter = TeamDecisionCenter(
  currentTeam: _demoCombo,
  oneTransfer: TransferPlan(
    transfersOut: const ['piastri'],
    transfersIn: const ['russell'],
    numberOfTransfers: 1,
    extraTransferPenaltyApplied: 0,
    resultingTeam: _demoOneChange,
    netExpectedGain: 8,
  ),
  twoTransfers: TransferPlan(
    transfersOut: const ['hamilton', 'piastri'],
    transfersIn: const ['russell', 'max_verstappen'],
    numberOfTransfers: 2,
    extraTransferPenaltyApplied: 0,
    resultingTeam: _demoOneChange,
    netExpectedGain: 12,
  ),
  perfectTeam: _demoCombo,
);

List<Override> _populatedOverrides() => [
  selectedRaceProvider.overrideWith((ref) async => _demoRace),
  seasonRacesProvider.overrideWith((ref) async => _demoRaces),
  driverPredictionsProvider.overrideWith((ref) async => _demoPredictions),
  engineConstructorPredictionsProvider.overrideWith(
    (ref) async => _demoConstructorPredictions,
  ),
  constructorPredictionsProvider.overrideWith(
    (ref) async => _demoConstructorPredictions,
  ),
  fantasyAssetNameProvider.overrideWith((ref) async => _demoCatalog),
  fantasyConstructorAssetInfoProvider.overrideWith(
    (ref) async => _demoCatalog.values
        .where((asset) => asset.kind == FantasyAssetKind.constructor)
        .toList(),
  ),
  weekendDataProvider.overrideWith(
    (ref) async => const WeekendData(sessions: {'fp1', 'fp2'}),
  ),
  myTeamProvider.overrideWith(_SavedTeam.new),
  liveFantasyProvider.overrideWith((ref) => Stream.value(_demoLive)),
];

final _demoLive = LiveFantasySnapshot(
  season: 2026,
  round: 1,
  meetingName: 'Bahrain Grand Prix',
  sessionName: 'Carrera',
  isLive: true,
  isLocked: true,
  updatedAt: DateTime(2026, 3, 8, 18, 42),
  assets: const [
    LiveAssetScore(
      assetId: 'leclerc',
      assetType: FantasyAssetType.driver,
      displayName: 'Charles Leclerc',
      points: 42,
      projectedPoints: 38,
      selectedPercentage: 71,
      captainSelectedPercentage: 38,
      sessions: [LiveSessionScore(sessionName: 'Carrera', points: 42)],
    ),
    LiveAssetScore(
      assetId: 'norris',
      assetType: FantasyAssetType.driver,
      displayName: 'Lando Norris',
      points: 37,
      projectedPoints: 34,
      selectedPercentage: 58,
      captainSelectedPercentage: 17,
      sessions: [LiveSessionScore(sessionName: 'Carrera', points: 37)],
    ),
    LiveAssetScore(
      assetId: 'ferrari',
      assetType: FantasyAssetType.constructor,
      displayName: 'Ferrari',
      points: 69,
      projectedPoints: 54,
      selectedPercentage: 62,
      captainSelectedPercentage: 0,
      sessions: [LiveSessionScore(sessionName: 'Carrera', points: 69)],
    ),
  ],
);

class _LeagueAuth extends FantasyAuthService {
  _LeagueAuth() : super(Dio(), loginBaseUrl: 'https://example.test');
  @override
  Future<String?> readStoredToken() async => null;
  @override
  Future<String?> readSessionSnapshot() async => jsonEncode({
    'gameDay': 2,
    'leagues': {
      'leagues': [
        {
          'league_id': 'review-league',
          'name': 'GP de prueba',
          'league_type': 'private',
        },
      ],
    },
    'leaderboards': {
      'review-league': {
        'memRank': [
          {
            'userGuid': 'review-user',
            'teamno': 1,
            'teamName': 'Equipo local',
            'isMe': true,
            'ovRank': 2,
            'ovPoints': 70,
            'gdPoints': 40,
          },
          {
            'userGuid': 'rival-user',
            'teamno': 1,
            'teamName': 'Equipo rival',
            'ovRank': 1,
            'ovPoints': 75,
            'gdPoints': 30,
          },
        ],
      },
    },
    'leagueEvents': [
      {'gameDayId': 1, 'label': 'GP 1'},
      {'gameDayId': 2, 'label': 'GP 2'},
    ],
    'leagueHistory': {
      'review-league': {
        '1': {
          'memRank': [
            {
              'userGuid': 'review-user',
              'teamno': 1,
              'teamName': 'Equipo local',
              'gdRank': 2,
              'gdPoints': 30,
              'ovPoints': 30,
            },
            {
              'userGuid': 'rival-user',
              'teamno': 1,
              'teamName': 'Equipo rival',
              'gdRank': 1,
              'gdPoints': 40,
              'ovPoints': 40,
            },
          ],
        },
        '2': {
          'memRank': [
            {
              'userGuid': 'review-user',
              'teamno': 1,
              'teamName': 'Equipo local',
              'gdRank': 1,
              'gdPoints': 40,
              'ovPoints': 70,
            },
            {
              'userGuid': 'rival-user',
              'teamno': 1,
              'teamName': 'Equipo rival',
              'gdRank': 2,
              'gdPoints': 30,
              'ovPoints': 70,
            },
          ],
        },
      },
    },
    'leagueTeamDetails': {
      'review-league': {
        'review-user:1': {
          'gameDay': 2,
          'Data': {
            'Value': {
              'userTeam': [
                {
                  'playerid': [
                    {'playerid': 44, 'iscaptain': true},
                    {'playerid': 2},
                    {'playerid': 3},
                    {'playerid': 4},
                    {'playerid': 5},
                    {'playerid': 101},
                    {'playerid': 102},
                  ],
                },
              ],
            },
          },
        },
        'rival-user:1': {
          'gameDay': 2,
          'Data': {
            'Value': {
              'userTeam': [
                {
                  'playerid': [
                    {'playerid': 3, 'iscaptain': true},
                    {'playerid': 44},
                    {'playerid': 4},
                    {'playerid': 6},
                    {'playerid': 7},
                    {'playerid': 101},
                    {'playerid': 103},
                  ],
                },
              ],
            },
          },
        },
      },
    },
  });
}

Map<String, dynamic> _bigLeagueRow(int rank) => {
  'userGuid': 'big-$rank',
  'teamno': 1,
  'teamName': rank == 22 ? 'Equipo local' : 'Equipo $rank',
  if (rank == 22) 'isMe': true,
  'ovRank': rank,
  'ovPoints': 1400 - rank * 9,
};

Map<String, dynamic> _bigLeagueBoard() => {
  'Data': {
    'Value': {
      'total_records': 48,
      'memRank': [for (var r = 1; r <= 48; r++) _bigLeagueRow(r)],
    },
  },
};

class _BigLeagueAuth extends FantasyAuthService {
  _BigLeagueAuth() : super(Dio(), loginBaseUrl: 'https://example.test');
  @override
  Future<String?> readStoredToken() async => null;
  @override
  Future<String?> readSessionSnapshot() async => jsonEncode({
    'gameDay': 5,
    'leagues': {
      'leagues': [
        {
          'league_id': 'big-league',
          'name': 'Liga de la oficina',
          'league_type': 'private',
          'TotalMembers': 48,
        },
      ],
    },
    'leagueAccess': {
      'big-league': {'teamCount': 48, 'blocked': true},
    },
  });
}

const _leagueDemoAssets = <Map<String, dynamic>>[
  {
    'id': 44,
    'canonical_id': 'leclerc',
    'display_name': 'Charles Leclerc',
    'position': 'DRIVER',
    'round': 2,
    'GamedayPoints': 10,
  },
  {
    'id': 101,
    'canonical_id': 'ferrari',
    'display_name': 'Ferrari',
    'position': 'CONSTRUCTOR',
    'is_constructor': true,
    'round': 2,
    'GamedayPoints': 20,
  },
  {
    'id': 2,
    'canonical_id': 'hamilton',
    'display_name': 'Lewis Hamilton',
    'position': 'DRIVER',
    'round': 2,
    'GamedayPoints': 0,
  },
  {
    'id': 3,
    'canonical_id': 'max_verstappen',
    'display_name': 'Max Verstappen',
    'position': 'DRIVER',
    'round': 2,
    'GamedayPoints': 0,
  },
  {
    'id': 4,
    'canonical_id': 'norris',
    'display_name': 'Lando Norris',
    'position': 'DRIVER',
    'round': 2,
    'GamedayPoints': 0,
  },
  {
    'id': 5,
    'canonical_id': 'piastri',
    'display_name': 'Oscar Piastri',
    'position': 'DRIVER',
    'round': 2,
    'GamedayPoints': 0,
  },
  {
    'id': 6,
    'canonical_id': 'russell',
    'display_name': 'George Russell',
    'position': 'DRIVER',
    'round': 2,
    'GamedayPoints': 14,
  },
  {
    'id': 7,
    'canonical_id': 'alonso',
    'display_name': 'Fernando Alonso',
    'position': 'DRIVER',
    'round': 2,
    'GamedayPoints': 3,
  },
  {
    'id': 103,
    'canonical_id': 'mercedes',
    'display_name': 'Mercedes',
    'position': 'CONSTRUCTOR',
    'is_constructor': true,
    'round': 2,
    'GamedayPoints': 18,
  },
  {
    'id': 102,
    'canonical_id': 'mclaren',
    'display_name': 'McLaren',
    'position': 'CONSTRUCTOR',
    'is_constructor': true,
    'round': 2,
    'GamedayPoints': 0,
  },
];

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    await loadBundledDesignFonts();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({'app_locale': 'es'});
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Grandes Premios: lista y agenda expandida a 360 px', (
    tester,
  ) async {
    final race = Race(
      season: 2026,
      round: 1,
      raceName: 'Bahrain Grand Prix',
      circuitId: 'bahrain',
      circuitName: 'Bahrain International Circuit',
      country: 'Bahrain',
      date: DateTime(2026, 3, 8, 18),
    );
    final rounds = [
      race,
      Race(
        season: 2026,
        round: 2,
        raceName: 'Saudi Arabian Grand Prix',
        circuitId: 'jeddah',
        circuitName: 'Jeddah Corniche Circuit',
        country: 'Saudi Arabia',
        date: DateTime(2026, 3, 15, 20),
        sessions: [
          RaceSession(
            'Clasificación',
            DateTime(2026, 3, 14),
            DateTime(2026, 3, 14, 18),
          ),
          RaceSession(
            'Carrera',
            DateTime(2026, 3, 15),
            DateTime(2026, 3, 15, 20),
          ),
        ],
      ),
    ];
    final drivers = List.generate(
      22,
      (i) => FantasyAssetInfo(
        id: 'driver-${i + 1}',
        name: 'Driver ${i + 1}',
        teamName: 'Team',
        position: i + 1,
        seasonPoints: 0,
        wins: 0,
        priceMillions: 15,
        expectedPoints: 0,
        kind: FantasyAssetKind.driver,
      ),
    );
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedRaceProvider.overrideWith((ref) async => race),
          circuitCalendarProvider.overrideWith(
            (ref) async => CircuitCached(rounds, isStale: false),
          ),
          fantasyAssetNameProvider.overrideWith(
            (ref) async => {for (final driver in drivers) driver.id: driver},
          ),
          fantasyConstructorAssetInfoProvider.overrideWith((ref) async => []),
          weekendDataProvider.overrideWith((ref) async => const WeekendData()),
          driverPredictionsProvider.overrideWith((ref) async => []),
          planningDriverPredictionsProvider.overrideWith(
            (ref, key) async => [],
          ),
          circuitWinnersProvider.overrideWith(
            (ref, id) async =>
                const CircuitCached(<CircuitRaceSummary>[], isStale: false),
          ),
          officialRaceResultsProvider.overrideWith(
            (ref, key) async => const CircuitCached([], isStale: false),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: CircuitScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Bahrain Grand Prix'), findsOneWidget);
    expect(find.text('Saudi Arabian Grand Prix'), findsOneWidget);
    expect(find.textContaining('08 mar'), findsOneWidget);
    await captureReviewImage(tester, 'circuit-01-grand-prix-list-dark-360.png');
    final secondGrandPrix = find.ancestor(
      of: find.text('Saudi Arabian Grand Prix'),
      matching: find.byType(ExpansionTile),
    );
    await tester.ensureVisible(secondGrandPrix);
    await tester.tap(secondGrandPrix);
    await tester.pumpAndSettle();
    expect(find.text('Clasificación'), findsOneWidget);
    expect(find.text('Carrera'), findsOneWidget);
    await tester.tap(find.text('Ver detalles del GP').last);
    await tester.pumpAndSettle();
    await captureReviewImage(
      tester,
      'circuit-02-grand-prix-detail-dark-360.png',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Historial: estado vacío', (tester) async {
    AppColors.brightness = Brightness.light;
    setGalleryViewport(tester, size: const Size(360, 900));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          advisorHistoryProvider.overrideWith(_StoredHistory.new),
          advisorResultsProvider.overrideWith((ref) async => []),
          personalHistoryProvider.overrideWith((ref) async => []),
          fantasyAssetNameProvider.overrideWith((ref) async => const {}),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: HistoryScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Todavía no hay capturas'), findsOneWidget);
    await captureReviewImage(tester, 'history-01-empty-light-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Historial: captura realista expandida en tema oscuro', (
    tester,
  ) async {
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester, size: const Size(360, 900));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          advisorHistoryProvider.overrideWith(_SavedHistory.new),
          advisorResultsProvider.overrideWith(
            (ref) async => [
              AdvisorHistoryRound(_SavedHistory.capture, null, 0),
            ],
          ),
          personalHistoryProvider.overrideWith((ref) async => []),
          fantasyAssetNameProvider.overrideWith((ref) async => const {}),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: HistoryScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final header = find.text('2026 · Australian Grand Prix');
    await tester.ensureVisible(header);
    await tester.tap(header);
    await tester.pumpAndSettle();
    expect(find.text('Proyección'), findsOneWidget);
    expect(find.textContaining('160.5'), findsOneWidget);
    await captureReviewImage(tester, 'history-02-expanded-dark-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ajustes: recordatorios, idioma y diagnóstico a texto 1.3x', (
    tester,
  ) async {
    AppColors.brightness = Brightness.dark;
    SharedPreferences.setMockInitialValues({
      'app_locale': 'es',
      'local_diagnostics_data_v1': jsonEncode({
        'counts': {'summary': 4, 'analysis': 7, 'circuit': 2},
        'seconds': {'summary': 930, 'analysis': 1410, 'circuit': 280},
        'errors': [
          {
            'at': '2026-03-08T19:15:00.000Z',
            'source': 'sync',
            'message': 'Conexión de prueba no disponible',
          },
        ],
      }),
    });
    setGalleryViewport(tester, size: const Size(360, 940), textScale: 1.3);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          liveFantasyProvider.overrideWith(
            (ref) => Stream.value(
              LiveFantasySnapshot(
                season: 2026,
                round: 1,
                meetingName: 'Bahrain Grand Prix',
                sessionName: 'Carrera',
                isLive: false,
                isLocked: true,
                updatedAt: DateTime(2026, 3, 8),
                deadline: DateTime.now().add(const Duration(days: 3, hours: 3)),
                assets: const [],
              ),
            ),
          ),
          syncControllerProvider.overrideWith(_OfflineSync.new),
          alertSettingsProvider.overrideWith(_NoReminders.new),
          alertServiceProvider.overrideWithValue(
            AlertService(isWindows: () => false),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: SettingsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final settingsList = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await captureReviewImage(
      tester,
      'settings-03-appearance-language-dark-360-text-130.png',
    );
    await tester.scrollUntilVisible(
      find.text('Avisarme antes del cierre oficial'),
      280,
      scrollable: settingsList,
    );
    await captureReviewImage(
      tester,
      'settings-01-reminders-dark-360-text-130.png',
    );
    await tester.scrollUntilVisible(
      find.text('Guardar uso y errores en este dispositivo'),
      280,
      scrollable: settingsList,
    );
    await tester.tap(find.text('Guardar uso y errores en este dispositivo'));
    await tester.pumpAndSettle();
    await captureReviewImage(
      tester,
      'settings-02-diagnostics-dark-360-text-130.png',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Análisis: carga y estado sin resultados en tema claro', (
    tester,
  ) async {
    AppColors.brightness = Brightness.light;
    setGalleryViewport(tester, size: const Size(360, 820));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          driverPredictionsProvider.overrideWith((ref) async => []),
          engineConstructorPredictionsProvider.overrideWith((ref) async => []),
          fantasyAssetNameProvider.overrideWith((ref) async => const {}),
          weekendDataProvider.overrideWith((ref) async => const WeekendData()),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: PredictionsScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await captureReviewImage(tester, 'analysis-01-no-results-light-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Análisis: ranking poblado con desglose expandido', (
    tester,
  ) async {
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester, size: const Size(360, 900));
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: PredictionsScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final leclerc = find.bySemanticsLabel(RegExp('Charles Leclerc'));
    await tester.ensureVisible(leclerc);
    await tester.tap(leclerc);
    await tester.pumpAndSettle();
    expect(
      find.text('APORTACIÓN DE CADA FACETA · ESCALA 0–100'),
      findsOneWidget,
    );
    await captureReviewImage(tester, 'analysis-02-expanded-dark-360.png');
    final flip = find.byType(SessionFlipCard).first;
    await tester.ensureVisible(flip);
    await tester.pumpAndSettle();
    expect(find.textContaining('suele acabar entre'), findsWidgets);
    await tester.tap(flip);
    await tester.pumpAndSettle();
    expect(find.textContaining('habitual P'), findsWidgets);
    await captureReviewImage(tester, 'analysis-03-flipped-card-dark-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Acceso: formulario experimental desplegado en tema claro', (
    tester,
  ) async {
    AppColors.brightness = Brightness.light;
    setGalleryViewport(tester, size: const Size(360, 840));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: FantasyLoginScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mostrar acceso directo experimental'));
    await tester.pumpAndSettle();
    await captureReviewImage(tester, 'login-01-direct-form-light-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Entrada manual: disponibilidad vacía en tema oscuro', (
    tester,
  ) async {
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester, size: const Size(360, 820));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          driverPredictionsProvider.overrideWith((ref) async => []),
          constructorPredictionsProvider.overrideWith((ref) async => []),
          fantasyAssetNameProvider.overrideWith((ref) async => const {}),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: ManualTeamEntryScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await captureReviewImage(tester, 'manual-team-01-empty-dark-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Entrada manual: catálogo y proyecciones de activos', (
    tester,
  ) async {
    AppColors.brightness = Brightness.light;
    setGalleryViewport(tester, size: const Size(360, 900));
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: ManualTeamEntryScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('LECLERC'), findsOneWidget);
    await captureReviewImage(tester, 'manual-team-02-populated-light-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Liga: clasificación con datos guardados de prueba', (
    tester,
  ) async {
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester, size: const Size(360, 900));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leagueCurrentBoardProvider('review-league').overrideWith(
            (ref) async => {
              'memRank': [
                {
                  'userGuid': 'review-user',
                  'teamno': 1,
                  'teamName': 'Equipo local',
                  'isMe': true,
                  'ovRank': 2,
                  'ovPoints': 70,
                  'gdPoints': 40,
                },
                {
                  'userGuid': 'rival-user',
                  'teamno': 1,
                  'teamName': 'Equipo rival',
                  'ovRank': 1,
                  'ovPoints': 75,
                  'gdPoints': 30,
                },
              ],
            },
          ),
          fantasyAuthServiceProvider.overrideWithValue(_LeagueAuth()),
          myTeamProvider.overrideWith(_NoTeam.new),
          leagueWeekendAssetsProvider(
            2,
          ).overrideWith((ref) async => _leagueDemoAssets),
          liveFantasyProvider.overrideWith(
            (ref) => Stream.value(
              LiveFantasySnapshot(
                season: 2026,
                round: 2,
                meetingName: 'GP2',
                sessionName: 'Carrera',
                isLive: false,
                isLocked: true,
                updatedAt: DateTime(2026),
                assets: const [],
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: LeagueScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Equipo local'), findsWidgets);
    await captureReviewImage(tester, 'league-01-current-board-dark-360.png');
    final leagueList = find
        .descendant(
          of: find.byType(LeagueScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    final localTeam = find.text('Equipo local').first;
    await tester.ensureVisible(localTeam);
    await tester.tap(localTeam);
    await tester.pumpAndSettle();
    expect(find.text('PUNTOS DEL FIN DE SEMANA · GP 2'), findsOneWidget);
    await captureReviewImage(
      tester,
      'league-02-team-details-expanded-dark-360.png',
    );
    await tester.scrollUntilVisible(
      find.byType(LeaguePodiumCard),
      320,
      scrollable: leagueList,
    );
    await tester.pumpAndSettle();
    await captureReviewImage(tester, 'league-05-last-gp-podium-dark-360.png');
    await tester.scrollUntilVisible(
      find.textContaining('PLANTILLAS ·'),
      320,
      scrollable: leagueList,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('en común'), findsOneWidget);
    await tester.ensureVisible(find.byType(LeagueDuelCard));
    await tester.pumpAndSettle();
    await captureReviewImage(tester, 'league-06-duel-rosters-dark-360.png');
    await tester.scrollUntilVisible(
      find.text('Puntos de Fantasy'),
      320,
      scrollable: leagueList,
    );
    await captureReviewImage(tester, 'league-03-two-gp-chart-dark-360.png');
    await tester.scrollUntilVisible(
      find.text('MEDALLERO'),
      320,
      scrollable: leagueList,
    );
    await captureReviewImage(tester, 'league-04-two-gp-medals-dark-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Liga grande: 14 primeras y tu puesto', (tester) async {
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester, size: const Size(360, 1100));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leagueCurrentBoardProvider(
            'big-league',
          ).overrideWith((ref) async => _bigLeagueBoard()),
          fantasyAuthServiceProvider.overrideWithValue(_BigLeagueAuth()),
          myTeamProvider.overrideWith(_NoTeam.new),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: LeagueScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PartialLeagueStandings), findsOneWidget);
    expect(find.text('Equipo 14'), findsOneWidget);
    expect(find.text('Equipo 15'), findsNothing);
    expect(find.text('Equipo local'), findsOneWidget);
    await captureReviewImage(tester, 'league-07-large-league-dark-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Resumen: GP seleccionado, predicciones y señales de liga', (
    tester,
  ) async {
    AppColors.brightness = Brightness.light;
    setGalleryViewport(tester, size: const Size(360, 900));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._populatedOverrides(),
          pricesAreEstimatedProvider.overrideWith((ref) async => false),
          homeInsightsProvider.overrideWith(
            (ref) async => HomeInsights(
              completedRace: _demoRace,
              officialClassificationAvailable: true,
              leagueName: 'Liga de prueba',
              leagueEventLabel: 'GP Bahrain',
              bestDriverPick: const HomeDriverPick(
                name: 'Charles Leclerc',
                points: 42,
                assetId: 'leclerc',
                usedBy: 2,
              ),
              worstDriverPick: const HomeDriverPick(
                name: 'Oscar Piastri',
                points: 12,
                assetId: 'piastri',
                usedBy: 1,
              ),
              driverPicksAvailable: true,
              teamsWithScoredDriverPicks: 8,
              leagueTeamCount: 10,
              leagueRows: const [
                HomeLeagueRoundRow(
                  name: 'Equipo local',
                  leagueId: 'demo',
                  memberKey: 'local:1',
                  points: 142,
                  position: 1,
                  isCurrentUser: true,
                  seasonPosition: 2,
                  seasonPoints: 2727.5,
                ),
                HomeLeagueRoundRow(
                  name: 'Equipo rival',
                  leagueId: 'demo',
                  memberKey: 'rival:1',
                  points: 128,
                  position: 2,
                  isCurrentUser: false,
                  seasonPosition: 1,
                  seasonPoints: 2874.5,
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: RootShell(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('BAHRAIN GRAND PRIX'), findsWidgets);
    expect(find.text('CAMPEONATO'), findsOneWidget);
    expect(find.text('GRANDES\nPREMIOS'), findsOneWidget);
    await captureReviewImage(tester, 'home-01-populated-light-360.png');
    final homeList = find
        .descendant(
          of: find.byType(RootShell),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('PICKS DEL GP'),
      280,
      scrollable: homeList,
    );
    await captureReviewImage(tester, 'home-02-picks-light-360.png');
    expect(
      find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is RecCard && widget.tag == 'Capitán x2',
        ),
        matching: find.text('62.0'),
      ),
      findsOneWidget,
      reason:
          'The x2 advice must show twice the driver forecast, per F1 rules.',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Shell de Windows: encaja en escritorios y conserva navegación', (
    tester,
  ) async {
    AppColors.brightness = Brightness.dark;
    const desktopSizes = [Size(1280, 800), Size(1024, 768), Size(800, 600)];
    final desktopOverrides = [
      ..._populatedOverrides(),
      pricesAreEstimatedProvider.overrideWith((ref) async => false),
      homeInsightsProvider.overrideWith((ref) async => const HomeInsights()),
      optimalTeamProvider(
        TeamPriority.balanced,
      ).overrideWith((ref) async => _demoCombo),
      chipAdviceProvider.overrideWith((ref) async => const []),
      circuitCalendarProvider.overrideWith(
        (ref) async => CircuitCached(_demoRaces, isStale: false),
      ),
      circuitWinnersProvider.overrideWith(
        (ref, id) async =>
            const CircuitCached(<CircuitRaceSummary>[], isStale: false),
      ),
      officialRaceResultsProvider.overrideWith(
        (ref, key) async => const CircuitCached([], isStale: false),
      ),
      planningDriverPredictionsProvider.overrideWith((ref, key) async => []),
      leagueCurrentBoardProvider('review-league').overrideWith(
        (ref) async => {
          'memRank': [
            {
              'userGuid': 'review-user',
              'teamno': 1,
              'teamName': 'Equipo local',
              'ovRank': 2,
              'ovPoints': 70,
              'gdPoints': 40,
            },
            {
              'userGuid': 'rival-user',
              'teamno': 1,
              'teamName': 'Equipo rival',
              'ovRank': 1,
              'ovPoints': 75,
              'gdPoints': 30,
            },
          ],
        },
      ),
      fantasyAuthServiceProvider.overrideWithValue(_LeagueAuth()),
      leagueWeekendAssetsProvider(
        2,
      ).overrideWith((ref) async => _leagueDemoAssets),
      championshipPointsProvider.overrideWith(
        (ref) async => const CircuitCached([], isStale: false),
      ),
    ];
    final desktopTabs = [
      ('RESUMEN', HomeScreen),
      ('ANÁLISIS', PredictionsScreen),
      ('FANTASY', FantasyScreen),
      ('GRANDES\nPREMIOS', CircuitScreen),
      ('LIGA', LeagueScreen),
      ('CAMPEONATO', ChampionshipScreen),
    ];

    for (var index = 0; index < desktopSizes.length; index++) {
      setGalleryViewport(tester, size: desktopSizes[index]);
      await tester.pumpWidget(
        ProviderScope(
          overrides: desktopOverrides,
          child: MaterialApp(
            theme: buildAppTheme().copyWith(platform: TargetPlatform.windows),
            home: RepaintBoundary(
              key: const Key('review-capture'),
              child: RootShell(key: ValueKey('desktop-$index')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('RESUMEN'), findsWidgets);
      expect(find.text('ANÁLISIS'), findsWidgets);
      expect(find.text('FANTASY'), findsWidgets);
      expect(find.textContaining('PREMIOS'), findsWidgets);
      expect(find.text('LIGA'), findsWidgets);
      expect(find.text('CAMPEONATO'), findsWidgets);
      expect(tester.takeException(), isNull);

      final size = desktopSizes[index];
      await captureReviewImage(
        tester,
        'windows-shell-dark-${size.width.toInt()}x${size.height.toInt()}.png',
      );

      for (final (label, screenType) in desktopTabs) {
        final navigationItem = find.ancestor(
          of: find.text(label),
          matching: find.byType(InkWell),
        );
        expect(navigationItem, findsWidgets, reason: 'Navigation label $label');
        await tester.tap(navigationItem.last);
        // Some destinations contain live or progress animations. Pump several
        // deterministic frames instead of waiting for every ticker to stop.
        for (var frame = 0; frame < 5; frame++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(
          find.byType(screenType),
          findsOneWidget,
          reason:
              'Navigation must open the $label screen at ${desktopSizes[index]}',
        );
        if (screenType == HomeScreen) {
          expect(find.text('BAHRAIN GRAND PRIX'), findsWidgets);
        } else if (screenType == PredictionsScreen) {
          expect(find.text('PREDICCIONES'), findsOneWidget);
        } else if (screenType == FantasyScreen) {
          expect(find.textContaining('EQUIPO IDEAL'), findsOneWidget);
        } else if (screenType == CircuitScreen) {
          expect(find.text('GRANDES PREMIOS'), findsOneWidget);
        } else if (screenType == LeagueScreen) {
          expect(find.text('TU LIGA F1'), findsOneWidget);
        } else if (screenType == ChampionshipScreen) {
          expect(find.text('CLASIFICACIÓN'), findsOneWidget);
        }
        expect(
          find.ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics && widget.properties.selected == true,
            ),
          ),
          findsOneWidget,
          reason: '$label must be announced as selected',
        );
        expect(tester.takeException(), isNull);
      }
    }

    AppColors.brightness = Brightness.light;
    setGalleryViewport(tester, size: const Size(1280, 800));
    await tester.pumpWidget(
      ProviderScope(
        overrides: desktopOverrides,
        child: MaterialApp(
          theme: buildAppTheme().copyWith(platform: TargetPlatform.windows),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: RootShell(key: ValueKey('desktop-shell-light')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('RESUMEN'), findsWidgets);
    expect(tester.takeException(), isNull);
    await captureReviewImage(tester, 'windows-shell-light-1280x800.png');
  });

  testWidgets('Mi equipo: alineación guardada completa 5+2', (tester) async {
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester, size: const Size(360, 1000));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._populatedOverrides(),
          teamDecisionCenterProvider.overrideWith(
            (ref) async => _demoDecisionCenter,
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: MyTeamScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('5/5'), findsWidgets);
    expect(find.text('2/2'), findsWidgets);
    await captureReviewImage(tester, 'team-01-saved-5-plus-2-dark-360.png');
    final teamList = find
        .descendant(
          of: find.byType(MyTeamScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('1 cambio'),
      280,
      scrollable: teamList,
    );
    final oneChangeCard = find
        .ancestor(of: find.text('1 cambio'), matching: find.byType(RefCard))
        .first;
    await tester.ensureVisible(oneChangeCard);
    await tester.pumpAndSettle();
    await captureReviewImage(tester, 'team-02-decision-center-dark-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Equipo ideal: propuesta óptima con 7 activos', (tester) async {
    AppColors.brightness = Brightness.light;
    setGalleryViewport(tester, size: const Size(360, 1000));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._populatedOverrides(),
          optimalTeamProvider(
            TeamPriority.balanced,
          ).overrideWith((ref) async => _demoCombo),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: IdealScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('7/7'), findsOneWidget);
    await captureReviewImage(tester, 'ideal-01-optimal-team-light-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mercado: previsión con movimiento oficial publicado', (
    tester,
  ) async {
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester, size: const Size(360, 900));
    const forecast = PriceForecast(
      assetId: 'leclerc',
      currentPriceMillions: 26.4,
      expectedPoints: 31,
      previousPoints: [28, 35],
      projectedAveragePpm: 6.1,
      projectedDeltaMillions: .2,
      requiredForGood: 25,
      requiredForGreat: 34,
      bandProbabilities: [
        PriceBandProbability(
          band: PricePerformanceBand.terrible,
          probability: .08,
          priceDeltaMillions: -.2,
        ),
        PriceBandProbability(
          band: PricePerformanceBand.poor,
          probability: .22,
          priceDeltaMillions: -.1,
        ),
        PriceBandProbability(
          band: PricePerformanceBand.good,
          probability: .46,
          priceDeltaMillions: .1,
        ),
        PriceBandProbability(
          band: PricePerformanceBand.great,
          probability: .24,
          priceDeltaMillions: .2,
        ),
      ],
      hasOfficialHistory: true,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._populatedOverrides(),
          priceForecastsProvider.overrideWith((ref) async => [forecast]),
          publishedPriceMovementsProvider.overrideWith(
            (ref) async => const {
              'leclerc': PublishedPriceMovement(
                season: 2026,
                fromRound: 1,
                toRound: 2,
                previousPriceMillions: 15.2,
                currentPriceMillions: 15.4,
              ),
            },
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: MarketScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Charles Leclerc')), findsOneWidget);
    await captureReviewImage(tester, 'market-01-official-price-dark-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Plan: horizonte de tres GP con equipo y cambios', (
    tester,
  ) async {
    AppColors.brightness = Brightness.light;
    setGalleryViewport(tester, size: const Size(360, 760));
    final plannedRounds = [
      for (var index = 0; index < _demoRaces.length; index++)
        PlannedRound(
          projection: RoundProjection(
            season: 2026,
            round: _demoRaces[index].round,
            raceName: _demoRaces[index].raceName,
            hasSprint: index == 1,
            drivers: _demoPredictions,
            constructors: _demoConstructorPredictions,
          ),
          driverIds: _demoTeam.driverIds,
          constructorIds: _demoTeam.constructorIds,
          transfersOut: index == 1 ? const ['hamilton'] : const [],
          transfersIn: index == 1 ? const ['russell'] : const [],
          transferPenalty: 0,
          boostedDriverId: 'leclerc',
          expectedPoints: 118.5 - index * 4,
          projectedTeamValueMillions: 96.2 + index * .2,
          projectedPriceGainMillions: .4 - index * .1,
        ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._populatedOverrides(),
          strategyPlanProvider.overrideWith(
            (ref) async => MultiRoundPlan(
              rounds: plannedRounds,
              totalExpectedPoints: 343.5,
              totalProjectedPriceGainMillions: .6,
            ),
          ),
          chipAdviceProvider.overrideWith((ref) async => const []),
          latestDecisionReviewProvider.overrideWith(
            (ref) async => const DecisionReview(
              season: 2026,
              round: 1,
              raceName: 'Bahrain Grand Prix',
              teamPoints: 115,
              optimalPoints: 132,
              missedPoints: 17,
              boostImpact: 24,
              bestAssetId: 'leclerc',
              bestAssetPoints: 42,
              worstAssetId: 'piastri',
              worstAssetPoints: 12,
            ),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: StrategyScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Australian Grand Prix'), findsOneWidget);
    await captureReviewImage(tester, 'plan-01-first-round-light-360.png');
    final list = find
        .descendant(
          of: find.byType(StrategyScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('GP 3 · 2026'),
      300,
      scrollable: list,
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('GP 3 · 2026')).dy,
      greaterThanOrEqualTo(0),
    );
    await captureReviewImage(tester, 'plan-02-third-round-light-360.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Directo: sesión en curso con activos propios y rivales', (
    tester,
  ) async {
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester, size: const Size(360, 920));
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: LiveScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bahrain Grand Prix'), findsOneWidget);
    await captureReviewImage(tester, 'live-01-active-session-dark-360.png');
    expect(tester.takeException(), isNull);
  });
}

class _OfflineSync extends SyncController {
  @override
  SyncState build() => SyncState(lastSync: DateTime(2026, 3, 1));
}

class _NoReminders extends AlertSettingsNotifier {
  @override
  Future<AlertPreferences> build() async => const AlertPreferences();
}
