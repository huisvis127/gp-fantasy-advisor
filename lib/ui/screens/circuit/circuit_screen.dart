import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/app_providers.dart';
import '../../../core/usage_telemetry.dart';
import '../../../core/circuit_championship_provider.dart';
import '../../../core/external_links.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/theme.dart';
import '../../../data/sources/circuit_lap_record_catalog.dart';
import '../../../domain/models/circuit_race_summary.dart';
import '../../../domain/models/prediction.dart';
import '../../../domain/models/race.dart';
import '../../../domain/models/race_result.dart';
import '../../widgets/ref_widgets.dart';
import '../../widgets/racing_identity_badge.dart';

class CircuitScreen extends ConsumerStatefulWidget {
  const CircuitScreen({super.key});

  @override
  ConsumerState<CircuitScreen> createState() => _CircuitScreenState();
}

class _CircuitScreenState extends ConsumerState<CircuitScreen> {
  int? _calendarRound;
  final _listKey = GlobalKey();
  final _detailsKey = GlobalKey();

  void _scrollTo(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = key.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0.04,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    Theme.of(context);
    final raceAsync = ref.watch(selectedRaceProvider);
    final weekend = ref.watch(weekendDataProvider);
    final catalog =
        ref.watch(fantasyAssetNameProvider).valueOrNull ??
        const <String, FantasyAssetInfo>{};
    final constructorInfo =
        ref.watch(fantasyConstructorAssetInfoProvider).valueOrNull ??
        const <FantasyAssetInfo>[];
    final calendarAsync = ref.watch(circuitCalendarProvider);
    final activeRace = raceAsync.valueOrNull;
    final calendar = calendarAsync.valueOrNull;
    final calendarRaces = calendar?.value ?? const <Race>[];
    final selectedRound = _calendarRound ?? activeRace?.round;
    final previewRace = selectedRound == null
        ? activeRace
        : calendarRaces
                  .where((race) => race.round == selectedRound)
                  .firstOrNull ??
              activeRace;
    final isPreviewingDifferentRace =
        activeRace != null &&
        previewRace != null &&
        (activeRace.season != previewRace.season ||
            activeRace.round != previewRace.round);
    final predictions = isPreviewingDifferentRace
        ? ref.watch(
            planningDriverPredictionsProvider((
              season: previewRace.season,
              round: previewRace.round,
            )),
          )
        : ref.watch(driverPredictionsProvider);

    return SingleChildScrollView(
      child: Padding(
        padding: AppSpacing.screen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            if (isPreviewingDifferentRace)
              const StatusBanner(
                message:
                    'Vista previa del GP · el GP activo de la app no ha cambiado.',
              ),
            const SizedBox(height: 16),
            Column(
              key: _detailsKey,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHead(
                  kicker: 'Detalles del GP seleccionado',
                  title: previewRace?.raceName ?? 'Gran Premio',
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () => _scrollTo(_listKey),
                  icon: const Icon(Icons.calendar_month, size: 16),
                  label: const Text('Ver calendario de Grandes Premios'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const SectionHead(
              kicker: 'Historial real',
              title: 'Ganadores de este circuito',
            ),
            const SizedBox(height: 8),
            if (previewRace == null)
              const StatusBanner(
                message: 'Selecciona un GP para consultar su historial.',
              )
            else
              ref
                  .watch(circuitWinnersProvider(previewRace.circuitId))
                  .when(
                    data: (cached) => _buildCircuitWinners(
                      cached.value,
                      catalog,
                      constructorInfo,
                      isStale: cached.isStale,
                    ),
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => const StatusBanner(
                      message: 'No se pudo cargar el historial de ganadores.',
                      isError: true,
                    ),
                  ),
            const SizedBox(height: 16),
            SectionHead(
              kicker: 'Resultados oficiales',
              title: previewRace == null
                  ? 'GP seleccionado'
                  : previewRace.raceName,
            ),
            const SizedBox(height: 8),
            if (previewRace != null)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final opened = await ExternalLinks.open(
                      Uri.parse(
                        'https://www.formula1.com/en/results/${previewRace.season}/races',
                      ),
                    );
                    if (!context.mounted) return;
                    if (!opened) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'No se pudo abrir el archivo oficial de F1.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Abrir archivo oficial de resultados'),
                ),
              ),
            const SizedBox(height: 6),
            if (previewRace != null)
              ref
                  .watch(
                    officialRaceResultsProvider((
                      season: previewRace.season,
                      round: previewRace.round,
                    )),
                  )
                  .when(
                    data: (cached) => _buildOfficialResults(
                      cached.value,
                      catalog,
                      constructorInfo,
                      isStale: cached.isStale,
                    ),
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => const StatusBanner(
                      message: 'Resultados oficiales no disponibles todavía.',
                      isError: true,
                    ),
                  ),
            const SizedBox(height: 16),
            const SectionHead(
              kicker: 'Récord oficial',
              title: 'Vuelta rápida del circuito',
            ),
            const SizedBox(height: 8),
            _buildLapRecord(previewRace),
            const SizedBox(height: 16),
            const SectionHead(
              kicker: 'OpenF1',
              title: 'Inteligencia de sesión',
            ),
            const SizedBox(height: 8),
            if (isPreviewingDifferentRace)
              const StatusBanner(
                message:
                    'La telemetría corresponde al GP activo. Vuelve a ese GP para consultarla.',
              ),
            if (!isPreviewingDifferentRace)
              weekend.when(
                data: (data) {
                  if (data.insights.isEmpty) {
                    return const StatusBanner(
                      message:
                          'El panel se activará cuando termine una sesión de '
                          'entrenamientos del GP seleccionado.',
                    );
                  }
                  final insights = data.insights.values.toList()
                    ..sort(
                      (a, b) => a.paceGapPercent.compareTo(b.paceGapPercent),
                    );
                  return Column(
                    children: [
                      for (final insight in insights.take(6)) ...[
                        RefCard(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    RacingIdentityBadge(
                                      identity: visualIdentityFor(
                                        insight.driverId,
                                        name: catalog[insight.driverId]?.name,
                                        teamName:
                                            catalog[insight.driverId]?.teamName,
                                      ),
                                      compact: true,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${insight.totalLaps} vueltas · '
                                      '${insight.sessionCount} sesiones · '
                                      'dispersión larga '
                                      '${insight.longRunSpreadPercent.toStringAsFixed(1)}%',
                                      style: AppText.body(
                                        10,
                                        color: AppColors.textTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '+${insight.paceGapPercent.toStringAsFixed(2)}%',
                                    style: AppText.body(
                                      12,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '1V +${insight.oneLapGapPercent.toStringAsFixed(2)}%',
                                    style: AppText.mono(
                                      8,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 7),
                      ],
                    ],
                  );
                },
                loading: () => LinearProgressIndicator(
                  color: AppColors.info,
                  backgroundColor: AppColors.surface3,
                ),
                error: (error, _) => StatusBanner(
                  message: 'No se pudo cargar la telemetría: $error',
                  isError: true,
                ),
              ),
            const SizedBox(height: 16),
            const SectionHead(
              kicker: 'Afinidad',
              title: 'Especialistas del circuito',
            ),
            const SizedBox(height: 5),
            Text(
              'La nota combina historial, forma y rendimiento del equipo.',
              style: AppText.body(12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            predictions.when(
              data: (items) {
                if (items.isEmpty) {
                  return const StatusBanner(
                    message:
                        'Todavía no hay datos suficientes para comparar pilotos.',
                  );
                }
                final maxExpected = items
                    .map((item) => item.expectedPoints)
                    .fold<double>(
                      0,
                      (best, value) => value > best ? value : best,
                    );
                double circuitScore(AssetPrediction item) {
                  final affinity = item.breakdown['afinidad_circuito'];
                  if (affinity != null) return affinity;
                  return maxExpected <= 0
                      ? 0
                      : item.expectedPoints / maxExpected * 100;
                }

                final sorted = [...items]
                  ..sort((a, b) => circuitScore(b).compareTo(circuitScore(a)));
                return Column(
                  children: [
                    for (var i = 0; i < sorted.take(5).length; i++) ...[
                      RefCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            Text(
                              '${i + 1}',
                              style: AppText.syne(20, color: AppColors.primary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RacingIdentityBadge(
                                    identity: visualIdentityFor(
                                      sorted[i].assetId,
                                      name: catalog[sorted[i].assetId]?.name,
                                      teamName:
                                          catalog[sorted[i].assetId]?.teamName,
                                    ),
                                    compact: true,
                                  ),
                                  Text(
                                    catalog[sorted[i].assetId]?.teamName ?? '',
                                    style: AppText.body(
                                      11,
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TagChip(
                              '${circuitScore(sorted[i]).toStringAsFixed(0)}/100',
                              color: AppColors.info,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (_, __) => const StatusBanner(
                message: 'No se pudo calcular la afinidad del circuito.',
                isError: true,
              ),
            ),
            const SizedBox(height: 16),
            SectionHead(
              key: _listKey,
              kicker: 'Temporada F1',
              title: 'Grandes Premios',
            ),
            const SizedBox(height: 8),
            calendarAsync.when(
              data: (cachedCalendar) {
                final races = cachedCalendar.value;
                if (races.isEmpty) {
                  return const StatusBanner(
                    message: 'Calendario no disponible.',
                  );
                }
                final round =
                    _calendarRound ?? activeRace?.round ?? races.first.round;
                final browsedRace =
                    races.where((race) => race.round == round).firstOrNull ??
                    races.first;
                return Column(
                  children: [
                    if (cachedCalendar.isStale)
                      const StatusBanner(
                        message: 'Calendario guardado · no se pudo actualizar.',
                      ),
                    for (final race in races)
                      Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        color: AppColors.surface2,
                        child: ExpansionTile(
                          key: ValueKey('gp-${race.season}-${race.round}'),
                          initiallyExpanded: race.round == browsedRace.round,
                          onExpansionChanged: (expanded) {
                            if (expanded) {
                              setState(() => _calendarRound = race.round);
                            }
                          },
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            14,
                            0,
                            14,
                            14,
                          ),
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.surface3,
                            child: Text(
                              '${race.round}',
                              style: AppText.mono(
                                10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          title: Text(
                            race.raceName,
                            style: AppText.body(13, weight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            DateFormat(
                              'EEE dd MMM yyyy',
                              'es',
                            ).format(race.date),
                            style: AppText.body(
                              11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${race.circuitName} · ${race.country}',
                                style: AppText.body(
                                  12,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (race.sessions.isEmpty)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Horarios aún no publicados.',
                                  style: AppText.body(
                                    11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              )
                            else
                              for (final session in race.sessions)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 3,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          session.name,
                                          style: AppText.body(12),
                                        ),
                                      ),
                                      Text(
                                        session.localDateTime == null
                                            ? '${DateFormat('EEE dd MMM', 'es').format(session.date)} · '
                                                  'hora pendiente'
                                            : DateFormat(
                                                'EEE dd MMM · HH:mm',
                                                'es',
                                              ).format(session.localDateTime!),
                                        style: AppText.body(
                                          11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            if (race.hasSprint) ...[
                              const SizedBox(height: 5),
                              TagChip('Formato sprint', color: AppColors.info),
                            ],
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.tonalIcon(
                                onPressed: () {
                                  setState(() => _calendarRound = race.round);
                                  ref
                                      .read(usageTelemetryProvider)
                                      .recordAction('gp_details');
                                  _scrollTo(_detailsKey);
                                },
                                icon: const Icon(Icons.open_in_new, size: 16),
                                label: const Text('Ver detalles del GP'),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const StatusBanner(
                message: 'No se pudo cargar el calendario de Grandes Premios.',
                isError: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLapRecord(Race? race) {
    final record = race == null
        ? null
        : CircuitLapRecordCatalog.records[race.circuitId];
    if (record == null) {
      return RefCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          'No hay un registro oficial verificado para esta configuración.',
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
      );
    }
    final checked = DateFormat(
      'dd MMM yyyy',
      'es',
    ).format(DateTime.parse(record.checkedOn));
    return RefCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  record.time,
                  style: AppText.syne(25, color: AppColors.info),
                ),
              ),
              Text(
                '${record.year}',
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 2),
          RacingIdentityBadge(
            identity: visualIdentityFor(record.driver, name: record.driver),
            compact: true,
          ),
          if (record.layoutNote != null) ...[
            const SizedBox(height: 4),
            Text(
              record.layoutNote!,
              style: AppText.body(12, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Vuelta de carrera · fuente F1 · verificado $checked',
                  style: AppText.body(12, color: AppColors.textTertiary),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final opened = await ExternalLinks.open(
                    Uri.parse(record.sourceUrl),
                  );
                  if (!mounted) return;
                  if (!opened) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'No se pudo abrir la fuente oficial de F1.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.open_in_new, size: 13),
                label: const Text('Fuente'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatPoints(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);

  Widget _buildCircuitWinners(
    List<CircuitRaceSummary> winners,
    Map<String, FantasyAssetInfo> driverNames,
    List<FantasyAssetInfo> constructorNames, {
    bool isStale = false,
  }) {
    final recent = winners.take(5).toList();
    if (recent.isEmpty) {
      return const StatusBanner(
        message: 'No hay ediciones completadas registradas.',
      );
    }
    String driverName(String id) => driverNames[id]?.name ?? prettifyId(id);
    String constructorName(String id) =>
        constructorNames.where((item) => item.id == id).firstOrNull?.name ??
        prettifyId(id);
    final wins = <String, int>{};
    for (final winner in recent) {
      wins.update(winner.driverId, (count) => count + 1, ifAbsent: () => 1);
    }
    final dominant = wins.entries.where((entry) => entry.value >= 2).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Column(
      children: [
        if (isStale)
          const StatusBanner(
            message: 'Historial guardado · no se pudo actualizar.',
          ),
        if (dominant.isNotEmpty) ...[
          RefCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(Icons.bolt, color: AppColors.gold, size: 18),
                const SizedBox(width: 7),
                Expanded(
                  child: RacingIdentityBadge(
                    identity: visualIdentityFor(
                      dominant.first.key,
                      name: driverName(dominant.first.key),
                      teamName: driverNames[dominant.first.key]?.teamName,
                    ),
                    compact: true,
                  ),
                ),
                Text(
                  '${dominant.first.value}/${recent.length}',
                  style: AppText.body(14, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
        ],
        RefCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              for (final winner in recent)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 54,
                            child: Text(
                              '${winner.season}',
                              style: AppText.body(
                                12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: RacingIdentityBadge(
                              identity: visualIdentityFor(
                                winner.driverId,
                                name: driverName(winner.driverId),
                                teamName:
                                    driverNames[winner.driverId]?.teamName,
                              ),
                              compact: true,
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 54, top: 4),
                        child: Row(
                          children: [
                            Text(
                              'Escudería',
                              style: AppText.body(
                                12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: RacingIdentityBadge(
                                identity: visualIdentityFor(
                                  winner.constructorId,
                                  name: constructorName(winner.constructorId),
                                  isConstructor: true,
                                ),
                                compact: false,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 7),
        Text(
          'Constructores entre las últimas cinco victorias: ${_topConstructorWins(recent, constructorName)}',
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  String _topConstructorWins(
    List<CircuitRaceSummary> winners,
    String Function(String) name,
  ) {
    final counts = <String, int>{};
    for (final winner in winners) {
      counts.update(
        winner.constructorId,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    final ordered = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ordered
        .map((entry) => '${name(entry.key)} ${entry.value}')
        .join(' · ');
  }

  Widget _buildOfficialResults(
    List<RaceResult> results,
    Map<String, FantasyAssetInfo> driverNames,
    List<FantasyAssetInfo> constructorNames, {
    bool isStale = false,
  }) {
    if (results.isEmpty) {
      return const StatusBanner(
        message: 'Resultados aún no publicados para este GP.',
      );
    }
    final ordered = [...results]
      ..sort((a, b) {
        final aPosition = a.finishPosition ?? 100;
        final bPosition = b.finishPosition ?? 100;
        return aPosition.compareTo(bPosition);
      });
    String teamName(String id) =>
        constructorNames.where((item) => item.id == id).firstOrNull?.name ??
        prettifyId(id);
    return Column(
      children: [
        if (isStale)
          const StatusBanner(
            message: 'Resultados guardados · no se pudieron actualizar.',
          ),
        RefCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              for (final result in ordered)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Tooltip(
                            message: result.finishPosition == null
                                ? 'Posición no disponible · ${result.status}'
                                : 'Posición final ${result.finishPosition} · ${result.status}',
                            child: SizedBox(
                              width: 34,
                              child: Text(
                                result.finishPosition?.toString() ?? '—',
                                style: AppText.body(
                                  14,
                                  weight: FontWeight.w700,
                                  color: result.finishPosition == 1
                                      ? AppColors.gold
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: RacingIdentityBadge(
                              identity: visualIdentityFor(
                                result.driverId,
                                name: driverNames[result.driverId]?.name,
                                teamName:
                                    driverNames[result.driverId]?.teamName,
                              ),
                              compact: true,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${_formatPoints(result.points)} pts',
                            style: AppText.body(12, weight: FontWeight.w700),
                          ),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          width: 210,
                          child: RacingIdentityBadge(
                            identity: visualIdentityFor(
                              result.constructorId,
                              name: teamName(result.constructorId),
                              isConstructor: true,
                            ),
                            compact: false,
                          ),
                        ),
                      ),
                      if (result != ordered.last) const Divider(height: 12),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
