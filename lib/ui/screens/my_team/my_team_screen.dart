import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_providers.dart';
import '../../../core/app_locale.dart';
import '../../../core/constants.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/home_insights_provider.dart';
import '../../../core/providers.dart'
    show
        teamImportServiceProvider,
        currentSeasonProvider,
        fantasyAuthServiceProvider;
import '../../../core/theme.dart';
import '../../../data/repositories/team_import_service.dart';
import '../../../domain/engine/team_optimizer.dart';
import '../../../domain/models/my_team.dart';
import '../../../domain/models/prediction.dart';
import '../../widgets/racing_identity_badge.dart';
import '../../widgets/ref_widgets.dart';
import '../login/fantasy_login_screen.dart';

/// Pantalla «Mi equipo» (tab-myteam de la referencia): SIN login ni liga.
/// Replicas tu equipo tocando cada hueco (5 pilotos + 2 constructores, con
/// la hoja .picker-sheet de la referencia), y la app te da:
///  - puntuación esperada del equipo para el GP seleccionado,
///  - el piloto óptimo para el boost ×2,
///  - los 3 mejores planes de cambios (0/1/2 y 3º con -10 pts).
class MyTeamScreen extends ConsumerStatefulWidget {
  const MyTeamScreen({super.key});

  @override
  ConsumerState<MyTeamScreen> createState() => _MyTeamScreenState();
}

class _MyTeamScreenState extends ConsumerState<MyTeamScreen> {
  static const int _driverSlots = 5;
  static const int _constructorSlots = 2;

  final List<String?> _drivers = List.filled(_driverSlots, null);
  final List<String?> _constructors = List.filled(_constructorSlots, null);
  bool _loadedFromStorage = false;
  bool _importing = false;
  String? _importError;
  String? _boostedDriverId;

  double _storedBankMillions = 0;
  int _freeTransfersAvailable = 2;

