import '../../domain/models/league_analytics.dart';

/// Keep usable data across partial captures, only for the same account/season.
/// Each retained roster keeps its original game day and capture timestamp.
Map<String, dynamic> mergeFantasySnapshots(
  Map<String, dynamic>? previous,
  Map<String, dynamic> incoming,
) {
  final result = Map<String, dynamic>.from(incoming);
  result['leagueCapturedAt'] = {
    for (final key in _map(incoming['leaderboards']).keys)
      key: incoming['capturedAt'],
  };
  if (previous == null ||
      incoming['guid'] == null ||
      '${incoming['guid']}'.isEmpty ||
      previous['guid'] != incoming['guid'] ||
      (_season(previous) != null && _season(incoming) != _season(previous))) {
    return result;
  }
  final timestamp = incoming['capturedAt'];
  final oldTimestamp = previous['capturedAt'];
  result['leagueCapturedAt'] = {
    for (final key in _map(previous['leaderboards']).keys) key: oldTimestamp,
    ..._map(previous['leagueCapturedAt']),
    ..._map(result['leagueCapturedAt']),
  };
  final currentDay = incoming['gameDay'];
  final coverage = _map(incoming['leagueCaptureCoverage']);
  final oldCoverage = _map(previous['leagueCaptureCoverage']);
  final access = {
    ..._map(previous['leagueAccess']),
    ..._map(incoming['leagueAccess']),
  };
  final blocked = {
    for (final entry in access.entries)
      if (_map(entry.value)['blocked'] == true) entry.key,
  };
  result['leagueAccess'] = access;

  final boards = _map(previous['leaderboards']);
  for (final entry in _map(incoming['leaderboards']).entries) {
    final before = boards[entry.key];
    final expected = _number(_map(coverage[entry.key])['expectedTeams']) ?? 0;
    final count = extractLeagueRows(entry.value).length;
    if (count < expected && extractLeagueRows(before).length > count) {
      boards[entry.key] = {
        ..._map(before),
        'retainedAt': _map(before)['retainedAt'] ?? oldTimestamp,
      };
    } else {
      boards[entry.key] = entry.value;
    }
  }
  result['leaderboards'] = boards
    ..removeWhere((key, _) => blocked.contains(key));

  final history = _map(previous['leagueHistory']);
  for (final league in _map(incoming['leagueHistory']).entries) {
    final days = _map(history[league.key]);
    for (final day in _map(league.value).entries) {
      // A historical board with fewer rows must not erase already known points.
      if (extractLeagueRows(day.value).length >=
          extractLeagueRows(days[day.key]).length) {
        days[day.key] = day.value;
      }
    }
    history[league.key] = days;
  }
  result['leagueHistory'] = history
    ..removeWhere((key, _) => blocked.contains(key));

  final events = <String, dynamic>{};
  for (final event in [
    ..._list(previous['leagueEvents']),
    ..._list(incoming['leagueEvents']),
  ]) {
    if (event is Map && event['gameDayId'] != null) {
      events['${event['gameDayId']}'] = event;
    }
  }
  result['leagueEvents'] = events.values.toList();

  for (final bucket in ['leagueTeamDetails', 'leagueCompletedTeamDetails']) {
    final root = _map(previous[bucket]);
    final newRoot = _map(incoming[bucket]);
    for (final league in newRoot.entries) {
      final leagueCoverage = _map(coverage[league.key]);
      final day = bucket == 'leagueTeamDetails'
          ? currentDay
          : leagueCoverage['completedGameDay'];
      final old = _map(root[league.key]);
      final fresh = _map(league.value);
      final combined = <String, dynamic>{};
      for (final entry in old.entries) {
        final detail = _map(entry.value);
        if (day != null && _number(detail['gameDay']) == _number(day)) {
          combined[entry.key] = {
            ...detail,
            'capturedAt': detail['capturedAt'] ?? oldTimestamp,
            'retained': true,
          };
        }
      }
      for (final entry in fresh.entries) {
        combined[entry.key] = {
          ..._map(entry.value),
          'capturedAt': timestamp,
          'retained': false,
        };
      }
      root[league.key] = combined;
      final retained = combined.values
          .where((detail) => _map(detail)['retained'] == true)
          .length;
      leagueCoverage[bucket == 'leagueTeamDetails'
              ? 'retainedCurrentTeams'
              : 'retainedCompletedTeams'] =
          retained;
      coverage[league.key] = leagueCoverage;
    }
    result[bucket] = root..removeWhere((key, _) => blocked.contains(key));
  }
  result['leagueCaptureCoverage'] = {...oldCoverage, ...coverage}
    ..removeWhere((key, _) => blocked.contains(key));
  result['leagueTeamAvailability'] = {
    ..._map(previous['leagueTeamAvailability']),
    ..._map(incoming['leagueTeamAvailability']),
  }..removeWhere((key, _) => blocked.contains(key));

  // Own rosters may survive a transient failure, but never cross game days.
  final own = <String, dynamic>{};
  for (final entry in _map(previous['teamDetails']).entries) {
    final detail = _map(entry.value);
    if (_number(detail['gameDay']) == _number(currentDay)) {
      own[entry.key] = {
        ...detail,
        'capturedAt': detail['capturedAt'] ?? oldTimestamp,
        'retained': true,
      };
    }
  }
  for (final entry in _map(incoming['teamDetails']).entries) {
    own[entry.key] = {
      ..._map(entry.value),
      'capturedAt': timestamp,
      'retained': false,
    };
  }
  result['teamDetails'] = own;
  return result;
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<dynamic> _list(dynamic value) => value is List ? value : const [];
int? _number(dynamic value) => int.tryParse('$value');
int? _season(Map<String, dynamic> snapshot) =>
    _number(snapshot['season']) ??
    DateTime.tryParse('${snapshot['capturedAt']}')?.year;
