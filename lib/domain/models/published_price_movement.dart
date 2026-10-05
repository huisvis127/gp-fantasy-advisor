class PublishedPriceSnapshot {
  const PublishedPriceSnapshot({
    required this.season,
    required this.round,
    required this.priceMillions,
  });

  final int season;
  final int round;
  final double priceMillions;
}

class PublishedPriceMovement {
  const PublishedPriceMovement({
    required this.season,
    required this.fromRound,
    required this.toRound,
    required this.previousPriceMillions,
    required this.currentPriceMillions,
  });

  final int season;
  final int fromRound;
  final int toRound;
  final double previousPriceMillions;
  final double currentPriceMillions;

  double get deltaMillions => currentPriceMillions - previousPriceMillions;
}

/// Returns a movement only when two published observations belong to the
/// same season and advance to a later round.
PublishedPriceMovement? movementFromPublishedSnapshots(
  Iterable<PublishedPriceSnapshot> snapshots,
) {
  final ordered = snapshots.toList()
    ..sort((a, b) {
      final seasonOrder = b.season.compareTo(a.season);
      return seasonOrder != 0 ? seasonOrder : b.round.compareTo(a.round);
    });
  if (ordered.length < 2) return null;
  final latest = ordered.first;
  final previous = ordered
      .skip(1)
      .where(
        (snapshot) =>
            snapshot.season == latest.season && snapshot.round < latest.round,
      )
      .firstOrNull;
  if (previous == null) return null;
  return PublishedPriceMovement(
    season: latest.season,
    fromRound: previous.round,
    toRound: latest.round,
    previousPriceMillions: previous.priceMillions,
    currentPriceMillions: latest.priceMillions,
  );
}
