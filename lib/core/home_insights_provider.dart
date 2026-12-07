import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/league_access.dart';
import '../domain/models/league_analytics.dart';
import '../domain/models/league_team_details.dart';
import '../domain/models/race.dart';
import '../domain/models/race_result.dart';
import '../domain/league_points_window.dart';
import '../data/repositories/league_board_refresh.dart';
import 'league_current_board_provider.dart';
import 'league_team_details_provider.dart';
import 'app_providers.dart';
import 'providers.dart';
import 'selected_league.dart';

class HomeDriverPick {
  const HomeDriverPick({
    required this.name,
    required this.points,
    this.assetId,
    this.usedBy,
  });

  final String name;
  final double points;
  final String? assetId;
  final int? usedBy;
}

class HomeLeagueRoundRow {
  const HomeLeagueRoundRow({
    required this.name,
    required this.points,
    required this.position,
    required this.isCurrentUser,
    this.leagueId = '',
    this.memberKey = '',
    this.memberAliases = const [],
    this.seasonPosition,
    this.seasonPoints,
  });

  final String name;
  final double? points;
  final int? position;
  final bool isCurrentUser;
  final String leagueId;
  final String memberKey;
  final List<String> memberAliases;
  final int? seasonPosition;
  final double? seasonPoints;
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
    this.leaguePendingNote,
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

  /// GP ya disputado cuyos puntos aún no están en la liga capturada: se
  /// muestra el último GP con puntos y este aviso.
  final String? leaguePendingNote;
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
    leaguePendingNote: leagueInfo.pendingNote,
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
    this.pendingNote,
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
  final String? pendingNote;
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
  // Los puntos de un GP se recalculan horas después de la carrera: se
  // vuelven a leer las tablas públicas antes de enseñarlos.
  if (await ref.watch(leagueBoardsRefreshProvider(selected.key).future)) {
    final fresh = await auth.readSessionSnapshot();
    if (fresh != null && fresh.isNotEmpty) {
      try {
        snapshot = jsonDecode(fresh) as Map<String, dynamic>;
      } catch (_) {}
    }
  }
  final analytics = LeagueAnalytics.fromSnapshot(snapshot, selected.key);
  final completedEvents = analytics.events
      .where((event) => event.isComplete)
      .toList();
  if (completedEvents.isEmpty) {
    return _LeaguePicks(
      name: _leagueName(selected.value),
      leagueTeamCount: analytics.members.length,
    );
  }
  completedEvents.sort((a, b) => b.gameDayId.compareTo(a.gameDayId));
  // Una liga capturada en otra temporada (la anterior, hasta capturar la
  // nueva) no se cruza con el calendario actual: sus jornadas no coinciden.
  final capturedSeason = snapshotSeason(snapshot);
  final otherSeason =
      capturedSeason != null &&
      capturedSeason != ref.watch(currentSeasonProvider);
  final calendar = otherSeason
      ? const <Race>[]
      : ref.watch(leaguePointsCalendarProvider).valueOrNull ?? [];
  final displayDay =
      leagueDisplayGameDay(
        races: calendar,
        now: ref.watch(leaguePointsNowProvider).valueOrNull ?? DateTime.now(),
        completedGameDays: {
          for (final event in completedEvents) event.gameDayId,
        },
      ) ??
      completedEvents.first.gameDayId;
  final chosen = leagueEventWithPoints(
    events: analytics.events,
    members: analytics.members,
    displayDay: displayDay,
  );
  if (chosen == null) {
    return _LeaguePicks(
      name: _leagueName(selected.value),
      leagueTeamCount: analytics.members.length,
      availabilityMessage: 'Los puntos del próximo GP están pendientes.',
    );
  }
  final event = otherSeason
      ? LeagueEvent(
          gameDayId: chosen.event.gameDayId,
          label: '${chosen.event.label} $capturedSeason',
          isComplete: chosen.event.isComplete,
        )
      : chosen.event;
  String? pendingNote;
  if (chosen.pending && !otherSeason) {
    // El GP nuevo aún no tiene puntos en la liga capturada: se enseña el
    // último GP con puntos en lugar de una tabla vacía.
    final pendingName =
        analytics.events
            .where((e) => e.gameDayId == displayDay)
            .firstOrNull
            ?.label ??
        calendar.where((r) => r.round == displayDay).firstOrNull?.raceName ??
        'el último GP';
    pendingNote =
        'Los puntos de $pendingName aún no están en tu liga: aparecen '
        'cuando el Fantasy los publica y actualizas la liga.';
  }
  final eventIndex = analytics.events.indexOf(chosen.event);
  final rows = leagueRoundRows(
    analytics.members,
    eventIndex,
    selected.key,
    analytics.identityAliases,
  );
  if (otherSeason) {
    // Los puntos por piloto del Fantasy se publican por jornada de la
    // temporada en curso; los de otra temporada ya no se pueden pedir.
    return _LeaguePicks(
      name: _leagueName(selected.value),
      eventLabel: event.label,
      rows: rows,
      leagueTeamCount: analytics.members.length,
      availabilityMessage:
          'La liga guardada es de $capturedSeason. Captúrala de nuevo cuando '
          'abra el Fantasy de ${ref.watch(currentSeasonProvider)}.',
    );
  }
  List<Map<String, dynamic>> assets;
  try {
    assets = await ref
        .watch(fantasyApiProvider)
        .getGameDayAssets(event.gameDayId);
  } catch (_) {
    return _LeaguePicks(
      name: _leagueName(selected.value),
      eventLabel: event.label,
      pendingNote: pendingNote,
      rows: rows,
      leagueTeamCount: analytics.members.length,
    );
  }
  final leagueDriverPicks = <LeagueTeamAssetDetails>[];
  var teamsWithScoredDriverPicks = 0;
  for (final member in analytics.members) {
    final eventSnapshot = leagueDetailsSnapshotForEvent(
      snapshot,
      selected.key,
      member.key,
      event.gameDayId,
    );
    if (eventSnapshot == null) continue;
    final details = LeagueTeamDetails.fromSnapshot(
      eventSnapshot,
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
      pendingNote: pendingNote,
      teamsWithScoredDriverPicks: teamsWithScoredDriverPicks,
      leagueTeamCount: analytics.members.length,
      rows: rows,
    );
  }
  return _LeaguePicks(
    name: _leagueName(selected.value),
    eventLabel: event.label,
    best: extremes.$1,
    worst: extremes.$2,
    available: true,
    teamsWithScoredDriverPicks: teamsWithScoredDriverPicks,
    leagueTeamCount: analytics.members.length,
    rows: rows,
  );
}

