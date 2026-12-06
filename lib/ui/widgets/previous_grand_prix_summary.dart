import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/f1_visual_identity.dart';
import '../../core/fantasy_standings_provider.dart';
import '../../core/home_insights_provider.dart';
import '../../core/league_colors.dart';
import '../../core/league_colors_provider.dart';
import '../../core/theme.dart';
import 'ref_widgets.dart';

String formatSummaryPoints(double points) => points == points.roundToDouble()
    ? points.toStringAsFixed(0)
    : points.toStringAsFixed(1);

/// A league weekend has its own title: an older captured event must never be
/// presented as the latest official race from the public calendar.
class PreviousGrandPrixSummary extends StatelessWidget {
  const PreviousGrandPrixSummary({
    super.key,
    required this.summary,
    required this.catalog,
    required this.onCapture,
  });

  final HomeInsights summary;
  final Map<String, FantasyAssetInfo> catalog;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) {
    final hasLeagueRows = summary.leagueRows.isNotEmpty;
    final race = summary.completedRace;
    final title = hasLeagueRows
        ? summary.leagueEventLabel ?? 'Tu liga'
        : race?.raceName ?? 'Tu liga';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Kicker(hasLeagueRows ? 'Último GP de tu liga' : 'Gran Premio anterior'),
        const SizedBox(height: 4),
        Text(title, style: AppText.syne(30, weight: FontWeight.w800)),
        if (hasLeagueRows) ...[
          const SizedBox(height: 4),
          Text(
            '${summary.leagueName ?? 'Mi liga'} · puntos del GP',
            style: AppText.body(14, color: AppColors.textSecondary),
          ),
          if (summary.leaguePendingNote case final note?) ...[
            const SizedBox(height: 10),
            _PendingPointsNote(message: note, onCapture: onCapture),
          ],
          const SizedBox(height: 14),
          for (final row in summary.leagueRows) ...[
            _LeagueWeekendRow(row: row),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 18),
          const SectionHead(
            kicker: 'Tus pilotos',
            title: 'Lo mejor y lo más flojo',
          ),
          const SizedBox(height: 12),
          if (summary.driverPicksAvailable &&
              summary.bestDriverPick != null &&
              summary.worstDriverPick != null)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _WeekendPickCard(
                      label: 'Mejor GP',
                      pick: summary.bestDriverPick!,
                      accent: AppColors.ok,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _WeekendPickCard(
                      label: 'Más flojo',
                      pick: summary.worstDriverPick!,
                      accent: AppColors.error,
                    ),
                  ),
                ],
              ),
            )
          else
            _CapturePrompt(
              message:
                  summary.leagueAvailabilityMessage ??
                  'Captura las alineaciones para ver los pilotos destacados.',
              onCapture: onCapture,
              label: 'Actualizar liga',
            ),
          if (summary.driverPicksAvailable &&
              summary.teamsWithScoredDriverPicks > 0 &&
              summary.leagueTeamCount > summary.teamsWithScoredDriverPicks)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Alineaciones con puntos: '
                    '${summary.teamsWithScoredDriverPicks}/'
                    '${summary.leagueTeamCount}',
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                  TextButton.icon(
                    onPressed: onCapture,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.sync, size: 14),
                    label: Text('Actualizar', style: AppText.body(12)),
                  ),
                ],
              ),
            ),
        ] else ...[
          const SizedBox(height: 16),
          _CapturePrompt(
            message:
                summary.leagueAvailabilityMessage ??
                'Conecta tu liga para ver aquí la clasificación y tus puntos.',
            onCapture: onCapture,
            label: 'Capturar mi liga',
          ),
        ],
        // Only an actual official exclusion is news; an empty feed is not.
        if (summary.disqualifiedDrivers.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (final driver in summary.disqualifiedDrivers)
            Text(
              '${catalog[driver.driverId]?.name ?? prettifyId(driver.driverId)}'
              ' · ${driver.status}'
              '${race == null ? '' : ' · ${race.raceName}'}',
              style: AppText.body(12, color: AppColors.warning),
            ),
        ],
      ],
    );
  }
}

