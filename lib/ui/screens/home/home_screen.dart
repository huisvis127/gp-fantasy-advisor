import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/app_providers.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/home_insights_provider.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/theme.dart';
import '../../../domain/models/race.dart';
import '../../widgets/racing_identity_badge.dart';
import '../../widgets/ref_widgets.dart';
import 'countdown_widget.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Theme.of(context);
    final sync = ref.watch(syncControllerProvider);
    final seasons = ref.watch(availableSeasonsProvider);
    final selectedSeason = ref.watch(selectedSeasonProvider);
    final racesAsync = ref.watch(seasonRacesProvider);
    final raceAsync = ref.watch(selectedRaceProvider);
    final predictionsAsync = ref.watch(driverPredictionsProvider);
    final constructorsAsync = ref.watch(engineConstructorPredictionsProvider);
    final catalogAsync = ref.watch(fantasyAssetNameProvider);
    final pricesEstimated =
        ref.watch(pricesAreEstimatedProvider).valueOrNull ?? true;

    final weekend = ref.watch(weekendDataProvider).valueOrNull;
    final homeInsights = ref.watch(homeInsightsProvider);

    return RefreshIndicator(
      color: AppColors.ink,
      onRefresh: () async {
        ref.invalidate(weekendDataProvider);
        ref.invalidate(homeInsightsProvider);
        await ref.read(syncControllerProvider.notifier).syncNow();
      },
      child: ListView(
        padding: AppSpacing.screen,
        children: [
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Kicker('F1 Fantasy'),
                const SizedBox(height: 6),
                Text('RESUMEN', style: AppText.syne(34)),
                const SizedBox(height: 4),
                Text(
                  'Elige temporada y Gran Premio para analizar.',
                  style: AppText.body(13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: NeonSelect<int>(
                        label: 'Temporada',
                        value: selectedSeason,
                        items: seasons,
                        itemLabel: (s) => '$s',
                        onChanged: (s) =>
                            ref.read(selectedSeasonProvider.notifier).state = s,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: NeonSelect<Race>(
                        label: 'Gran Premio',
                        value: raceAsync.valueOrNull,
                        items: racesAsync.valueOrNull ?? const <Race>[],
                        itemLabel: (r) => 'R${r.round} · ${r.raceName}',
                        onChanged: (r) =>
                            ref.read(selectedRoundProvider.notifier).state =
                                r.round,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                raceAsync.when(
                  data: (race) => race == null
                      ? Text(
                          'Sin calendario todavía. Desliza para sincronizar.',
                          style: AppText.body(
                            12,
                            color: AppColors.textTertiary,
                          ),
                        )
                      : _RaceInfo(race: race),
                  loading: () => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  error: (_, __) => Text(
                    'No se pudo cargar el calendario guardado.',
                    style: AppText.body(12, color: AppColors.error),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SyncBanner(
            sync: sync,
            onRetry: () => ref.read(syncControllerProvider.notifier).syncNow(),
          ),
          const SizedBox(height: 14),
          _LatestLeagueInsights(
            insights: homeInsights,
            catalog: catalogAsync.valueOrNull ?? const {},
            onRetry: () => ref.invalidate(homeInsightsProvider),
          ),
          if (pricesEstimated) ...[
            const SizedBox(height: 8),
            const StatusBanner(
              message:
                  'Precios estimados a partir de la clasificacion. Se actualizaran cuando responda F1 Fantasy.',
            ),
          ],
          const SizedBox(height: 16),
          SectionHead(
            kicker: 'Recomendación',
            title: 'Picks del GP',
            trailing: TagChip(
              weekend?.stageLabel ?? 'PRE-FINDE',
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          predictionsAsync.when(
            data: (preds) {
              if (preds.isEmpty) {
                return Text(
                  'Aún no hay datos suficientes para predecir.',
                  style: AppText.body(12, color: AppColors.textTertiary),
                );
              }
              final catalog = catalogAsync.valueOrNull ?? const {};
              String nameOf(String id) => catalog[id]?.name ?? prettifyId(id);
              String teamOf(String id) => catalog[id]?.teamName ?? '';
              F1VisualIdentity identityOf(
                String id, {
                bool constructor = false,
              }) => visualIdentityFor(
                id,
                name: nameOf(id),
                teamName: teamOf(id),
                isConstructor: constructor,
              );

              final byPoints = [...preds]
                ..sort((a, b) => b.expectedPoints.compareTo(a.expectedPoints));
              final byWin = [...preds]
                ..sort((a, b) => b.winProbability.compareTo(a.winProbability));
              final byValue = [...preds]
                ..sort((a, b) => b.pointsPerValue.compareTo(a.pointsPerValue));
              final expensive =
                  preds.where((p) => p.priceMillions >= 15).toList()..sort(
                    (a, b) => a.pointsPerValue.compareTo(b.pointsPerValue),
                  );

              final pick = byPoints.first;
              final captain = byWin.first;
              final value = byValue.first;
              final avoid = expensive.isEmpty ? byPoints.last : expensive.first;
              final constructorPredictions = [...?constructorsAsync.valueOrNull]
                ..sort((a, b) => b.expectedPoints.compareTo(a.expectedPoints));
              final topConstructor = constructorPredictions.firstOrNull;

              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: RecCard(
                          tag: 'Pick',
                          color: AppColors.textSecondary,
                          identity: identityOf(pick.assetId),
                          name: nameOf(pick.assetId),
                          subtitle: teamOf(pick.assetId),
                          score: pick.expectedPoints.toStringAsFixed(1),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: RecCard(
                          tag: 'Capitán x2',
                          color: AppColors.textSecondary,
                          identity: identityOf(captain.assetId),
                          name: nameOf(captain.assetId),
                          subtitle:
                              '${(captain.winProbability * 100).toStringAsFixed(0)}% victoria',
                          score: captain.expectedPoints.toStringAsFixed(1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: RecCard(
                          tag: 'Valor',
                          color: AppColors.textSecondary,
                          identity: identityOf(value.assetId),
                          name: nameOf(value.assetId),
                          subtitle:
                              '${value.pointsPerValue.toStringAsFixed(2)} pts/M · ${value.priceMillions.toStringAsFixed(1)} M',
                          score: value.expectedPoints.toStringAsFixed(1),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: RecCard(
                          tag: 'Evitar',
                          color: AppColors.textSecondary,
                          identity: identityOf(avoid.assetId),
                          name: nameOf(avoid.assetId),
                          subtitle:
                              '${avoid.pointsPerValue.toStringAsFixed(2)} pts/M · ${avoid.priceMillions.toStringAsFixed(1)} M',
                          score: avoid.expectedPoints.toStringAsFixed(1),
                        ),
                      ),
                    ],
                  ),
                  if (topConstructor != null) ...[
                    const SizedBox(height: 12),
                    RecCard(
                      tag: 'Constructor top',
                      color: AppColors.textSecondary,
                      identity: identityOf(
                        topConstructor.assetId,
                        constructor: true,
                      ),
                      name: nameOf(topConstructor.assetId),
                      subtitle:
                          '${topConstructor.priceMillions.toStringAsFixed(1)} M · ${topConstructor.pointsPerValue.toStringAsFixed(2)} pts/M',
                      score: topConstructor.expectedPoints.toStringAsFixed(1),
                    ),
                  ],
                ],
              );
            },
            loading: () => Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.ink,
                ),
              ),
            ),
            error: (_, __) => StatusBanner(
              message: 'No se pudieron calcular las predicciones.',
              isError: true,
              onRetry: () => ref.invalidate(driverPredictionsProvider),
            ),
          ),
        ],
      ),
    );
  }
}

class _LatestLeagueInsights extends StatelessWidget {
  const _LatestLeagueInsights({
    required this.insights,
    required this.catalog,
    required this.onRetry,
  });

  final AsyncValue<HomeInsights> insights;
  final Map<String, FantasyAssetInfo> catalog;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => insights.when(
    loading: () => const StatusBanner(
      message: 'Cargando el último resultado oficial y los picks de la liga…',
      isLoading: true,
    ),
    error: (_, __) => StatusBanner(
      message: 'No se pudieron cargar los datos del último GP y la liga.',
      isError: true,
      onRetry: onRetry,
    ),
    data: (summary) {
      final race = summary.completedRace;
      return RefCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHead(
              kicker: 'Último GP completado',
              title: race?.raceName ?? 'Clasificación oficial',
            ),
            const SizedBox(height: 8),
            if (race == null || !summary.officialClassificationAvailable)
              Text(
                'Todavía no hay una clasificación oficial guardada.',
                style: AppText.body(12, color: AppColors.textTertiary),
              )
            else ...[
              Text(
                'R${race.round} · ${race.circuitName}',
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 7),
              Text(
                'ESTADO DE CLASIFICACIÓN OFICIAL',
                style: AppText.body(12, color: AppColors.textTertiary),
              ),
              const SizedBox(height: 4),
              if (summary.disqualifiedDrivers.isEmpty)
                Text(
                  'El feed consultado no informa de pilotos descalificados o excluidos.',
                  style: AppText.body(12, color: AppColors.textSecondary),
                )
              else
                for (final result in summary.disqualifiedDrivers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      children: [
                        Expanded(
                          child: RacingIdentityBadge(
                            identity: visualIdentityFor(
                              result.driverId,
                              name:
                                  catalog[result.driverId]?.name ??
                                  prettifyId(result.driverId),
                              teamName: catalog[result.driverId]?.teamName,
                            ),
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            result.status,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(12, color: AppColors.warning),
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
            const SizedBox(height: 12),
            if (summary.leagueName == null)
              Text(
                'Sin una liga privada capturada. Inicia sesión en “Tu liga” para consultar tus picks.',
                style: AppText.body(12, color: AppColors.textTertiary),
              )
            else ...[
              Text(
                'PICKS DE ${summary.leagueName!.toUpperCase()}'
                '${summary.leagueEventLabel == null ? '' : ' · ${summary.leagueEventLabel}'}',
                style: AppText.body(12, color: AppColors.textTertiary),
              ),
              const SizedBox(height: 5),
              if (!summary.driverPicksAvailable)
                Text(
                  summary.leagueAvailabilityMessage ??
                      'Alineaciones o puntos oficiales no disponibles en la captura'
                          '${summary.leagueTeamCount > 0 ? ' (${summary.teamsWithScoredDriverPicks}/${summary.leagueTeamCount} equipos con detalle)' : ''}.',
                  style: AppText.body(12, color: AppColors.textTertiary),
                )
              else ...[
                Text(
                  'Mejores y menores puntuaciones entre los pilotos elegidos · '
                  '${summary.teamsWithScoredDriverPicks}/${summary.leagueTeamCount} equipos con detalle',
                  style: AppText.body(12, color: AppColors.textTertiary),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: _DriverPickTile(
                        label: 'Mejor piloto',
                        pick: summary.bestDriverPick!,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DriverPickTile(
                        label: 'Menor puntuación',
                        pick: summary.worstDriverPick!,
                      ),
                    ),
                  ],
                ),
              ],
            ],
            if (summary.leagueRows.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'PUNTOS Y POSICIÓN DE LA JORNADA',
                style: AppText.body(12, color: AppColors.textTertiary),
              ),
              const SizedBox(height: 5),
              for (final row in summary.leagueRows) _LeagueRoundLine(row: row),
            ],
          ],
        ),
      );
    },
  );
}

class _LeagueRoundLine extends StatelessWidget {
  const _LeagueRoundLine({required this.row});

  final HomeLeagueRoundRow row;

  @override
  Widget build(BuildContext context) {
    final color = row.isCurrentUser ? AppColors.ink : AppColors.textSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              row.position == null ? '—' : '${row.position}.',
              style: AppText.mono(12, color: AppColors.textTertiary),
            ),
          ),
          Expanded(
            child: Text(
              row.isCurrentUser ? '${row.name} · Tú' : row.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(12, color: color),
            ),
          ),
          Text(
            row.points == null ? '—' : '${row.points!.toStringAsFixed(1)} pts',
            style: AppText.mono(
              12,
              color: row.points == null ? AppColors.textTertiary : color,
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverPickTile extends StatelessWidget {
  const _DriverPickTile({required this.label, required this.pick});

  final String label;
  final HomeDriverPick pick;

  @override
  Widget build(BuildContext context) => RefCard(
    padding: const EdgeInsets.all(10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Kicker(label),
        const SizedBox(height: 4),
        RacingIdentityBadge(
          identity: visualIdentityFor(pick.name, name: pick.name),
          compact: true,
        ),
        Text(
          '${pick.points.toStringAsFixed(1)} pts',
          style: AppText.mono(12, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _RaceInfo extends StatelessWidget {
  const _RaceInfo({required this.race});

  final Race race;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final dateText = DateFormat(
      "EEEE d 'de' MMMM · HH:mm",
      'es',
    ).format(race.date);
    final isPast = race.date.isBefore(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(race.raceName, style: AppText.syne(19)),
        const SizedBox(height: 2),
        Text(
          '${race.circuitName} · ${race.country}',
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(dateText, style: AppText.body(12, color: AppColors.textTertiary)),
        const SizedBox(height: 12),
        if (!isPast) CountdownWidget(targetDate: race.date),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (race.hasSprint) const TagChip('Fin de semana sprint'),
            if (isPast) const TagChip('GP ya disputado · modo análisis'),
          ],
        ),
      ],
    );
  }
}

class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.sync, required this.onRetry});

  final SyncState sync;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    if (sync.syncing) {
      return const StatusBanner(
        message: 'Sincronizando calendario, resultados y precios...',
        isLoading: true,
      );
    }
    if (sync.fatalError != null) {
      return StatusBanner(
        message:
            'No se pudo actualizar ahora. Se muestran los datos guardados y estimaciones.',
        isError: true,
        onRetry: onRetry,
      );
    }
    final report = sync.report;
    if (report == null) {
      return StatusBanner(
        message:
            'Sin sincronizar todavia. Desliza hacia abajo para descargar datos.',
        onRetry: onRetry,
      );
    }
    if (report.errors.isNotEmpty) {
      return StatusBanner(
        message:
            'Datos disponibles. Algunas fuentes externas no respondieron y se usan estimaciones.',
        onRetry: onRetry,
      );
    }
    final when = sync.lastSync == null
        ? ''
        : ' (${DateFormat('HH:mm').format(sync.lastSync!)})';
    return StatusBanner(
      message:
          'Datos al dia$when: ${report.racesSynced} carreras de calendario, '
          '${report.resultsSynced} resultados nuevos.',
    );
  }
}