bool leagueDetailsMatchEvent(LeagueTeamDetails details, int gameDayId) =>
    details.available && details.gameDayId == gameDayId;

/// Adapts captured roster details to the existing parser only when the detail
/// explicitly belongs to [gameDayId]. Completed-event captures take precedence
/// over the legacy map, which may contain a newer in-progress event.
Map<String, dynamic>? leagueDetailsSnapshotForEvent(
  Map<String, dynamic> snapshot,
  String leagueId,
  String memberKey,
  int gameDayId,
) {
  final identityAliases = LeagueAnalytics.fromSnapshot(
    snapshot,
    leagueId,
  ).identityAliases;
  final completedDetails = _leagueMemberDetail(
    snapshot['leagueCompletedTeamDetails'],
    leagueId,
    memberKey,
    identityAliases,
  );
  final legacyDetails = _leagueMemberDetail(
    snapshot['leagueTeamDetails'],
    leagueId,
    memberKey,
    identityAliases,
  );
  final detail =
      _detailForGameDay(completedDetails, gameDayId) ??
      _detailForGameDay(legacyDetails, gameDayId);
  if (detail == null) return null;

  final effectiveSnapshot = Map<String, dynamic>.from(snapshot)
    ..['gameDay'] = gameDayId;
  final leagueDetails = snapshot['leagueTeamDetails'] is Map
      ? Map<dynamic, dynamic>.from(snapshot['leagueTeamDetails'] as Map)
      : <dynamic, dynamic>{};
  final selectedLeague = leagueDetails[leagueId] is Map
      ? Map<dynamic, dynamic>.from(leagueDetails[leagueId] as Map)
      : <dynamic, dynamic>{};
  selectedLeague[memberKey] = detail;
  leagueDetails[leagueId] = selectedLeague;
  effectiveSnapshot['leagueTeamDetails'] = leagueDetails;
  return effectiveSnapshot;
}

