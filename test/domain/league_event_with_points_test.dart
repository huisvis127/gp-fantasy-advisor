import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/domain/league_points_window.dart';
import 'package:gp_fantasy_advisor/domain/models/league_analytics.dart';

void main() {
  const events = [
    LeagueEvent(gameDayId: 22, label: 'Qatar Grand Prix'),
    LeagueEvent(gameDayId: 23, label: 'Abu Dhabi Grand Prix'),
  ];
  LeagueMemberTrend member(List<double?> points) =>
      LeagueMemberTrend(key: 'a', name: 'A')..eventPoints = points;

  test('a just-raced GP without points falls back to the last scored GP', () {
    final chosen = leagueEventWithPoints(
      events: events,
      members: [
        member([120, null]),
      ],
      displayDay: 23,
    );
    expect(chosen!.event.gameDayId, 22);
    expect(chosen.pending, isTrue);
  });

  test('a GP with points is shown as is', () {
    final chosen = leagueEventWithPoints(
      events: events,
      members: [
        member([120, 98]),
      ],
      displayDay: 23,
    );
    expect(chosen!.event.gameDayId, 23);
    expect(chosen.pending, isFalse);
  });

  test('a GP missing from the capture also falls back', () {
    final chosen = leagueEventWithPoints(
      events: events.sublist(0, 1),
      members: [
        member([120]),
      ],
      displayDay: 23,
    );
    expect(chosen!.event.gameDayId, 22);
    expect(chosen.pending, isTrue);
  });

  test('no scored GP gives nothing', () {
    expect(
      leagueEventWithPoints(
        events: events,
        members: [
          member([null, null]),
        ],
        displayDay: 23,
      ),
      isNull,
    );
  });
}
