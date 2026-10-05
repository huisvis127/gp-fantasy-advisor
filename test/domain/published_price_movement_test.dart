import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/domain/models/published_price_movement.dart';

void main() {
  test(
    'computes actual published movement from adjacent same-season rounds',
    () {
      final movement = movementFromPublishedSnapshots(const [
        PublishedPriceSnapshot(season: 2026, round: 7, priceMillions: 20.4),
        PublishedPriceSnapshot(season: 2026, round: 8, priceMillions: 20.7),
      ]);

      expect(movement?.fromRound, 7);
      expect(movement?.toRound, 8);
      expect(movement?.deltaMillions, closeTo(.3, .0001));
    },
  );

  test('never compares prices across seasons or with only one snapshot', () {
    expect(
      movementFromPublishedSnapshots(const [
        PublishedPriceSnapshot(season: 2026, round: 1, priceMillions: 10),
        PublishedPriceSnapshot(season: 2025, round: 24, priceMillions: 9),
      ]),
      isNull,
    );
    expect(
      movementFromPublishedSnapshots(const [
        PublishedPriceSnapshot(season: 2026, round: 1, priceMillions: 10),
      ]),
      isNull,
    );
  });
}
