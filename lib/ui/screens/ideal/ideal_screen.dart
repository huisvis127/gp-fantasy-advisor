import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_providers.dart';
import '../../../core/app_locale.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/theme.dart';
import '../../../domain/engine/team_optimizer.dart';
import '../../widgets/ref_widgets.dart';

/// Pantalla «Equipo ideal» (tab-bestteam de la referencia): el mejor equipo
/// de 5 pilotos + 2 constructores dentro de 100 M$, con toggle de prioridad
/// (pilotos / equilibrado / constructores) y total esperado en la píldora
/// grande (.future-total). Sin login ni liga: funciona solo con datos.
class IdealScreen extends ConsumerStatefulWidget {
  const IdealScreen({super.key});

  @override
  ConsumerState<IdealScreen> createState() => _IdealScreenState();
}

class _IdealScreenState extends ConsumerState<IdealScreen> {
  TeamPriority _priority = TeamPriority.balanced;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final comboAsync = ref.watch(optimalTeamProvider(_priority));
    final catalog = ref.watch(fantasyAssetNameProvider).valueOrNull ?? const {};
    final race = ref.watch(selectedRaceProvider).valueOrNull;
    final strings = AppStrings(ref.watch(appLocaleProvider));
    String tabLabel(String key) {
      final label = strings.t(key).toLowerCase();
      return '${label[0].toUpperCase()}${label.substring(1)}';
    }

    return ListView(
      padding: AppSpacing.screen,
      children: [
        RefCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                kicker: strings.t('budget_100'),
                title: race == null
                    ? strings.t('ideal_team')
                    : '${strings.t('ideal_team')} · ${race.raceName}',
              ),
              const SizedBox(height: 6),
              Text(
                strings.t('ideal_intro'),
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              const SizedBox(height: 2),
              SubTabs(
                labels: [
                  tabLabel('drivers'),
                  tabLabel('balanced'),
                  tabLabel('constructors'),
                ],
                selectedIndex: switch (_priority) {
                  TeamPriority.drivers => 0,
                  TeamPriority.balanced => 1,
                  TeamPriority.constructors => 2,
                },
                onSelected: (i) => setState(() {
                  _priority = switch (i) {
                    0 => TeamPriority.drivers,
                    2 => TeamPriority.constructors,
                    _ => TeamPriority.balanced,
                  };
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        comboAsync.when(
          data: (combo) {
            if (combo.driverIds.isEmpty) {
              return StatusBanner(message: strings.t('sync_to_optimize'));
            }
            return _result(combo, catalog, strings);
          },
          loading: () => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.lime,
              ),
            ),
          ),
          error: (e, _) => StatusBanner(
            message: '${strings.t('optimization_failed')}: $e',
            isError: true,
            onRetry: () => ref.invalidate(optimalTeamProvider(_priority)),
          ),
        ),
      ],
    );
  }

  Widget _result(
    TeamCombo combo,
    Map<String, FantasyAssetInfo> catalog,
    AppStrings strings,
  ) {
    String nameOf(String id) => catalog[id]?.name ?? prettifyId(id);
    String teamOf(String id) => catalog[id]?.teamName ?? '';
    double priceOf(String id) => catalog[id]?.priceMillions ?? 0;
    F1VisualIdentity identityOf(String id, {bool isConstructor = false}) {
      final info = catalog[id];
      return visualIdentityFor(
        id,
        name: info?.name ?? prettifyId(id),
        teamName: info?.teamName,
        isConstructor: isConstructor,
      );
    }

    final remaining = 100.0 - combo.totalCostMillions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RefCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                kicker:
                    'Equipo óptimo · ${combo.driverIds.length + combo.constructorIds.length}/7 activos',
                title: strings.t('expected_points'),
                trailing: TotalPill(
                  value: combo.boostedExpectedPoints.toStringAsFixed(1),
                  label: 'pts',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _IdealMetric(
                      label: strings.t('total_cost'),
                      value:
                          '${combo.totalCostMillions.toStringAsFixed(1)} M\$',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _IdealMetric(
                      label: strings.t('remaining'),
                      value: '${remaining.toStringAsFixed(1)} M\$',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _IdealMetric(
                      label: 'BOOST ×2',
                      value: combo.boostedDriverId == null
                          ? '—'
                          : nameOf(combo.boostedDriverId!),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionHead(
          kicker: '5 plazas',
          title: strings.t('drivers'),
          trailing: const TagChip('5/5'),
        ),
        const SizedBox(height: 8),
        Column(
          children: [
            for (var i = 0; i < combo.driverIds.length; i++) ...[
              AssetCard(
                tag:
                    '${priceOf(combo.driverIds[i]).toStringAsFixed(1)} M\$ · ${strings.t('driver')} ${i + 1}',
                name: nameOf(combo.driverIds[i]),
                subtitle:
                    '${teamOf(combo.driverIds[i])}${combo.boostedDriverId == combo.driverIds[i] ? ' · BOOST ×2' : ''}',
                barColor: identityOf(combo.driverIds[i]).color,
                identity: identityOf(combo.driverIds[i]),
              ),
              if (i + 1 < combo.driverIds.length) const SizedBox(height: 8),
            ],
          ],
        ),
        const SizedBox(height: 16),
        SectionHead(
          kicker: '2 plazas',
          title: strings.t('constructors'),
          trailing: const TagChip('2/2'),
        ),
        const SizedBox(height: 8),
        Column(
          children: [
            for (var i = 0; i < combo.constructorIds.length; i++) ...[
              AssetCard(
                tag:
                    '${priceOf(combo.constructorIds[i]).toStringAsFixed(1)} M\$ · ${strings.t('constructor')} ${i + 1}',
                name: nameOf(combo.constructorIds[i]),
                subtitle: strings.t('constructor'),
                barColor: identityOf(
                  combo.constructorIds[i],
                  isConstructor: true,
                ).color,
                tagColor: AppColors.textSecondary,
                identity: identityOf(
                  combo.constructorIds[i],
                  isConstructor: true,
                ),
              ),
              if (i + 1 < combo.constructorIds.length)
                const SizedBox(height: 8),
            ],
          ],
        ),
        const SizedBox(height: 12),
        const TransferNote(
          child: Text(
            'Referencia matemática dentro del presupuesto de 100 M\$. Ajusta la alineación a las condiciones oficiales antes del cierre.',
          ),
        ),
      ],
    );
  }
}

class _IdealMetric extends StatelessWidget {
  const _IdealMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.body(12, color: AppColors.textSecondary)),
      const SizedBox(height: 3),
      Text(value, style: AppText.body(14, weight: FontWeight.w700)),
    ],
  );
}
