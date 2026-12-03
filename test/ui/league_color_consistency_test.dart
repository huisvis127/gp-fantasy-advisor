import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gp_fantasy_advisor/core/app_providers.dart';
import 'package:gp_fantasy_advisor/core/league_colors.dart';
import 'package:gp_fantasy_advisor/core/league_current_board_provider.dart';
import 'package:gp_fantasy_advisor/core/league_team_details_provider.dart';
import 'package:gp_fantasy_advisor/core/providers.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_auth_service.dart';
import 'package:gp_fantasy_advisor/domain/models/live_fantasy.dart';
import 'package:gp_fantasy_advisor/domain/models/my_team.dart';
import 'package:gp_fantasy_advisor/ui/screens/league/league_screen.dart';
import 'package:gp_fantasy_advisor/ui/widgets/ref_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SavedAuth extends FantasyAuthService {
  _SavedAuth(this.snapshot)
    : super(Dio(), loginBaseUrl: 'https://example.test');
  final Map<String, dynamic> snapshot;
  @override
  Future<String?> readStoredToken() async => null;
  @override
  Future<String?> readSessionSnapshot() async => jsonEncode(snapshot);
}

class _NoTeam extends MyTeamNotifier {
  @override
  Future<MyTeam?> build() async => null;
}

void main() {
  testWidgets(
    'rangos y zoom conservan puntos y permiten volver en ambas gráficas',
    (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 2800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rows = [
        {
          'userGuid': 'a',
          'teamno': 1,
          'teamName': 'Equipo A',
          'ovRank': 1,
          'ovPoints': 100,
          'gdPoints': 10,
        },
        {
          'userGuid': 'b',
          'teamno': 1,
          'teamName': 'Equipo B',
          'ovRank': 2,
          'ovPoints': 80,
          'gdPoints': 8,
        },
      ];
      final snapshot = <String, dynamic>{
        'gameDay': 8,
        'leagues': {
          'leagues': [
            {'league_id': 'l', 'name': 'Liga', 'league_type': 'private'},
          ],
        },
        'leagueEvents': [
          for (var i = 1; i <= 8; i++) {'gameDayId': i, 'label': 'GP$i'},
        ],
        'leaderboards': {
          'l': {'memRank': rows},
        },
        'leagueHistory': {
          'l': {
            for (var i = 1; i <= 8; i++) '$i': {'memRank': rows},
          },
        },
      };
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            leagueCurrentBoardProvider(
              'l',
            ).overrideWith((ref) async => {'memRank': rows}),
            fantasyAuthServiceProvider.overrideWithValue(_SavedAuth(snapshot)),
            myTeamProvider.overrideWith(_NoTeam.new),
            leagueWeekendAssetsProvider(8).overrideWith((ref) async => []),
            liveFantasyProvider.overrideWith(
              (ref) => Stream.value(
                LiveFantasySnapshot(
                  season: 2026,
                  round: 8,
                  meetingName: 'GP8',
                  sessionName: 'Race',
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
            home: const Scaffold(body: LeagueScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Últimos 3'));
      await tester.tap(find.text('Últimos 3'));
      await tester.pumpAndSettle();
      for (final chart in tester.widgetList<LineChart>(
        find.byType(LineChart),
      )) {
        expect(chart.data.minX, 5);
        expect(chart.data.lineBarsData, hasLength(2));
        expect(
          chart.data.lineBarsData.every((line) => line.dotData.show),
          isTrue,
        );
      }
      await tester.tap(find.text('Todo'));
      await tester.pumpAndSettle();
      for (var index = 0; index < 2; index++) {
        final chart = find.byType(LineChart).at(index);
        await tester.ensureVisible(chart);
        final center = tester.getCenter(chart);
        final first = await tester.startGesture(
          center.translate(-20, 0),
          pointer: 31,
        );
        final second = await tester.startGesture(
          center.translate(20, 0),
          pointer: 32,
        );
        await first.moveTo(center.translate(-100, 0));
        await second.moveTo(center.translate(100, 0));
        await tester.pump();
        await first.up();
        await second.up();
        await tester.pumpAndSettle();
        expect(tester.widget<LineChart>(chart).data.minX, greaterThan(0));
        expect(
          tester
              .widget<LineChart>(chart)
              .data
              .lineBarsData
              .every((line) => line.dotData.show),
          isTrue,
        );
        if (index == 0) {
          await tester.ensureVisible(find.text('Todo'));
          await tester.tap(find.text('Todo'));
        } else {
          await tester.tap(find.text('Restablecer zoom').last);
        }
        await tester.pumpAndSettle();
        expect(tester.widget<LineChart>(chart).data.minX, 0);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'elegir color actualiza clasificación, dos gráficas y medallero',
    (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      SharedPreferences.setMockInitialValues({});
      AppColors.brightness = Brightness.dark;
      tester.view.physicalSize = const Size(390, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final row = {
        'userGuid': 'a',
        'teamno': 1,
        'teamName': 'Mi equipo',
        'ovRank': 1,
        'ovPoints': 310,
        'gdPoints': 40,
      };
      final snapshot = <String, dynamic>{
        'gameDay': 2,
        'leagues': {
          'leagues': [
            {'league_id': 'l', 'name': 'Liga', 'league_type': 'private'},
          ],
        },
        'leagueEvents': [
          {'gameDayId': 1, 'label': 'GP1'},
          {'gameDayId': 2, 'label': 'GP2'},
        ],
        'leaderboards': {
          'l': {
            'memRank': [row],
          },
        },
        'leagueHistory': {
          'l': {
            '1': {
              'memRank': [
                {...row, 'gdPoints': 30},
              ],
            },
            '2': {
              'memRank': [row],
            },
          },
        },
      };
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            leagueCurrentBoardProvider('l').overrideWith(
              (ref) async => {
                'memRank': [row],
              },
            ),
            fantasyAuthServiceProvider.overrideWithValue(_SavedAuth(snapshot)),
            myTeamProvider.overrideWith(_NoTeam.new),
            leagueWeekendAssetsProvider(2).overrideWith((ref) async => []),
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
            home: const Scaffold(body: LeagueScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Cambiar color de Mi equipo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rojo neón'));
      await tester.pumpAndSettle();

      final selected = LeagueColors.palette[20].color;
      expect(find.text('Mi equipo'), findsNWidgets(4));
      expect(find.byTooltip('Posición actual: 1'), findsOneWidget);
      expect(find.text('GP: 40 pts'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is RefCard &&
              widget.borderColor == selected.withValues(alpha: .55),
        ),
        findsOneWidget,
      );
      final charts = tester
          .widgetList<LineChart>(find.byType(LineChart))
          .toList();
      expect(charts, hasLength(2));
      for (final chart in charts) {
        expect(chart.data.lineBarsData.single.color, selected);
      }
      expect(await LeagueColors.load('l'), {'a:1': 20});
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('la tabla oficial corrige una captura vieja con siete filas', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    AppColors.brightness = Brightness.dark;
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final liveRows = List.generate(
      4,
      (i) => {
        'social_id': 's$i',
        'user_guid': 'g$i',
        'team_no': 1,
        'team_name': 'Equipo $i',
        'cur_rank': i + 1,
        'cur_points': 400 - i * 10,
      },
    );
    final snapshot = <String, dynamic>{
      'gameDay': 2,
      'leagues': {
        'leagues': [
          {'league_id': 'l', 'name': 'Liga', 'league_type': 'private'},
        ],
      },
      'leaderboards': {
        'l': {
          'memRank': [
            ...liveRows,
            for (var i = 0; i < 3; i++)
              {'userGuid': 'ghost$i', 'teamName': 'Duplicado $i'},
          ],
        },
      },
      'leagueHistory': {
        'l': {
          '1': {
            'memRank': [
              for (var i = 0; i < 4; i++)
                {
                  'userGuid': 'g$i',
                  'teamName': 'Equipo $i',
                  'gdPoints': 100 - i * 10,
                },
            ],
          },
        },
      },
    };
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leagueCurrentBoardProvider('l').overrideWith(
            (ref) async => {
              'Value': {'leaderboard': liveRows},
            },
          ),
          fantasyAuthServiceProvider.overrideWithValue(_SavedAuth(snapshot)),
          myTeamProvider.overrideWith(_NoTeam.new),
          liveFantasyProvider.overrideWith(
            (ref) => Stream.value(
              LiveFantasySnapshot(
                season: 2026,
                round: 2,
                meetingName: 'GP2',
                sessionName: 'Race',
                isLive: false,
                isLocked: true,
                updatedAt: DateTime(2026),
                assets: [],
              ),
            ),
          ),
          leagueWeekendAssetsProvider(2).overrideWith((ref) async => []),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: LeagueScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('4 EQUIPOS'), findsOneWidget);
    expect(find.textContaining('Duplicado'), findsNothing);
    expect(find.text('#5'), findsNothing);
    expect(find.text('Temporada: 400 pts'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
