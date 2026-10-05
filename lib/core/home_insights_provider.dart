import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/league_access.dart';
import '../domain/models/league_analytics.dart';
import '../domain/models/league_team_details.dart';
import '../domain/models/race.dart';
import '../domain/models/race_result.dart';
import 'app_providers.dart';
import 'providers.dart';
import 'selected_league.dart';

class HomeDriverPick {
  const HomeDriverPick({required this.name, required this.points});

  final String name;
  final double points;
}

class HomeLeagueRoundRow {
  const HomeLeagueRoundRow({
    required this.name,
    required this.points,
    required this.position,
    required this.isCurrentUser,
  });

  final String name;
  final double? points;
  final int? position;
  final bool isCurrentUser;
}

class HomeInsights {
  const HomeInsights({
    this.completedRace,
    this.officialClassificationAvailable = false,
    this.disqualifiedDrivers = const [],
    this.leagueName,
    this.leagueEventLabel,
    this.bestDriverPick,
    this.worstDriverPick,
    this.driverPicksAvailable = false,
    this.teamsWithScoredDriverPicks = 0,
    this.leagueTeamCount = 0,
    this.leagueRows = const [],
    this.leagueAvailabilityMessage,
  });

  final Race? completedRace;
  final bool officialClassificationAvailable;
  final List<RaceResult> disqualifiedDrivers;
  final String? leagueName;
  final String? leagueEventLabel;
  final HomeDriverPick? bestDriverPick;
  final HomeDriverPick? worstDriverPick;
  final bool driverPicksAvailable;
  final int teamsWithScoredDriverPicks;
  final int leagueTeamCount;
  final List<HomeLeagueRoundRow> leagueRows;
  final String? leagueAvailabilityMessage;
}

/// Most recent confirmed race classification and driver picks across the
/// selected (or first eligible captured) private league.
final homeInsightsProvider = FutureProvider<HomeInsights>((ref) async {
  ref.watch(syncControllerProvider);
  final repo = ref.watch(dataRepositoryProvider);
  final season = ref.watch(currentSeasonProvider);
  Race? completedRace;
  var officialClassificationAvailable = false;
  var disqualifiedDrivers = <RaceResult>[];
  final races = await repo.allRaces(season);
  final newestFirst = [...races]..sort((a, b) => b.date.compareTo(a.date));
  for (final race in newestFirst) {
    final rows = await repo.resultsForRound(race.season, race.round);
    if (rows.isEmpty) continue;
    completedRace = race;
    officialClassificationAvailable = true;
    disqualifiedDrivers = rows
        .where((row) => isOfficialDisqualificationStatus(row.status))
        .map(
          (row) => RaceResult(
            season: row.season,
            round: row.round,
            driverId: row.driverId,
            constructorId: row.constructorId,
            gridPosition: row.gridPosition,
            finishPosition: row.finishPosition,
            status: row.status,
            fastestLap: row.fastestLap,
          ),
        )
        .toList(growable: false);
    break;
  }

  final leagueInfo = await _latestLeaguePicks(ref);
  return HomeInsights(
    completedRace: completedRace,
    officialClassificationAvailable: officialClassificationAvailable,
    disqualifiedDrivers: List.unmodifiable(disqualifiedDrivers),
    leagueName: leagueInfo.name,
    leagueEventLabel: leagueInfo.eventLabel,
    bestDriverPick: leagueInfo.best,
    worstDriverPick: leagueInfo.worst,
    driverPicksAvailable: leagueInfo.available,
    teamsWithScoredDriverPicks: leagueInfo.teamsWithScoredDriverPicks,
    leagueTeamCount: leagueInfo.leagueTeamCount,
    leagueRows: leagueInfo.rows,
    leagueAvailabilityMessage: leagueInfo.availabilityMessage,
  );
});

bool isOfficialDisqualificationStatus(String status) {
  final normalized = status.toLowerCase();
  return normalized.contains('disqual') || normalized.contains('excluded');
}

class _LeaguePicks {
  const _LeaguePicks({
    this.name,
    this.eventLabel,
    this.best,
    this.worst,
    this.available = false,
    this.teamsWithScoredDriverPicks = 0,
    this.leagueTeamCount = 0,
    this.rows = const [],
    this.availabilityMessage,
  });

  final String? name;
  final String? eventLabel;
  final HomeDriverPick? best;
  final HomeDriverPick? worst;
  final bool available;
  final int teamsWithScoredDriverPicks;
  final int leagueTeamCount;
  final List<HomeLeagueRoundRow> rows;
  final String? availabilityMessage;
}

