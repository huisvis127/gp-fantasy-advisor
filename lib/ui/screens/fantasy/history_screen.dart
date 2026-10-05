import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/advisor_history.dart';
import '../../../core/app_providers.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/providers.dart';
import '../../../core/theme.dart';
import '../../../core/team_colors.dart';
import '../../../data/db/database.dart';
import '../../widgets/ref_widgets.dart';

final personalHistoryProvider = FutureProvider<List<TeamSnapshotRow>>((
  ref,
) async {
  ref.watch(syncControllerProvider);
  ref.watch(myTeamProvider);
  return ref.watch(dataRepositoryProvider).teamSnapshots();
});

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final advisor = ref.watch(advisorResultsProvider);
    final captures = ref.watch(advisorHistoryProvider).valueOrNull ?? [];
    final personal = ref.watch(personalHistoryProvider);
    final catalog = ref.watch(fantasyAssetNameProvider).valueOrNull ?? const {};
    String nameOf(String id) => catalog[id]?.name ?? prettifyId(id);
    final stamp = DateFormat('dd/MM/yyyy HH:mm');
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        const SectionHead(kicker: 'Dos trayectorias', title: 'Historial'),
        const SizedBox(height: 10),
        HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Kicker('Equipo del asesor'),
              const SizedBox(height: 8),
              Text('5 pilotos · 2 constructores · ×2', style: AppText.syne(20)),
              const SizedBox(height: 6),
              Text(
                'Plantilla virtual independiente con banco y fichajes netos. '
                'Dos cambios gratuitos y hasta uno arrastrado; −10 por cambio extra. '
                'No utiliza chips. Solo guarda con precios y cierre oficiales, antes del bloqueo.',
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        advisor.when(
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (_, _) => StatusBanner(
            message: 'No se pudo leer el historial del asesor.',
            isError: true,
            onRetry: () => ref.invalidate(advisorHistoryProvider),
          ),
          data: (rounds) => rounds.isEmpty
              ? const StatusBanner(
                  message:
                      'Todavía no hay capturas. Abre el GP actual antes '
                      'del cierre y sincroniza los datos. Las jornadas ausentes no se reconstruyen.',
                )
              : Column(
                  children: [
                    TotalPill(
                      value: rounds.last.runningPoints.toStringAsFixed(1),
                      label:
                          'acumulado de jornadas capturadas con puntos completos',
                    ),
                    const SizedBox(height: 10),
                    for (final row in rounds.reversed) ...[
                      RefCard(
                        padding: EdgeInsets.zero,
                        child: ExpansionTile(
                          title: Text(
                            '${row.capture.season} · ${row.capture.raceName}',
                            style: AppText.body(14),
                          ),
                          subtitle: Text(
                            row.points == null
                                ? 'Puntos pendientes o incompletos'
                                : '${row.points!.toStringAsFixed(1)} pts · acumulado ${row.runningPoints.toStringAsFixed(1)}',
                            style: AppText.mono(10, color: AppColors.lime),
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            16,
                          ),
                          expandedCrossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${row.capture.stage} · captura ${stamp.format(row.capture.savedAt.toLocal())}',
                              style: AppText.body(
                                11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              'Cierre oficial ${stamp.format(row.capture.deadline.toLocal())}',
                              style: AppText.body(11),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              row.capture.driverIds
                                  .map(
                                    (id) =>
                                        '${nameOf(id)}${id == row.capture.boostedDriverId ? ' ×2' : ''}',
                                  )
                                  .join(' · '),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              row.capture.constructorIds
                                  .map(nameOf)
                                  .join(' · '),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Coste ${row.capture.costMillions.toStringAsFixed(1)} M\$ · '
                              'Banco ${row.capture.bankMillions.toStringAsFixed(1)} M\$',
                            ),
                            Text(
                              'Proyección guardada ${row.capture.expectedPoints.toStringAsFixed(1)} pts',
                            ),
                            if (row.capture.transfersIn.isNotEmpty) ...[
                              Text(
                                'Salen: ${row.capture.transfersOut.map(nameOf).join(', ')}',
                              ),
                              Text(
                                'Entran: ${row.capture.transfersIn.map(nameOf).join(', ')}',
                              ),
                            ] else
                              const Text(
                                'Sin fichajes respecto a la captura anterior.',
                              ),
                            Text(
                              'Descuento por fichajes: ${row.capture.transferPenalty} pts',
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Fuentes: modelo de la app + entrenamientos completados OpenF1; '
                              'precios, cierre y puntuaciones F1 Fantasy. Se cuenta la última captura anterior al cierre.',
                              style: AppText.body(
                                10,
                                color: AppColors.textTertiary,
                              ),
                            ),
                            for (final stage in captures.where(
                              (c) =>
                                  c.season == row.capture.season &&
                                  c.round == row.capture.round &&
                                  c.key != row.capture.key,
                            ))
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  '${stage.stage} · ${stamp.format(stage.savedAt.toLocal())} · '
                                  '${stage.expectedPoints.toStringAsFixed(1)} previstos',
                                  style: AppText.mono(
                                    10,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 20),
        const SectionHead(kicker: 'Tu plantilla guardada', title: 'Mi equipo'),
        const SizedBox(height: 8),
        personal.when(
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (_, _) => const StatusBanner(
            message: 'No se pudo leer tu historial.',
            isError: true,
          ),
          data: (rows) => rows.isEmpty
              ? const StatusBanner(
                  message:
                      'Guarda tu plantilla en Mi equipo para conservarla por GP.',
                )
              : Column(
                  children: [
                    for (final row in rows) ...[
                      RefCard(
                        padding: EdgeInsets.zero,
                        child: ExpansionTile(
                          title: Text('${row.season} · GP ${row.round}'),
                          subtitle: Text(
                            'Guardado ${stamp.format(row.savedAt.toLocal())}',
                            style: AppText.mono(10),
                          ),
                          expandedCrossAxisAlignment: CrossAxisAlignment.start,
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            16,
                          ),
                          children: [
                            Text(
                              row.driverIdsCsv
                                  .split(',')
                                  .map(
                                    (id) =>
                                        '${nameOf(id)}${id == row.boostedDriverId ? ' ×2' : ''}',
                                  )
                                  .join(' · '),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              row.constructorIdsCsv
                                  .split(',')
                                  .map(nameOf)
                                  .join(' · '),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Banco guardado ${row.remainingBudgetMillions.toStringAsFixed(1)} M\$',
                            ),
                            _PersonalPoints(snapshot: row),
                            Text(
                              'Chips marcados como usados: ${row.chipsUsedCsv.isEmpty ? 'ninguno' : row.chipsUsedCsv}',
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Copia local al guardar. No confirma la alineación bloqueada en la web oficial. '
                              'El análisis de puntos está en Plan → Revisión de la última decisión.',
                              style: AppText.body(
                                11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

final personalRoundPointsProvider =
    FutureProvider.family<List<FantasyPointsRow>, TeamSnapshotRow>((ref, row) {
      ref.watch(syncControllerProvider);
      return ref
          .watch(dataRepositoryProvider)
          .fantasyPointsForRound(row.season, row.round);
    });

class _PersonalPoints extends ConsumerWidget {
  const _PersonalPoints({required this.snapshot});
  final TeamSnapshotRow snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points = ref.watch(personalRoundPointsProvider(snapshot));
    return points.when(
      loading: () => const Text('Consultando puntuaciones…'),
      error: (_, _) => const Text('Puntuaciones no disponibles.'),
      data: (rows) {
        final byId = {for (final row in rows) row.assetId: row.points};
        final drivers = snapshot.driverIdsCsv.split(',');
        final ids = [...drivers, ...snapshot.constructorIdsCsv.split(',')];
        if (ids.length != 7 ||
            !ids.every(byId.containsKey) ||
            !drivers.contains(snapshot.boostedDriverId)) {
          return const Text('Puntos pendientes o captura incompleta.');
        }
        final total =
            ids.fold<int>(0, (sum, id) => sum + byId[id]!) +
            byId[snapshot.boostedDriverId]!;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$total pts · subtotal de activos + ×2',
                style: AppText.mono(12, color: AppColors.cyan),
              ),
              Text(
                'Puntos publicados por F1 Fantasy. No incluye chips ni descuentos de '
                'fichajes privados; no equivale al total oficial de tu equipo.',
                style: AppText.body(10, color: AppColors.textSecondary),
              ),
            ],
          ),
        );
      },
    );
  }
}
