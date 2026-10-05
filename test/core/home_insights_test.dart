import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/home_insights_provider.dart';
import 'package:gp_fantasy_advisor/core/league_colors.dart';
import 'package:gp_fantasy_advisor/domain/models/league_access.dart';
import 'package:gp_fantasy_advisor/domain/models/league_analytics.dart';
import 'package:gp_fantasy_advisor/domain/models/league_team_details.dart';

void main() {
  test(
    'league driver picks use available scored drivers and captain points',
    () {
      final picks = summarizeLeagueDriverPicks([
        const LeagueTeamAssetDetails(
          assetId: 'driver_a',
          name: 'Driver A',
          playerId: 'a',
          points: 10,
          boostMultiplier: 2,
          isConstructor: false,
        ),
        const LeagueTeamAssetDetails(
          assetId: 'driver_a',
          name: 'Driver A',
          playerId: 'a2',
          points: 10,
          boostMultiplier: 2,
          isConstructor: false,
        ),
        const LeagueTeamAssetDetails(
          assetId: 'driver_b',
          name: 'Driver B',
          playerId: 'b',
          points: 6,
          boostMultiplier: 1,
          isConstructor: false,
        ),
        const LeagueTeamAssetDetails(
          assetId: 'driver_c',
          name: 'Driver C',
          playerId: 'c',
          points: null,
          boostMultiplier: 1,
          isConstructor: false,
        ),
      ]);

      expect(picks?.$1.name, 'Driver A');
      expect(picks?.$1.points, 20);
      expect(picks?.$1.assetId, 'driver_a');
      expect(picks?.$1.usedBy, 2);
      expect(picks?.$2.name, 'Driver B');
      expect(picks?.$2.points, 6);
    },
  );

  test('does not invent driver pick extremes when no scores are available', () {
    expect(summarizeLeagueDriverPicks(const []), isNull);
  });

  test(
    'round league rows rank only same-event points and preserve missing data',
    () {
      final rows = leagueRoundRows([
        LeagueMemberTrend(key: 'me', name: 'A Team')
          ..eventPoints = const [100.0]
          ..isCurrentUser = true
          ..currentRank = 4
          ..currentTotal = 650.0,
        LeagueMemberTrend(key: 'b', name: 'B Team')
          ..eventPoints = const [100.0],
        LeagueMemberTrend(key: 'c', name: 'C Team')..eventPoints = const [null],
      ], 0);

      expect(rows.map((row) => row.name), ['A Team', 'B Team', 'C Team']);
      expect(rows[0].position, 1);
      expect(rows[1].position, 1);
      expect(rows[2].position, isNull);
      expect(rows[2].points, isNull);
      expect(rows[0].isCurrentUser, isTrue);
      expect(rows[0].seasonPosition, 4);
      expect(rows[0].seasonPoints, 650);
    },
  );

  test('round rows retain league member identity for stable team colors', () {
    final members = [
      LeagueMemberTrend(key: 'owner:7', name: 'Reused team name')
        ..eventPoints = const [10.0],
    ];
    final row = leagueRoundRows(members, 0, 'league-42').single;

    expect(row.leagueId, 'league-42');
    expect(row.memberKey, 'owner:7');
    final saved = LeagueColors.palette[7].color;
    expect(
      LeagueColors.resolve(row.leagueId, row.memberKey, {'owner:7': 7}),
      saved,
    );
    expect(
      LeagueColors.resolve(row.leagueId, row.memberKey, const {}),
      LeagueColors.forIdentity('league-42', 'owner:7'),
    );
    expect(
      LeagueColors.indexForIdentity('league-42', 'owner:7'),
      LeagueColors.indexForIdentity('league-42', 'owner:7'),
    );
    expect(
      LeagueColors.indexForIdentity('league-42', 'owner:7'),
      isNot(LeagueColors.indexForIdentity('league-42', 'owner:8')),
    );
  });

  test(
    'round rows retain canonical identities and their saved color aliases',
    () {
      const aliases = {
        'socialId:7': 'officialteamid:7',
        'GUID:old-7': 'officialteamid:7',
      };
      final row = leagueRoundRows(
        [LeagueMemberTrend(key: 'officialteamid:7', name: 'Canonical team')],
        0,
        'league-42',
        aliases,
      ).single;

      expect(row.memberKey, 'officialteamid:7');
      expect(row.memberAliases, containsAll(['socialId:7', 'GUID:old-7']));
    },
  );

  test('event lineup must match the selected completed event', () {
    const matching = LeagueTeamDetails(
      gameDayId: 7,
      available: true,
      drivers: [],
      constructors: [],
    );
    const stale = LeagueTeamDetails(
      gameDayId: 6,
      available: true,
      drivers: [],
      constructors: [],
    );
    const missing = LeagueTeamDetails(
      gameDayId: 7,
      available: false,
      drivers: [],
      constructors: [],
    );

    expect(leagueDetailsMatchEvent(matching, 7), isTrue);
    expect(leagueDetailsMatchEvent(stale, 7), isFalse);
    expect(leagueDetailsMatchEvent(missing, 7), isFalse);
  });

  test(
    'uses completed-day roster over current-day and rejects stale roster',
    () {
      final snapshot = <String, dynamic>{
        'gameDay': 3,
        'leaderboards': {
          'league': {
            'memrank': [
              {
                'teamid': 'officialteamid',
                'teamno': 7,
                'guid': 'GUID:old-7',
                'socialid': 'socialId:7',
                'teamname': 'Rival',
              },
            ],
          },
        },
        'leagueCompletedTeamDetails': {
          'league': {
            'socialId:7': {
              'gameDay': 2,
              'Data': {
                'Value': {
                  'capPlayerId': 44,
                  'userTeam': [
                    {
                      'playerid': [44, 45, 46, 47, 48, 49, 50],
                    },
                  ],
                },
              },
            },
          },
        },
        'leagueTeamDetails': {
          'league': {
            'socialId:7': {
              'gameDay': 3,
              'Data': {
                'Value': {
                  'userTeam': [
                    {
                      'playerid': [99],
                    },
                  ],
                },
              },
            },
          },
        },
      };

      final eventSnapshot = leagueDetailsSnapshotForEvent(
        snapshot,
        'league',
        'officialteamid:7',
        2,
      );
      expect(eventSnapshot?['gameDay'], 2);
      final details = LeagueTeamDetails.fromSnapshot(
        eventSnapshot!,
        'league',
        LeagueMemberTrend(key: 'officialteamid:7', name: 'Rival'),
        [
          for (var id = 44; id <= 50; id++)
            {
              'id': '$id',
              'canonical_id': id == 44 ? 'alonso' : 'asset-$id',
              'display_name': id == 44 ? 'Fernando Alonso' : 'Asset $id',
              'position': id >= 49 ? 'constructor' : 'driver',
              'round': 2,
              'GamedayPoints': 8,
            },
          {
            'id': '99',
            'canonical_id': 'stale',
            'display_name': 'Stale Driver',
            'round': 3,
            'GamedayPoints': 99,
          },
        ],
      );
      expect(details.gameDayId, 2);
      final captain = details.drivers.singleWhere(
        (driver) => driver.playerId == '44',
      );
      expect(captain.boostedPoints, 16);

      final staleOnly = <String, dynamic>{
        'gameDay': 3,
        'leaderboards': {
          'league': {
            'memrank': [
              {
                'teamid': 'officialteamid',
                'teamno': 7,
                'guid': 'GUID:old-7',
                'socialid': 'socialId:7',
                'teamname': 'Rival',
              },
            ],
          },
        },
        'leagueCompletedTeamDetails': {
          'league': {
            'socialId:7': {'gameDay': 1},
          },
        },
        'leagueTeamDetails': {
          'league': {
            'socialId:7': {'gameDay': 3},
          },
        },
      };
      expect(
        leagueDetailsSnapshotForEvent(
          staleOnly,
          'league',
          'officialteamid:7',
          2,
        ),
        isNull,
      );
    },
  );

  test('league access must be confirmed and no larger than 20 teams', () {
    expect(isConfirmedLeagueWithinLimit(const LeagueAccess(null)), isFalse);
    expect(isConfirmedLeagueWithinLimit(const LeagueAccess(21)), isFalse);
    expect(isConfirmedLeagueWithinLimit(const LeagueAccess(20)), isTrue);
  });

  test('only explicit official DSQ/exclusion statuses count as such', () {
    expect(isOfficialDisqualificationStatus('Disqualified'), isTrue);
    expect(isOfficialDisqualificationStatus('Excluded'), isTrue);
    expect(isOfficialDisqualificationStatus('Accident'), isFalse);
    expect(isOfficialDisqualificationStatus('Finished'), isFalse);
  });

  test('decodes escaped league text and preserves literal plus signs', () {
    expect(
      decodeHomeFantasyText('DROIVE%20TO%20SURVIVE%20SEASON4'),
      'DROIVE TO SURVIVE SEASON4',
    );
    expect(decodeHomeFantasyText('A+B%20League'), 'A+B League');
  });
}
