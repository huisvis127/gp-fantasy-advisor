import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:gp_fantasy_advisor/core/app_providers.dart';
import 'package:gp_fantasy_advisor/core/circuit_championship_provider.dart';
import 'package:gp_fantasy_advisor/core/fantasy_standings_provider.dart';
import 'package:gp_fantasy_advisor/domain/models/circuit_race_summary.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';
import 'package:gp_fantasy_advisor/ui/screens/circuit/circuit_screen.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets(
    'shows the Grand Prix list and expands the selected race schedule on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final activeRace = Race(
        season: 2026,
        round: 1,
        raceName: 'Bahrain Grand Prix',
        circuitId: 'bahrain',
        circuitName: 'Bahrain International Circuit',
        country: 'Bahrain',
        date: DateTime(2026, 3, 8, 18),
      );
      final races = [
        activeRace,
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
        (index) => FantasyAssetInfo(
          id: 'driver-${index + 1}',
          name: 'Driver Pilot${(index + 1).toString().padLeft(2, '0')}',
          teamName: 'Team',
          position: index + 1,
          seasonPoints: 0,
          wins: 0,
          priceMillions: 15,
          expectedPoints: 0,
          kind: FantasyAssetKind.driver,
        ),
      );
      final driverCatalog = {for (final driver in drivers) driver.id: driver};
      final container = ProviderContainer(
        overrides: [
          selectedRaceProvider.overrideWith((ref) async => activeRace),
          circuitCalendarProvider.overrideWith(
            (ref) async => CircuitCached(races, isStale: false),
          ),
          fantasyAssetNameProvider.overrideWith((ref) async => driverCatalog),
          fantasyConstructorAssetInfoProvider.overrideWith(
            (ref) async => const [],
          ),
          weekendDataProvider.overrideWith((ref) async => const WeekendData()),
          driverPredictionsProvider.overrideWith((ref) async => const []),
          planningDriverPredictionsProvider.overrideWith(
            (ref, key) async => const [],
          ),
          circuitWinnersProvider.overrideWith(
            (ref, circuitId) async =>
                const CircuitCached(<CircuitRaceSummary>[], isStale: false),
          ),
          officialRaceResultsProvider.overrideWith(
            (ref, key) async => const CircuitCached([], isStale: false),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: CircuitScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.text('GANADORES DE ESTE CIRCUITO')).dy,
        lessThan(tester.getTopLeft(find.text('GRANDES PREMIOS')).dy),
      );

      final mainScroll = find
          .descendant(
            of: find.byType(CircuitScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Saudi Arabian Grand Prix'),
        -250,
        scrollable: mainScroll,
      );
      expect(find.text('Saudi Arabian Grand Prix'), findsWidgets);
      expect(container.read(selectedRoundProvider), isNull);
      final secondGrandPrix = find.ancestor(
        of: find.text('Saudi Arabian Grand Prix').first,
        matching: find.byType(ExpansionTile),
      );
      await tester.ensureVisible(secondGrandPrix);
      await tester.tap(secondGrandPrix);
      await tester.pumpAndSettle();
      expect(
        find.text('Jeddah Corniche Circuit · Saudi Arabia'),
        findsOneWidget,
      );
      expect(find.text('Clasificación'), findsOneWidget);
      expect(find.text('Carrera'), findsOneWidget);
      await tester.ensureVisible(find.text('Ver detalles del GP').last);
      await tester.tap(find.text('Ver detalles del GP').last);
      await tester.pumpAndSettle();
      expect(find.text('DETALLES DEL GP SELECCIONADO'), findsOneWidget);
      expect(find.text('Saudi Arabian Grand Prix'), findsWidgets);
      await tester.ensureVisible(
        find.text('Ver calendario de Grandes Premios'),
      );
      await tester.tap(find.text('Ver calendario de Grandes Premios'));
      await tester.pumpAndSettle();
      expect(find.text('GRANDES PREMIOS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
