import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_providers.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/rank_uncertainty_provider.dart';
import '../../../core/theme.dart';
import '../../../domain/models/prediction.dart';
import '../../../domain/weight_change_summary.dart';
import '../../widgets/ref_widgets.dart';
import '../../widgets/session_flip_card.dart';
import '../../widgets/session_points_bar.dart';

/// Pantalla «Ranking» (tab-pilotos + tab-constructores de la referencia):
/// sliders de pesos que suman 100% y recalculan al instante, subpestañas
/// Pilotos/Constructores, y el ranking completo con E[puntos], precio,
/// puntos-por-millón y desglose "por qué" al tocar cada fila.
class PredictionsScreen extends ConsumerStatefulWidget {
  const PredictionsScreen({super.key});

  @override
  ConsumerState<PredictionsScreen> createState() => _PredictionsScreenState();
}

class _PredictionsScreenState extends ConsumerState<PredictionsScreen> {
  int _subTab = 0;
  String? _expandedId;
  bool _weightsOpen = true;

  /// Ranking de pilotos antes de empezar a mover un peso. Al soltar el
  /// control se compara con el nuevo, como «Aplicar pesos» en Polewise Moto.
  List<AssetPrediction>? _baseline;

  void _captureBaseline() {
    _baseline ??= ref.read(driverPredictionsProvider).valueOrNull;
  }

