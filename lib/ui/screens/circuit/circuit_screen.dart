import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/app_providers.dart';
import '../../../core/circuit_championship_provider.dart';
import '../../../core/external_links.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/team_colors.dart';
import '../../../core/theme.dart';
import '../../../data/sources/circuit_lap_record_catalog.dart';
import '../../../domain/models/championship_round_points.dart';
import '../../../domain/models/circuit_race_summary.dart';
import '../../../domain/models/prediction.dart';
import '../../../domain/models/race.dart';
import '../../../domain/models/race_result.dart';
import '../../widgets/ref_widgets.dart';

class CircuitScreen extends ConsumerStatefulWidget {
  const CircuitScreen({super.key});

  @override
  ConsumerState<CircuitScreen> createState() => _CircuitScreenState();
}

class _CircuitScreenState extends ConsumerState<CircuitScreen> {
  int? _calendarRound;
  bool _showConstructors = false;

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

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        raceAsync.when(
          data: (race) {
            final displayRace = previewRace ?? race;
            if (displayRace == null) {
              return const StatusBanner(
                message: 'Sin calendario. Sincroniza desde Resumen.',
              );
            }
            return HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Kicker(
                    isPreviewingDifferentRace
                        ? 'Vista de calendario'
                        : 'Próxima parada',
                  ),
                  const SizedBox(height: 6),
                  Text(displayRace.raceName, style: AppText.syne(30)),
                  const SizedBox(height: 5),
                  Text(
                    '${displayRace.circuitName} · ${displayRace.country}',
                    style: AppText.body(13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TagChip(
                        'Ronda ${displayRace.round}',
                        color: AppColors.lime,
                      ),
                      TagChip(
                        DateFormat(
                          'dd MMM · HH:mm',
                          'es',
                        ).format(displayRace.date),
                        color: AppColors.cyan,
                      ),
                      if (displayRace.hasSprint)
                        TagChip('Sprint', color: AppColors.orange),
                    ],
                  ),
                ],
              ),
            );
          },
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (_, __) => const StatusBanner(
            message: 'No se pudo cargar el circuito seleccionado.',
            isError: true,
          ),
        ),
        const SizedBox(height: 16),
        const SectionHead(kicker: 'Agenda F1', title: 'Calendario y sesiones'),
        const SizedBox(height: 8),
        calendarAsync.when(
          data: (cachedCalendar) {
            final races = cachedCalendar.value;
            if (races.isEmpty) {
              return const StatusBanner(message: 'Calendario no disponible.');
            }
            final round =
                _calendarRound ?? activeRace?.round ?? races.first.round;
            final browsedRace =
                races.where((race) => race.round == round).firstOrNull ??
                races.first;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RefCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: browsedRace.round,
                      isExpanded: true,
                      dropdownColor: AppColors.surface2,
                      items: [
                        for (final race in races)
                          DropdownMenuItem(
                            value: race.round,
                            child: Text(
                              '${race.round.toString().padLeft(2, '0')} · ${race.raceName}',
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(12.5),
                            ),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _calendarRound = value),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                if (cachedCalendar.isStale)
                  const StatusBanner(
                    message: 'Calendario guardado · no se pudo actualizar.',
                  ),
                if (isPreviewingDifferentRace)
                  const StatusBanner(
                    message:
                        'Vista previa del calendario · el GP activo de la app no ha cambiado.',
                  ),
                RefCard(
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        browsedRace.circuitName,
                        style: AppText.body(13, weight: FontWeight.w700),
                      ),
                      Text(
                        '${browsedRace.country} · hora local del dispositivo',
                        style: AppText.body(10, color: AppColors.textTertiary),
                      ),
                      const SizedBox(height: 9),
                      if (browsedRace.sessions.isEmpty)
                        Text(
                          'Agenda de sesiones aún no publicada.',
                          style: AppText.body(
                            11,
                            color: AppColors.textSecondary,
                          ),
                        )
                      else
                        for (final session in browsedRace.sessions)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    session.name,
                                    style: AppText.body(11.5),
                                  ),
                                ),
                                Text(
                                  session.localDateTime == null
                                      ? '${DateFormat('EEE dd MMM', 'es').format(session.date)} · hora pendiente'
                                      : DateFormat(
                                          'EEE dd MMM · HH:mm',
                                          'es',
                                        ).format(session.localDateTime!),
                                  style: AppText.mono(9, color: AppColors.cyan),
                                ),
                              ],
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
            message: 'No se pudo cargar la agenda oficial de sesiones.',
            isError: true,
          ),
        ),
        const SizedBox(height: 16),
        const SectionHead(
          kicker: 'F1 · campeonato real',
          title: 'Puntos por Gran Premio',
        ),
        const SizedBox(height: 6),
        Text(
          'Puntos oficiales de carrera y sprint. Separados de F1 Fantasy.',
          style: AppText.body(11, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Pilotos')),
            ButtonSegment(value: true, label: Text('Constructores')),
          ],
          selected: {_showConstructors},
          onSelectionChanged: (value) =>
              setState(() => _showConstructors = value.first),
          showSelectedIcon: false,
        ),
        const SizedBox(height: 8),
        ref
            .watch(championshipPointsProvider)
            .when(
              data: (points) => _buildChampionshipHeatmap(
                points.value,
                catalog,
                constructorInfo,
                isStale: points.isStale,
              ),
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const StatusBanner(
                message: 'No se pudieron cargar los puntos del campeonato F1.',
                isError: true,
              ),
            ),
        const SizedBox(height: 16),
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
          title: previewRace == null ? 'GP seleccionado' : previewRace.raceName,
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
        const SectionHead(kicker: 'OpenF1', title: 'Inteligencia de sesión'),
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
                ..sort((a, b) => a.paceGapPercent.compareTo(b.paceGapPercent));
              return Column(
                children: [
                  for (final insight in insights.take(6)) ...[
                    RefCard(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  catalog[insight.driverId]?.name ??
                                      prettifyId(insight.driverId),
                                  style: AppText.body(
                                    13.5,
                                    weight: FontWeight.w700,
                                  ),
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
                                style: AppText.mono(10, color: AppColors.lime),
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
              color: AppColors.cyan,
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
                .fold<double>(0, (best, value) => value > best ? value : best);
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
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Text(
                          '${i + 1}',
                          style: AppText.syne(20, color: AppColors.lime),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                catalog[sorted[i].assetId]?.name ??
                                    prettifyId(sorted[i].assetId),
                                style: AppText.body(
                                  14,
                                  weight: FontWeight.w700,
                                ),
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
                          color: AppColors.cyan,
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
      ],
    );
  }

  Widget _buildChampionshipHeatmap(
    List<ChampionshipRoundPoints> rounds,
    Map<String, FantasyAssetInfo> driverNames,
    List<FantasyAssetInfo> constructorNames, {
    bool isStale = false,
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
    for (final round in rounds) {
      final values = _showConstructors ? round.constructors : round.drivers;
      for (final entry in values.entries) {
        totals.update(
          entry.key,
          (total) => total + entry.value,
          ifAbsent: () => entry.value,
        );
      }
    }
    if (totals.isEmpty) {
      return const StatusBanner(
        message: 'Los resultados oficiales aún no están publicados.',
      );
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
    final names = <String, String>{};
    for (final id in ids) {
      if (_showConstructors) {
        final item = constructorNames
            .where((item) => item.id == id)
            .firstOrNull;
        names[id] = item?.name ?? prettifyId(id);
      } else {
        names[id] = driverNames[id]?.name ?? prettifyId(id);
      }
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
                    const SizedBox(width: 124),
                    for (final item in rounds)
                      SizedBox(
                        width: 43,
                        child: Center(
                          child: Text('R${item.round}', style: AppText.mono(8)),
                        ),
                      ),
                    const SizedBox(
                      width: 48,
                      child: Center(
                        child: Text(
                          'TOTAL',
                          style: TextStyle(fontSize: 8, color: Colors.white70),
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
                        width: 124,
                        child: Text(
                          names[id]!,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(10.5, weight: FontWeight.w600),
                        ),
                      ),
                      for (var index = 0; index < rounds.length; index++)
                        _heatCell(
                          points: roundPoints[index][id],
                          competitor: names[id]!,
                          round: rounds[index].round,
                        ),
                      SizedBox(
                        width: 48,
                        child: Center(
                          child: Text(
                            totals.containsKey(id)
                                ? _formatPoints(totals[id]!)
                                : '—',
                            style: AppText.mono(8, color: AppColors.lime),
                          ),
                        ),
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

  Widget _buildLapRecord(Race? race) {
    final record = race == null
        ? null
        : CircuitLapRecordCatalog.records[race.circuitId];
    if (record == null) {
      return const RefCard(
        padding: EdgeInsets.all(13),
        child: Text(
          'No hay un registro oficial verificado para esta configuración.',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }
    final checked = DateFormat(
      'dd MMM yyyy',
      'es',
    ).format(DateTime.parse(record.checkedOn));
    return RefCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  record.time,
                  style: AppText.syne(25, color: AppColors.cyan),
                ),
              ),
              Text(
                '${record.year}',
                style: AppText.mono(10, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(record.driver, style: AppText.body(12, weight: FontWeight.w700)),
          if (record.layoutNote != null) ...[
            const SizedBox(height: 4),
            Text(
              record.layoutNote!,
              style: AppText.body(10, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Vuelta de carrera · fuente F1 · verificado $checked',
                  style: AppText.body(9, color: AppColors.textTertiary),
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

  Widget _heatCell({
    required double? points,
    required String competitor,
    required int round,
  }) {
    final actualPoints = points;
    final label = actualPoints == null ? '—' : _formatPoints(actualPoints);
    final tooltip = actualPoints != null
        ? '$competitor, GP R$round: $label puntos oficiales'
        : '$competitor, GP R$round: sin dato publicado';
    final color = actualPoints == null
        ? AppColors.surface2
        : actualPoints == 0
        ? AppColors.surface3
        : AppColors.lime.withValues(
            alpha: (0.18 + actualPoints / 30).clamp(0.18, 0.85),
          );
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 43,
        height: 25,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppText.mono(
            8,
            color: actualPoints == null || actualPoints == 0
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
                  child: Text(
                    'Dominio reciente · ${driverName(dominant.first.key)} (${dominant.first.value} de ${recent.length})',
                    style: AppText.body(11, weight: FontWeight.w700),
                  ),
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
                  child: Row(
                    children: [
                      SizedBox(
                        width: 42,
                        child: Text(
                          '${winner.season}',
                          style: AppText.mono(9, color: AppColors.cyan),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          driverName(winner.driverId),
                          style: AppText.body(11, weight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        constructorName(winner.constructorId),
                        style: AppText.body(9, color: AppColors.textSecondary),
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
          style: AppText.body(10, color: AppColors.textSecondary),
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
              for (final result in ordered.take(10))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          result.finishPosition?.toString() ?? 'DNF',
                          style: AppText.mono(
                            9,
                            color: result.finishPosition == 1
                                ? AppColors.gold
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          driverNames[result.driverId]?.name ??
                              prettifyId(result.driverId),
                          style: AppText.body(11, weight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        teamName(result.constructorId),
                        style: AppText.body(9, color: AppColors.textSecondary),
                      ),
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
