import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/f1_visual_identity.dart';
import '../../core/theme.dart';
import '../../domain/models/league_team_details.dart';
import 'racing_identity_badge.dart';
import 'ref_widgets.dart';

String leaguePointsLabel(double? points) => points == null
    ? 'Pendiente'
    : '${points == points.roundToDouble() ? points.toInt() : points.toStringAsFixed(1)} pts';

class LeagueTeamStandingCard extends StatelessWidget {
  const LeagueTeamStandingCard({
    super.key,
    required this.name,
    required this.rank,
    required this.totalPoints,
    required this.color,
    required this.details,
    required this.onChooseColor,
    required this.onRefresh,
  });

  final String name;
  final int? rank;
  final double? totalPoints;
  final Color color;
  final LeagueTeamDetails details;
  final VoidCallback onChooseColor;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefCard(
      padding: EdgeInsets.zero,
      borderColor: color.withValues(alpha: .55),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: AppColors.border1,
          expansionTileTheme: const ExpansionTileThemeData(
            shape: RoundedRectangleBorder(),
            collapsedShape: RoundedRectangleBorder(),
          ),
        ),
        child: Column(
          children: [
            Container(height: 3, color: color),
            ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              iconColor: AppColors.textSecondary,
              collapsedIconColor: AppColors.textSecondary,
              leading: Tooltip(
                message: rank != null
                    ? 'Posición actual: $rank'
                    : 'Posición actual no disponible',
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surface3,
                    border: Border.all(color: color.withValues(alpha: .75)),
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                  ),
                  child: Text(
                    rank == null ? '—' : '$rank',
                    style: AppText.mono(12, color: AppColors.textPrimary),
                  ),
                ),
              ),
              title: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(14, weight: FontWeight.w700),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      'GP: ${leaguePointsLabel(details.weekendPoints)}',
                      style: AppText.body(
                        12,
                        color: AppColors.textSecondary,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Temporada: ${leaguePointsLabel(totalPoints)}',
                      style: AppText.body(12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Cambiar color de $name',
                    icon: const Icon(Icons.palette_outlined, size: 19),
                    onPressed: onChooseColor,
                  ),
                  const Icon(Icons.expand_more_rounded, size: 20),
                ],
              ),
              children: [
                LeagueTeamWeekendDetails(
                  details: details,
                  color: color,
                  onRefresh: onRefresh,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class LeagueTeamWeekendDetails extends StatelessWidget {
  const LeagueTeamWeekendDetails({
    super.key,
    required this.details,
    required this.color,
    required this.onRefresh,
  });

  final LeagueTeamDetails details;
  final Color color;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(color: color.withValues(alpha: .35)),
        Text(
          'PUNTOS DEL FIN DE SEMANA · GP ${details.gameDayId > 0 ? details.gameDayId : '—'}',
          style: AppText.mono(12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        Text(
          leaguePointsLabel(details.weekendPoints),
          style: AppText.syne(24, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 10),
        if (details.retained) ...[
          Text(
            'Alineación conservada de una captura anterior'
            '${details.capturedAt == null ? '.' : ' (${DateFormat('dd/MM HH:mm').format(details.capturedAt!.toLocal())}).'}',
            style: AppText.body(12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
        ],
        if (!details.available || details.assets.isEmpty) ...[
          Text(switch (details.unavailableReason) {
            'missing_identity' =>
              'La web oficial no proporcionó una identidad inequívoca para consultar este equipo.',
            'request_failed' =>
              'Falló la consulta de la alineación de este equipo. Actualiza la liga para reintentar.',
            'empty_roster' =>
              'La web oficial devolvió la alineación vacía para este GP. Vuelve a consultar cuando esté disponible.',
            'partial_roster' =>
              'La alineación recibida está incompleta. Actualiza la liga para recuperar todos los pilotos y constructores.',
            _ =>
              'La captura no incluye la alineación de este equipo. Actualiza la liga para consultar los pilotos y constructores disponibles.',
          }, style: AppText.body(12, color: AppColors.textSecondary)),
          TextButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.sync_rounded, size: 16),
            label: const Text('Actualizar alineaciones'),
          ),
        ] else ...[
          Text('Pilotos', style: AppText.body(13, weight: FontWeight.w700)),
          for (final asset in details.drivers) _assetRow(asset),
          if (details.drivers.any((asset) => asset.isReplaced))
            Text(
              'Hay sustituciones durante el GP. Se conserva el total oficial; '
              'el desglose de pilotos queda pendiente para evitar sumar sesiones de más.',
              style: AppText.body(12, color: AppColors.textSecondary),
            ),
          const SizedBox(height: 10),
          Text(
            'Constructores',
            style: AppText.body(13, weight: FontWeight.w700),
          ),
          for (final asset in details.constructors) _assetRow(asset),
          const SizedBox(height: 6),
          Text(
            'Puntos oficiales del GP capturado. Las cifras pueden cambiar '
            'hasta que se publique el resultado definitivo.',
            style: AppText.body(12, color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }

  Widget _assetRow(LeagueTeamAssetDetails asset) {
    final identity = visualIdentityFor(
      asset.assetId,
      name: asset.name,
      isConstructor: asset.isConstructor,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: RacingIdentityBadge(identity: identity, compact: true),
              ),
              if (asset.boostMultiplier > 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '×${asset.boostMultiplier.toInt()}',
                    style: AppText.body(12, weight: FontWeight.w700),
                  ),
                ),
              Text(
                leaguePointsLabel(asset.boostedPoints),
                style: AppText.body(12, weight: FontWeight.w700),
              ),
            ],
          ),
          if (asset.isReplaced)
            Text(
              'Sustituido durante el GP',
              style: AppText.body(12, color: AppColors.textSecondary),
            ),
          if (asset.sessions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 52, top: 5),
              child: Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  for (final session in asset.sessions)
                    Text(
                      '${session.name}: ${leaguePointsLabel(session.points)}',
                      style: AppText.body(12, color: AppColors.textSecondary),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
