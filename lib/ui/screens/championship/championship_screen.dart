import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/circuit_championship_provider.dart';
import '../../../core/usage_telemetry.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/theme.dart';
import '../../../domain/models/championship_round_points.dart';
import '../../widgets/racing_identity_badge.dart';
import '../../widgets/ref_widgets.dart';

/// Standalone view for the official drivers' and constructors' championships.
class ChampionshipScreen extends ConsumerStatefulWidget {
  const ChampionshipScreen({super.key});

  @override
  ConsumerState<ChampionshipScreen> createState() => _ChampionshipScreenState();
}

class _ChampionshipScreenState extends ConsumerState<ChampionshipScreen> {
  static const double _nameColumnWidth = 160;
  static const double _totalColumnWidth = 58;
  static const double _heatColumnWidth = 50;
  bool _showConstructors = false;

  @override
  Widget build(BuildContext context) {
    final drivers =
        ref.watch(fantasyAssetNameProvider).valueOrNull ??
        const <String, FantasyAssetInfo>{};
    final constructors =
        ref.watch(fantasyConstructorAssetInfoProvider).valueOrNull ??
        const <FantasyAssetInfo>[];

    return ListView(
      padding: AppSpacing.screen,
      children: [
        const SectionHead(
          kicker: 'F1 · campeonato mundial',
          title: 'Clasificación',
        ),
        const SizedBox(height: 6),
        Text(
          'Puntos oficiales acumulados por pilotos y constructores.',
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Pilotos')),
            ButtonSegment(value: true, label: Text('Constructores')),
          ],
          selected: {_showConstructors},
          onSelectionChanged: (value) {
            setState(() => _showConstructors = value.first);
            ref
                .read(usageTelemetryProvider)
                .recordAction(
                  'championship_view',
                  value: value.first ? 'constructors' : 'drivers',
                );
          },
          showSelectedIcon: false,
        ),
        const SizedBox(height: 10),
        ref
            .watch(championshipPointsProvider)
            .when(
              data: (cached) => _buildStandings(
                cached.value,
                drivers,
                constructors,
                isStale: cached.isStale,
              ),
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const StatusBanner(
                message: 'No se pudieron cargar los puntos del campeonato F1.',
                isError: true,
              ),
            ),
      ],
    );
  }

  Widget _buildStandings(
    List<ChampionshipRoundPoints> rounds,
    Map<String, FantasyAssetInfo> driverNames,
    List<FantasyAssetInfo> constructorNames, {
    required bool isStale,
  }) {
    if (rounds.isEmpty) {
      return const StatusBanner(
        message: 'Sin puntos de campeonato publicados.',
      );
    }
    final roundPoints = rounds
        .map((round) => _showConstructors ? round.constructors : round.drivers)
        .toList();
    final totals = <String, double>{};
    for (final values in roundPoints) {
      for (final entry in values.entries) {
        totals.update(
          entry.key,
          (total) => total + entry.value,
          ifAbsent: () => entry.value,
        );
      }
    }
    final ids = <String>{
      ...totals.keys,
      if (_showConstructors)
        ...constructorNames.map((item) => item.id)
      else
        ...driverNames.values
            .where((item) => item.kind == FantasyAssetKind.driver)
            .map((item) => item.id),
    }.toList()..sort((a, b) => (totals[b] ?? 0).compareTo(totals[a] ?? 0));
    if (ids.isEmpty) {
      return const StatusBanner(
        message: 'No hay pilotos o constructores oficiales para esta vista.',
      );
    }
    String nameFor(String id) {
      if (_showConstructors) {
        return constructorNames
                .where((item) => item.id == id)
                .firstOrNull
                ?.name ??
            prettifyId(id);
      }
      return driverNames[id]?.name ?? prettifyId(id);
    }

    return Column(
      children: [
        if (isStale)
          const StatusBanner(
            message: 'Puntos guardados · no se pudieron actualizar.',
          ),
        RefCard(
          padding: const EdgeInsets.all(10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SizedBox(width: _nameColumnWidth),
                    SizedBox(
                      width: _totalColumnWidth,
                      child: Center(
                        child: Text(
                          'TOTAL',
                          style: AppText.body(
                            12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    for (final round in rounds)
                      SizedBox(
                        width: _heatColumnWidth,
                        child: Center(
                          child: Text(
                            'R${round.round}',
                            style: AppText.body(12),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final id in ids) ...[
                  Row(
                    children: [
                      SizedBox(
                        width: _nameColumnWidth,
                        child: _showConstructors
                            ? RacingIdentityBadge(
                                identity: visualIdentityFor(
                                  id,
                                  name: nameFor(id),
                                  isConstructor: true,
                                ),
                                compact: false,
                              )
                            : RacingIdentityBadge(
                                identity: visualIdentityFor(
                                  id,
                                  name: nameFor(id),
                                  teamName: driverNames[id]?.teamName,
                                ),
                                compact: true,
                              ),
                      ),
                      SizedBox(
                        width: _totalColumnWidth,
                        child: Center(
                          child: Text(
                            totals.containsKey(id)
                                ? _formatPoints(totals[id]!)
                                : '—',
                            style: AppText.body(
                              12,
                              color: AppColors.textPrimary,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      for (var index = 0; index < rounds.length; index++)
                        _heatCell(
                          points: roundPoints[index][id],
                          competitor: nameFor(id),
                          round: rounds[index].round,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _heatCell({
    required double? points,
    required String competitor,
    required int round,
  }) {
    final label = points == null ? '—' : _formatPoints(points);
    final tooltip = points == null
        ? '$competitor, GP R$round: sin dato publicado'
        : '$competitor, GP R$round: $label puntos oficiales';
    final color = points == null
        ? AppColors.surface2
        : points == 0
        ? AppColors.surface3
        : AppColors.primary.withValues(
            alpha: (0.18 + points / 30).clamp(0.18, 0.85),
          );
    return Tooltip(
      message: tooltip,
      child: Container(
        width: _heatColumnWidth - 2,
        height: 25,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadii.xs),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppText.body(
            12,
            color: points == null || points == 0
                ? AppColors.textTertiary
                : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  String _formatPoints(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);
}
