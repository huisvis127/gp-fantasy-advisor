import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/app_providers.dart';
import 'package:gp_fantasy_advisor/core/league_current_board_provider.dart';
import 'package:gp_fantasy_advisor/core/league_team_details_provider.dart';
import 'package:gp_fantasy_advisor/core/providers.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_auth_service.dart';
import 'package:gp_fantasy_advisor/domain/models/league_analytics.dart';
import 'package:gp_fantasy_advisor/domain/models/my_team.dart';
import 'package:gp_fantasy_advisor/ui/screens/league/league_screen.dart';
import 'package:gp_fantasy_advisor/ui/widgets/league_team_weekend_details.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoTeam extends MyTeamNotifier {
  @override
  Future<MyTeam?> build() async => null;
}

void main() {
  for (final swaps in [false, true]) {
    testWidgets(
      'actual capture JavaScript survives partial save, restart and league rendering (swaps: $swaps)',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(430, 4000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        const channel = MethodChannel(
          'plugins.it_nomads.com/flutter_secure_storage',
        );
        final values = <String, String>{};
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              final args = call.arguments as Map?;
              final key = args?['key']?.toString();
              if (call.method == 'read') return values[key];
              if (call.method == 'write' && key != null) {
                values[key] = args!['value'] as String;
              }
              return null;
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null),
        );
        final capture = await tester.runAsync(
          () => Process.run('node', [
            'test/data/fixtures/run_capture.cjs',
            if (swaps) '--swaps',
          ]),
        );
        expect(capture!.exitCode, 0, reason: capture.stderr.toString());
        final payload =
            jsonDecode(capture.stdout as String) as Map<String, dynamic>;
        final auth = FantasyAuthService(
          Dio(),
          loginBaseUrl: 'https://example.test',
          storage: const FlutterSecureStorage(),
        );
        await auth.saveSessionSnapshot(jsonEncode(payload));
        // A later response lacks three rival rosters; it must not erase the saved GP.
        final partial = {
          ...payload,
          'leagueCompletedTeamDetails': {'four-teams': <String, dynamic>{}},
          'leagueCaptureCoverage': {
            'four-teams': {
              ...payload['leagueCaptureCoverage']['four-teams'],
              'completedTeams': 0,
            },
          },
        };
        await auth.saveSessionSnapshot(jsonEncode(partial));
        // Constructing a fresh service reads storage, rather than an in-memory copy.
        final restarted = FantasyAuthService(
          Dio(),
          loginBaseUrl: 'https://example.test',
          storage: const FlutterSecureStorage(),
        );
        final saved =
            jsonDecode((await restarted.readSessionSnapshot())!)
                as Map<String, dynamic>;
        expect(saved['leagueCompletedTeamDetails']['four-teams'], hasLength(4));
        expect(
          saved['leagueCaptureCoverage']['four-teams']['retainedCompletedTeams'],
          4,
        );
        final analytics = LeagueAnalytics.fromSnapshot(saved, 'four-teams');
        expect(analytics.members, hasLength(4));
        final assets = [
          for (var id = 101; id <= 109; id++)
            {
              'id': '$id',
              'canonical_id': 'driver$id',
              'display_name': 'Driver $id',
              'is_constructor': false,
              'round': 1,
              'GamedayPoints': 10,
            },
          for (var id = 201; id <= 205; id++)
            {
              'id': '$id',
              'canonical_id': 'constructor$id',
              'display_name': 'Constructor $id',
              'is_constructor': true,
              'round': 1,
              'GamedayPoints': 10,
            },
        ];
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fantasyAuthServiceProvider.overrideWithValue(restarted),
              myTeamProvider.overrideWith(_NoTeam.new),
              leagueCurrentBoardProvider('four-teams').overrideWith(
                (ref) async => {
                  'memRank': extractLeagueRows(
                    payload['leaderboards']['four-teams'],
                  ).take(2).toList(),
                },
              ),
              leaguePointsCalendarProvider.overrideWith((ref) async => []),
              leaguePointsNowProvider.overrideWith(
                (ref) => Stream.value(DateTime(2026, 11, 2)),
              ),
              leagueWeekendAssetsProvider(
                1,
              ).overrideWith((ref) async => assets),
              leagueWeekendAssetsProvider(2).overrideWith((ref) async => []),
              liveFantasyProvider.overrideWith((ref) => const Stream.empty()),
            ],
            child: MaterialApp(
              theme: buildAppTheme(),
              home: const Scaffold(body: LeagueScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final cards = tester
            .widgetList<LeagueTeamStandingCard>(
              find.byType(LeagueTeamStandingCard),
            )
            .toList();
        expect(cards, hasLength(4));
        for (final card in cards) {
          expect(card.details.available, isTrue, reason: card.name);
          final replaced = swaps && ['Rival A', 'Rival B'].contains(card.name);
          expect(card.details.drivers, hasLength(replaced ? 6 : 5));
          expect(
            card.details.drivers.where((asset) => asset.isReplaced),
            hasLength(replaced ? 1 : 0),
          );
          if (replaced) {
            expect(
              card.details.drivers.every((asset) => asset.points == null),
              isTrue,
            );
          }
          expect(card.details.constructors, hasLength(2));
          expect(card.details.gameDayId, 1);
          expect(card.details.retained, isTrue);
        }
        expect(
          cards
              .firstWhere((card) => card.name == 'Rival A')
              .details
              .weekendPoints,
          0,
        );
        expect(
          cards
              .firstWhere((card) => card.name == 'Rival B')
              .details
              .weekendPoints,
          -5,
        );
        expect(
          cards
              .firstWhere((card) => card.name == 'Rival C')
              .details
              .weekendPoints,
          99,
        );
        expect(find.text('Puntos del GP 1: 4/4 equipos'), findsOneWidget);
        if (swaps) {
          await tester.tap(
            find.descendant(
              of: find.byWidgetPredicate(
                (widget) =>
                    widget is LeagueTeamStandingCard &&
                    widget.name == 'Rival A',
              ),
              matching: find.text('Rival A'),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Sustituido durante el GP'), findsOneWidget);
          expect(
            find.textContaining('Hay sustituciones durante el GP.'),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
