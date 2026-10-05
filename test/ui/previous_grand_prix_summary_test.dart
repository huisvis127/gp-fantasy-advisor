import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/home_insights_provider.dart';
import 'package:gp_fantasy_advisor/core/league_colors.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';
import 'package:gp_fantasy_advisor/ui/widgets/previous_grand_prix_summary.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../design/gallery_support.dart';

final _officialRace = Race(
  season: 2026,
  round: 15,
  raceName: 'Azerbaijan Grand Prix',
  circuitId: 'baku',
  circuitName: 'Baku City Circuit',
  country: 'Azerbaijan',
  date: DateTime(2026, 9, 20),
);

HomeInsights _summary({
  bool picks = true,
  int scoredTeams = 4,
  int totalTeams = 4,
}) => HomeInsights(
  // This reproduces the phone's mismatch between public and private data.
  completedRace: _officialRace,
  officialClassificationAvailable: true,
  leagueName: 'DRIVE TO SURVIVE SEASON4',
  leagueEventLabel: 'Bahrain Grand Prix',
  driverPicksAvailable: picks,
  bestDriverPick: picks
      ? const HomeDriverPick(
          assetId: 'leclerc',
          name: 'Charles Leclerc',
          points: 53,
          usedBy: 2,
        )
      : null,
  worstDriverPick: picks
      ? const HomeDriverPick(
          assetId: 'piastri',
          name: 'Oscar Piastri',
          points: -2,
          usedBy: 1,
        )
      : null,
  teamsWithScoredDriverPicks: scoredTeams,
  leagueTeamCount: totalTeams,
  leagueRows: const [
    HomeLeagueRoundRow(
      name: 'OROICLE Roid Bull Racing',
      points: 205,
      position: 1,
      isCurrentUser: false,
      leagueId: 'review-league',
      memberKey: 'demo:1',
      seasonPosition: 1,
      seasonPoints: 2874.5,
    ),
    HomeLeagueRoundRow(
      name: 'Luispeed',
      points: 164,
      position: 2,
      isCurrentUser: true,
      leagueId: 'review-league',
      memberKey: 'demo:2',
      seasonPosition: 2,
      seasonPoints: 2727.5,
    ),
    HomeLeagueRoundRow(
      name: 'Txarandaka Motorsport',
      points: 141,
      position: 3,
      isCurrentUser: false,
      leagueId: 'review-league',
      memberKey: 'demo:3',
      seasonPosition: 3,
      seasonPoints: 2541,
    ),
    HomeLeagueRoundRow(
      name: 'Coponos Racing',
      points: 118,
      position: 4,
      isCurrentUser: false,
      leagueId: 'review-league',
      memberKey: 'demo:4',
    ),
  ],
);