  void _hydrate(MyTeam? team) {
    if (_loadedFromStorage || team == null) return;
    _loadedFromStorage = true;
    _storedBankMillions = team.remainingBudgetMillions;
    _boostedDriverId = team.boostedDriverId;
    _freeTransfersAvailable = team.freeTransfersAvailable;
    for (var i = 0; i < _driverSlots && i < team.driverIds.length; i++) {
      _drivers[i] = team.driverIds[i];
    }
    for (
      var i = 0;
      i < _constructorSlots && i < team.constructorIds.length;
      i++
    ) {
      _constructors[i] = team.constructorIds[i];
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final strings = AppStrings(ref.watch(appLocaleProvider));
    final teamAsync = ref.watch(myTeamProvider);
    final weekendAsync = ref.watch(weekendDataProvider);
    final driversAsync = ref.watch(driverPredictionsProvider);
    final constructorsAsync = ref.watch(engineConstructorPredictionsProvider);
    final catalog = ref.watch(fantasyAssetNameProvider).valueOrNull ?? const {};

    teamAsync.whenData(_hydrate);

    final driverPreds = driversAsync.valueOrNull ?? const <AssetPrediction>[];
    final constructorPreds =
        constructorsAsync.valueOrNull ?? const <AssetPrediction>[];
    final predById = {
      for (final p in [...driverPreds, ...constructorPreds]) p.assetId: p,
    };
    double priceOf(String? id) => id == null
        ? 0
        : (predById[id]?.priceMillions ?? catalog[id]?.priceMillions ?? 0);
    double pointsOf(String? id) =>
        id == null ? 0 : (predById[id]?.expectedPoints ?? 0);
    String nameOf(String? id) => id == null
        ? strings.t('choose')
        : (catalog[id]?.name ?? prettifyId(id));
    F1VisualIdentity identityOf(String? id, {bool isConstructor = false}) {
      final info = id == null ? null : catalog[id];
      return visualIdentityFor(
        id ?? '',
        name: info?.name ?? (id == null ? '—' : prettifyId(id)),
        teamName: info?.teamName,
        isConstructor: isConstructor,
      );
    }

    final chosenIds = [
      ..._drivers,
      ..._constructors,
    ].whereType<String>().toList();
    final predictionsReady = chosenIds.every(predById.containsKey);
    final totalCost = chosenIds.fold<double>(0, (sum, id) => sum + priceOf(id));
    final isComplete =
        !_drivers.contains(null) && !_constructors.contains(null);
    // Revalue the saved lineup, never the temporary edits. New forecasts,
    // a completed import or a GP change can arrive in any order.
    final original = teamAsync.valueOrNull;
    final owned = [
      ...?original?.driverIds,
      ...?original?.constructorIds,
    ];
    final ready = teamAsync.hasValue && !teamAsync.isLoading && !_importing &&
        !driversAsync.isLoading && !constructorsAsync.isLoading &&
        predictionsReady && owned.every(predById.containsKey);
    final cap = original != null && original.isComplete
        ? owned.fold<double>(original.remainingBudgetMillions,
            (sum, id) => sum + priceOf(id))
        : GameRules.initialBudgetMillions;
    final remaining = ((cap - totalCost) * 100).round() / 100;

    // Boost: el piloto del equipo con más puntos esperados (×2).
    String? boostId;
    if (predictionsReady) {
      for (final id in _drivers.whereType<String>()) {
        if (boostId == null || pointsOf(id) > pointsOf(boostId)) {
          boostId = id;
        }
      }
    }
    final selectedBoostId =
        _boostedDriverId != null && _drivers.contains(_boostedDriverId)
        ? _boostedDriverId
        : boostId;
    final expectedById = {
      for (final prediction in [...driverPreds, ...constructorPreds])
        prediction.assetId: prediction.expectedPoints,
    };
    final totalPoints = MyTeam(
      driverIds: _drivers.whereType<String>().toList(),
      constructorIds: _constructors.whereType<String>().toList(),
      remainingBudgetMillions: _storedBankMillions,
      boostedDriverId: selectedBoostId,
    ).projectedPoints(expectedById, suggestedBoostedDriverId: boostId);
    final weekend = weekendAsync.valueOrNull;

    return ListView(
      padding: AppSpacing.screen,
      children: [
        RefCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                kicker: strings.t('manual_imported'),
                title: strings.t('my_team'),
              ),
              const SizedBox(height: 6),
              Text(
                strings.t('team_intro'),
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _importing
                      ? null
                      : () => _importFromFantasy(catalog),
                  icon: _importing
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.lime,
                          ),
                        )
                      : Icon(
                          Icons.cloud_download_rounded,
                          size: 16,
                          color: AppColors.cyan,
                        ),
                  label: Text(
                    _importing
                        ? strings.t('importing')
                        : strings.t('import_team'),
                  ),
                ),
              ),
              if (_importError != null) ...[
                const SizedBox(height: 8),
                StatusBanner(
                  message: _importError!,
                  isError: true,
                  onRetry: () => _importFromFantasy(catalog),
                ),
              ],
              const SizedBox(height: 14),
              if (isComplete && predictionsReady)
                Center(
                  child: TotalPill(
                    value: totalPoints.toStringAsFixed(1),
                    label: strings.t('expected_points'),
                  ),
                ),
              if (isComplete && !predictionsReady)
                StatusBanner(
                  message: driversAsync.hasError || constructorsAsync.hasError
                      ? '${strings.t('no_valid_plan')} ${driversAsync.error ?? constructorsAsync.error}'
                      : (driversAsync.isLoading || constructorsAsync.isLoading
                            ? strings.t('loading')
                            : 'Predicción no disponible para los activos seleccionados.'),
                  isError: driversAsync.hasError || constructorsAsync.hasError,
                  onRetry: () {
                    ref.invalidate(driverPredictionsProvider);
                    ref.invalidate(engineConstructorPredictionsProvider);
                  },
                ),
              if (isComplete) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.center,
                  child: TagChip(
                    weekendAsync.isLoading && !weekendAsync.hasValue
                        ? 'CARGANDO SESIONES'
                        : weekend?.stageLabel ?? 'PRE-FINDE',
                    color: weekendAsync.isLoading && !weekendAsync.hasValue
                        ? AppColors.textTertiary
                        : (weekend?.isEmpty ?? true)
                        ? AppColors.textSecondary
                        : AppColors.cyan,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Proyección estadística, no puntuación oficial. Puede incluir Sprint si el fin de semana tiene formato Sprint.',
                  textAlign: TextAlign.center,
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
                if (weekend?.error != null) ...[
                  const SizedBox(height: 7),
                  StatusBanner(
                    message: weekend!.error!,
                    isError: true,
                    onRetry: () => ref.invalidate(weekendDataProvider),
                  ),
                ],
                if (weekendAsync.hasError) ...[
                  const SizedBox(height: 7),
                  StatusBanner(
                    message:
                        '${strings.t('no_valid_plan')} ${weekendAsync.error}',
                    isError: true,
                    onRetry: () => ref.invalidate(weekendDataProvider),
                  ),
                ],
              ],
              if (isComplete) const SizedBox(height: 14),
              SectionHead(
                kicker: '5 plazas · ${_drivers.whereType<String>().length}/5',
                title: strings.t('drivers'),
                trailing: TagChip('${_drivers.whereType<String>().length}/5'),
              ),
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < _driverSlots; i++) ...[
                    AssetCard(
                      tag: _drivers[i] == null
                          ? '${strings.t('driver')} ${i + 1}'
                          : '${priceOf(_drivers[i]).toStringAsFixed(1)} M\$ · ${pointsOf(_drivers[i]).toStringAsFixed(1)} pts',
                      name: nameOf(_drivers[i]),
                      subtitle: _drivers[i] == null
                          ? strings.t('tap_choose')
                          : '${catalog[_drivers[i]]?.teamName ?? ''}${_drivers[i] == selectedBoostId ? ' · BOOST ×2' : ''}',
                      barColor: _drivers[i] == null
                          ? AppColors.border2
                          : identityOf(_drivers[i]).color,
                      identity: _drivers[i] == null
                          ? null
                          : identityOf(_drivers[i]),
                      onTap: () => _pickDriver(i, driverPreds, catalog),
                    ),
                    if (i < _driverSlots - 1) const SizedBox(height: 8),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              SectionHead(
                kicker:
                    '2 plazas · ${_constructors.whereType<String>().length}/2',
                title: strings.t('constructors'),
                trailing: TagChip(
                  '${_constructors.whereType<String>().length}/2',
                ),
              ),
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < _constructorSlots; i++) ...[
                    AssetCard(
                      tag: _constructors[i] == null
                          ? '${strings.t('constructor')} ${i + 1}'
                          : '${priceOf(_constructors[i]).toStringAsFixed(1)} M\$ · ${pointsOf(_constructors[i]).toStringAsFixed(1)} pts',
                      name: nameOf(_constructors[i]),
                      subtitle: _constructors[i] == null
                          ? strings.t('tap_choose')
                          : strings.t('constructor'),
                      barColor: _constructors[i] == null
                          ? AppColors.border2
                          : identityOf(
                              _constructors[i],
                              isConstructor: true,
                            ).color,
                      identity: _constructors[i] == null
                          ? null
                          : identityOf(_constructors[i], isConstructor: true),
                      tagColor: AppColors.textSecondary,
                      onTap: () =>
                          _pickConstructor(i, constructorPreds, catalog),
                    ),
                    if (i < _constructorSlots - 1) const SizedBox(height: 8),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              TransferNote(
                isError: ready && remaining < 0,
                child: Text(
                  !ready ? "—" : remaining >= 0
                      ? '${strings.t('cost')} ${totalCost.toStringAsFixed(1)} M\$  ·  ${strings.t('bank')} ${remaining.toStringAsFixed(1)} M\$'
                      : '${strings.t('over_budget')} ${(-remaining).toStringAsFixed(1)} M\$',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed:
                          isComplete && remaining >= 0 && ready
                          ? () => _save(remaining, selectedBoostId)
                          : null,
                      child: Text(strings.t('save_team')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () => setState(() {
                      for (var i = 0; i < _driverSlots; i++) {
                        _drivers[i] = null;
                      }
                      for (var i = 0; i < _constructorSlots; i++) {
                        _constructors[i] = null;
                      }
                      _boostedDriverId = null;
                    }),
                    child: Text(strings.t('clear')),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (isComplete) ...[
          const SizedBox(height: 14),
          RefCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHead(
                  kicker: 'F1 Fantasy',
                  title: 'Cambios por jornada',
                  trailing: TagChip('$_freeTransfersAvailable'),
                ),
                const SizedBox(height: 6),
                Text(
                  'Comprueba tu saldo en F1 Fantasy: dos por GP y como máximo '
                  'uno sin usar de la jornada anterior. Guarda el equipo para aplicar el saldo al plan.',
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                SubTabs(
                  labels: const ['2 cambios', '3 con arrastre'],
                  selectedIndex: _freeTransfersAvailable == 3 ? 1 : 0,
                  onSelected: (index) => setState(
                    () => _freeTransfersAvailable = index == 1 ? 3 : 2,
                  ),
                ),
              ],
            ),
          ),
        ],

        // ===== BOOST =====
        if (isComplete && predictionsReady && selectedBoostId != null) ...[
          const SizedBox(height: 14),
          RefCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RacingIdentityBadge(
                  identity: identityOf(selectedBoostId),
                  compact: true,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Kicker('Boost ×2'),
                          const SizedBox(height: 3),
                          Text(
                            selectedBoostId == _boostedDriverId
                                ? 'Importado de tu plantilla'
                                : 'Sugerencia por puntos esperados',
                            style: AppText.body(
                              12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+${pointsOf(selectedBoostId).toStringAsFixed(1)}',
                      style: AppText.body(
                        18,
                        weight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        // ===== SUGERENCIA DE CAMBIOS =====
        if (isComplete) ...[
          const SizedBox(height: 14),
          SectionHead(
            kicker: strings.t('decision_center'),
            title: strings.t('decision_sub'),
          ),
          const SizedBox(height: 8),
          _DecisionCenter(
            catalog: catalog,
            predictions: predById,
            strings: strings,
          ),
        ],
      ],
    );
  }

  /// Importa el equipo real desde la cuenta de F1 Fantasy. Si no hay sesión
  /// guardada, abre primero el login. Cualquier fallo se muestra con detalle
  /// en un banner (nunca en silencio).
  Future<void> _importFromFantasy(Map<String, FantasyAssetInfo> catalog) async {
    final strings = AppStrings(ref.read(appLocaleProvider));
    setState(() {
      _importing = true;
      _importError = null;
    });
    try {
      final auth = ref.read(fantasyAuthServiceProvider);
      var hasImportableSession = await auth.hasImportableSession();
      if (!hasImportableSession) {
        if (!mounted) return;
        final loggedIn = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const FantasyLoginScreen()),
        );
        hasImportableSession = await auth.hasImportableSession();
        if (loggedIn != true || !hasImportableSession) {
          setState(() {
            _importing = false;
            _importError = strings.t('no_session');
          });
          return;
        }
      }

      final driverCatalog = <String, String>{};
      final constructorCatalog = <String, String>{};
      for (final entry in catalog.entries) {
        if (entry.value.kind == FantasyAssetKind.driver) {
          driverCatalog[entry.key] = entry.value.name;
        } else {
          constructorCatalog[entry.key] = entry.value.name;
        }
      }

      final service = ref.read(teamImportServiceProvider);
      final season = ref.read(currentSeasonProvider);
      final team = await service.importMyTeam(
        season: season,
        driverCatalog: driverCatalog,
        constructorCatalog: constructorCatalog,
      );
      ref.invalidate(homeInsightsProvider);

      setState(() {
        for (var i = 0; i < _driverSlots; i++) {
          _drivers[i] = i < team.driverIds.length ? team.driverIds[i] : null;
        }
        for (var i = 0; i < _constructorSlots; i++) {
          _constructors[i] = i < team.constructorIds.length
              ? team.constructorIds[i]
              : null;
        }
        _storedBankMillions = team.remainingBudgetMillions;
        _boostedDriverId = team.boostedDriverId;
        _freeTransfersAvailable = team.freeTransfersAvailable;
        _importing = false;
      });
      await ref.read(myTeamProvider.notifier).save(team);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.surface3,
            content: Text(
              '${strings.t('imported_team')}: ${team.driverIds.length} '
              '${strings.t('drivers').toLowerCase()}, '
              '${team.constructorIds.length} ${strings.t('constructors').toLowerCase()}.',
              style: AppText.body(13, color: AppColors.lime),
            ),
          ),
        );
      }
    } on TeamImportException {
      setState(() {
        _importing = false;
        _importError = strings.t('import_failed');
      });
    } catch (e) {
      setState(() {
        _importing = false;
        _importError = '${strings.t('unexpected_import')}: $e';
      });
    }
  }

  Future<void> _pickDriver(
    int slot,
    List<AssetPrediction> preds,
    Map<String, FantasyAssetInfo> catalog,
  ) async {
    final strings = AppStrings(ref.read(appLocaleProvider));
    if (preds.isEmpty) return;
    final options = [...preds]
      ..sort((a, b) => b.expectedPoints.compareTo(a.expectedPoints));
    final available = options
        .where(
          (p) => !_drivers.contains(p.assetId) || _drivers[slot] == p.assetId,
        )
        .toList();
    final chosen = await showPickerSheet<AssetPrediction>(
      context: context,
      title: '${strings.t('driver')} ${slot + 1}',
      items: available,
      selected: available
          .where((p) => p.assetId == _drivers[slot])
          .cast<AssetPrediction?>()
          .firstOrNull,
      itemLabel: (p) => catalog[p.assetId]?.name ?? prettifyId(p.assetId),
      itemIdentity: (p) => visualIdentityFor(
        p.assetId,
        name: catalog[p.assetId]?.name ?? prettifyId(p.assetId),
        teamName: catalog[p.assetId]?.teamName,
      ),
      itemMeta: (p) =>
          '${catalog[p.assetId]?.teamName ?? ''} · ${p.priceMillions.toStringAsFixed(1)} M\$ · ${p.expectedPoints.toStringAsFixed(1)} pts',
      itemColor: (p) => visualIdentityFor(
        p.assetId,
        name: catalog[p.assetId]?.name ?? prettifyId(p.assetId),
        teamName: catalog[p.assetId]?.teamName,
      ).color,
    );
    if (chosen != null) setState(() => _drivers[slot] = chosen.assetId);
  }

  Future<void> _pickConstructor(
    int slot,
    List<AssetPrediction> preds,
    Map<String, FantasyAssetInfo> catalog,
  ) async {
    final strings = AppStrings(ref.read(appLocaleProvider));
    if (preds.isEmpty) return;
    final options = [...preds]
      ..sort((a, b) => b.expectedPoints.compareTo(a.expectedPoints));
    final available = options
        .where(
          (p) =>
              !_constructors.contains(p.assetId) ||
              _constructors[slot] == p.assetId,
        )
        .toList();
    final chosen = await showPickerSheet<AssetPrediction>(
      context: context,
      title: '${strings.t('constructor')} ${slot + 1}',
      items: available,
      selected: available
          .where((p) => p.assetId == _constructors[slot])
          .cast<AssetPrediction?>()
          .firstOrNull,
      itemLabel: (p) => catalog[p.assetId]?.name ?? prettifyId(p.assetId),
      itemIdentity: (p) => visualIdentityFor(
        p.assetId,
        name: catalog[p.assetId]?.name ?? prettifyId(p.assetId),
        teamName: catalog[p.assetId]?.teamName,
        isConstructor: true,
      ),
      itemMeta: (p) =>
          '${p.priceMillions.toStringAsFixed(1)} M\$ · ${p.expectedPoints.toStringAsFixed(1)} pts',
      itemColor: (p) => visualIdentityFor(
        p.assetId,
        name: catalog[p.assetId]?.name ?? prettifyId(p.assetId),
        teamName: catalog[p.assetId]?.teamName,
        isConstructor: true,
      ).color,
    );
    if (chosen != null) setState(() => _constructors[slot] = chosen.assetId);
  }

  Future<void> _save(double remainingBudget, String? boostedDriverId) async {
    final strings = AppStrings(ref.read(appLocaleProvider));
    final team = MyTeam(
      driverIds: _drivers.whereType<String>().toList(),
      constructorIds: _constructors.whereType<String>().toList(),
      remainingBudgetMillions: remainingBudget < 0 ? 0 : remainingBudget,
      boostedDriverId: boostedDriverId,
      source: MyTeamSource.manual,
      freeTransfersAvailable: _freeTransfersAvailable,
      chipsUsed: ref.read(myTeamProvider).valueOrNull?.chipsUsed ?? const {},
    );
    setState(() => _boostedDriverId = boostedDriverId);
    await ref.read(myTeamProvider.notifier).save(team);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surface3,
          content: Text(
            strings.t('team_saved'),
            style: AppText.body(13, color: AppColors.lime),
          ),
        ),
      );
    }
  }
}

