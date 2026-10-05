import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/home_insights_provider.dart';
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

      expect(picks?.$1.name, 'Driver B');
      expect(picks?.$1.points, 6);
      expect(picks?.$2.name, 'Driver A');
      expect(picks?.$2.points, 20);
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
          ..isCurrentUser = true,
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
}