Future<void> _pumpSummary(
  WidgetTester tester,
  HomeInsights summary, {
  VoidCallback? onCapture,
}) => tester.pumpWidget(
  ProviderScope(
    child: MaterialApp(
      theme: buildAppTheme(),
      home: RepaintBoundary(
        key: const Key('review-capture'),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: PreviousGrandPrixSummary(
              summary: summary,
              catalog: const {},
              onCapture: onCapture ?? () {},
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(loadBundledDesignFonts);
  tearDown(() => AppColors.brightness = Brightness.dark);

  testWidgets('league points stay under their actual captured GP', (
    tester,
  ) async {
    setGalleryViewport(tester, size: const Size(360, 1100));
    await _pumpSummary(tester, _summary());
    expect(find.text('BAHRAIN GRAND PRIX'), findsOneWidget);
    expect(find.text('AZERBAIJAN GRAND PRIX'), findsNothing);
    expect(find.textContaining('feed consultado'), findsNothing);
    expect(find.textContaining('0/4'), findsNothing);
    expect(find.text('205'), findsOneWidget);
    expect(find.text('Posición 2 · 2727.5 pts'), findsOneWidget);
    expect(find.text('+53'), findsOneWidget);
    expect(find.text('-2'), findsOneWidget);
    expect(find.text('#16'), findsOneWidget);
    expect(find.text('En 2 equipos'), findsOneWidget);
    expect(tester.getSize(find.text('01')).height, lessThan(45));
    expect(
      tester.getTopLeft(find.text('+53')).dy,
      closeTo(tester.getTopLeft(find.text('-2')).dy, 1),
      reason: 'The paired cards must align their headline scores.',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing picks provide a working capture action', (tester) async {
    setGalleryViewport(tester, size: const Size(360, 1100));
    var calls = 0;
    await _pumpSummary(
      tester,
      _summary(picks: false),
      onCapture: () => calls++,
    );
    expect(find.text('+53'), findsNothing);
    await tester.tap(find.text('Actualizar liga'));
    expect(calls, 1);
    expect(find.text('164'), findsOneWidget);
  });

  testWidgets('partial scored lineups show progress and an update action', (
    tester,
  ) async {
    setGalleryViewport(tester, size: const Size(360, 1100));
    var calls = 0;
    await _pumpSummary(
      tester,
      _summary(scoredTeams: 1, totalTeams: 4),
      onCapture: () => calls++,
    );
    expect(find.text('Alineaciones con puntos: 1/4'), findsOneWidget);
    await tester.tap(find.text('Actualizar'));
    expect(calls, 1);
  });

  testWidgets('complete scored lineups omit the progress caption', (
    tester,
  ) async {
    setGalleryViewport(tester, size: const Size(360, 1100));
    await _pumpSummary(tester, _summary(scoredTeams: 4, totalTeams: 4));
    expect(find.textContaining('Alineaciones con puntos:'), findsNothing);
    expect(find.text('Actualizar'), findsNothing);
  });

  testWidgets('missing event scores do not become zero points', (tester) async {
    setGalleryViewport(tester);
    await _pumpSummary(
      tester,
      const HomeInsights(
        leagueEventLabel: 'GP 2',
        leagueRows: [
          HomeLeagueRoundRow(
            name: 'Equipo pendiente',
            points: null,
            position: null,
            isCurrentUser: true,
          ),
        ],
      ),
    );
    expect(find.text('Sin puntos'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    expect(find.textContaining('Posición'), findsNothing);
  });

  testWidgets('home rows use the persisted Mi Liga team color', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await LeagueColors.save('league-42', 'owner:7', 20);
    setGalleryViewport(tester);
    const row = HomeLeagueRoundRow(
      name: 'Reused team name',
      points: 24,
      position: 1,
      isCurrentUser: false,
      leagueId: 'league-42',
      memberKey: 'owner:7',
    );
    await _pumpSummary(tester, const HomeInsights(leagueRows: [row]));
    await tester.pumpAndSettle();

    final color = LeagueColors.resolve('league-42', 'owner:7', {'owner:7': 20});
    final rowWidget = tester.widget<Container>(
      find.byKey(const ValueKey('league-weekend-owner:7')),
    );
    final decoration = rowWidget.decoration! as BoxDecoration;
    expect((decoration.border! as Border).left.color, color);
    expect(color, LeagueColors.palette[20].color);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home rows fall back to a persisted legacy identity color', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await LeagueColors.save('league-42', 'socialId:7', 20);
    setGalleryViewport(tester);
    const row = HomeLeagueRoundRow(
      name: 'Canonical team',
      points: 24,
      position: 1,
      isCurrentUser: false,
      leagueId: 'league-42',
      memberKey: 'officialteamid:7',
      memberAliases: ['socialId:7'],
    );
    await _pumpSummary(tester, const HomeInsights(leagueRows: [row]));
    await tester.pumpAndSettle();

    final rowWidget = tester.widget<Container>(
      find.byKey(const ValueKey('league-weekend-officialteamid:7')),
    );
    final decoration = rowWidget.decoration! as BoxDecoration;
    expect(
      (decoration.border! as Border).left.color,
      LeagueColors.palette[20].color,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('canonical saved color takes priority over legacy aliases', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await LeagueColors.save('league-42', 'socialId:7', 20);
    await LeagueColors.save('league-42', 'officialteamid:7', 3);
    setGalleryViewport(tester);
    const row = HomeLeagueRoundRow(
      name: 'Canonical team',
      points: 24,
      position: 1,
      isCurrentUser: false,
      leagueId: 'league-42',
      memberKey: 'officialteamid:7',
      memberAliases: ['socialId:7'],
    );
    await _pumpSummary(tester, const HomeInsights(leagueRows: [row]));
    await tester.pumpAndSettle();

    final rowWidget = tester.widget<Container>(
      find.byKey(const ValueKey('league-weekend-officialteamid:7')),
    );
    final decoration = rowWidget.decoration! as BoxDecoration;
    expect(
      (decoration.border! as Border).left.color,
      LeagueColors.palette[3].color,
    );
    expect(tester.takeException(), isNull);
  });

  for (final mode in Brightness.values) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('phone summary $mode at text scale $scale', (tester) async {
        SharedPreferences.setMockInitialValues({});
        for (var i = 0; i < 4; i++) {
          await LeagueColors.save('review-league', 'demo:${i + 1}', i + 20);
        }
        AppColors.brightness = mode;
        setGalleryViewport(
          tester,
          size: const Size(360, 1100),
          textScale: scale,
        );
        await _pumpSummary(tester, _summary());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await captureReviewImage(
          tester,
          'home-previous-gp-${mode.name}-360-scale-$scale.png',
        );
      });
    }
  }
}
