import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/domain/engine/team_optimizer.dart';
import 'package:gp_fantasy_advisor/domain/models/prediction.dart';

AssetPrediction asset(String id, double points) => AssetPrediction(
  assetId: id,
  expectedPoints: points,
  winProbability: 0,
  podiumProbability: 0,
  top10Probability: 0,
  priceMillions: 10,
  breakdown: const {},
);

void main() {
  test('third net change is free only with one carried transfer', () {
    final drivers = [
      for (var i = 1; i <= 5; i++) asset('d$i', 10),
      asset('d6', 80),
      asset('d7', 70),
    ];
    final constructors = [asset('c1', 10), asset('c2', 10), asset('c3', 60)];
    List<TransferPlan> plans(int free) =>
        const TeamOptimizer().suggestTransfers(
          currentDriverIds: const ['d1', 'd2', 'd3', 'd4', 'd5'],
          currentConstructorIds: const ['c1', 'c2'],
          driverPredictions: drivers,
          constructorPredictions: constructors,
          remainingBudgetMillions: 0,
          freeTransfersAvailable: free,
        );
    final normal = plans(2).firstWhere((p) => p.numberOfTransfers == 3);
    final carried = plans(3).firstWhere((p) => p.numberOfTransfers == 3);
    expect(normal.extraTransferPenaltyApplied, -10);
    expect(carried.extraTransferPenaltyApplied, 0);
    expect(carried.netExpectedGain, normal.netExpectedGain + 10);
    expect(carried.resultingTeam.driverIds, hasLength(5));
    expect(carried.resultingTeam.constructorIds, hasLength(2));
    expect(carried.resultingTeam.totalCostMillions, 70);
  });
}
