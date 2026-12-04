import 'models/league_analytics.dart';

/// Vista de una liga de más equipos de los que la app descarga por completo
/// (Polewise Moto 88): las 14 primeras y tu puesto oficial, o las 15 si
/// estás entre ellas. Sin historial de rivales.
class PartialLeagueBoard {
  const PartialLeagueBoard({
    required this.top,
    required this.me,
    required this.teamCount,
  });

  static const shownTeams = 15;

  /// Primeras filas por puesto oficial.
  final List<LeagueMemberTrend> top;

  /// Tu equipo cuando no está en [top]; null si está dentro o si la
  /// clasificación no lo devolvió.
  final LeagueMemberTrend? me;
  final int? teamCount;

  bool get meInTop => top.any((m) => m.isCurrentUser);
}

PartialLeagueBoard buildPartialLeagueBoard(
  LeagueAnalytics analytics, {
  int? teamCount,
}) {
  final ranked = [...analytics.members]
    ..sort((a, b) {
      final byRank = (a.currentRank ?? 1 << 20).compareTo(
        b.currentRank ?? 1 << 20,
      );
      if (byRank != 0) return byRank;
      return (b.currentTotal ?? double.negativeInfinity).compareTo(
        a.currentTotal ?? double.negativeInfinity,
      );
    });
  final firstFull = ranked.take(PartialLeagueBoard.shownTeams).toList();
  if (firstFull.any((m) => m.isCurrentUser) || ranked.length <= 15) {
    return PartialLeagueBoard(top: firstFull, me: null, teamCount: teamCount);
  }
  final me = ranked.where((m) => m.isCurrentUser).firstOrNull;
  return PartialLeagueBoard(
    top: ranked.take(PartialLeagueBoard.shownTeams - 1).toList(),
    me: me,
    teamCount: teamCount,
  );
}
