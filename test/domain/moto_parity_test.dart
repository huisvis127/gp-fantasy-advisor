import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/user_weights.dart';
import 'package:gp_fantasy_advisor/domain/league_podium_duel.dart';
import 'package:gp_fantasy_advisor/domain/models/league_analytics.dart';
import 'package:gp_fantasy_advisor/domain/models/prediction.dart';
import 'package:gp_fantasy_advisor/domain/weight_change_summary.dart';

AssetPrediction p(String id, double points) => AssetPrediction(
  assetId: id,
  expectedPoints: points,
  winProbability: 0,
  podiumProbability: 0,
  top10Probability: 0,
  priceMillions: 10,
  breakdown: const {},
);

LeagueMemberTrend member(
  String key,
  List<double?> points, {
  int? rank,
  bool me = false,
}) => LeagueMemberTrend(key: key, name: key.toUpperCase())
  ..eventPoints = points
  ..currentRank = rank
  ..isCurrentUser = me;

void main() {
  group('summarizeWeightChange', () {
    test('no change when order and points are identical', () {
      final s = summarizeWeightChange(
        [p('a', 20), p('b', 10)],
        [p('b', 10), p('a', 20)],
      );
      expect(s.changed, isFalse);
    });

    test('points-only change keeps order', () {
      final s = summarizeWeightChange(
        [p('a', 20), p('b', 10)],
        [p('a', 22), p('b', 10)],
      );
      expect(s.changed, isTrue);
      expect(s.movedAssets, 0);
    });

    test('reports moved assets and biggest riser', () {
      final s = summarizeWeightChange(
        [p('a', 30), p('b', 20), p('c', 10)],
        [p('c', 40), p('a', 30), p('b', 20)],
      );
      expect(s.movedAssets, 3);
      expect(s.biggestRiserId, 'c');
      expect(s.biggestRiserFrom, 3);
      expect(s.biggestRiserTo, 1);
    });
  });

  group('profiRebalanceGroup', () {
    test('only a complete pair containing the key restricts the group', () {
      const pair = ['vuelta_rapida', 'forma'];
      expect(profiRebalanceGroup('forma', pair), pair);
      expect(profiRebalanceGroup('consistencia', pair), isNull);
      expect(profiRebalanceGroup('forma', const ['forma']), isNull);
    });
  });

  group('league podium', () {
    test('uses the last complete GP with at least two scores', () {
      final analytics = LeagueAnalytics(
        events: const [
          LeagueEvent(gameDayId: 1, label: 'GP 1'),
          LeagueEvent(gameDayId: 2, label: 'GP 2'),
          LeagueEvent(gameDayId: 3, label: 'GP 3', isComplete: false),
        ],
        members: [
          member('a', [10, 50, 99]),
          member('b', [20, 70, null]),
          member('c', [30, null, null]),
          member('d', [40, 60, null]),
        ],
      );
      final podium = lastLeaguePodium(analytics)!;
      expect(podium.event.label, 'GP 2');
      expect([for (final x in podium.places) x.$1.key], ['b', 'd', 'a']);
    });

    test('returns null without verified points', () {
      final analytics = LeagueAnalytics(
        events: const [LeagueEvent(gameDayId: 1, label: 'GP 1')],
        members: [
          member('a', [null]),
          member('b', [12]),
        ],
      );
      expect(lastLeaguePodium(analytics), isNull);
    });
  });

  group('league duel', () {
    final analytics = LeagueAnalytics(
      events: const [
        LeagueEvent(gameDayId: 1, label: 'GP 1'),
        LeagueEvent(gameDayId: 2, label: 'GP 2'),
        LeagueEvent(gameDayId: 3, label: 'GP 3'),
      ],
      members: [
        member('leader', [50, 40, 30], rank: 1),
        member('me', [60, 20, null], rank: 2, me: true),
        member('third', [10, 10, 10], rank: 3),
      ],
    );

    test('default rival is the team just ahead', () {
      expect(defaultDuelRival(analytics), 'leader');
    });

    test('compares only GPs with both scores', () {
      final duel = buildLeagueDuel(analytics, 'leader')!;
      expect(duel.myWins, 1);
      expect(duel.rivalWins, 1);
      expect(duel.myTotal, 80);
      expect(duel.rivalTotal, 90);
      expect(duel.biggestGap!.event.label, 'GP 2');
    });

    test('no duel against yourself', () {
      expect(buildLeagueDuel(analytics, 'me'), isNull);
    });
  });
}
