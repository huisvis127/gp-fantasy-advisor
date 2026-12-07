import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/league_board_refresh.dart';
import 'providers.dart';

final leagueCurrentBoardProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, leagueId) {
      return ref.watch(fantasyApiProvider).getPrivateLeagueStandings(leagueId);
    });

/// Vuelve a leer de los feeds públicos la clasificación general y las tablas
/// de los dos últimos GP de [leagueId] y las guarda en la captura. Así los
/// puntos que el Fantasy recalcula tras la carrera llegan sin repetir el
/// login. Devuelve true si cambió la captura; nunca lanza.
///
/// Solo se llama para una liga ya capturada y dentro del límite de equipos.
/// Se invalida al deslizar para actualizar, al volver a la app y tras
/// capturar.
final leagueBoardsRefreshProvider = FutureProvider.family<bool, String>((
  ref,
  leagueId,
) async {
  final api = ref.watch(fantasyApiProvider);
  final auth = ref.watch(fantasyAuthServiceProvider);
  try {
    final schedule = await api.getLeagueEvents();
    final events = schedule.events;
    final overall = await api.getPrivateLeagueStandings(leagueId);
    final gameDays = <int, Map<String, dynamic>>{};
    for (final day in leagueDaysToRefresh(events)) {
      try {
        gameDays[day] = await api.getPrivateLeagueGameDayStandings(
          leagueId,
          day,
        );
      } catch (_) {
        // Un GP sin tabla publicada todavía no impide refrescar el resto.
      }
    }
    var changed = false;
    await auth.updateSessionSnapshot((snapshot) {
      final history = snapshot['leagueHistory'];
      final boards = snapshot['leaderboards'];
      final captured =
          (history is Map && history[leagueId] != null) ||
          (boards is Map && boards[leagueId] != null);
      if (!captured) return null;
      // Cuando el Fantasy abre otra temporada, sus jornadas no son las de la
      // liga capturada: no se mezclan.
      final savedSeason = snapshotSeason(snapshot);
      if (schedule.season != null &&
          savedSeason != null &&
          schedule.season != savedSeason) {
        return null;
      }
      final access = snapshot['leagueAccess'];
      if (access is Map &&
          access[leagueId] is Map &&
          (access[leagueId] as Map)['blocked'] == true) {
        return null;
      }
      changed = true;
      return applyFreshLeagueBoards(
        snapshot,
        leagueId,
        overall: overall,
        gameDays: gameDays,
        events: events,
      );
    });
    return changed;
  } catch (_) {
    return false;
  }
});
