import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/league_partial_board.dart';
import '../../domain/models/league_analytics.dart';
import 'ref_widgets.dart';

String _pts(double? value) => value == null
    ? '—'
    : value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(1);

/// Clasificación de una liga grande: las primeras filas, un separador y tu
/// puesto oficial (Polewise Moto 88, Mi liga).
class PartialLeagueStandings extends StatelessWidget {
  const PartialLeagueStandings({
    super.key,
    required this.name,
    required this.board,
    required this.colorOf,
  });

  final String name;
  final PartialLeagueBoard board;
  final Color Function(String memberKey) colorOf;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final me = board.me;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHead(kicker: 'Clasificación', title: name),
        const SizedBox(height: 10),
        RefCard(
          child: Column(
            children: [
              for (final member in board.top)
                _PartialRow(member: member, color: colorOf(member.key)),
              if (me != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '· · ·',
                    style: AppText.mono(12, color: AppColors.textTertiary),
                  ),
                ),
                _PartialRow(member: me, color: colorOf(me.key)),
              ] else if (!board.meInTop)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Tu equipo no aparece en la clasificación que devolvió '
                    'la web oficial.',
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PartialRow extends StatelessWidget {
  const _PartialRow({required this.member, required this.color});

  final LeagueMemberTrend member;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final me = member.isCurrentUser;
    return Semantics(
      label:
          '${member.currentRank ?? 'Sin puesto'}, ${member.name}'
          '${me ? ', tu equipo' : ''}, ${_pts(member.currentTotal)} puntos',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: me
            ? BoxDecoration(
                color: AppColors.lime.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(color: AppColors.lime.withValues(alpha: .5)),
              )
            : null,
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: Text(
                member.currentRank == null ? '—' : '${member.currentRank}',
                style: AppText.syne(
                  16,
                  color: me ? AppColors.lime : AppColors.textSecondary,
                ),
              ),
            ),
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                member.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(
                  14,
                  weight: me ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
            Text('${_pts(member.currentTotal)} pts', style: AppText.mono(12)),
          ],
        ),
      ),
    );
  }
}
