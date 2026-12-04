import 'models/league_analytics.dart';
import 'models/league_team_details.dart';

/// Podio del último GP cerrado de la liga (Polewise Moto 88, Mi liga).
class LeaguePodium {
  const LeaguePodium({required this.event, required this.places});

  final LeagueEvent event;

  /// Hasta tres puestos, primero el ganador. Empates: mismo orden que la
  /// clasificación general, para que el resultado sea estable.
  final List<(LeagueMemberTrend, double)> places;
}

/// Último GP completo en el que al menos dos equipos tienen puntos
/// publicados. Null si no hay ninguno: no se inventa un podio.
LeaguePodium? lastLeaguePodium(LeagueAnalytics analytics) {
  for (var i = analytics.events.length - 1; i >= 0; i--) {
    final event = analytics.events[i];
    if (!event.isComplete) continue;
    final scored = <(LeagueMemberTrend, double)>[
      for (final member in analytics.members)
        if (i < member.eventPoints.length && member.eventPoints[i] != null)
          (member, member.eventPoints[i]!),
    ];
    if (scored.length < 2) continue;
    final order = {
      for (final (index, m) in analytics.members.indexed) m.key: index,
    };
    scored.sort((a, b) {
      final byPoints = b.$2.compareTo(a.$2);
      return byPoints != 0
          ? byPoints
          : order[a.$1.key]!.compareTo(order[b.$1.key]!);
    });
    return LeaguePodium(event: event, places: scored.take(3).toList());
  }
  return null;
}

/// Un GP del duelo: puntos oficiales de cada uno, null si no se publicaron.
class DuelRound {
  const DuelRound({required this.event, this.mine, this.theirs});

  final LeagueEvent event;
  final double? mine;
  final double? theirs;

  bool get comparable => mine != null && theirs != null;
  double? get difference => comparable ? mine! - theirs! : null;
}

/// Temporada en espejo entre el usuario y un rival, sólo con los GPs en los
/// que ambos tienen puntos verificados (Polewise Moto 88, Duelo).
class LeagueDuel {
  const LeagueDuel({
    required this.me,
    required this.rival,
    required this.rounds,
  });

  final LeagueMemberTrend me;
  final LeagueMemberTrend rival;
  final List<DuelRound> rounds;

  Iterable<DuelRound> get _compared => rounds.where((r) => r.comparable);

  int get myWins => _compared.where((r) => r.difference! > 0).length;
  int get rivalWins => _compared.where((r) => r.difference! < 0).length;
  int get ties => _compared.where((r) => r.difference! == 0).length;

  double get myTotal => _compared.fold(0, (s, r) => s + r.mine!);
  double get rivalTotal => _compared.fold(0, (s, r) => s + r.theirs!);

  /// GP con la mayor diferencia absoluta a favor de cualquiera de los dos.
  DuelRound? get biggestGap {
    DuelRound? best;
    for (final round in _compared) {
      if (best == null || round.difference!.abs() > best.difference!.abs()) {
        best = round;
      }
    }
    return best;
  }
}

LeagueDuel? buildLeagueDuel(LeagueAnalytics analytics, String rivalKey) {
  final me = analytics.members.where((m) => m.isCurrentUser).firstOrNull;
  final rival = analytics.members.where((m) => m.key == rivalKey).firstOrNull;
  if (me == null || rival == null || me.key == rival.key) return null;
  double? at(List<double?> values, int i) =>
      i < values.length ? values[i] : null;
  return LeagueDuel(
    me: me,
    rival: rival,
    rounds: [
      for (final (i, event) in analytics.events.indexed)
        DuelRound(
          event: event,
          mine: at(me.eventPoints, i),
          theirs: at(rival.eventPoints, i),
        ),
    ],
  );
}

