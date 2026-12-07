import '../../domain/models/league_analytics.dart';

/// Jornadas del calendario Fantasy hasta la actual, como las guarda la
/// captura de la web: `{gameDayId, label, isComplete}`.
List<Map<String, dynamic>> leagueEventsFromFixtures(Iterable<Map> fixtures) {
  int? day(Map f) => int.tryParse('${f['GamedayId'] ?? f['Gameday']}');
  final list = fixtures.toList();
  final current =
      list.where((f) => '${f['GDIsCurrent']}' == '1').firstOrNull ??
      list.lastWhere(
        (f) => '${f['GDIsLocked']}' == '1',
        orElse: () => const {},
      );
  final currentDay = day(current);
  if (currentDay == null) return const [];
  bool completedRace(Map f) {
    if ('${f['SessionType']}'.toLowerCase() != 'race') return false;
    final hasStatus = f.containsKey('MatchStatus') || f.containsKey('GDStatus');
    if (hasStatus) {
      return '${f['MatchStatus']}' == '4' && '${f['GDStatus']}' == '4';
    }
    return '${f['GDIsLocked']}' == '1';
  }

  final events = <int, Map<String, dynamic>>{};
  for (final f in list) {
    final id = day(f);
    if (id == null || id < 1 || id > currentDay) continue;
    final label =
        f['GamedayName'] ??
        f['RaceDayName'] ??
        f['MeetingName'] ??
        f['CircuitName'] ??
        f['CountryName'] ??
        'R$id';
    final event = events.putIfAbsent(
      id,
      () => {'gameDayId': id, 'label': '$label', 'isComplete': false},
    );
    if (completedRace(f)) event['isComplete'] = true;
  }
  events.putIfAbsent(
    currentDay,
    () => {
      'gameDayId': currentDay,
      'label': 'R$currentDay',
      'isComplete': false,
    },
  );
  return events.values.toList()
    ..sort((a, b) => (a['gameDayId'] as int).compareTo(b['gameDayId'] as int));
}

/// Temporada de una captura del Fantasy: la que guardó la captura o, en las
/// antiguas, el año en que se hizo.
int? snapshotSeason(Map<String, dynamic> snapshot) =>
    int.tryParse('${snapshot['season']}') ??
    DateTime.tryParse('${snapshot['capturedAt']}')?.year;

/// Jornadas cuya tabla conviene volver a leer: las dos últimas. Los puntos
/// de un GP se recalculan horas después de la carrera, y una captura hecha
/// antes se queda con los provisionales.
List<int> leagueDaysToRefresh(List<Map<String, dynamic>> events) {
  final days = events.map((e) => e['gameDayId'] as int).toList()..sort();
  return days.reversed.take(2).toList();
}

/// Copia de [snapshot] con las tablas públicas recién descargadas de
/// [leagueId]. Una tabla con menos equipos que la guardada no la sustituye,
/// para que un fallo parcial no borre puntos ya conocidos.
Map<String, dynamic> applyFreshLeagueBoards(
  Map<String, dynamic> snapshot,
  String leagueId, {
  Map<String, dynamic>? overall,
  Map<int, Map<String, dynamic>> gameDays = const {},
  List<Map<String, dynamic>> events = const [],
}) {
  final result = Map<String, dynamic>.from(snapshot);
  bool replaces(dynamic fresh, dynamic old) {
    final count = extractLeagueRows(fresh).length;
    return count > 0 && count >= extractLeagueRows(old).length;
  }

  if (overall != null) {
    final boards = _map(result['leaderboards']);
    if (replaces(overall, boards[leagueId])) {
      boards[leagueId] = overall;
      result['leaderboards'] = boards;
    }
  }
  if (gameDays.isNotEmpty) {
    final history = _map(result['leagueHistory']);
    final days = _map(history[leagueId]);
    for (final entry in gameDays.entries) {
      final key = '${entry.key}';
      if (replaces(entry.value, days[key])) days[key] = entry.value;
    }
    history[leagueId] = days;
    result['leagueHistory'] = history;
  }
  if (events.isNotEmpty) {
    final merged = <String, dynamic>{};
    for (final event in [
      ...(result['leagueEvents'] is List
          ? result['leagueEvents'] as List
          : const []),
      ...events,
    ]) {
      if (event is Map && event['gameDayId'] != null) {
        merged['${event['gameDayId']}'] = event;
      }
    }
    result['leagueEvents'] = merged.values.toList();
  }
  return result;
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