class _DecisionCenter extends ConsumerWidget {
  const _DecisionCenter({
    required this.catalog,
    required this.predictions,
    required this.strings,
  });

  final Map<String, FantasyAssetInfo> catalog;
  final Map<String, AssetPrediction> predictions;
  final AppStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Theme.of(context);
    final centerAsync = ref.watch(teamDecisionCenterProvider);
    final team = ref.watch(myTeamProvider).valueOrNull;
    return centerAsync.when(
      data: (center) {
        if (center == null || team == null) {
          return StatusBanner(message: strings.t('complete_team'));
        }
        final budget =
            center.currentTeam.totalCostMillions + team.remainingBudgetMillions;
        return Column(
          children: [
            _DecisionCard(
              label: strings.t('one_change'),
              result: center.oneTransfer?.resultingTeam,
              transfer: center.oneTransfer,
              current: center.currentTeam,
              budget: budget,
              catalog: catalog,
              predictions: predictions,
              strings: strings,
              accent: AppColors.cyan,
            ),
            const SizedBox(height: 10),
            _DecisionCard(
              label: strings.t('two_changes'),
              result: center.twoTransfers?.resultingTeam,
              transfer: center.twoTransfers,
              current: center.currentTeam,
              budget: budget,
              catalog: catalog,
              predictions: predictions,
              strings: strings,
              accent: AppColors.orange,
            ),
            const SizedBox(height: 10),
            _DecisionCard(
              label: strings.t('perfect_team'),
              result: center.perfectTeam,
              current: center.currentTeam,
              budget: budget,
              catalog: catalog,
              predictions: predictions,
              strings: strings,
              accent: AppColors.textSecondary,
              perfect: true,
            ),
          ],
        );
      },
      loading: () => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            CircularProgressIndicator(strokeWidth: 2, color: AppColors.lime),
            const SizedBox(height: 8),
            Text(strings.t('loading'), style: AppText.mono(12)),
          ],
        ),
      ),
      error: (error, _) => StatusBanner(
        message: '${strings.t('no_valid_plan')} $error',
        isError: true,
        onRetry: () => ref.invalidate(teamDecisionCenterProvider),
      ),
    );
  }
}

