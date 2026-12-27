import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models/advisor_capture.dart';
import '../domain/models/my_team.dart';
import '../domain/engine/team_optimizer.dart';
import '../domain/engine/optimization_isolate_runner.dart';
import 'app_providers.dart';
import 'providers.dart';

final advisorHistoryProvider =
    AsyncNotifierProvider<AdvisorHistoryNotifier, List<AdvisorCapture>>(
      AdvisorHistoryNotifier.new,
    );

class AdvisorHistoryNotifier extends AsyncNotifier<List<AdvisorCapture>> {
  static const _key = 'f1_advisor_actual_captures_v1';
  Future<void> _tail = Future.value();

  @override
  Future<List<AdvisorCapture>> build() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return [];
    // A damaged capture must surface as a storage error, never an invented team.
    return (jsonDecode(raw) as List)
        .map(
          (json) =>
              AdvisorCapture.fromJson(Map<String, dynamic>.from(json as Map)),
        )
        .toList();
  }

  Future<void> save(AdvisorCapture capture) {
    final result = _tail.then((_) async {
      if (!capture.beforeDeadline ||
          !DateTime.now().isBefore(capture.deadline)) {
        return;
      }
      final captures = [...(state.valueOrNull ?? await future)];
      captures.removeWhere((c) => c.key == capture.key);
      captures.add(capture);
      captures.sort((a, b) => a.savedAt.compareTo(b.savedAt));
      final bounded = captures.length > 150
          ? captures.sublist(captures.length - 150)
          : captures;
      await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode(bounded.map((c) => c.toJson()).toList()),
      );
      state = AsyncData(bounded);
    });
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }
}

/// Capture only the current official round with its actual prices and lock.
/// Reading earlier/future GPs and opening a calendar preview never captures them.
final automaticAdvisorCaptureProvider = FutureProvider<void>((ref) async {
  var active = true;
  ref.onDispose(() => active = false);
  final sync = ref.watch(syncControllerProvider);
  if (sync.syncing || sync.lastSync == null) return;
  final race = await ref.watch(selectedRaceProvider.future);
  final official = await ref.watch(liveFantasyProvider.future);
  if (race == null ||
      race.season != official.season ||
      race.round != official.round ||
      official.isLocked ||
      official.isStale ||
      official.deadline == null ||
      !DateTime.now().isBefore(official.deadline!)) {
    return;
  }
  final weekend = await ref.watch(weekendDataProvider.future);
  if (weekend.error != null) return;
  final drivers = await ref.watch(driverPredictionsProvider.future);
  final constructors = await ref.watch(
    engineConstructorPredictionsProvider.future,
  );
  if (drivers.length < 5 || constructors.length < 2) return;
  final repo = ref.read(dataRepositoryProvider);
  final priceRows = await repo.pricesForRound(race.season, race.round);
  final officialPrices = {
    for (final row in priceRows) row.assetId: row.priceMillions,
  };
  if (![
    ...drivers,
    ...constructors,
  ].every((p) => officialPrices[p.assetId] == p.priceMillions)) {
    return;
  }
  final history = await ref.read(advisorHistoryProvider.future);
  final previous = effectiveAdvisorRounds(
    history,
  ).where((c) => c.season == race.season && c.round < race.round).lastOrNull;
  final free = advisorFreeTransfers(previous, race.season, race.round);
  TeamCombo combo;
  List<String> incoming = const [];
  List<String> outgoing = const [];
  var penalty = 0;
  var availableBudget = 100.0;
  if (previous == null) {
    combo = await OptimizationIsolateRunner.optimal(
      optimizer: const TeamOptimizer(),
      drivers: drivers,
      constructors: constructors,
      priority: TeamPriority.balanced,
    );
  } else {
    final ids = [...previous.driverIds, ...previous.constructorIds];
    if (!ids.every(officialPrices.containsKey)) return;
    availableBudget =
        previous.bankMillions +
        ids.fold<double>(0, (sum, id) => sum + officialPrices[id]!);
    final plans = await OptimizationIsolateRunner.transfers(
      optimizer: const TeamOptimizer(),
      team: MyTeam(
        driverIds: previous.driverIds,
        constructorIds: previous.constructorIds,
        remainingBudgetMillions: previous.bankMillions,
        boostedDriverId: const TeamOptimizer().recommendBoost(
          previous.driverIds,
          drivers,
        ),
        freeTransfersAvailable: free,
      ),
      drivers: drivers,
      constructors: constructors,
    );
    if (plans.isEmpty) return;
    final plan = plans.first;
    combo = plan.resultingTeam;
    incoming = plan.transfersIn;
    outgoing = plan.transfersOut;
    penalty = -plan.extraTransferPenaltyApplied;
  }
  if (combo.driverIds.length != 5 ||
      combo.constructorIds.length != 2 ||
      combo.boostedDriverId == null ||
      combo.totalCostMillions > availableBudget + 0.001) {
    return;
  }
  // The calculation can outlive a GP selection or the deadline.
  if (!active) return;
  final current = ref.read(selectedRaceProvider).valueOrNull;
  if (current?.season != race.season || current?.round != race.round) return;
  await ref
      .read(advisorHistoryProvider.notifier)
      .save(
        AdvisorCapture(
          season: race.season,
          round: race.round,
          raceName: race.raceName,
          stage: weekend.stageLabel,
          savedAt: DateTime.now(),
          deadline: official.deadline!,
          driverIds: combo.driverIds,
          constructorIds: combo.constructorIds,
          boostedDriverId: combo.boostedDriverId!,
          bankMillions: availableBudget - combo.totalCostMillions,
          costMillions: combo.totalCostMillions,
          expectedPoints: combo.boostedExpectedPoints - penalty,
          transfersIn: incoming,
          transfersOut: outgoing,
          transferPenalty: penalty,
          freeTransfersAllowed: previous == null ? 0 : free,
        ),
      );
});

class AdvisorHistoryRound {
  const AdvisorHistoryRound(this.capture, this.points, this.runningPoints);
  final AdvisorCapture capture;
  final double? points;
  final double runningPoints;
}

final advisorResultsProvider = FutureProvider<List<AdvisorHistoryRound>>((
  ref,
) async {
  ref.watch(syncControllerProvider);
  final captures = effectiveAdvisorRounds(
    await ref.watch(advisorHistoryProvider.future),
  );
  final repo = ref.watch(dataRepositoryProvider);
  final result = <AdvisorHistoryRound>[];
  var accumulated = 0.0;
  for (final capture in captures) {
    final rows = await repo.fantasyPointsForRound(
      capture.season,
      capture.round,
    );
    final score = capture.actualPoints({
      for (final row in rows) row.assetId: row.points.toDouble(),
    });
    accumulated += score ?? 0;
    result.add(AdvisorHistoryRound(capture, score, accumulated));
  }
  return result;
});
