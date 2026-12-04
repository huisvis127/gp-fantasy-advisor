import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gp_fantasy_advisor/core/league_current_board_provider.dart';
import 'package:gp_fantasy_advisor/core/league_team_details_provider.dart';
import 'package:gp_fantasy_advisor/core/providers.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_auth_service.dart';
import 'package:gp_fantasy_advisor/ui/screens/league/league_screen.dart';
import 'package:gp_fantasy_advisor/ui/widgets/league_team_weekend_details.dart';
import 'package:gp_fantasy_advisor/ui/widgets/partial_league_standings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Auth extends FantasyAuthService {
  _Auth(this.snapshot, {this.token})
    : super(Dio(), loginBaseUrl: 'https://example.test');
  final Map<String, dynamic>? snapshot;
  final String? token;
  @override
  Future<String?> readStoredToken() async => token;
  @override
  Future<String?> readSessionSnapshot() async =>
      snapshot == null ? null : jsonEncode(snapshot);
}

void main() {
  testWidgets('a token without a captured league offers the official capture', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fantasyAuthServiceProvider.overrideWithValue(
            _Auth(null, token: 'stored-token'),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: LeagueScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('CONECTAR Y CAPTURAR LIGAS'), findsOneWidget);
    expect(find.textContaining('falta importar las ligas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a league without an ID shows an actionable error', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fantasyAuthServiceProvider.overrideWithValue(
            _Auth({
              'leagues': {
                'leagues': [
                  {'league_type': 'private'},
                ],
              },
            }),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: LeagueScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ligas sin identificador'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final known in [true, false]) {
    testWidgets('opens a large league as a partial board '
        '${known ? 'from metadata' : 'after size check'}', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      SharedPreferences.setMockInitialValues({});
      var boardRequests = 0;
      var assetRequests = 0;
      final snapshot = <String, dynamic>{
        'gameDay': 2,
        'leagues': {
          'leagues': [
            {
              'league_id': 'large',
              'name': 'Liga grande',
              'league_type': 'private',
              if (known) 'TotalMembers': 10000,
            },
          ],
        },
        // This history must never be processed for an ineligible league.
        'leagueHistory': {
          'large': {
            '1': {
              'memRank': [
                for (var i = 0; i < 1000; i++)
                  {'userGuid': 'u$i', 'teamName': 'Equipo $i'},
              ],
            },
          },
        },
      };
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fantasyAuthServiceProvider.overrideWithValue(_Auth(snapshot)),
            leagueCurrentBoardProvider('large').overrideWith((ref) async {
              boardRequests++;
              return {
                'Value': {
                  'leaderboard': [
                    for (var i = 0; i < 31; i++)
                      {'user_guid': 'u$i', 'team_no': 1},
                  ],
                },
              };
            }),
            leagueWeekendAssetsProvider(2).overrideWith((ref) async {
              assetRequests++;
              return [];
            }),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const Scaffold(body: LeagueScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Una sola petición de clasificación (como Polewise Moto 88); nunca
      // alineaciones ni historial de una liga por encima del límite.
      expect(boardRequests, 1);
      expect(assetRequests, 0);
      expect(find.byType(PartialLeagueStandings), findsOneWidget);
      expect(find.textContaining('se ven las 14 primeras'), findsOneWidget);
      expect(find.text('Equipo 0'), findsNothing);
      expect(find.byType(LeagueTeamWeekendDetails), findsNothing);
      expect(find.text('ACTUALIZAR LIGAS E HISTORIAL'), findsNothing);
      final selector = tester.widget<DropdownButton<String>>(
        find.byType(DropdownButton<String>),
      );
      expect(selector.items!.single.enabled, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