  Future<void> _confirmWeights(Map<String, FantasyAssetInfo> catalog) async {
    final before = _baseline;
    _baseline = null;
    if (before == null) return;
    final List<AssetPrediction> after;
    try {
      after = await ref.read(driverPredictionsProvider.future);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final summary = summarizeWeightChange(before, after);
    final String message;
    if (!summary.changed) {
      message = 'Pesos guardados. El orden y los puntos previstos no cambian.';
    } else if (summary.movedAssets == 0) {
      message =
          'Pesos guardados. Cambian los puntos previstos, pero no el orden.';
    } else {
      final riser = summary.biggestRiserId;
      final name = riser == null
          ? null
          : (catalog[riser]?.name ?? prettifyId(riser));
      message =
          'Pesos guardados. ${summary.movedAssets} '
          '${summary.movedAssets == 1 ? 'piloto cambia' : 'pilotos cambian'} '
          'de puesto.'
          '${name == null ? '' : ' Mayor subida: $name '
                    '(P${summary.biggestRiserFrom} → P${summary.biggestRiserTo}).'}';
    }
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final weights = ref.watch(userWeightsProvider);
    final mode = ref.watch(weightsModeProvider);
    final pair = ref.watch(weightPairProvider);
    final driversAsync = ref.watch(driverPredictionsProvider);
    final constructorsAsync = ref.watch(engineConstructorPredictionsProvider);
    final catalog = ref.watch(fantasyAssetNameProvider).valueOrNull ?? const {};
    final weekend = ref.watch(weekendDataProvider).valueOrNull;

    return ListView(
      padding: AppSpacing.screen,
      children: [
        const SectionHead(kicker: 'Análisis del GP', title: 'Predicciones'),
        const SizedBox(height: 12),
        // ===== ETAPA DEL FIN DE SEMANA =====
        Row(
          children: [
            TagChip(
              weekend?.stageLabel ?? 'PRE-FINDE',
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                (weekend == null || weekend.isEmpty)
                    ? 'Predicción con histórico. FP1, FP2 y FP3 se incorporan automáticamente.'
                    : 'Modelo previo a clasificación: usa solo las sesiones libres disponibles.',
                style: AppText.body(12, color: AppColors.textTertiary),
              ),
            ),
            IconButton(
              tooltip: 'Actualizar sesiones',
              onPressed: () => refreshWeekendData(ref),
              icon: Icon(
                Icons.refresh_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        if (weekend?.error != null) ...[
          StatusBanner(
            message: weekend!.error!,
            isError: true,
            onRetry: () => refreshWeekendData(ref),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 6),
        // ===== PESOS DEL MODELO (sliders, como la referencia) =====
        RefCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: true,
                expanded: _weightsOpen,
                label: 'Pesos de la predicción',
                child: InkWell(
                  onTap: () => setState(() => _weightsOpen = !_weightsOpen),
                  child: Row(
                    children: [
                      const Expanded(
                        child: SectionHead(
                          kicker: 'Modelo',
                          title: 'Pesos de la predicción',
                        ),
                      ),
                      Icon(
                        _weightsOpen
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              if (_weightsOpen) ...[
                const SizedBox(height: 10),
                SubTabs(
                  labels: const ['Aficionado', 'Profi'],
                  selectedIndex: mode == WeightsMode.aficionado ? 0 : 1,
                  onSelected: (i) => ref
                      .read(weightsModeProvider.notifier)
                      .set(i == 0 ? WeightsMode.aficionado : WeightsMode.profi),
                ),
                const SizedBox(height: 8),
                Text(
                  mode == WeightsMode.aficionado
                      ? 'Los 4 pesos que importan. Al subir uno bajan los otros tres; '
                            'los avanzados (forma, circuito, equipo, abandonos) quedan '
                            'preconfigurados con los valores calibrados '
                            '(${kAdvancedWeightKeys.fold<double>(0, (s, k) => s + (weights[k] ?? 0)).round()}% del total).'
                      : pair.length == 2
                      ? 'Los 8 pesos del modelo. Marcadas: '
                            '${kWeightLabels[pair[0]]} y ${kWeightLabels[pair[1]]}. '
                            'Al mover una, sólo cambia la otra; el resto queda igual.'
                      : 'Los 8 pesos del modelo. Suman 100%: al subir uno bajan los '
                            'demás. Marca dos casillas para que sólo se compensen entre sí.',
                  style: AppText.body(12, color: AppColors.textTertiary),
                ),
                const SizedBox(height: 10),
                if (mode == WeightsMode.aficionado)
                  for (final key in kMainWeightKeys)
                    SliderBox(
                      label: kWeightLabels[key] ?? key,
                      value: weights[key] ?? 0,
                      onChangeStart: (_) => _captureBaseline(),
                      onChangeEnd: (_) => _confirmWeights(catalog),
                      onChanged: (v) => ref
                          .read(userWeightsProvider.notifier)
                          .setWeight(key, v, rebalanceWithin: kMainWeightKeys),
                    )
                else
                  for (final key in kWeightKeys)
                    SliderBox(
                      label: kWeightLabels[key] ?? key,
                      value: weights[key] ?? 0,
                      accent: key == 'riesgo_dnf' ? AppColors.warning : null,
                      paired: pair.contains(key),
                      onPairToggle: () =>
                          ref.read(weightPairProvider.notifier).toggle(key),
                      onChangeStart: (_) => _captureBaseline(),
                      onChangeEnd: (_) => _confirmWeights(catalog),
                      onChanged: (v) => ref
                          .read(userWeightsProvider.notifier)
                          .setWeight(
                            key,
                            v,
                            rebalanceWithin: profiRebalanceGroup(key, pair),
                          ),
                    ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    onPressed: () {
                      _captureBaseline();
                      ref.read(userWeightsProvider.notifier).reset();
                      _confirmWeights(catalog);
                    },
                    child: const Text('Restaurar calibrados'),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ===== SUBPESTAÑAS =====
        SubTabs(
          labels: const ['Pilotos', 'Constructores'],
          selectedIndex: _subTab,
          onSelected: (i) => setState(() {
            _subTab = i;
            _expandedId = null;
          }),
        ),
        const SizedBox(height: 12),

        // ===== RANKING =====
        if (_subTab == 0)
          _buildBoard(driversAsync, catalog, isConstructor: false)
        else
          _buildBoard(constructorsAsync, catalog, isConstructor: true),
      ],
    );
  }

  Widget _buildBoard(
    AsyncValue<List<AssetPrediction>> async,
    Map<String, FantasyAssetInfo> catalog, {
    required bool isConstructor,
  }) {
    return async.when(
      data: (preds) {
        if (preds.isEmpty) {
          return const StatusBanner(
            message: 'Sin datos todavía. Sincroniza desde la pestaña Resumen.',
          );
        }
        final sorted = [...preds]
          ..sort((a, b) => b.expectedPoints.compareTo(a.expectedPoints));
        final maxScore = sorted.first.expectedPoints;
        final bestValueId =
            ([
                  ...preds,
                ]..sort((a, b) => b.pointsPerValue.compareTo(a.pointsPerValue)))
                .first
                .assetId;

        return Column(
          children: [
            for (var i = 0; i < sorted.length; i++) ...[
              _row(
                sorted[i],
                i + 1,
                maxScore,
                bestValueId,
                catalog,
                isConstructor: isConstructor,
                driverGrid: sorted.length,
              ),
              const SizedBox(height: 8),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Puntos esperados y posición prevista son magnitudes distintas. '
                'Abre una fila para consultar el desglose. pts/M muestra puntos '
                'esperados por millón; el presupuesto de referencia es 100 M\$.',
                style: AppText.body(12, color: AppColors.textTertiary),
              ),
            ),
          ],
        );
      },
      loading: () => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.ink,
          ),
        ),
      ),
      error: (e, _) => StatusBanner(
        message: 'Error calculando el ranking: $e',
        isError: true,
        onRetry: () {
          ref.invalidate(driverPredictionsProvider);
          ref.invalidate(engineConstructorPredictionsProvider);
        },
      ),
    );
  }

  Widget _row(
    AssetPrediction pred,
    int rank,
    double maxScore,
    String bestValueId,
    Map<String, FantasyAssetInfo> catalog, {
    required bool isConstructor,
    int driverGrid = 0,
  }) {
    final info = catalog[pred.assetId];
    final name = info?.name ?? prettifyId(pred.assetId);
    final team = isConstructor
        ? '${pred.priceMillions.toStringAsFixed(1)} M\$'
        : (info?.teamName ?? '');
    final identity = visualIdentityFor(
      pred.assetId,
      name: name,
      teamName: info?.teamName,
      isConstructor: isConstructor,
    );

    final chips = <TagChip>[
      if (rank == 1) const TagChip('Más puntos'),
      if (!isConstructor && pred.winProbability >= 0.18)
        const TagChip('Capitán'),
      if (pred.assetId == bestValueId) const TagChip('Mejor pts/M'),
      if (!isConstructor && (pred.breakdown['riesgo_dnf'] ?? 0) > 25)
        TagChip('Riesgo DNF', color: AppColors.warning),
    ];

    final isExpanded = _expandedId == pred.assetId;
    final uncertainty = ref.watch(rankUncertaintyProvider).valueOrNull;
    final raceRange = isConstructor || pred.expectedRacePosition == null
        ? null
        : uncertainty?.raceRange(pred.expectedRacePosition!, driverGrid);

    return RankingRow(
      rank: rank,
      teamColor: identity.color,
      name: name,
      teamName: team,
      score: pred.expectedPoints,
      maxScore: maxScore,
      priceMillions: pred.priceMillions,
      chips: chips,
      identity: identity,
      sessionBar: !isConstructor && pred.hasSessionSplit
          ? SessionFlipCard(
              bar: SessionPointsBar(
                qualifying: pred.qualifyingPoints!,
                sprint: pred.sprintPoints,
                race: pred.racePoints!,
                maxTotal: maxScore,
              ),
              raceRange: raceRange,
              rangeSeason: uncertainty?.season,
              rows: [
                SessionFlipRow(
                  label: 'Clasif.',
                  color: AppColors.segQualifying,
                  points: pred.qualifyingPoints!,
                  position: pred.expectedQualifyingPosition,
                ),
                if (pred.sprintPoints case final sprint?)
                  SessionFlipRow(
                    label: 'Sprint',
                    color: AppColors.segSprint,
                    points: sprint,
                    position: pred.expectedSprintPosition,
                  ),
                SessionFlipRow(
                  label: 'Carrera',
                  color: AppColors.segRace,
                  points: pred.racePoints!,
                  position: pred.expectedRacePosition,
                  range: raceRange,
                ),
              ],
            )
          : null,
      onTap: () =>
          setState(() => _expandedId = isExpanded ? null : pred.assetId),
      expanded: isExpanded
          ? _breakdown(pred, catalog, isConstructor: isConstructor)
          : null,
    );
  }

  Widget _breakdown(
    AssetPrediction pred,
    Map<String, FantasyAssetInfo> catalog, {
    required bool isConstructor,
  }) {
    if (isConstructor) {
      // Para constructores el desglose son los E[puntos] de sus 2 pilotos.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 16),
          Text(
            'PUNTOS ESPERADOS POR CONSTRUCTOR',
            style: AppText.body(12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          for (final entry in pred.breakdown.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    catalog[entry.key]?.name ?? prettifyId(entry.key),
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                  Text(
                    '${entry.value.toStringAsFixed(1)} pts',
                    style: AppText.body(12, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 16),
        Text(
          'APORTACIÓN DE CADA FACETA · ESCALA 0–100',
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        for (final key in kWeightKeys)
          if (pred.breakdown.containsKey(key))
            FeatureBarRow(
              label: kWeightLabels[key] ?? key,
              value: pred.breakdown[key]!,
            ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _probPill('VICTORIA', pred.winProbability),
            _probPill('PODIO', pred.podiumProbability),
            _probPill('TOP 10', pred.top10Probability),
          ],
        ),
        if (pred.expectedQualifyingPosition != null ||
            pred.expectedRacePosition != null) ...[
          const SizedBox(height: 8),
          Text(
            'POSICIÓN ESPERADA POR EL MODELO',
            style: AppText.body(12, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (pred.expectedQualifyingPosition case final position?)
                _positionPill('Clasificación', position),
              if (pred.expectedRacePosition case final position?)
                _positionPill('Carrera', position),
              if (pred.expectedSprintPosition case final position?)
                _positionPill('Sprint', position),
            ],
          ),
        ],
      ],
    );
  }

  Widget _positionPill(String label, double position) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.surface3,
      border: Border.all(color: AppColors.border1),
      borderRadius: BorderRadius.circular(AppRadii.xs),
    ),
    child: Text(
      '$label · P${position.toStringAsFixed(1)}',
      style: AppText.body(12, color: AppColors.textSecondary),
    ),
  );

  Widget _probPill(String label, double prob) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surface3,
        border: Border.all(color: AppColors.border1),
        borderRadius: BorderRadius.circular(AppRadii.xs),
      ),
      child: Text(
        '$label ${(prob * 100).toStringAsFixed(0)}%',
        style: AppText.body(12, color: AppColors.textSecondary),
      ),
    );
  }
}
