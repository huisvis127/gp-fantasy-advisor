class CircuitRaceSummary {
  const CircuitRaceSummary({
    required this.season,
    required this.round,
    required this.raceName,
    required this.date,
    required this.driverId,
    required this.constructorId,
  });

  final int season;
  final int round;
  final String raceName;
  final DateTime date;
  final String driverId;
  final String constructorId;
}
