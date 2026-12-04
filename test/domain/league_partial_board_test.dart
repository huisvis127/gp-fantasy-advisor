import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/domain/league_partial_board.dart';
import 'package:gp_fantasy_advisor/domain/models/league_access.dart';
import 'package:gp_fantasy_advisor/domain/models/league_analytics.dart';

Map<String, dynamic> _row(int rank, {bool me = false}) => {
  'userGuid': 'user-$rank',
  'teamno': 1,
  'teamName': 'Equipo $rank',
  'ovRank': rank,
  'ovPoints': 1000 - rank,
  if (me) 'isMe': true,
};

Map<String, dynamic> _snapshot(int teams, {int? myRank}) => {
  'gameDay': 5,
  'leaderboards': {
    'big': {
      'Data': {
        'Value': {
          'total_records': teams,
          'memRank': [
            for (var r = 1; r <= (teams < 50 ? teams : 50); r++)
              _row(r, me: r == myRank),
          ],
        },
      },
    },
  },
  'leagueHistory': {
    'big': {
      '4': {
        'memRank': [_row(1)],
      },
    },
  },
};

void main() {
  test('a league over the limit stays blocked for full analytics', () {
    final s = _snapshot(LeagueAccess.maxTeams + 10, myRank: 3);
    expect(LeagueAnalytics.fromSnapshot(s, 'big').members, isEmpty);
  });

  test('current board only reads the standings without history', () {
    final a = LeagueAnalytics.fromSnapshot(
      _snapshot(40, myRank: 22),
      'big',
      currentBoardOnly: true,
    );
    expect(a.members, hasLength(40));
    expect(a.events, hasLength(1));
    expect(a.members.where((m) => m.isCurrentUser).single.currentRank, 22);
  });

  test('outside the top 15: first 14 plus your row', () {
    final board = buildPartialLeagueBoard(
      LeagueAnalytics.fromSnapshot(
        _snapshot(40, myRank: 22),
        'big',
        currentBoardOnly: true,
      ),
      teamCount: 40,
    );
    expect(board.top, hasLength(14));
    expect(board.top.first.currentRank, 1);
    expect(board.top.last.currentRank, 14);
    expect(board.me!.currentRank, 22);
    expect(board.meInTop, isFalse);
  });

  test('inside the top 15: the first 15 and no extra row', () {
    final board = buildPartialLeagueBoard(
      LeagueAnalytics.fromSnapshot(
        _snapshot(40, myRank: 15),
        'big',
        currentBoardOnly: true,
      ),
    );
    expect(board.top, hasLength(15));
    expect(board.meInTop, isTrue);
    expect(board.me, isNull);
  });

  test('your team missing from the board shows the first 14 only', () {
    final board = buildPartialLeagueBoard(
      LeagueAnalytics.fromSnapshot(
        _snapshot(40),
        'big',
        currentBoardOnly: true,
      ),
    );
    expect(board.top, hasLength(14));
    expect(board.me, isNull);
    expect(board.meInTop, isFalse);
  });
}
