import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/data/repositories/league_board_refresh.dart';
import 'package:gp_fantasy_advisor/domain/models/league_analytics.dart';

Map<String, dynamic> _board(Map<String, num> points) => {
  'Value': {
    'leaderboard': [
      for (final entry in points.entries)
        {
          'user_guid': entry.key,
          'team_no': 1,
          'team_name': entry.key,
          'cur_points': entry.value,
        },
    ],
  },
};

void main() {
  test('las jornadas salen del calendario con su nombre y cierre', () {
    final events = leagueEventsFromFixtures([
      {
        'GamedayId': 22,
        'SessionType': 'Race',
        'MeetingName': 'Qatar Grand Prix',
        'MatchStatus': 4,
        'GDStatus': 4,
        'GDIsLocked': 1,
        'GDIsCurrent': 2,
      },
      {
        'GamedayId': 23,
        'SessionType': 'Qualifying',
        'MeetingName': 'Abu Dhabi Grand Prix',
        'MatchStatus': 4,
        'GDStatus': 4,
        'GDIsLocked': 1,
        'GDIsCurrent': 2,
      },
      {
        'GamedayId': 23,
        'SessionType': 'Race',
        'MeetingName': 'Abu Dhabi Grand Prix',
        'MatchStatus': 4,
        'GDStatus': 4,
        'GDIsLocked': 1,
        'GDIsCurrent': 2,
      },
    ]);
    expect(events, [
      {'gameDayId': 22, 'label': 'Qatar Grand Prix', 'isComplete': true},
      {'gameDayId': 23, 'label': 'Abu Dhabi Grand Prix', 'isComplete': true},
    ]);
    expect(leagueDaysToRefresh(events), [23, 22]);
  });

  test('los puntos provisionales guardados se sustituyen por los finales', () {
    // Captura hecha durante la carrera de Abu Dabi.
    final stale = <String, dynamic>{
      'gameDay': 23,
      'leagueEvents': [
        {'gameDayId': 22, 'label': 'Qatar Grand Prix', 'isComplete': true},
        {'gameDayId': 23, 'label': 'R23', 'isComplete': false},
      ],
      'leaderboards': {
        'liga': _board({'Luispeed': 4800, 'OROICLE': 5500}),
      },
      'leagueHistory': {
        'liga': {
          '22': _board({'Luispeed': 212, 'OROICLE': 195}),
          '23': _board({'Luispeed': 150, 'OROICLE': 66}),
        },
      },
    };

    final fresh = applyFreshLeagueBoards(
      stale,
      'liga',
      overall: _board({'OROICLE': 5626, 'Luispeed': 4955}),
      gameDays: {
        23: _board({'Luispeed': 306, 'OROICLE': 191}),
      },
      events: [
        {'gameDayId': 23, 'label': 'Abu Dhabi Grand Prix', 'isComplete': true},
      ],
    );

    final analytics = LeagueAnalytics.fromSnapshot(fresh, 'liga');
    final luis = analytics.members.firstWhere((m) => m.name == 'Luispeed');
    expect(analytics.events.last.label, 'Abu Dhabi Grand Prix');
    expect(analytics.events.last.isComplete, isTrue);
    expect(luis.eventPoints, [212, 306]);
    expect(luis.currentTotal, 4955);
    // La captura original no se modifica.
    expect(
      extractLeagueRows(
        (stale['leagueHistory'] as Map)['liga']['23'],
      ).first['cur_points'],
      150,
    );
  });

  test('una tabla vacía o con menos equipos no borra la guardada', () {
    final saved = <String, dynamic>{
      'leagueHistory': {
        'liga': {
          '23': _board({'a': 10, 'b': 20}),
        },
      },
    };
    final result = applyFreshLeagueBoards(
      saved,
      'liga',
      gameDays: {
        23: _board({'a': 99}),
      },
      overall: const {},
    );
    expect(
      extractLeagueRows((result['leagueHistory'] as Map)['liga']['23']),
      hasLength(2),
    );
    expect(result.containsKey('leaderboards'), isFalse);
  });
}
