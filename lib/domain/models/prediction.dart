/// Resultado del motor de predicción para un piloto o constructor de cara
/// al próximo GP (sección 5.1 del plan). `breakdown` alimenta la barra de
/// "por qué" en la pantalla de Predicciones.
class AssetPrediction {
  const AssetPrediction({
    required this.assetId,
    required this.expectedPoints,
    required this.winProbability,
    required this.podiumProbability,
    required this.top10Probability,
    required this.priceMillions,
    required this.breakdown,
    this.expectedQualifyingPosition,
    this.expectedRacePosition,
    this.expectedSprintPosition,
    this.qualifyingPoints,
    this.sprintPoints,
    this.racePoints,
  });

  final String assetId;
  final double expectedPoints;
  final double winProbability;
  final double podiumProbability;
  final double top10Probability;
  final double priceMillions;

  /// Nombre de feature -> valor normalizado 0-100, para el desglose "por qué".
  final Map<String, double> breakdown;

  /// Expected finishing positions from the model's position distributions.
  /// Sprint is null when the selected Grand Prix has no Sprint.
  final double? expectedQualifyingPosition;
  final double? expectedRacePosition;
  final double? expectedSprintPosition;

  /// Reparto de `expectedPoints` por sesión (barra Clasificación · Sprint ·
  /// Carrera de Polewise Moto). Null cuando el origen no lo calcula.
  final double? qualifyingPoints;
  final double? sprintPoints;
  final double? racePoints;

  bool get hasSessionSplit =>
      qualifyingPoints != null && racePoints != null;

  /// Puntos-por-valor, equivalente a `scorePerValue` de la app de referencia.
  double get pointsPerValue =>
      priceMillions <= 0 ? 0 : expectedPoints / priceMillions;
}
