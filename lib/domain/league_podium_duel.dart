import 'models/league_analytics.dart';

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
