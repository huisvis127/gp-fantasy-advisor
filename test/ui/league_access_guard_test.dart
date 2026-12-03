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
    testWidgets(
      'blocks a large league ${known ? 'before requests' : 'after size check'}',
      (tester) async {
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
        expect(boardRequests, known ? 0 : 1);
        expect(assetRequests, 0);
        expect(find.text('LÍMITE DE EQUIPOS'), findsOneWidget);
        expect(find.byType(LeagueTeamWeekendDetails), findsNothing);
        expect(find.text('ACTUALIZAR LIGAS E HISTORIAL'), findsNothing);
        final selector = tester.widget<DropdownButton<String>>(
          find.byType(DropdownButton<String>),
        );
        expect(selector.items!.single.enabled, false);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