class _DecisionCard extends StatelessWidget {
  const _DecisionCard({
    required this.label,
    required this.result,
    required this.current,
    required this.budget,
    required this.catalog,
    required this.predictions,
    required this.strings,
    required this.accent,
    this.transfer,
    this.perfect = false,
  });

  final String label;
  final TeamCombo? result;
  final TeamCombo current;
  final double budget;
  final Map<String, FantasyAssetInfo> catalog;
  final Map<String, AssetPrediction> predictions;
  final AppStrings strings;
  final Color accent;
  final TransferPlan? transfer;
  final bool perfect;

  F1VisualIdentity _identity(String id, {required bool isConstructor}) {
    final info = catalog[id];
    return visualIdentityFor(
      id,
      name: info?.name ?? prettifyId(id),
      teamName: info?.teamName,
      isConstructor: isConstructor,
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final gain = result == null
        ? null
        : result!.boostedExpectedPoints - current.boostedExpectedPoints;
    final positive = gain != null && gain >= 0;
    final currentIds = {...current.driverIds, ...current.constructorIds};

    return RefCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: accent.withValues(alpha: perfect ? 0.3 : 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      perfect
                          ? strings.t('reference')
                          : (positive
                                ? strings.t('best_option')
                                : strings.t('not_worth')),
                      style: AppText.body(12, color: accent),
                    ),
                    const SizedBox(height: 3),
                    Text(label, style: AppText.syne(20)),
                  ],
                ),
              ),
              if (result != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      result!.boostedExpectedPoints.toStringAsFixed(1),
                      style: AppText.syne(25, color: AppColors.lime),
                    ),
                    Text(strings.t('points'), style: AppText.mono(12)),
                  ],
                ),
            ],
          ),
          if (perfect) ...[
            const SizedBox(height: 7),
            Text(
              strings.t('perfect_sub'),
              style: AppText.body(12, color: AppColors.textSecondary),
            ),
          ],
          if (result == null) ...[
            const SizedBox(height: 12),
            Text(
              strings.t('no_valid_plan'),
              style: AppText.body(12, color: AppColors.textSecondary),
            ),
          ] else ...[
            if (!perfect && transfer != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background2,
                  border: Border.all(color: AppColors.border1),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TransferColumn(
                        label: strings.t('out'),
                        ids: transfer!.transfersOut,
                        identityOf: (id) => _identity(
                          id,
                          isConstructor:
                              current.constructorIds.contains(id) ||
                              result!.constructorIds.contains(id),
                        ),
                        color: AppColors.error,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: AppColors.cyan,
                      ),
                    ),
                    Expanded(
                      child: _TransferColumn(
                        label: strings.t('in'),
                        ids: transfer!.transfersIn,
                        identityOf: (id) => _identity(
                          id,
                          isConstructor:
                              current.constructorIds.contains(id) ||
                              result!.constructorIds.contains(id),
                        ),
                        color: AppColors.lime,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final id in result!.driverIds) ...[
                  _DecisionCandidateCard(
                    identity: _identity(id, isConstructor: false),
                    kind: strings.t('driver'),
                    teamName: catalog[id]?.teamName ?? '',
                    price: predictions[id]?.priceMillions,
                    expectedPoints: predictions[id]?.expectedPoints,
                    incoming: !currentIds.contains(id) && !perfect,
                    boosted: id == result!.boostedDriverId,
                  ),
                  const SizedBox(height: 7),
                ],
                for (final id in result!.constructorIds) ...[
                  _DecisionCandidateCard(
                    identity: _identity(id, isConstructor: true),
                    kind: strings.t('constructor'),
                    teamName: '',
                    price: predictions[id]?.priceMillions,
                    expectedPoints: predictions[id]?.expectedPoints,
                    incoming: !currentIds.contains(id) && !perfect,
                  ),
                  if (id != result!.constructorIds.last)
                    const SizedBox(height: 7),
                ],
              ],
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: _Metric(
                    label: strings.t('cost'),
                    value:
                        '${result!.totalCostMillions.toStringAsFixed(1)} M\$',
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _Metric(
                    label: strings.t('bank'),
                    value:
                        '${(budget - result!.totalCostMillions).clamp(0, double.infinity).toStringAsFixed(1)} M\$',
                  ),
                ),
                if (!perfect && gain != null) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: _Metric(
                      label: strings.t('impact'),
                      value:
                          '${gain >= 0 ? '+' : ''}${gain.toStringAsFixed(1)}',
                      color: gain >= 0 ? AppColors.ok : AppColors.error,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DecisionCandidateCard extends StatelessWidget {
  const _DecisionCandidateCard({
    required this.identity,
    required this.kind,
    required this.teamName,
    required this.price,
    required this.expectedPoints,
    required this.incoming,
    this.boosted = false,
  });

  final F1VisualIdentity identity;
  final String kind;
  final String teamName;
  final double? price;
  final double? expectedPoints;
  final bool incoming;
  final bool boosted;

  @override
  Widget build(BuildContext context) => RefCard(
    padding: const EdgeInsets.all(9),
    borderColor: incoming ? AppColors.ok : AppColors.border1,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: RacingIdentityBadge(identity: identity, compact: true),
            ),
            if (incoming) ...[
              const SizedBox(width: 6),
              TagChip('Entra', color: AppColors.ok),
            ],
            if (boosted) ...[
              const SizedBox(width: 6),
              TagChip('×2', color: AppColors.warning),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 12,
          runSpacing: 2,
          children: [
            Text(kind, style: AppText.body(12, color: AppColors.textSecondary)),
            if (teamName.isNotEmpty)
              Text(
                teamName,
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
            Text(
              '${price?.toStringAsFixed(1) ?? '—'} M\$ · ${expectedPoints?.toStringAsFixed(1) ?? '—'} pts',
              style: AppText.body(12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ],
    ),
  );
}

class _TransferColumn extends StatelessWidget {
  const _TransferColumn({
    required this.label,
    required this.ids,
    required this.identityOf,
    required this.color,
  });

  final String label;
  final List<String> ids;
  final F1VisualIdentity Function(String) identityOf;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.body(12, color: color)),
      const SizedBox(height: 4),
      for (final id in ids)
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: RacingIdentityBadge(identity: identityOf(id), compact: true),
        ),
    ],
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
    decoration: BoxDecoration(
      color: AppColors.surface2,
      borderRadius: BorderRadius.circular(AppRadii.xs),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.body(12, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          style: AppText.body(
            13,
            color: color ?? AppColors.textPrimary,
            weight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
