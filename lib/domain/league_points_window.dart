import 'models/race.dart';
import 'models/league_analytics.dart';

/// Selects which round's league lineup and points should be displayed.
///
/// League scores belong to the most recently completed GP until the display cutoff
/// for the next GP. At local midnight two calendar days before qualifying,
/// switch to the next round. [completedGameDays] contains round/game-day IDs
/// whose official league result has been captured.
///
/// This selector deliberately does not depend on the user-selected GP.
int? leagueDisplayGameDay({
  required List<Race> races,
  required DateTime now,
  required Set<int> completedGameDays,
}) {
  if (races.isEmpty) return null;

  final ordered = [...races]..sort((a, b) => a.round.compareTo(b.round));
  final completed = ordered
      .where((race) => completedGameDays.contains(race.round))
      .toList();
  final latestCompleted = completed.isEmpty ? null : completed.last;

  Race? nextPending;
  for (final race in ordered) {
    if ((latestCompleted == null || race.round > latestCompleted.round) &&
        !completedGameDays.contains(race.round)) {
      nextPending = race;
      break;
    }
  }

  if (nextPending == null) return latestCompleted?.round;

  final cutoff = leaguePointsCutoffForRace(nextPending);
  if (now.toLocal().isBefore(cutoff)) {
    return latestCompleted?.round ?? nextPending.round;
  }
  return nextPending.round;
}

/// Local midnight two calendar days before the next GP's qualifying.
///
/// A qualifying session without a published time still has a usable calendar
/// date. If the session catalog omits qualifying, assumes it is the day before
/// the race; this gives the Thursday lock for a Sunday GP.
DateTime leaguePointsCutoffForRace(Race race) {
  final qualifying = race.sessions.where((session) {
    final name = session.name.toLowerCase();
    return name == 'clasificación' || name == 'qualifying';
  }).firstOrNull;
  final raceDate = race.date.toLocal();
  final qualifyingDate =
      (qualifying?.localDateTime ??
              qualifying?.date ??
              DateTime(raceDate.year, raceDate.month, raceDate.day - 1))
          .toLocal();
  // Calendar arithmetic preserves the requested local day across DST changes.
  return DateTime(
    qualifyingDate.year,
    qualifyingDate.month,
    qualifyingDate.day - 2,
  );
}

/// GP que Resumen enseña para la liga. Si [displayDay] (el GP recién
/// disputado) aún no tiene puntos para nadie, se usa el último GP completo
/// con puntos y `pending` es true. Null si no hay ningún GP con puntos.
({LeagueEvent event, bool pending})? leagueEventWithPoints({
  required List<LeagueEvent> events,
  required List<LeagueMemberTrend> members,
  required int displayDay,
}) {
  bool hasPoints(LeagueEvent candidate) {
    final index = events.indexOf(candidate);
    return members.any(
      (m) =>
          index >= 0 &&
          index < m.eventPoints.length &&
          m.eventPoints[index] != null,
    );
  }

  final shown = events.where((e) => e.gameDayId == displayDay).firstOrNull;
  if (shown != null && hasPoints(shown)) return (event: shown, pending: false);
  final fallback =
      (events.where((e) => e.isComplete && hasPoints(e)).toList()
            ..sort((a, b) => b.gameDayId.compareTo(a.gameDayId)))
          .firstOrNull;
  if (fallback == null) return null;
  return (event: fallback, pending: true);
}
