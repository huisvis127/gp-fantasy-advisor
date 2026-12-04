import 'package:flutter/material.dart';

import '../../core/f1_visual_identity.dart';
import '../../core/theme.dart';
import '../../domain/league_podium_duel.dart';
import '../../domain/models/league_analytics.dart';
import '../../domain/models/league_team_details.dart';
import 'ref_widgets.dart';

typedef MemberColor = Color Function(String memberKey);

String _pts(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(1);

/// Podio del último GP de la liga. Sube la primera vez que aparece y al
/// tocarlo, como el podio de Mi liga en Polewise Moto 88.
class LeaguePodiumCard extends StatefulWidget {
  const LeaguePodiumCard({
    super.key,
    required this.podium,
    required this.colorOf,
  });

  final LeaguePodium podium;
  final MemberColor colorOf;

  @override
  State<LeaguePodiumCard> createState() => _LeaguePodiumCardState();
}

class _LeaguePodiumCardState extends State<LeaguePodiumCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final places = widget.podium.places;
    // Orden visual clásico: 2.º, 1.º, 3.º.
    final visual = <int>[if (places.length > 1) 1, 0, if (places.length > 2) 2];
    const heights = [120.0, 88.0, 64.0];
    final medals = [AppColors.gold, AppColors.silver, AppColors.bronze];
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final summary = [
      for (final (i, (member, points)) in places.indexed)
        '${i + 1}.º ${member.name}, ${_pts(points)} puntos',
    ].join('; ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHead(kicker: 'Último GP', title: widget.podium.event.label),
        const SizedBox(height: 10),
        Semantics(
          button: true,
          label: 'Podio de la liga: $summary. Toca para repetir.',
          excludeSemantics: true,
          child: RefCard(
            onTap: reduceMotion ? null : () => _controller.forward(from: 0),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final place in visual)
                      Expanded(
                        child: _Step(
                          place: place,
                          name: places[place].$1.name,
                          points: places[place].$2,
                          isMe: places[place].$1.isCurrentUser,
                          color: widget.colorOf(places[place].$1.key),
                          medal: medals[place],
                          height: heights[place],
                          progress: reduceMotion
                              ? 1
                              : Curves.easeOutBack.transform(
                                  ((_controller.value - place * .15) / .7)
                                      .clamp(0.0, 1.0),
                                ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.place,
    required this.name,
    required this.points,
    required this.isMe,
    required this.color,
    required this.medal,
    required this.height,
    required this.progress,
  });

  final int place;
  final String name;
  final double points;
  final bool isMe;
  final Color color, medal;
  final double height, progress;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(
            opacity: progress.clamp(0.0, 1.0),
            child: Column(
              children: [
                Text(
                  name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    12,
                    weight: FontWeight.w700,
                    color: isMe ? AppColors.lime : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text('${_pts(points)} pts', style: AppText.mono(11)),
                const SizedBox(height: 6),
              ],
            ),
          ),
          Container(
            height: height * progress.clamp(0.05, 1.2),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: .55),
                  color.withValues(alpha: .12),
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadii.sm),
              ),
              border: Border(top: BorderSide(color: medal, width: 3)),
              boxShadow: AppEffects.glow(medal, blur: 14),
            ),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '${place + 1}',
              style: AppText.syne(
                26,
                color: medal,
              ).copyWith(shadows: AppEffects.textGlow(medal)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Duelo con un rival: temporada en espejo con los puntos oficiales de cada
/// GP, ganador de cada fila y la mayor diferencia (Polewise Moto 88).
class LeagueDuelCard extends StatelessWidget {
  const LeagueDuelCard({
    super.key,
    required this.analytics,
    required this.rivalKey,
    required this.onRivalChanged,
    required this.colorOf,
    this.myDetails,
    this.rivalDetails,
    this.rosterEventLabel,
  });

  final LeagueAnalytics analytics;
  final String rivalKey;

  /// Alineaciones del GP mostrado en Mi liga; null o no disponibles si no se
  /// capturaron.
  final LeagueTeamDetails? myDetails;
  final LeagueTeamDetails? rivalDetails;
  final String? rosterEventLabel;
  final ValueChanged<String> onRivalChanged;
  final MemberColor colorOf;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final duel = buildLeagueDuel(analytics, rivalKey);
    if (duel == null) return const SizedBox.shrink();
    final rivals = analytics.members.where((m) => !m.isCurrentUser).toList();
    final myColor = colorOf(duel.me.key);
    final rivalColor = colorOf(duel.rival.key);
    final gap = duel.biggestGap;
    final rounds = duel.rounds.where((r) => r.mine != null || r.theirs != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHead(kicker: 'Cara a cara', title: 'Duelo'),
        const SizedBox(height: 10),
        RefCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                key: ValueKey(duel.rival.key),
                initialValue: duel.rival.key,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Rival'),
                items: [
                  for (final m in rivals)
                    DropdownMenuItem(
                      value: m.key,
                      child: Text(m.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (key) {
                  if (key != null) onRivalChanged(key);
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _DuelSide(
                      name: duel.me.name,
                      wins: duel.myWins,
                      total: duel.myTotal,
                      color: myColor,
                      alignEnd: false,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'VS',
                      style: AppText.syne(18, color: AppColors.textTertiary),
                    ),
                  ),
                  Expanded(
                    child: _DuelSide(
                      name: duel.rival.name,
                      wins: duel.rivalWins,
                      total: duel.rivalTotal,
                      color: rivalColor,
                      alignEnd: true,
                    ),
                  ),
                ],
              ),
              if (gap != null && gap.difference != 0) ...[
                const SizedBox(height: 10),
                Text(
                  'Mayor diferencia: ${gap.event.label}, '
                  '${_pts(gap.difference!.abs())} pts a favor de '
                  '${gap.difference! > 0 ? duel.me.name : duel.rival.name}.',
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
              ],
              const Divider(height: 22),
              for (final round in rounds)
                _DuelRow(
                  round: round,
                  myColor: myColor,
                  rivalColor: rivalColor,
                ),
              if (rounds.isEmpty)
                Text(
                  'Todavía no hay GPs con puntos publicados para los dos.',
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
              const Divider(height: 26),
              _DuelRostersView(
                rosters: compareDuelRosters(myDetails, rivalDetails),
                eventLabel: rosterEventLabel,
                rivalName: duel.rival.name,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DuelSide extends StatelessWidget {
  const _DuelSide({
    required this.name,
    required this.wins,
    required this.total,
    required this.color,
    required this.alignEnd,
  });

  final String name;
  final int wins;
  final double total;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: AppText.body(13, weight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text('$wins', style: AppText.syne(32, color: color)),
        Text('GP GANADOS · ${_pts(total)} PTS', style: AppText.mono(11)),
      ],
    );
  }
}

class _DuelRow extends StatelessWidget {
  const _DuelRow({
    required this.round,
    required this.myColor,
    required this.rivalColor,
  });

  final DuelRound round;
  final Color myColor, rivalColor;

  @override
  Widget build(BuildContext context) {
    final diff = round.difference;
    final iWin = diff != null && diff > 0;
    final theyWin = diff != null && diff < 0;
    TextStyle style(bool win, Color color) => AppText.body(
      14,
      weight: win ? FontWeight.w700 : FontWeight.w400,
      color: win ? color : AppColors.textSecondary,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(
              round.mine == null ? '—' : _pts(round.mine!),
              style: style(iWin, myColor),
            ),
          ),
          Expanded(
            child: Text(
              round.event.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.mono(11),
            ),
          ),
          SizedBox(
            width: 56,
            child: Text(
              round.theirs == null ? '—' : _pts(round.theirs!),
              textAlign: TextAlign.end,
              style: style(theyWin, rivalColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _DuelRostersView extends StatelessWidget {
  const _DuelRostersView({
    required this.rosters,
    required this.eventLabel,
    required this.rivalName,
  });

  final DuelRosters? rosters;
  final String? eventLabel;
  final String rivalName;

  @override
  Widget build(BuildContext context) {
    final r = rosters;
    final title = eventLabel == null
        ? 'PLANTILLAS'
        : 'PLANTILLAS · ${eventLabel!.toUpperCase()}';
    if (r == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.mono(11)),
          const SizedBox(height: 6),
          Text(
            'Falta la alineación de alguno de los dos en este GP. '
            'Actualiza la liga para compararlas.',
            style: AppText.body(12, color: AppColors.textSecondary),
          ),
        ],
      );
    }
    final diff = r.lineupDifference;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.mono(11)),
        const SizedBox(height: 4),
        Text(
          [
            '${r.sharedCount} en común',
            if (diff != null && diff != 0)
              'la alineación da ${_pts(diff.abs())} pts a '
                  '${diff > 0 ? 'tu favor' : 'favor de $rivalName'}',
          ].join(' · '),
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        for (final row in r.drivers) _DuelRosterLine(row: row),
        if (r.constructors.isNotEmpty) const SizedBox(height: 8),
        for (final row in r.constructors) _DuelRosterLine(row: row),
      ],
    );
  }
}

class _DuelRosterLine extends StatelessWidget {
  const _DuelRosterLine({required this.row});

  final DuelRosterRow row;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: row.shared
          ? '${row.mine!.name}, en los dos equipos'
          : '${row.mine?.name ?? 'nada'} frente a ${row.theirs?.name ?? 'nada'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: _RosterCell(asset: row.mine, alignEnd: false)),
            SizedBox(
              width: 22,
              child: Text(
                row.shared ? '=' : '·',
                textAlign: TextAlign.center,
                style: AppText.mono(
                  12,
                  color: row.shared ? AppColors.lime : AppColors.textTertiary,
                ),
              ),
            ),
            Expanded(child: _RosterCell(asset: row.theirs, alignEnd: true)),
          ],
        ),
      ),
    );
  }
}

class _RosterCell extends StatelessWidget {
  const _RosterCell({required this.asset, required this.alignEnd});

  final LeagueTeamAssetDetails? asset;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final a = asset;
    if (a == null) return const SizedBox.shrink();
    final identity = visualIdentityFor(
      a.assetId,
      name: a.name,
      isConstructor: a.isConstructor,
    );
    final label = identity.code ?? identity.name;
    final points = a.boostedPoints;
    final children = <Widget>[
      Container(
        width: 4,
        height: 18,
        decoration: BoxDecoration(
          color: identity.color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          a.boostMultiplier > 1 ? '$label ×${_pts(a.boostMultiplier)}' : label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(13, weight: FontWeight.w700),
        ),
      ),
      const SizedBox(width: 6),
      Text(points == null ? '—' : _pts(points), style: AppText.mono(12)),
    ];
    return Row(
      mainAxisAlignment: alignEnd
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: alignEnd ? children.reversed.toList() : children,
    );
  }
}