Map? _leagueMemberDetail(
  dynamic root,
  String leagueId,
  String memberKey,
  Map<String, String> identityAliases,
) {
  if (root is! Map || root[leagueId] is! Map) return null;
  final league = root[leagueId] as Map;
  final canonicalDetail = league[memberKey];
  if (canonicalDetail is Map) return canonicalDetail;
  final aliasDetails = [
    for (final alias in identityAliases.entries)
      if (alias.value == memberKey && league[alias.key] is Map)
        league[alias.key] as Map,
  ];
  return aliasDetails.length == 1 ? aliasDetails.single : null;
}

Map<String, dynamic>? _detailForGameDay(Map? detail, int gameDayId) {
  final rawGameDay = detail == null ? null : _first(detail, const ['gameDay']);
  final detailGameDay = rawGameDay is num
      ? rawGameDay.toInt()
      : int.tryParse(rawGameDay?.toString() ?? '');
  if (detail == null || detailGameDay != gameDayId) {
    return null;
  }
  return Map<String, dynamic>.from(detail);
}

bool isConfirmedLeagueWithinLimit(LeagueAccess access) =>
    access.teamCount != null && access.teamCount! <= LeagueAccess.maxTeams;

List<HomeLeagueRoundRow> leagueRoundRows(
  List<LeagueMemberTrend> members,
  int eventIndex, [
  String leagueId = '',
  Map<String, String> identityAliases = const {},
]) {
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
        leagueId: leagueId,
        memberKey: member.key,
        memberAliases: List.unmodifiable([
          for (final alias in identityAliases.entries)
            if (alias.value == member.key) alias.key,
        ]),
        points: eventIndex >= 0 && eventIndex < member.eventPoints.length
            ? member.eventPoints[eventIndex]
            : null,
        position: positions[member.key],
        isCurrentUser: member.isCurrentUser,
        seasonPosition: member.currentRank,
        seasonPoints: member.currentTotal,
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
  HomeDriverPick pickFor(LeagueTeamAssetDetails driver) {
    final assetId = driver.assetId.trim();
    final identity = assetId.isNotEmpty ? assetId : driver.playerId;
    final usedBy = scored.where((candidate) {
      final candidateAssetId = candidate.assetId.trim();
      final candidateIdentity = candidateAssetId.isNotEmpty
          ? candidateAssetId
          : candidate.playerId;
      return candidateIdentity == identity;
    }).length;
    return HomeDriverPick(
      name: driver.name,
      points: driver.boostedPoints!,
      assetId: assetId.isEmpty ? null : assetId,
      usedBy: usedBy,
    );
  }

  return (pickFor(scored.last), pickFor(scored.first));
}

String? _leagueId(Map<String, dynamic> league) =>
    _first(league, const ['league_id', 'leagueid', 'id'])?.toString();

String _leagueType(Map<String, dynamic> league) {
  final value =
      (_first(league, const ['league_type', 'leaguetype', 'type']) ?? '')
          .toString()
          .trim()
          .toLowerCase();
  return const {'0', 'c.private', 'classic private', 'private'}.contains(value)
      ? 'private'
      : value;
}

String _leagueName(Map<String, dynamic> league) => decodeHomeFantasyText(
  (_first(league, const ['league_name', 'leaguename', 'name']) ?? 'Liga')
      .toString(),
);

/// Decodes percent-escaped labels while preserving literal `+` characters.
String decodeHomeFantasyText(String value) {
  try {
    return Uri.decodeComponent(value);
  } catch (_) {
    return value;
  }
}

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
