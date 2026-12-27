import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/data_repository.dart';
import 'providers.dart';
import 'local_diagnostics.dart';

/// Estado de la sincronización de datos, visible en la UI (queja directa de
/// Luis: "no coge ninguna información" — los fallos se tragaban en silencio).
class SyncState {
  const SyncState({
    this.syncing = false,
    this.lastSync,
    this.report,
    this.fatalError,
  });

  final bool syncing;
  final DateTime? lastSync;
  final SyncReport? report;
  final String? fatalError;

  bool get hasWarnings =>
      (report?.errors.isNotEmpty ?? false) || fatalError != null;

  SyncState copyWith({
    bool? syncing,
    DateTime? lastSync,
    SyncReport? report,
    String? fatalError,
  }) {
    return SyncState(
      syncing: syncing ?? this.syncing,
      lastSync: lastSync ?? this.lastSync,
      report: report ?? this.report,
      fatalError: fatalError,
    );
  }
}

class SyncController extends Notifier<SyncState> {
  @override
  SyncState build() => const SyncState();

  /// Lanza la sincronización completa. Devuelve cuando termina; el estado
  /// intermedio (`syncing`) y el informe final quedan en `state`.
  Future<void> syncNow({bool forceCurrent = true}) async {
    if (state.syncing) return;
    state = state.copyWith(syncing: true, fatalError: null);
    final repo = ref.read(dataRepositoryProvider);
    final season = ref.read(currentSeasonProvider);
    try {
      final report = await repo.syncAll(
        currentSeason: season,
        forceCurrent: forceCurrent,
      );
      await ref
          .read(localDiagnosticsProvider)
          .recordDataStatus('sync', {
            'season': season,
            'partial': report.errors.isEmpty ? 0 : 1,
          })
          .catchError((Object _) {});
      state = SyncState(
        syncing: false,
        lastSync: DateTime.now(),
        report: report,
      );
    } catch (e) {
      state = state.copyWith(syncing: false, fatalError: e.toString());
    }
    if (season != ref.read(currentSeasonProvider)) await syncNow();
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
