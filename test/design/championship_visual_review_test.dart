import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gp_fantasy_advisor/core/circuit_championship_provider.dart';
import 'package:gp_fantasy_advisor/core/fantasy_standings_provider.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';
import 'package:gp_fantasy_advisor/domain/models/championship_round_points.dart';
import 'package:gp_fantasy_advisor/ui/screens/championship/championship_screen.dart';

import 'gallery_support.dart';

void main() {
  tearDown(() => AppColors.brightness = Brightness.dark);

  testWidgets('Campeonato: capturas a 360 px en tema claro y oscuro', (
    tester,
  ) async {
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester, size: const Size(360, 820));
    await loadBundledDesignFonts();
    const driverIds = [
      'antonelli',
      'russell',
      'hamilton',
      'norris',
      'leclerc',
      'piastri',
      'max_verstappen',
      'hadjar',
      'gasly',
      'lawson',
      'bearman',
      'colapinto',
    ];
    const constructorIds = [
      'mercedes',
      'red_bull',
      'ferrari',
      'mclaren',
      'aston_martin',
      'alpine',
      'williams',
      'racing_bulls',
      'audi',
      'haas',
    ];
    final drivers = List.generate(
      driverIds.length,
      (index) => FantasyAssetInfo(
        id: driverIds[index],
        name: 'Piloto ${index + 1}',
        teamName: 'Escudería',
        position: index + 1,
        seasonPoints: 0,
        wins: 0,
        priceMillions: 15,
        expectedPoints: 0,
        kind: FantasyAssetKind.driver,
      ),
    );
    final constructors = List.generate(
      constructorIds.length,
      (index) => FantasyAssetInfo(
        id: constructorIds[index],
        name: 'Escudería ${index + 1}',
        teamName: 'Escudería ${index + 1}',
        position: index + 1,
        seasonPoints: 0,
        wins: 0,
        priceMillions: 15,
        expectedPoints: 0,
        kind: FantasyAssetKind.constructor,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fantasyAssetNameProvider.overrideWith(
            (ref) async => {for (final item in drivers) item.id: item},
          ),
          fantasyConstructorAssetInfoProvider.overrideWith(
            (ref) async => constructors,
          ),
          championshipPointsProvider.overrideWith(
            (ref) async => CircuitCached([
              for (var round = 1; round <= 4; round++)
                ChampionshipRoundPoints(
                  round: round,
                  drivers: {
                    for (var i = 0; i < driverIds.length; i++)
                      driverIds[i]: (26 - i).toDouble(),
                  },
                  constructors: {
                    for (var i = 0; i < constructorIds.length; i++)
                      constructorIds[i]: (45 - i).toDouble(),
                  },
                ),
            ], isStale: false),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: ChampionshipScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await captureReviewImage(tester, 'championship-01-drivers-dark-360.png');

    await tester.tap(find.text('Constructores'));
    await tester.pumpAndSettle();
    expect(find.text('Red Bull Racing'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await captureReviewImage(
      tester,
      'championship-02-constructors-dark-360.png',
    );

    AppColors.brightness = Brightness.light;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fantasyAssetNameProvider.overrideWith(
            (ref) async => {for (final item in drivers) item.id: item},
          ),
          fantasyConstructorAssetInfoProvider.overrideWith(
            (ref) async => constructors,
          ),
          championshipPointsProvider.overrideWith(
            (ref) async => CircuitCached([
              for (var round = 1; round <= 4; round++)
                ChampionshipRoundPoints(
                  round: round,
                  drivers: {
                    for (var i = 0; i < driverIds.length; i++)
                      driverIds[i]: (26 - i).toDouble(),
                  },
                  constructors: {
                    for (var i = 0; i < constructorIds.length; i++)
                      constructorIds[i]: (45 - i).toDouble(),
                  },
                ),
            ], isStale: false),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const RepaintBoundary(
            key: Key('review-capture'),
            child: Scaffold(body: ChampionshipScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await captureReviewImage(
      tester,
      'championship-03-constructors-light-360.png',
    );
    await tester.tap(find.text('Pilotos'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await captureReviewImage(tester, 'championship-04-drivers-light-360.png');
  });
}