/// Rival por defecto: el equipo justo por delante en la general; si el
/// usuario es líder, el segundo.
String? defaultDuelRival(LeagueAnalytics analytics) {
  final members = [...analytics.members]
    ..sort(
      (a, b) => (a.currentRank ?? 1 << 20).compareTo(b.currentRank ?? 1 << 20),
    );
  final index = members.indexWhere((m) => m.isCurrentUser);
  if (index < 0 || members.length < 2) return null;
  return index == 0 ? members[1].key : members[index - 1].key;
}

/// Una fila de las plantillas lado a lado del Duelo: el mismo activo en los
/// dos equipos, o un activo distinto en cada lado.
class DuelRosterRow {
  const DuelRosterRow({this.mine, this.theirs});

  final LeagueTeamAssetDetails? mine;
  final LeagueTeamAssetDetails? theirs;

  bool get shared =>
      mine != null && theirs != null && mine!.assetId == theirs!.assetId;
}

/// Plantillas del usuario y del rival en un GP (Polewise Moto 88, Duelo).
/// Primero los pilotos y luego las escuderías; en cada grupo, los comunes
/// arriba y después los distintos emparejados por orden de puntos.
class DuelRosters {
  const DuelRosters({required this.drivers, required this.constructors});

  final List<DuelRosterRow> drivers;
  final List<DuelRosterRow> constructors;

  int get sharedCount =>
      [...drivers, ...constructors].where((r) => r.shared).length;

  /// Diferencia de puntos con multiplicador entre las dos alineaciones,
  /// positiva a favor del usuario. Los comunes sólo cuentan si uno de los dos
  /// les puso DRS Boost. Null si falta algún punto publicado.
  double? get lineupDifference {
    var total = 0.0;
    for (final row in [...drivers, ...constructors]) {
      if (row.mine != null) {
        final p = row.mine!.boostedPoints;
        if (p == null) return null;
        total += p;
      }
      if (row.theirs != null) {
        final p = row.theirs!.boostedPoints;
        if (p == null) return null;
        total -= p;
      }
    }
    return total;
  }
}

/// Null si cualquiera de las dos alineaciones no se capturó: nunca se
/// rellena el equipo del rival con datos supuestos.
DuelRosters? compareDuelRosters(
  LeagueTeamDetails? mine,
  LeagueTeamDetails? theirs,
) {
  if (mine == null || theirs == null || !mine.available || !theirs.available) {
    return null;
  }
  List<DuelRosterRow> rows(
    List<LeagueTeamAssetDetails> a,
    List<LeagueTeamAssetDetails> b,
  ) {
    int byPoints(LeagueTeamAssetDetails x, LeagueTeamAssetDetails y) {
      final c = (y.boostedPoints ?? double.negativeInfinity).compareTo(
        x.boostedPoints ?? double.negativeInfinity,
      );
      return c != 0 ? c : x.assetId.compareTo(y.assetId);
    }

    final theirsById = {for (final t in b) t.assetId: t};
    final shared = [
      for (final m in a)
        if (theirsById[m.assetId] case final t?)
          DuelRosterRow(mine: m, theirs: t),
    ]..sort((x, y) => byPoints(x.mine!, y.mine!));
    final sharedIds = {for (final r in shared) r.mine!.assetId};
    final onlyMine = a.where((x) => !sharedIds.contains(x.assetId)).toList()
      ..sort(byPoints);
    final onlyTheirs = b.where((x) => !sharedIds.contains(x.assetId)).toList()
      ..sort(byPoints);
    final n = onlyMine.length > onlyTheirs.length
        ? onlyMine.length
        : onlyTheirs.length;
    return [
      ...shared,
      for (var i = 0; i < n; i++)
        DuelRosterRow(
          mine: i < onlyMine.length ? onlyMine[i] : null,
          theirs: i < onlyTheirs.length ? onlyTheirs[i] : null,
        ),
    ];
  }

  return DuelRosters(
    drivers: rows(mine.drivers, theirs.drivers),
    constructors: rows(mine.constructors, theirs.constructors),
  );
}