class _LeagueWeekendRow extends ConsumerWidget {
  const _LeagueWeekendRow({required this.row});
  final HomeLeagueRoundRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedColors = row.leagueId.isEmpty || row.memberKey.isEmpty
        ? const <String, int>{}
        : ref.watch(leagueTeamColorsProvider(row.leagueId));
    final memberColors = {...savedColors};
    for (final alias in row.memberAliases) {
      final index = savedColors[alias];
      if (index != null) memberColors.putIfAbsent(row.memberKey, () => index);
    }
    final teamColor = row.leagueId.isEmpty || row.memberKey.isEmpty
        ? Colors.transparent
        : LeagueColors.resolve(row.leagueId, row.memberKey, memberColors);
    final id = row.memberKey.isEmpty ? row.name : row.memberKey;
    final stripe = teamColor == Colors.transparent
        ? AppColors.border2
        : teamColor;
    final dark = !AppColors.isLight;
    final top = (row.position ?? 99) <= 3;
    // Tarjeta de manager de Polewise Moto: franja con brillo del color del
    // equipo, fondo teñido y borde lima para tu equipo.
    return Container(
      key: ValueKey('league-weekend-$id'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(
          color: row.isCurrentUser
              ? AppColors.lime
              : stripe.withValues(alpha: .35),
          width: row.isCurrentUser ? 1.4 : 1,
        ),
        gradient: LinearGradient(
          colors: [
            Color.alphaBlend(
              stripe.withValues(alpha: dark ? .16 : .08),
              AppColors.surface2,
            ),
            AppColors.surface2,
          ],
        ),
        boxShadow: row.isCurrentUser && dark
            ? [
                BoxShadow(
                  color: AppColors.lime.withValues(alpha: .18),
                  blurRadius: 16,
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              key: ValueKey('league-weekend-stripe-$id'),
              width: 5,
              decoration: BoxDecoration(
                color: stripe,
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(3),
                ),
                boxShadow: dark
                    ? [
                        BoxShadow(
                          color: stripe.withValues(alpha: .6),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 12, 14, 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text(
                        row.position?.toString().padLeft(2, '0') ?? '—',
                        maxLines: 1,
                        softWrap: false,
                        style: AppText.mono(
                          14,
                          color: top ? AppColors.lime : AppColors.textTertiary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(17, weight: FontWeight.w700),
                          ),
                          if (row.seasonPosition != null ||
                              row.seasonPoints != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (row.seasonPosition != null)
                                  'Posición ${row.seasonPosition}',
                                if (row.seasonPoints != null)
                                  '${formatSummaryPoints(row.seasonPoints!)} pts',
                              ].join(' · '),
                              style: AppText.mono(
                                11,
                                color: AppColors.textSecondary,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          row.points == null
                              ? '—'
                              : formatSummaryPoints(row.points!),
                          style: AppText.syne(
                            26,
                            weight: FontWeight.w800,
                            color: row.isCurrentUser
                                ? AppColors.lime
                                : AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          row.points == null ? 'Sin puntos' : 'pts',
                          style: AppText.mono(
                            10,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekendPickCard extends StatelessWidget {
  const _WeekendPickCard({
    required this.label,
    required this.pick,
    required this.accent,
  });
  final String label;
  final HomeDriverPick pick;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final identity = visualIdentityFor(
      pick.assetId ?? pick.name,
      name: pick.name,
    );
    final team = identity.color;
    final dark = !AppColors.isLight;
    // Tarjeta de pick de Moto con el acento de mejor (verde) o peor (rojo).
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: accent.withValues(alpha: .55)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(
              accent.withValues(alpha: dark ? .14 : .07),
              AppColors.surface2,
            ),
            AppColors.surface2,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(label, color: accent),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: team, width: 1.6),
                ),
                child: Text(
                  identity.number == null ? '—' : '#${identity.number}',
                  style: AppText.mono(12, color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(pick.name, style: AppText.body(17, weight: FontWeight.w700)),
          const Spacer(),
          const SizedBox(height: 12),
          Text(
            '${pick.points > 0 ? '+' : ''}${formatSummaryPoints(pick.points)}',
            style: AppText.syne(
              38,
              weight: FontWeight.w800,
              color: accent,
            ).copyWith(shadows: AppEffects.textGlow(accent)),
          ),
          Text(
            'pts Fantasy',
            style: AppText.mono(10, color: AppColors.textSecondary),
          ),
          if (pick.usedBy != null) ...[
            const SizedBox(height: 10),
            Text(
              'En ${pick.usedBy} ${pick.usedBy == 1 ? 'equipo' : 'equipos'}',
              style: AppText.body(12, color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _CapturePrompt extends StatelessWidget {
  const _CapturePrompt({
    required this.message,
    required this.onCapture,
    required this.label,
  });
  final String message;
  final VoidCallback onCapture;
  final String label;

  @override
  Widget build(BuildContext context) => RefCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: AppText.body(13, color: AppColors.textSecondary)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onCapture,
          icon: const Icon(Icons.sync, size: 18),
          label: Text(label),
        ),
      ],
    ),
  );
}

/// Aviso cian cuando el GP recién disputado aún no tiene puntos en la liga.
class _PendingPointsNote extends StatelessWidget {
  const _PendingPointsNote({required this.message, required this.onCapture});
  final String message;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
    decoration: BoxDecoration(
      color: AppColors.cyan.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(AppRadii.sm),
      border: Border.all(color: AppColors.cyan.withValues(alpha: .5)),
    ),
    child: Row(
      children: [
        Icon(Icons.schedule_rounded, size: 18, color: AppColors.cyan),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: AppText.body(12.5, color: AppColors.textSecondary),
          ),
        ),
        TextButton(
          onPressed: onCapture,
          child: Text(
            'Actualizar',
            style: AppText.body(
              12.5,
              color: AppColors.cyan,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}