Future<_LeaguePicks> _latestLeaguePicks(Ref ref) async {
  final auth = ref.watch(fantasyAuthServiceProvider);
  final raw = await auth.readSessionSnapshot();
  if (raw == null || raw.isEmpty) return const _LeaguePicks();
  Map<String, dynamic> snapshot;
  try {
    snapshot = jsonDecode(raw) as Map<String, dynamic>;
  } catch (_) {
    return const _LeaguePicks();
  }
  final leagues = <String, Map<String, dynamic>>{};
  for (final league in _extractLeagues(snapshot['leagues'])) {
    if (_leagueType(league) != 'private') continue;
    final id = _leagueId(league);
    if (id == null) continue;
    leagues[id] = league;
  }
  if (leagues.isEmpty) return const _LeaguePicks();

  final boards = snapshot['leaderboards'];
  final histories = snapshot['leagueHistory'];
  final teamDetails = snapshot['leagueTeamDetails'];
  final accessRoot = snapshot['leagueAccess'];
  final captured = leagues.entries.where((entry) {
    final board = boards is Map ? boards[entry.key] : null;
    final hasSnapshot =
        board != null ||
        (histories is Map && histories[entry.key] != null) ||
        (teamDetails is Map && teamDetails[entry.key] != null);
    return hasSnapshot;
  }).toList();
  if (captured.isEmpty) return const _LeaguePicks();

  final selectedId = await ref.watch(selectedLeagueIdProvider.future);
  final selected =
      captured.where((entry) => entry.key == selectedId).firstOrNull ??
      captured.where((entry) {
        final board = boards is Map ? boards[entry.key] : null;
        final capturedAccess = accessRoot is Map && accessRoot[entry.key] is Map
            ? accessRoot[entry.key] as Map
            : null;
        final access = LeagueAccess.inspect(
          league: entry.value,
          board: board,
          capturedAccess: capturedAccess,
        );
        return isConfirmedLeagueWithinLimit(access);
      }).firstOrNull ??
      captured.first;
  final selectedBoard = boards is Map ? boards[selected.key] : null;
  final selectedAccess = LeagueAccess.inspect(
    league: selected.value,
    board: selectedBoard,
    capturedAccess: accessRoot is Map && accessRoot[selected.key] is Map
        ? accessRoot[selected.key] as Map
        : null,
  );
  if (selectedAccess.teamCount == null) {
    return _LeaguePicks(
      name: _leagueName(selected.value),
      availabilityMessage: 'El tamaño de la liga no está verificado.',
    );
  }
  if (selectedAccess.isBlocked) {
    return _LeaguePicks(
      name: _leagueName(selected.value),
      availabilityMessage:
          'La liga supera el límite de ${LeagueAccess.maxTeams} equipos.',
    );
  }
  final analytics = LeagueAnalytics.fromSnapshot(snapshot, selected.key);
  final completedEvents = analytics.events
      .where((event) => event.isComplete)
      .toList();
  if (completedEvents.isEmpty) {
    return _LeaguePicks(name: _leagueName(selected.value));
  }
  completedEvents.sort((a, b) => b.gameDayId.compareTo(a.gameDayId));
  final event = completedEvents.first;
  final eventIndex = analytics.events.indexOf(event);
  final rows = leagueRoundRows(analytics.members, eventIndex);
  List<Map<String, dynamic>> assets;
  try {
    assets = await ref
        .watch(fantasyApiProvider)
        .getGameDayAssets(event.gameDayId);
  } catch (_) {
    return _LeaguePicks(
      name: _leagueName(selected.value),
      eventLabel: event.label,
      rows: rows,
    );
  }
  final leagueDriverPicks = <LeagueTeamAssetDetails>[];
  var teamsWithScoredDriverPicks = 0;
  for (final member in analytics.members) {
    final details = LeagueTeamDetails.fromSnapshot(
      snapshot,
      selected.key,
      member,
      assets,
    );
    if (!leagueDetailsMatchEvent(details, event.gameDayId)) continue;
    final scoredDrivers = details.drivers
        .where(
          (driver) => driver.boostedPoints != null && driver.name.isNotEmpty,
        )
        .toList();
    if (scoredDrivers.isEmpty) continue;
    teamsWithScoredDriverPicks++;
    leagueDriverPicks.addAll(scoredDrivers);
  }
  final extremes = summarizeLeagueDriverPicks(leagueDriverPicks);
  if (extremes == null) {
    return _LeaguePicks(
      name: _leagueName(selected.value),
      eventLabel: event.label,
      teamsWithScoredDriverPicks: teamsWithScoredDriverPicks,
      leagueTeamCount: analytics.members.length,
      rows: rows,
    );
  }
  return _LeaguePicks(
    name: _leagueName(selected.value),
    eventLabel: event.label,
    worst: extremes.$1,
    best: extremes.$2,
    available: true,
    teamsWithScoredDriverPicks: teamsWithScoredDriverPicks,
    leagueTeamCount: analytics.members.length,
    rows: rows,
  );
}

