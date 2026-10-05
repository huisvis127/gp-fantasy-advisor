import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gp_fantasy_advisor/core/league_colors.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';
import 'package:gp_fantasy_advisor/domain/models/league_team_details.dart';
import 'package:gp_fantasy_advisor/ui/widgets/ref_widgets.dart';
import 'package:gp_fantasy_advisor/ui/widgets/league_team_weekend_details.dart';

void main() {
  testWidgets(
    'el equipo desplegado conserva su acento y separa dorsal de posición',
    (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      AppColors.brightness = Brightness.dark;
      const details = LeagueTeamDetails(
        gameDayId: 8,
        available: true,
        weekendPoints: 55,
        drivers: [
          LeagueTeamAssetDetails(
            assetId: 'driver',
            name: 'Piloto elegido',
            playerId: '7',
            points: 20,
            boostMultiplier: 2,
            isConstructor: false,
          ),
        ],
        constructors: [
          LeagueTeamAssetDetails(
            assetId: 'ferrari',
            name: 'Ferrari',
            playerId: '101',
            points: 15,
            boostMultiplier: 1,
            isConstructor: true,
          ),
        ],
      );

      Future<void> render(Color color) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: Scaffold(
              body: ListView(
                children: [
                  LeagueTeamStandingCard(
                    key: const ValueKey('team'),
                    name: 'Equipo elegido',
                    rank: 2,
                    totalPoints: 400,
                    color: color,
                    details: details,
                    onChooseColor: () {},
                    onRefresh: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final firstColor = LeagueColors.palette[29].color;
      await render(firstColor);
      expect(find.text('GP: 55 pts'), findsOneWidget);
      expect(find.text('Temporada: 400 pts'), findsOneWidget);
      expect(find.byTooltip('Posición actual: 2'), findsOneWidget);
      expect(
        tester.widget<RefCard>(find.byType(RefCard).first).borderColor,
        firstColor.withValues(alpha: .55),
      );
      await tester.tap(find.text('Equipo elegido'));
      await tester.pumpAndSettle();
      expect(find.text('ELEGIDO'), findsOneWidget);
      expect(find.text('FERRARI'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('40 pts'), findsOneWidget);
      expect(find.text('15 pts'), findsOneWidget);
      expect(find.text('×2'), findsOneWidget);
      final nextColor = LeagueColors.palette[35].color;
      await render(nextColor);
      expect(find.text('ELEGIDO'), findsOneWidget);
      expect(find.text('FERRARI'), findsOneWidget);
      expect(
        tester.widget<RefCard>(find.byType(RefCard).first).borderColor,
        nextColor.withValues(alpha: .55),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('un puesto y una jornada ausentes siguen como pendientes', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppColors.brightness = Brightness.dark;
    const details = LeagueTeamDetails(
      gameDayId: 0,
      available: false,
      drivers: [],
      constructors: [],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: ListView(
            children: [
              LeagueTeamStandingCard(
                name: 'Equipo sin captura',
                rank: null,
                totalPoints: null,
                color: LeagueColors.palette[29].color,
                details: details,
                onChooseColor: () {},
                onRefresh: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Posición actual no disponible'), findsOneWidget);
    expect(find.text('GP: Pendiente'), findsOneWidget);
    expect(find.text('Temporada: Pendiente'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    await tester.tap(find.text('Equipo sin captura'));
    await tester.pumpAndSettle();
    expect(find.text('PUNTOS DEL FIN DE SEMANA · GP —'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
