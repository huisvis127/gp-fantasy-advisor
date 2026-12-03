import 'models/prediction.dart';

/// Resultado de comparar el ranking previsto antes y después de cambiar los
/// pesos del modelo, como «Aplicar pesos» en Polewise Moto 88.
class WeightChangeSummary {
  const WeightChangeSummary({
    required this.movedAssets,
    required this.pointsChanged,
    this.biggestRiserId,
    this.biggestRiserFrom,
    this.biggestRiserTo,
  });

  /// Activos cuya posición en el ranking ha cambiado.
  final int movedAssets;

  /// Algún activo cambia su puntuación prevista al redondear a décimas.
  final bool pointsChanged;

  final String? biggestRiserId;
  final int? biggestRiserFrom;
  final int? biggestRiserTo;

  bool get changed => movedAssets > 0 || pointsChanged;
}

List<String> _order(List<AssetPrediction> predictions) {
  final sorted = [...predictions]
    ..sort((a, b) {
      final byPoints = b.expectedPoints.compareTo(a.expectedPoints);
      return byPoints != 0 ? byPoints : a.assetId.compareTo(b.assetId);
    });
  return [for (final p in sorted) p.assetId];
}

WeightChangeSummary summarizeWeightChange(
  List<AssetPrediction> before,
  List<AssetPrediction> after,
) {
  final beforeOrder = _order(before);
  final afterOrder = _order(after);
  final beforePoints = {for (final p in before) p.assetId: p.expectedPoints};

  var moved = 0;
  var pointsChanged = false;
  String? riser;
  int? riserFrom, riserTo;
  var bestGain = 0;
  for (var i = 0; i < afterOrder.length; i++) {
    final id = afterOrder[i];
    final previous = beforeOrder.indexOf(id);
    if (previous < 0) continue;
    if (previous != i) moved++;
    final gain = previous - i;
    if (gain > bestGain) {
      bestGain = gain;
      riser = id;
      riserFrom = previous + 1;
      riserTo = i + 1;
    }
  }
  for (final p in after) {
    final old = beforePoints[p.assetId];
    if (old != null && (old - p.expectedPoints).abs() >= 0.05) {
      pointsChanged = true;
      break;
    }
  }
  return WeightChangeSummary(
    movedAssets: moved,
    pointsChanged: pointsChanged,
    biggestRiserId: riser,
    biggestRiserFrom: riserFrom,
    biggestRiserTo: riserTo,
  );
}
