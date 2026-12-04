/// Cuartiles del error de puesto del modelo (puesto real - previsto), por
/// zona del puesto previsto. Sale de `tools/rank_uncertainty_backtest.py`
/// con una temporada que no se usó para calibrar los pesos.
class RankErrorQuartiles {
  const RankErrorQuartiles({
    required this.p25,
    required this.p75,
    required this.count,
  });

  final int p25;
  final int p75;
  final int count;
}

/// Rango habitual de puesto: entre [best] y [worst], ambos dentro de la
/// parrilla.
class RankRange {
  const RankRange(this.best, this.worst);

  final int best;
  final int worst;

  @override
  bool operator ==(Object other) =>
      other is RankRange && other.best == best && other.worst == worst;

  @override
  int get hashCode => Object.hash(best, worst);

  @override
  String toString() => 'P$best–P$worst';
}

class RankUncertainty {
  const RankUncertainty({required this.race, this.season});

  /// Por zona: `head`, `middle`, `back` (tercios de la parrilla).
  final Map<String, RankErrorQuartiles> race;
  final int? season;

  /// Mínimo de casos por zona para enseñar un rango; con menos, no se
  /// inventa.
  static const minCount = 30;

  factory RankUncertainty.fromJson(Map<String, dynamic> json) {
    final raw = json['race'];
    final race = <String, RankErrorQuartiles>{};
    if (raw is Map) {
      for (final entry in raw.entries) {
        final v = entry.value;
        if (v is! Map) continue;
        final p25 = v['error_p25'];
        final p75 = v['error_p75'];
        final count = v['count'];
        if (p25 is num && p75 is num && count is num) {
          race[entry.key.toString()] = RankErrorQuartiles(
            p25: p25.round(),
            p75: p75.round(),
            count: count.toInt(),
          );
        }
      }
    }
    final season = json['season'];
    return RankUncertainty(
      race: race,
      season: season is num ? season.toInt() : null,
    );
  }

  static String zoneOf(int predictedRank, int grid) {
    final third = (grid / 3).ceil().clamp(1, grid);
    if (predictedRank <= third) return 'head';
    return predictedRank <= 2 * third ? 'middle' : 'back';
  }

  /// Rango habitual de carrera para un puesto previsto; null si no hay
  /// datos suficientes para su zona.
  RankRange? raceRange(double expectedPosition, int grid) {
    if (grid < 1 || !expectedPosition.isFinite) return null;
    final predicted = expectedPosition.round().clamp(1, grid);
    final q = race[zoneOf(predicted, grid)];
    if (q == null || q.count < minCount) return null;
    final best = (predicted + q.p25).clamp(1, grid);
    final worst = (predicted + q.p75).clamp(1, grid);
    return RankRange(best, worst < best ? best : worst);
  }
}