bool leagueDetailsMatchEvent(LeagueTeamDetails details, int gameDayId) =>
    details.available && details.gameDayId == gameDayId;

bool isConfirmedLeagueWithinLimit(LeagueAccess access) =>
    access.teamCount != null && access.teamCount! <= LeagueAccess.maxTeams;

List<HomeLeagueRoundRow> leagueRoundRows(
  List<LeagueMemberTrend> members,
  int eventIndex,
) {
  final scored =
      members
          .where(
            (member) =>
                eventIndex >= 0 &&
                eventIndex < member.eventPoints.length &&
                member.eventPoints[eventIndex] != null,
          )
          .toList()
        ..sort(
          (a, b) =>
              b.eventPoints[eventIndex]!.compareTo(a.eventPoints[eventIndex]!),
        );
  final positions = <String, int>{};
  var position = 1;
  double? previousPoints;
  for (var i = 0; i < scored.length; i++) {
    final points = scored[i].eventPoints[eventIndex]!;
    if (previousPoints != null && points != previousPoints) position = i + 1;
    positions[scored[i].key] = position;
    previousPoints = points;
  }
  final ordered = [...members]
    ..sort((a, b) {
      final aPosition = positions[a.key] ?? 999;
      final bPosition = positions[b.key] ?? 999;
      if (aPosition != bPosition) return aPosition.compareTo(bPosition);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  return List.unmodifiable([
    for (final member in ordered)
      HomeLeagueRoundRow(
        name: member.name,
        points: eventIndex >= 0 && eventIndex < member.eventPoints.length
            ? member.eventPoints[eventIndex]
            : null,
        position: positions[member.key],
        isCurrentUser: member.isCurrentUser,
      ),
  ]);
}

(HomeDriverPick, HomeDriverPick)? summarizeLeagueDriverPicks(
  Iterable<LeagueTeamAssetDetails> drivers,
) {
  final scored =
      drivers
          .where(
            (driver) => driver.boostedPoints != null && driver.name.isNotEmpty,
          )
          .toList()
        ..sort((a, b) => a.boostedPoints!.compareTo(b.boostedPoints!));
  if (scored.isEmpty) return null;
  return (
    HomeDriverPick(
      name: scored.first.name,
      points: scored.first.boostedPoints!,
    ),
    HomeDriverPick(name: scored.last.name, points: scored.last.boostedPoints!),
  );
}

String? _leagueId(Map<String, dynamic> league) =>
    _first(league, const ['league_id', 'leagueid', 'id'])?.toString();

String _leagueType(Map<String, dynamic> league) =>
    (_first(league, const ['league_type', 'leaguetype', 'type']) ?? '')
        .toString()
        .toLowerCase();

String _leagueName(Map<String, dynamic> league) =>
    (_first(league, const ['league_name', 'leaguename', 'name']) ?? 'Liga')
        .toString();

dynamic _first(Map map, List<String> keys) {
  for (final key in keys) {
    for (final entry in map.entries) {
      if (entry.key.toString().toLowerCase() == key.toLowerCase() &&
          entry.value != null &&
          entry.value.toString().trim().isNotEmpty) {
        return entry.value;
      }
    }
  }
  return null;
}

List<Map<String, dynamic>> _extractLeagues(dynamic node) {
  const preferred = {
    'leagues',
    'league_entrants',
    'results',
    'details',
    'value',
    'leaguesdata',
    'user_leagues',
  };
  if (node is List) {
    return node
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }
  if (node is Map) {
    for (final entry in node.entries) {
      if (preferred.contains(entry.key.toString().toLowerCase()) &&
          entry.value is List) {
        final rows = (entry.value as List)
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
        if (rows.isNotEmpty) return rows;
      }
    }
    for (final value in node.values) {
      final rows = _extractLeagues(value);
      if (rows.isNotEmpty) return rows;
    }
  }
  return const [];
}
