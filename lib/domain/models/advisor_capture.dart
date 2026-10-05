/// A real observation of the virtual F1 team, never a reconstructed past.
class AdvisorCapture {
  const AdvisorCapture({
    required this.season,
    required this.round,
    required this.raceName,
    required this.stage,
    required this.savedAt,
    required this.deadline,
    required this.driverIds,
    required this.constructorIds,
    required this.boostedDriverId,
    required this.bankMillions,
    required this.costMillions,
    required this.expectedPoints,
    required this.transfersIn,
    required this.transfersOut,
    required this.transferPenalty,
    this.freeTransfersAllowed = 2,
  });
  final int season;
  final int round;
  final String raceName;
  final String stage;
  final DateTime savedAt;
  final DateTime deadline;
  final List<String> driverIds;
  final List<String> constructorIds;
  final String boostedDriverId;
  final double bankMillions;
  final double costMillions;
  final double expectedPoints;
  final List<String> transfersIn;
  final List<String> transfersOut;
  final int transferPenalty;
  final int freeTransfersAllowed;

  bool get beforeDeadline => savedAt.isBefore(deadline);
  String get key => '$season:$round:$stage';

  /// Missing official asset points stay unavailable; no partial total.
  double? actualPoints(Map<String, double> officialPoints) {
    final ids = [...driverIds, ...constructorIds];
    if (!beforeDeadline ||
        !ids.every(officialPoints.containsKey) ||
        !driverIds.contains(boostedDriverId)) {
      return null;
    }
    return ids.fold<double>(0, (sum, id) => sum + officialPoints[id]!) +
        officialPoints[boostedDriverId]! -
        transferPenalty;
  }

  Map<String, dynamic> toJson() => {
    'season': season,
    'round': round,
    'raceName': raceName,
    'stage': stage,
    'savedAt': savedAt.toUtc().toIso8601String(),
    'deadline': deadline.toUtc().toIso8601String(),
    'driverIds': driverIds,
    'constructorIds': constructorIds,
    'boostedDriverId': boostedDriverId,
    'bankMillions': bankMillions,
    'costMillions': costMillions,
    'expectedPoints': expectedPoints,
    'transfersIn': transfersIn,
    'transfersOut': transfersOut,
    'transferPenalty': transferPenalty,
    'freeTransfersAllowed': freeTransfersAllowed,
  };

  factory AdvisorCapture.fromJson(Map<String, dynamic> json) => AdvisorCapture(
    season: json['season'] as int,
    round: json['round'] as int,
    raceName: json['raceName'] as String,
    stage: json['stage'] as String,
    savedAt: DateTime.parse(json['savedAt'] as String),
    deadline: DateTime.parse(json['deadline'] as String),
    driverIds: List<String>.from(json['driverIds'] as List),
    constructorIds: List<String>.from(json['constructorIds'] as List),
    boostedDriverId: json['boostedDriverId'] as String,
    bankMillions: (json['bankMillions'] as num).toDouble(),
    costMillions: (json['costMillions'] as num).toDouble(),
    expectedPoints: (json['expectedPoints'] as num).toDouble(),
    transfersIn: List<String>.from(json['transfersIn'] as List),
    transfersOut: List<String>.from(json['transfersOut'] as List),
    transferPenalty: json['transferPenalty'] as int,
    freeTransfersAllowed: json['freeTransfersAllowed'] as int? ?? 2,
  );
}

int advisorFreeTransfers(AdvisorCapture? previous, int season, int round) =>
    previous != null &&
        previous.season == season &&
        previous.round == round - 1 &&
        previous.freeTransfersAllowed > previous.transfersIn.length
    ? 3
    : 2;

/// One effective team per GP: the last observation before the real lock.
List<AdvisorCapture> effectiveAdvisorRounds(List<AdvisorCapture> captures) {
  final rounds = <String, AdvisorCapture>{};
  for (final capture in captures.where((c) => c.beforeDeadline)) {
    final key = '${capture.season}:${capture.round}';
    if (rounds[key] == null || rounds[key]!.savedAt.isBefore(capture.savedAt)) {
      rounds[key] = capture;
    }
  }
  return rounds.values.toList()..sort((a, b) {
    final season = a.season.compareTo(b.season);
    return season == 0 ? a.round.compareTo(b.round) : season;
  });
}
