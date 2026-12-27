import 'fantasy_price.dart';
import 'my_team.dart';

class LiveSessionScore {
  const LiveSessionScore({required this.sessionName, required this.points});

  final String sessionName;
  final double? points;
}

class LiveAssetScore {
  const LiveAssetScore({
    required this.assetId,
    required this.assetType,
    required this.displayName,
    required this.points,
    required this.projectedPoints,
    required this.selectedPercentage,
    required this.captainSelectedPercentage,
    required this.sessions,
  });

  final String assetId;
  final FantasyAssetType assetType;
  final String displayName;

  /// null means the official feed has not provided a valid score yet.
  final double? points;
  final double projectedPoints;
  final double selectedPercentage;
  final double captainSelectedPercentage;
  final List<LiveSessionScore> sessions;
}

class LiveFantasySnapshot {
  const LiveFantasySnapshot({
    required this.season,
    required this.round,
    required this.meetingName,
    required this.sessionName,
    required this.isLive,
    required this.isLocked,
    required this.updatedAt,
    required this.assets,
    this.deadline,
    this.isStale = false,
  });

  final int season;
  final int round;
  final String meetingName;
  final String sessionName;
  final bool isLive;
  final bool isLocked;
  final DateTime updatedAt;
  final DateTime? deadline;
  final bool isStale;

  LiveFantasySnapshot stale() => LiveFantasySnapshot(
    season: season, round: round, meetingName: meetingName,
    sessionName: sessionName, isLive: false, isLocked: isLocked,
    updatedAt: updatedAt, deadline: deadline, assets: assets, isStale: true,
  );
  final List<LiveAssetScore> assets;

  double? pointsForTeam(MyTeam team) {
    final ids = {...team.driverIds, ...team.constructorIds};
    if (!team.isComplete || ids.length != 7) return null;
    final byId = {for (final asset in assets) asset.assetId: asset.points};
    if (ids.any((id) => byId[id] == null)) return null;
    var total = ids.fold<double>(0, (sum, id) => sum + byId[id]!);
    final captain = team.boostedDriverId;
    if (captain != null && team.driverIds.contains(captain)) {
      total += byId[captain]!;
    }
    return total;
  }
}

/// Unpublished scores sort after known scores, including negative scores.
int compareLiveAssetScores(LiveAssetScore a, LiveAssetScore b) {
  if (a.points == null) return b.points == null ? 0 : 1;
  if (b.points == null) return -1;
  return b.points!.compareTo(a.points!);
}
