import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/advisor_history.dart';
import '../../../core/app_providers.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/providers.dart';
import '../../../core/theme.dart';
import '../../../data/db/database.dart';
import '../../../domain/models/advisor_capture.dart';
import '../../widgets/racing_identity_badge.dart';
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
    F1VisualIdentity identityOf(String id, {bool isConstructor = false}) =>
        visualIdentityFor(
          id,
          name: catalog[id]?.name ?? prettifyId(id),
          teamName: catalog[id]?.teamName,
          isConstructor: isConstructor,
        );
    final stamp = DateFormat('dd/MM/yyyy HH:mm');

    return ListView(
      padding: AppSpacing.screen,
      children: [
        const SectionHead(kicker: 'Dos trayectorias', title: 'Historial'),
        const SizedBox(height: 10),
        RefCard(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Kicker('Equipo virtual del asesor'),
              const SizedBox(height: 6),
              Text('5 pilotos · 2 constructores · ×2', style: AppText.syne(22)),
              const SizedBox(height: 5),
              Text(
                'Se guardan capturas reales del modelo antes del cierre, con presupuesto, cambios y precios oficiales. No reconstruye jornadas ausentes ni aplica chips.',
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        advisor.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (_, _) => StatusBanner(
            message: 'No se pudo leer el historial del asesor.',
            isError: true,
            onRetry: () => ref.invalidate(advisorHistoryProvider),
          ),
          data: (rounds) => rounds.isEmpty
              ? const StatusBanner(
                  message:
                      'Todavía no hay capturas. Abre el GP actual antes del cierre y sincroniza los datos.',
                )
              : Column(
                  children: [
                    RefCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Kicker('Acumulado capturado'),
                                const SizedBox(height: 4),
                                Text(
                                  '${rounds.last.runningPoints.toStringAsFixed(1)} pts',
                                  style: AppText.syne(25),
                                ),
                              ],
                            ),
                          ),
                          TagChip('${rounds.length} GP'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final row in rounds.reversed) ...[
                      _AdvisorRoundCard(
                        round: row,
                        catalog: catalog,
                        otherStages: captures
                            .where(
                              (capture) =>
                                  capture.season == row.capture.season &&
                                  capture.round == row.capture.round &&
                                  capture.key != row.capture.key,
                            )
                            .toList(),
                        identityOf: identityOf,
                        nameOf: nameOf,
                        stamp: stamp,
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 18),
        const SectionHead(
          kicker: 'Equipo guardado en el dispositivo',
          title: 'Mi equipo',
        ),
        const SizedBox(height: 8),
        personal.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (_, _) => const StatusBanner(
            message: 'No se pudo leer el historial de tu equipo.',
            isError: true,
          ),
          data: (rows) => rows.isEmpty
              ? const StatusBanner(
                  message:
                      'Guarda una plantilla en Mi equipo para conservarla por GP.',
                )
              : Column(
                  children: [
                    for (final row in rows) ...[
                      _PersonalRoundCard(
                        snapshot: row,
                        nameOf: nameOf,
                        identityOf: identityOf,
                        stamp: stamp,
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

class _AdvisorRoundCard extends StatefulWidget {
  const _AdvisorRoundCard({
    required this.round,
    required this.catalog,
    required this.otherStages,
    required this.identityOf,
    required this.nameOf,
    required this.stamp,
  });

  final AdvisorHistoryRound round;
  final Map<String, FantasyAssetInfo> catalog;
  final List<AdvisorCapture> otherStages;
  final F1VisualIdentity Function(String, {bool isConstructor}) identityOf;
  final String Function(String) nameOf;
  final DateFormat stamp;

  @override
  State<_AdvisorRoundCard> createState() => _AdvisorRoundCardState();
}

class _AdvisorRoundCardState extends State<_AdvisorRoundCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final capture = widget.round.capture;
    final points = widget.round.points;
    return RefCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  _RoundMarker(round: capture.round),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${capture.season} · ${capture.raceName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(15, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          points == null
                              ? 'Puntos pendientes o incompletos'
                              : 'Acumulado ${widget.round.runningPoints.toStringAsFixed(1)} pts',
                          style: AppText.body(
                            12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        points == null
                            ? '—'
                            : '${points.toStringAsFixed(1)} pts',
                        style: AppText.body(15, weight: FontWeight.w700),
                      ),
                      Icon(
                        _expanded ? Icons.expand_less : Icons.expand_more,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Text(
                    '${capture.stage} · captura ${widget.stamp.format(capture.savedAt.toLocal())}',
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Cierre oficial ${widget.stamp.format(capture.deadline.toLocal())}',
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  const Kicker('5 pilotos'),
                  const SizedBox(height: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < capture.driverIds.length; i++) ...[
                        _HistoryAsset(
                          identity: widget.identityOf(capture.driverIds[i]),
                          boost:
                              capture.driverIds[i] == capture.boostedDriverId,
                        ),
                        if (i < capture.driverIds.length - 1)
                          const SizedBox(height: 7),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Kicker('2 constructores'),
                  const SizedBox(height: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (
                        var i = 0;
                        i < capture.constructorIds.length;
                        i++
                      ) ...[
                        _HistoryAsset(
                          identity: widget.identityOf(
                            capture.constructorIds[i],
                            isConstructor: true,
                          ),
                        ),
                        if (i < capture.constructorIds.length - 1)
                          const SizedBox(height: 7),
                      ],
                    ],
                  ),
                  const SizedBox(height: 9),
                  // Retain a readable roster line for accessibility and compact exports.
                  Text(
                    capture.driverIds
                        .map(
                          (id) =>
                              '${widget.nameOf(id)}${id == capture.boostedDriverId ? ' ×2' : ''}',
                        )
                        .join(' · '),
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      _HistoryMetric(
                        label: 'Coste',
                        value: '${capture.costMillions.toStringAsFixed(1)} M\$',
                      ),
                      _HistoryMetric(
                        label: 'Banco',
                        value: '${capture.bankMillions.toStringAsFixed(1)} M\$',
                      ),
                      _HistoryMetric(
                        label: 'Proyección',
                        value:
                            '${capture.expectedPoints.toStringAsFixed(1)} pts',
                      ),
                      _HistoryMetric(
                        label: 'Cambios netos',
                        value:
                            '${capture.transfersIn.length}/${capture.freeTransfersAllowed} gratis · ${capture.transferPenalty} pts',
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  if (capture.transfersIn.isEmpty)
                    Text(
                      'Sin fichajes respecto a la captura anterior.',
                      style: AppText.body(12, color: AppColors.textSecondary),
                    )
                  else
                    for (var i = 0; i < capture.transfersIn.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: _HistoryAsset(
                                identity: widget.identityOf(
                                  capture.transfersOut[i],
                                  isConstructor:
                                      widget
                                          .catalog[capture.transfersOut[i]]
                                          ?.kind ==
                                      FantasyAssetKind.constructor,
                                ),
                                labelColor: AppColors.error,
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Icon(Icons.arrow_forward, size: 18),
                            ),
                            Expanded(
                              child: _HistoryAsset(
                                identity: widget.identityOf(
                                  capture.transfersIn[i],
                                  isConstructor:
                                      widget
                                          .catalog[capture.transfersIn[i]]
                                          ?.kind ==
                                      FantasyAssetKind.constructor,
                                ),
                                labelColor: AppColors.ok,
                              ),
                            ),
                          ],
                        ),
                      ),
                  if (widget.otherStages.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Kicker('Capturas previas al cierre'),
                    const SizedBox(height: 4),
                    for (final stage in widget.otherStages)
                      Text(
                        '${stage.stage} · ${widget.stamp.format(stage.savedAt.toLocal())} · ${stage.expectedPoints.toStringAsFixed(1)} previstos',
                        style: AppText.body(12, color: AppColors.textSecondary),
                      ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Fuentes: modelo de la app y sesiones OpenF1 completadas; precios, cierre y puntos de F1 Fantasy. Cuenta la última captura anterior al cierre.',
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PersonalRoundCard extends StatefulWidget {
  const _PersonalRoundCard({
    required this.snapshot,
    required this.nameOf,
    required this.identityOf,
    required this.stamp,
  });
  final TeamSnapshotRow snapshot;
  final String Function(String) nameOf;
  final F1VisualIdentity Function(String, {bool isConstructor}) identityOf;
  final DateFormat stamp;

  @override
  State<_PersonalRoundCard> createState() => _PersonalRoundCardState();
}

class _PersonalRoundCardState extends State<_PersonalRoundCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final row = widget.snapshot;
    final driverIds = row.driverIdsCsv
        .split(',')
        .where((id) => id.isNotEmpty)
        .toList();
    final constructorIds = row.constructorIdsCsv
        .split(',')
        .where((id) => id.isNotEmpty)
        .toList();
    return RefCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  _RoundMarker(round: row.round),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${row.season} · GP ${row.round}',
                          style: AppText.body(15, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Guardado ${widget.stamp.format(row.savedAt.toLocal())}',
                          style: AppText.body(
                            12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  const Kicker('Pilotos'),
                  const SizedBox(height: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < driverIds.length; i++) ...[
                        _HistoryAsset(
                          identity: widget.identityOf(driverIds[i]),
                          boost: driverIds[i] == row.boostedDriverId,
                        ),
                        if (i < driverIds.length - 1) const SizedBox(height: 7),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Kicker('Constructores'),
                  const SizedBox(height: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < constructorIds.length; i++) ...[
                        _HistoryAsset(
                          identity: widget.identityOf(
                            constructorIds[i],
                            isConstructor: true,
                          ),
                        ),
                        if (i < constructorIds.length - 1)
                          const SizedBox(height: 7),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  _HistoryMetric(
                    label: 'Banco guardado',
                    value:
                        '${row.remainingBudgetMillions.toStringAsFixed(1)} M\$',
                  ),
                  _PersonalPoints(snapshot: row),
                  Text(
                    'Chips marcados como usados: ${row.chipsUsedCsv.isEmpty ? 'ninguno' : row.chipsUsedCsv}',
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Esta es la copia guardada en la app; no confirma la alineación bloqueada en la web oficial.',
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                  Text(
                    'Análisis de puntos: Plan / Revisión de la última decisión.',
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryAsset extends StatelessWidget {
  const _HistoryAsset({
    required this.identity,
    this.boost = false,
    this.labelColor,
  });
  final F1VisualIdentity identity;
  final bool boost;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 42),
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.surface3,
      border: Border.all(color: AppColors.border1),
      borderRadius: BorderRadius.circular(AppRadii.md),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: RacingIdentityBadge(identity: identity, compact: true)),
        if (boost) ...[
          const SizedBox(width: 4),
          Text(
            '×2',
            style: AppText.body(
              12,
              weight: FontWeight.w700,
              color: labelColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ],
    ),
  );
}

class _RoundMarker extends StatelessWidget {
  const _RoundMarker({required this.round});
  final int round;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.surface3,
      border: Border.all(color: AppColors.border1),
      borderRadius: BorderRadius.circular(AppRadii.md),
    ),
    child: Text(round.toString().padLeft(2, '0'), style: AppText.syne(17)),
  );
}

class _HistoryMetric extends StatelessWidget {
  const _HistoryMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.body(12, color: AppColors.textSecondary)),
      const SizedBox(height: 2),
      Text(value, style: AppText.body(13, weight: FontWeight.w700)),
    ],
  );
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
      loading: () => Text(
        'Consultando puntuaciones…',
        style: AppText.body(12, color: AppColors.textSecondary),
      ),
      error: (_, _) => Text(
        'Puntuaciones no disponibles.',
        style: AppText.body(12, color: AppColors.textSecondary),
      ),
      data: (rows) {
        final byId = {for (final row in rows) row.assetId: row.points};
        final drivers = snapshot.driverIdsCsv
            .split(',')
            .where((id) => id.isNotEmpty)
            .toList();
        final constructors = snapshot.constructorIdsCsv
            .split(',')
            .where((id) => id.isNotEmpty)
            .toList();
        final ids = [...drivers, ...constructors];
        if (ids.length != 7 ||
            !ids.every(byId.containsKey) ||
            !drivers.contains(snapshot.boostedDriverId)) {
          return Text(
            'Puntos pendientes o captura incompleta.',
            style: AppText.body(12, color: AppColors.textSecondary),
          );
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
                '$total pts · activos + ×2',
                style: AppText.body(14, weight: FontWeight.w700),
              ),
              Text(
                'Puntos publicados por F1 Fantasy. No incluye chips ni descuentos de fichajes privados.',
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
            ],
          ),
        );
      },
    );
  }
}
