/// Limits apply before building analytics or requesting history and line-ups.
class LeagueAccess {
  const LeagueAccess(this.teamCount);

  static const maxTeams = 30;
  final int? teamCount;
  bool get isBlocked => teamCount != null && teamCount! > maxTeams;

  /// Explicit service metadata, without inferring a size from possibly old rows.
  static int? reportedTeamCount(dynamic data) =>
      _reportedCount(data is Map ? data : null);

  static const _countFields = {
    'teamcount',
    'totalteams',
    'numberofteams',
    'noofteams',
    'membercount',
    'memcount',
    'totalmembers',
    'numberofmembers',
    'noofmembers',
    'participantcount',
    'totalparticipants',
    'entrycount',
    'totalentries',
    'totalrecords',
    'totalrecord',
  };

  static int? _reportedCount(Map<dynamic, dynamic>? data) {
    if (data == null) return null;
    int? largest;
    for (final entry in data.entries) {
      final key = entry.key.toString().toLowerCase().replaceAll('_', '');
      if (!_countFields.contains(key)) continue;
      final count = int.tryParse(entry.value?.toString() ?? '');
      if (count != null && count >= 0 && (largest == null || count > largest)) {
        largest = count;
      }
    }
    for (final child in data.values.whereType<Map>()) {
      final count = _reportedCount(child);
      if (count != null && (largest == null || count > largest)) {
        largest = count;
      }
    }
    return largest;
  }

  static LeagueAccess inspect({
    required Map<dynamic, dynamic> league,
    dynamic board,
    Map<dynamic, dynamic>? capturedAccess,
  }) {
    var count = _reportedCount(league);
    final capturedCount = _reportedCount(capturedAccess);
    if (capturedCount != null && (count == null || capturedCount > count)) {
      count = capturedCount;
    }
    if (count != null && count > maxTeams) return LeagueAccess(count);
    if (board is Map && board['current'] != null) board = board['current'];
    final boardCount = _reportedCount(board is Map ? board : null);
    if (boardCount != null && (count == null || boardCount > count)) {
      count = boardCount;
    }
    if (count != null && count > maxTeams) return LeagueAccess(count);
    final parent = <String, String>{};
    String root(String key) {
      final current = parent[key];
      if (current == null) return key;
      if (current == key) return key;
      final canonical = root(current);
      parent[key] = canonical;
      return canonical;
    }

    void merge(String a, String b) {
      final aRoot = root(a);
      final bRoot = root(b);
      if (aRoot != bRoot) parent[bRoot] = aRoot;
    }

    var rowNumber = 0;
    for (final row in _rows(board)) {
      final values = {
        for (final entry in row.entries)
          entry.key.toString().toLowerCase().replaceAll('_', ''): entry.value,
      };
      final teamNo = values['teamno'] ?? values['teamnumber'];
      final teams = teamNo == null
          ? _teamNumbers(values['userteamno'])
          : [teamNo.toString()];
      final teamNumbers = teams.isEmpty ? const ['1'] : teams;
      // Distinct teams count once even if repeated in memRank/userRank or
      // represented by a different row alias. userTeamNo can hold all teams
      // owned by one league member when the leaderboard omits teamno.
      for (final team in teamNumbers) {
        final aliases = _ownerAliases(values);
        final nodes = aliases.isEmpty
            ? ['row:${row['teamname'] ?? row['team_name'] ?? rowNumber}:$team']
            : [for (final alias in aliases) '$alias:$team'];
        for (final node in nodes) {
          parent.putIfAbsent(node, () => node);
        }
        for (var index = 1; index < nodes.length; index++) {
          merge(nodes.first, nodes[index]);
        }
      }
      rowNumber++;
    }
    final keys = {for (final key in parent.keys) root(key)};
    if (keys.length > maxTeams) {
      return LeagueAccess(
        count != null && count > keys.length ? count : keys.length,
      );
    }
    if (keys.isNotEmpty && (count == null || keys.length > count)) {
      count = keys.length;
    }
    return LeagueAccess(count);
  }

  static List<String> _teamNumbers(dynamic value) {
    final values = value is List ? value : [value];
    return values
        .where((item) => item != null && item.toString().trim().isNotEmpty)
        .map((item) => item.toString().trim())
        .toSet()
        .toList(growable: false);
  }

  static List<String> _ownerAliases(Map<String, dynamic> values) => [
    for (final field in const [
      'teamid',
      'yuserguid',
      'userguid',
      'guid',
      'userid',
      'socialid',
    ])
      if (values[field] != null && values[field].toString().trim().isNotEmpty)
        values[field].toString().trim(),
  ];

  static Iterable<Map> _rows(dynamic node) sync* {
    if (node is List) {
      yield* node.whereType<Map>();
    } else if (node is Map) {
      for (final entry in node.entries) {
        final key = entry.key.toString().toLowerCase();
        if ({
              'userrank',
              'memrank',
              'leaderboard',
              'entries',
              'members',
              'results',
              'details',
              'member',
            }.contains(key) &&
            entry.value is List) {
          yield* (entry.value as List).whereType<Map>();
        }
      }
      for (final value in node.values.whereType<Map>()) {
        yield* _rows(value);
      }
    }
  }
}
