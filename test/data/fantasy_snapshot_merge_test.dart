import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/data/repositories/fantasy_snapshot_merge.dart';

Map<String, dynamic> snapshot({
  String guid = 'account',
  int season = 2026,
  int day = 20,
}) => {
  'guid': guid,
  'season': season,
  'gameDay': day,
  'capturedAt': '2026-11-02T12:00:00Z',
};

Map<String, dynamic> roster(int day) => {
  'gameDay': day,
  'Data': {
    'Value': {
      'userTeam': [
        for (var i = 0; i < 7; i++) {'playerId': i + 1},
      ],
    },
  },
};

void main() {
  test(
    'partial update retains same-day rosters and other leagues without mutating either capture',
    () {
      final previous = {
        ...snapshot(),
        'leagueTeamDetails': {
          'a': {'rival:1': roster(20)},
          'b': {'other:1': roster(20)},
        },
        'leagueCompletedTeamDetails': {
          'a': {'rival:1': roster(19)},
        },
        'leaderboards': {
          'a': {
            'memRank': [
              {'userGuid': 'rival', 'teamNo': 1},
            ],
          },
        },
        'leagueHistory': {
          'a': {
            '19': {
              'memRank': [
                {'userGuid': 'rival', 'teamNo': 1, 'gdPoints': 0},
              ],
            },
          },
        },
      };
      final incoming = {
        ...snapshot(),
        'capturedAt': '2026-11-02T13:00:00Z',
        'leagueTeamDetails': {'a': <String, dynamic>{}},
        'leagueCompletedTeamDetails': {'a': <String, dynamic>{}},
        'leagueCaptureCoverage': {
          'a': {
            'expectedTeams': 1,
            'currentTeams': 0,
            'completedTeams': 0,
            'completedGameDay': 19,
          },
        },
      };
      final merged = mergeFantasySnapshots(previous, incoming);
      final retained = merged['leagueTeamDetails']['a']['rival:1'];
      expect(retained['retained'], isTrue);
      expect(retained['gameDay'], 20);
      expect(retained['capturedAt'], previous['capturedAt']);
      expect(merged['leagueTeamDetails']['b']['other:1']['gameDay'], 20);
      expect(
        merged['leagueCompletedTeamDetails']['a']['rival:1']['gameDay'],
        19,
      );
      expect(merged['leagueHistory']['a']['19']['memRank'][0]['gdPoints'], 0);
      expect(merged['leagueCaptureCoverage']['a']['retainedCurrentTeams'], 1);
      expect(previous['leagueTeamDetails']['a']['rival:1']['retained'], isNull);
      expect(incoming['leagueTeamDetails']['a'], isEmpty);
    },
  );

  test('never relabels a previous GP lineup as the current GP', () {
    final previous = {
      ...snapshot(day: 19),
      'teamDetails': {'1': roster(19)},
      'leagueTeamDetails': {
        'a': {'rival:1': roster(19)},
      },
    };
    final incoming = {
      ...snapshot(day: 20),
      'teamDetails': <String, dynamic>{},
      'leagueTeamDetails': {'a': <String, dynamic>{}},
      'leagueCaptureCoverage': {
        'a': {'expectedTeams': 1},
      },
    };
    final merged = mergeFantasySnapshots(previous, incoming);
    expect(merged['teamDetails'], isEmpty);
    expect(merged['leagueTeamDetails']['a'], isEmpty);
  });

  test(
    'accounts, explicit seasons and blocked leagues do not inherit old league data',
    () {
      final previous = {
        ...snapshot(),
        'leagueTeamDetails': {
          'a': {'rival:1': roster(20)},
        },
      };
      expect(
        mergeFantasySnapshots(
          previous,
          snapshot(guid: 'other'),
        )['leagueTeamDetails'],
        isNull,
      );
      expect(
        mergeFantasySnapshots(
          previous,
          snapshot(season: 2027),
        )['leagueTeamDetails'],
        isNull,
      );
      final merged = mergeFantasySnapshots(previous, {
        ...snapshot(),
        'leagueAccess': {
          'a': {'blocked': true, 'teamCount': 31},
        },
      });
      expect(merged['leagueTeamDetails']['a'], isNull);
    },
  );

  test(
    'a partial classification or empty history does not erase a fuller capture',
    () {
      final board = {
        'memRank': [
          for (var i = 1; i <= 4; i++)
            {'teamId': 'team$i', 'teamNo': 1, 'gdPoints': i},
        ],
      };
      final previous = {
        ...snapshot(),
        'leaderboards': {'a': board},
        'leagueHistory': {
          'a': {'19': board},
        },
      };
      final incoming = {
        ...snapshot(),
        'leaderboards': {
          'a': {
            'memRank': [
              {'teamId': 'team1', 'teamNo': 1},
            ],
          },
        },
        'leagueHistory': {
          'a': {'19': <String, dynamic>{}},
        },
        'leagueCaptureCoverage': {
          'a': {'expectedTeams': 4},
        },
      };
      final merged = mergeFantasySnapshots(previous, incoming);
      expect(merged['leaderboards']['a']['memRank'], hasLength(4));
      expect(merged['leaderboards']['a']['retainedAt'], previous['capturedAt']);
      expect(merged['leagueHistory']['a']['19']['memRank'], hasLength(4));
    },
  );
}
