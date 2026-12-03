import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gp_fantasy_advisor/core/app_providers.dart';
import 'package:gp_fantasy_advisor/core/league_current_board_provider.dart';
import 'package:gp_fantasy_advisor/core/league_team_details_provider.dart';
import 'package:gp_fantasy_advisor/core/providers.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_auth_service.dart';
import 'package:gp_fantasy_advisor/domain/models/live_fantasy.dart';
import 'package:gp_fantasy_advisor/domain/models/my_team.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';
import 'package:gp_fantasy_advisor/ui/screens/league/league_screen.dart';
import 'package:gp_fantasy_advisor/ui/widgets/league_team_weekend_details.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Auth extends FantasyAuthService {
  _Auth(this.snapshot) : super(Dio(), loginBaseUrl: 'https://example.test');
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
  for (final scenario in ['hidden', 'before-cutoff', 'after-cutoff']) {
    testWidgets('league points window $scenario selects the correct scored GP', (
      tester,
    ) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final row = {
        'userGuid': 'rival',
        'teamNo': 1,
        'teamName': 'Rival Racing',
        'cur_rank': 1,
        'cur_points': 500,
      };
      final snapshot = <String, dynamic>{
        'gameDay': 3,
        'leagueCaptureCoverage': {
          'l': {
            'expectedTeams': 1,
            'currentTeams': 0,
            'completedTeams': 1,
            'completedGameDay': 2,
          },
        },
        'leagues': {
          'leagues': [
            {
              'league_id': 'l',
              'name': 'Liga',
              'league_type': 0,
              'TotalMembers': 1,
            },
          ],
        },
        'leaderboards': {
          'l': {
            'memRank': [row],
          },
        },
        'leagueEvents': [
          {'gameDayId': 2, 'label': 'GP anterior', 'isComplete': true},
        ],
        'leagueHistory': {
          'l': {
            '2': {
              'memRank': [
                {...row, 'gdPoints': 80},
              ],
            },
          },
        },
        'leagueCompletedTeamDetails': {
          'l': {
            'rival:1': {
              'gameDay': 2,
              'Data': {
                'Value': {
                  'userTeam': [
                    for (var i = 1; i <= 7; i++) {'playerId': '$i'},
                  ],
                  'capPlayerId': '1',
                },
              },
            },
          },
        },
      };
      final assets = [
        for (var i = 1; i <= 7; i++)
          <String, dynamic>{
            'id': '$i',
            'canonical_id': i == 1 ? 'hamilton' : 'asset$i',
            'display_name': i == 1 ? 'Lewis Hamilton' : 'Asset $i',
            'is_constructor': i > 5,
            'round': 2,
            'GamedayPoints': 10,
          },
      ];
      if (scenario != 'hidden') {
        (snapshot['leagueCaptureCoverage'] as Map)['l']['currentTeams'] = 1;
        snapshot['leagueTeamDetails'] = {
          'l': {
            'rival:1': {
              'gameDay': 3,
              'Data': {
                'Value': {
                  'userTeam': [
                    for (var i = 1; i <= 7; i++) {'playerId': '$i'},
                  ],
                  'capPlayerId': '1',
                },
              },
            },
          },
        };
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            leaguePointsNowProvider.overrideWith(
              (ref) => Stream.value(
                scenario == 'after-cutoff'
                    ? DateTime(2026, 10, 8)
                    : DateTime(2026, 10, 7, 23, 59),
              ),
            ),
            leaguePointsCalendarProvider.overrideWith(
              (ref) async => [
                Race(
                  season: 2026,
                  round: 2,
                  raceName: 'GP anterior',
                  circuitId: 'old',
                  circuitName: 'Old',
                  country: 'X',
                  date: DateTime(2026, 9, 27),
                ),
                Race(
                  season: 2026,
                  round: 3,
                  raceName: 'GP siguiente',
                  circuitId: 'next',
                  circuitName: 'Next',
                  country: 'X',
                  date: DateTime(2026, 10, 11),
                  sessions: [
                    RaceSession(
                      'Clasificación',
                      DateTime(2026, 10, 10),
                      DateTime(2026, 10, 10, 16),
                    ),
                  ],
                ),
              ],
            ),
            fantasyAuthServiceProvider.overrideWithValue(_Auth(snapshot)),
            myTeamProvider.overrideWith(_NoTeam.new),
            leagueCurrentBoardProvider('l').overrideWith(
              (ref) async => {
                'memRank': [row],
              },
            ),
            leagueWeekendAssetsProvider(3).overrideWith(
              (ref) async => scenario == 'hidden'
                  ? []
                  : [
                      for (final asset in assets)
                        {...asset, 'round': 3, 'GamedayPoints': 20},
                    ],
            ),
            leagueWeekendAssetsProvider(2).overrideWith((ref) async => assets),
            liveFantasyProvider.overrideWith(
              (ref) => Stream.value(
                LiveFantasySnapshot(
                  season: 2026,
                  round: 3,
                  meetingName: 'Próximo GP',
                  sessionName: 'Race',
                  isLive: false,
                  isLocked: false,
                  updatedAt: DateTime(2026),
                  assets: [],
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
      expect(
        find.text(
          'Alineaciones: ${scenario == 'hidden' ? 0 : 1}/1 del GP actual · 1/1 del GP 2',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Rival Racing').first);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'PUNTOS DEL FIN DE SEMANA · GP ${scenario == 'after-cutoff' ? 3 : 2}',
        ),
        findsOneWidget,
      );
      final lineup = tester
          .widget<LeagueTeamWeekendDetails>(
            find.byType(LeagueTeamWeekendDetails),
          )
          .details;
      expect(lineup.available, isTrue);
      expect(lineup.drivers, hasLength(5));
      expect(lineup.constructors, hasLength(2));
      expect(lineup.drivers.first.name, 'Lewis Hamilton');
      expect(lineup.gameDayId, scenario == 'after-cutoff' ? 3 : 2);
      expect(
        lineup.drivers.first.boostedPoints,
        scenario == 'after-cutoff' ? 40 : 20,
      );
      expect(find.textContaining('La captura no incluye'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
