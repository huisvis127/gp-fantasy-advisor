import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/domain/models/fantasy_price.dart';
import 'package:gp_fantasy_advisor/domain/models/live_fantasy.dart';
import 'package:gp_fantasy_advisor/domain/models/my_team.dart';

LiveAssetScore asset(String id, double? points) => LiveAssetScore(
  assetId: id,
  assetType: FantasyAssetType.driver,
  displayName: id,
  points: points,
  projectedPoints: 0,
  selectedPercentage: 0,
  captainSelectedPercentage: 0,
  sessions: [],
);
LiveFantasySnapshot snapshot(List<LiveAssetScore> assets) =>
    LiveFantasySnapshot(
      season: 2026,
      round: 19,
      meetingName: 'Mexico',
      sessionName: 'Race',
      isLive: false,
      isLocked: true,
      updatedAt: DateTime.utc(2026, 11, 2),
      assets: assets,
    );

void main() {
  const team = MyTeam(
    driverIds: ['1', '2', '3', '4', '5'],
    constructorIds: ['6', '7'],
    remainingBudgetMillions: 0,
    boostedDriverId: '1',
  );
  test(
    'team total requires all seven official scores and boosts the captain once',
    () {
      expect(
        snapshot([
          for (var i = 1; i <= 7; i++) asset('$i', i == 1 ? 0 : 10),
        ]).pointsForTeam(team),
        60,
      );
      expect(
        snapshot([
          for (var i = 1; i <= 7; i++) asset('$i', i == 1 ? -5 : 10),
        ]).pointsForTeam(team),
        50,
      );
      expect(
        snapshot([
          for (var i = 1; i <= 7; i++) asset('$i', i == 4 ? null : 10),
        ]).pointsForTeam(team),
        isNull,
      );
      expect(
        snapshot([
          for (var i = 1; i <= 6; i++) asset('$i', 10),
        ]).pointsForTeam(team),
        isNull,
      );
    },
  );
  test('unpublished points sort after zero and negative scores', () {
    final assets = [
      asset('pending', null),
      asset('negative', -10),
      asset('zero', 0),
    ]..sort(compareLiveAssetScores);
    expect(assets.map((asset) => asset.assetId), [
      'zero',
      'negative',
      'pending',
    ]);
  });
}
