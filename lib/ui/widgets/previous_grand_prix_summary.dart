import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/f1_visual_identity.dart';
import '../../core/fantasy_standings_provider.dart';
import '../../core/home_insights_provider.dart';
import '../../core/league_colors.dart';
import '../../core/league_colors_provider.dart';
import '../../core/theme.dart';
import 'racing_identity_badge.dart';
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
        const SizedBox(height: 8),
        Text(title.toUpperCase(), style: AppText.syne(36)),
        if (hasLeagueRows) ...[
          const SizedBox(height: 8),
          Text(
            summary.leagueName ?? 'Mi liga',
            style: AppText.body(13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(width: 42, child: Text('#', style: AppText.mono(12))),
              Expanded(child: Text('MI LIGA', style: AppText.mono(12))),
              Text('PUNTOS', style: AppText.mono(12)),
            ],
          ),
          Divider(color: AppColors.textPrimary, thickness: 2, height: 18),
          for (final row in summary.leagueRows) _LeagueWeekendRow(row: row),
          const SizedBox(height: 24),
          Text('LO MEJOR Y LO MÁS FLOJO', style: AppText.syne(28)),
          const SizedBox(height: 14),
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
    return Container(
      key: ValueKey(
        'league-weekend-${row.memberKey.isEmpty ? row.name : row.memberKey}',
      ),
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
      decoration: BoxDecoration(
        color: row.isCurrentUser ? AppColors.surface3 : null,
        border: Border(
          left: BorderSide(color: teamColor, width: 3),
          bottom: BorderSide(color: AppColors.border1),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                row.position?.toString().padLeft(2, '0') ?? '—',
                maxLines: 1,
                softWrap: false,
                style: AppText.syne(36, color: AppColors.textSecondary),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.syne(24),
                ),
                if (row.seasonPosition != null || row.seasonPoints != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    [
                      if (row.seasonPosition != null)
                        'Posición ${row.seasonPosition}',
                      if (row.seasonPoints != null)
                        '${formatSummaryPoints(row.seasonPoints!)} pts',
                    ].join(' · '),
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 82,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  row.points == null ? '—' : formatSummaryPoints(row.points!),
                  style: AppText.syne(30),
                ),
                Text(
                  row.points == null ? 'Sin puntos' : 'pts',
                  style: AppText.body(11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        border: Border(
          top: BorderSide(color: accent, width: 4),
          left: BorderSide(color: AppColors.border1),
          right: BorderSide(color: AppColors.border1),
          bottom: BorderSide(color: AppColors.border1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(label),
          const SizedBox(height: 12),
          RacingNumberBadge(identity: identity),
          const SizedBox(height: 8),
          Text(pick.name, style: AppText.syne(25)),
          const Spacer(),
          const SizedBox(height: 16),
          Text(
            '${pick.points > 0 ? '+' : ''}${formatSummaryPoints(pick.points)}',
            style: AppText.syne(48),
          ),
          Text('pts Fantasy', style: AppText.body(12)),
          if (pick.usedBy != null) ...[
            const SizedBox(height: 14),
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
