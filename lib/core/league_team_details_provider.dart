import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/race.dart';
import 'providers.dart';
import 'sync_status.dart';

/// Current-season calendar for league point visibility; independent of the
/// GP selected in the rest of the app.
final leaguePointsCalendarProvider = FutureProvider<List<Race>>((ref) async {
  ref.watch(syncControllerProvider);
  final races = await ref
      .watch(dataRepositoryProvider)
      .allRaces(ref.watch(currentSeasonProvider));
  races.sort((a, b) => a.round.compareTo(b.round));
  return races;
});

/// Keeps the points visibility boundary fresh while the app stays open.
/// The screen should also invalidate this provider on app resume.
final leaguePointsNowProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream<DateTime>.periodic(
    const Duration(minutes: 1),
    (_) => DateTime.now(),
  );
});

/// Los puntos y el catálogo se consultan para el GP capturado, no para otro GP.
final leagueWeekendAssetsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, int>((ref, gameDay) {
      return ref.watch(fantasyApiProvider).getGameDayAssets(gameDay);
    });
