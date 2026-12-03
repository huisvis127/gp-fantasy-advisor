import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gp_fantasy_advisor/core/circuit_championship_provider.dart';
import 'package:gp_fantasy_advisor/core/fantasy_standings_provider.dart';
import 'package:gp_fantasy_advisor/domain/models/championship_round_points.dart';
import 'package:gp_fantasy_advisor/ui/screens/championship/championship_screen.dart';

void main() {
  testWidgets('shows standalone drivers and constructors championship points', (
    tester,
  ) async {
    const driverInfo = FantasyAssetInfo(
      id: 'max_verstappen',
      name: 'Max Verstappen',
      teamName: 'Red Bull Racing',
      position: 1,
      seasonPoints: 0,
      wins: 0,
      priceMillions: 15,
      expectedPoints: 0,
      kind: FantasyAssetKind.driver,
    );
    const constructorInfo = FantasyAssetInfo(
      id: 'red_bull',
      name: 'Red Bull Racing',
      teamName: 'Red Bull Racing',
      position: 1,
      seasonPoints: 0,
      wins: 0,
      priceMillions: 15,
      expectedPoints: 0,
      kind: FantasyAssetKind.constructor,
    );
    final container = ProviderContainer(
      overrides: [
        fantasyAssetNameProvider.overrideWith(
          (ref) async => {driverInfo.id: driverInfo},
        ),
        fantasyConstructorAssetInfoProvider.overrideWith(
          (ref) async => const [constructorInfo],
        ),
        championshipPointsProvider.overrideWith(
          (ref) async => const CircuitCached([
            ChampionshipRoundPoints(
              round: 1,
              drivers: {'max_verstappen': 25},
              constructors: {'red_bull': 43},
            ),
            ChampionshipRoundPoints(round: 2, drivers: {}, constructors: {}),
          ], isStale: false),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: ChampionshipScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CLASIFICACIÓN'), findsOneWidget);
    expect(find.text('VERSTAPPEN'), findsOneWidget);
    expect(find.text('25'), findsNWidgets(2)); // R1 + total
    expect(
      find.byTooltip('Max Verstappen, GP R1: 25 puntos oficiales'),
      findsOneWidget,
    );
    expect(
      find.byTooltip('Max Verstappen, GP R2: sin dato publicado'),
      findsOneWidget,
    );

    await tester.tap(find.text('Constructores'));
    await tester.pumpAndSettle();
    expect(find.text('RED BULL RACING'), findsOneWidget);
    expect(find.text('43'), findsNWidgets(2)); // R1 + total
    expect(
      find.byTooltip('Red Bull Racing, GP R1: 43 puntos oficiales'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
