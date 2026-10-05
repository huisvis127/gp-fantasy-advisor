import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_providers.dart';
import '../../../core/constants.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/theme.dart';
import '../../../domain/models/my_team.dart';
import '../../../domain/models/prediction.dart';
import '../../widgets/racing_identity_badge.dart';
import '../../widgets/ref_widgets.dart';

class ManualTeamEntryScreen extends ConsumerStatefulWidget {
  const ManualTeamEntryScreen({super.key});

  @override
  ConsumerState<ManualTeamEntryScreen> createState() =>
      _ManualTeamEntryScreenState();
}

class _ManualTeamEntryScreenState extends ConsumerState<ManualTeamEntryScreen> {
  final Set<String> _selectedDrivers = {};
  final Set<String> _selectedConstructors = {};

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final driversAsync = ref.watch(driverPredictionsProvider);
    final constructorsAsync = ref.watch(constructorPredictionsProvider);
    final names =
        ref.watch(fantasyAssetNameProvider).valueOrNull ??
        const <String, FantasyAssetInfo>{};

    return Scaffold(
      appBar: AppBar(title: const Text('Equipo manual')),
      body: driversAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: StatusBanner(
              message: 'No se pudieron cargar los pilotos.',
              isError: true,
              onRetry: () => ref.invalidate(driverPredictionsProvider),
            ),
          ),
        ),
        data: (drivers) => constructorsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: StatusBanner(
                message: 'No se pudieron cargar los constructores.',
                isError: true,
                onRetry: () => ref.invalidate(constructorPredictionsProvider),
              ),
            ),
          ),
          data: (constructors) {
            if (drivers.isEmpty || constructors.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: StatusBanner(message: 'No hay activos disponibles.'),
                ),
              );
            }
            final spent =
                _sumPrices(drivers, _selectedDrivers) +
                _sumPrices(constructors, _selectedConstructors);
            final remaining = GameRules.initialBudgetMillions - spent;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: RefCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHead(
                          kicker: 'Selección manual',
                          title: 'Construye tu equipo',
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _CountMetric(
                                label: 'Pilotos',
                                value: '${_selectedDrivers.length}/5',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _CountMetric(
                                label: 'Constructores',
                                value: '${_selectedConstructors.length}/2',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _CountMetric(
                                label: 'Banco',
                                value: '${remaining.toStringAsFixed(1)} M\$',
                                warn: remaining < 0,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    children: [
                      SectionHead(
                        kicker: '5 plazas · ${_selectedDrivers.length}/5',
                        title: 'Pilotos',
                      ),
                      const SizedBox(height: 8),
                      for (final p in _sorted(drivers)) ...[
                        _PickTile(
                          prediction: p,
                          info: names[p.assetId],
                          isConstructor: false,
                          selected: _selectedDrivers.contains(p.assetId),
                          enabled:
                              _selectedDrivers.contains(p.assetId) ||
                              _selectedDrivers.length <
                                  GameRules.driversPerTeam,
                          onChanged: () => _toggle(
                            p.assetId,
                            _selectedDrivers,
                            GameRules.driversPerTeam,
                          ),
                        ),
                        const SizedBox(height: 7),
                      ],
                      const SizedBox(height: 14),
                      SectionHead(
                        kicker: '2 plazas · ${_selectedConstructors.length}/2',
                        title: 'Constructores',
                      ),
                      const SizedBox(height: 8),
                      for (final p in _sorted(constructors)) ...[
                        _PickTile(
                          prediction: p,
                          info: names[p.assetId],
                          isConstructor: true,
                          selected: _selectedConstructors.contains(p.assetId),
                          enabled:
                              _selectedConstructors.contains(p.assetId) ||
                              _selectedConstructors.length <
                                  GameRules.constructorsPerTeam,
                          onChanged: () => _toggle(
                            p.assetId,
                            _selectedConstructors,
                            GameRules.constructorsPerTeam,
                          ),
                        ),
                        const SizedBox(height: 7),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _canSave(remaining)
                          ? () => _save(remaining)
                          : null,
                      child: const Text('Guardar equipo'),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<AssetPrediction> _sorted(List<AssetPrediction> rows) =>
      [...rows]..sort((a, b) => b.expectedPoints.compareTo(a.expectedPoints));

  double _sumPrices(List<AssetPrediction> predictions, Set<String> ids) {
    final byId = {for (final p in predictions) p.assetId: p};
    return ids.fold(0.0, (s, id) => s + (byId[id]?.priceMillions ?? 0));
  }

  void _toggle(String id, Set<String> target, int max) {
    setState(() {
      if (target.contains(id)) {
        target.remove(id);
      } else if (target.length < max) {
        target.add(id);
      }
    });
  }

  bool _canSave(double remaining) =>
      _selectedDrivers.length == GameRules.driversPerTeam &&
      _selectedConstructors.length == GameRules.constructorsPerTeam &&
      remaining >= 0;

  Future<void> _save(double remaining) async {
    final team = MyTeam(
      driverIds: _selectedDrivers.toList(),
      constructorIds: _selectedConstructors.toList(),
      remainingBudgetMillions: remaining,
      source: MyTeamSource.manual,
    );
    await ref.read(myTeamProvider.notifier).save(team);
    if (mounted) Navigator.of(context).pop();
  }
}

class _CountMetric extends StatelessWidget {
  const _CountMetric({
    required this.label,
    required this.value,
    this.warn = false,
  });

  final String label;
  final String value;
  final bool warn;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.body(12, color: AppColors.textSecondary)),
      const SizedBox(height: 3),
      Text(
        value,
        style: AppText.body(
          14,
          weight: FontWeight.w700,
          color: warn ? AppColors.error : AppColors.textPrimary,
        ),
      ),
    ],
  );
}

class _PickTile extends StatelessWidget {
  const _PickTile({
    required this.prediction,
    required this.info,
    required this.isConstructor,
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  final AssetPrediction prediction;
  final FantasyAssetInfo? info;
  final bool isConstructor;
  final bool selected;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final identity = visualIdentityFor(
      prediction.assetId,
      name: info?.name ?? prettifyId(prediction.assetId),
      teamName: info?.teamName,
      isConstructor: isConstructor,
    );
    return RefCard(
      padding: EdgeInsets.zero,
      borderColor: selected ? identity.color : AppColors.border1,
      child: InkWell(
        onTap: enabled ? onChanged : null,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Row(
            children: [
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RacingIdentityBadge(identity: identity, compact: true),
                      const SizedBox(height: 4),
                      Text(
                        '${info?.teamName ?? '—'} · ${prediction.priceMillions.toStringAsFixed(1)} M\$ · ${prediction.expectedPoints.toStringAsFixed(1)} pts',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              Checkbox(
                value: selected,
                onChanged: enabled ? (_) => onChanged() : null,
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
