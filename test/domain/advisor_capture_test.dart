import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/domain/models/advisor_capture.dart';

AdvisorCapture sample({
  int round = 1,
  String stage = 'FP1',
  int hour = 10,
  int penalty = 0,
  int free = 2,
  List<String> transfers = const [],
}) => AdvisorCapture(
  season: 2026,
  round: round,
  raceName: 'GP',
  stage: stage,
  savedAt: DateTime.utc(2026, 1, 1, hour),
  deadline: DateTime.utc(2026, 1, 1, 12),
  driverIds: const ['a', 'b', 'c', 'd', 'e'],
  constructorIds: const ['f', 'g'],
  boostedDriverId: 'a',
  bankMillions: 1,
  costMillions: 99,
  expectedPoints: 100,
  transfersIn: transfers,
  transfersOut: const [],
  transferPenalty: penalty,
  freeTransfersAllowed: free,
);

void main() {
  test('actual F1 total adds X2 once and deducts paid net changes', () {
    final capture = sample(penalty: 10);
    final points = {
      'a': -10.0,
      'b': 20.0,
      'c': 15.0,
      'd': 1.0,
      'e': 2.0,
      'f': 30.0,
      'g': 8.0,
    };
    expect(capture.actualPoints(points), 46);
    points.remove('g');
    expect(capture.actualPoints(points), isNull);
  });
  test('only latest pre-lock stage counts once for each GP', () {
    final first = sample();
    final last = sample(stage: 'FP2', hour: 11);
    final expired = sample(stage: 'FP3', hour: 12);
    final effective = effectiveAdvisorRounds([last, first, expired]);
    expect(effective, [last]);
    expect(
      expired.actualPoints({
        for (final id in ['a', 'b', 'c', 'd', 'e', 'f', 'g']) id: 1.0,
      }),
      isNull,
    );
  });
  test('carry one unused free transfer only into adjacent season round', () {
    expect(advisorFreeTransfers(sample(transfers: ['x']), 2026, 2), 3);
    expect(advisorFreeTransfers(sample(transfers: ['x', 'y']), 2026, 2), 2);
    expect(advisorFreeTransfers(sample(free: 3, transfers: ['x']), 2026, 2), 3);
    expect(advisorFreeTransfers(sample(), 2026, 3), 2);
    expect(advisorFreeTransfers(sample(), 2027, 2), 2);
    expect(advisorFreeTransfers(sample(free: 0), 2026, 2), 2);
  });
  test(
    'stored captures preserve source timing, team, penalty and allowance',
    () {
      final value = sample(penalty: 10, free: 3, transfers: ['x']);
      final restored = AdvisorCapture.fromJson(value.toJson());
      expect(restored.toJson(), value.toJson());
    },
  );
}
