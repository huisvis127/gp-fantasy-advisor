import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/f1_visual_identity.dart';
import '../../core/theme.dart';
import '../../domain/rank_uncertainty.dart';

/// Una sesión del reverso de la tarjeta: puesto, puntos y rango habitual.
class PickSessionRow {
  const PickSessionRow({
    required this.label,
    required this.color,
    required this.points,
    this.position,
    this.range,
  });

  final String label;
  final Color color;
  final double points;
  final double? position;
  final RankRange? range;
}

/// Etiqueta corta bajo la barra (Capitán, Mejor pts/M…).
class PickTag {
  const PickTag(this.label, {this.warning = false});

  final String label;
  final bool warning;
}

/// Tarjeta de piloto de Análisis GP de Polewise Moto 88: fondo y borde con el
/// color del equipo, dorsal en pastilla, nombre y equipo, puntos grandes y la
/// barra Clasificación · Sprint · Carrera. Al tocarla gira y enseña cada
/// sesión con su puesto, puntos y rango habitual, y debajo el desglose.
class AnalysisPickCard extends StatefulWidget {
  const AnalysisPickCard({
    super.key,
    required this.rank,
    required this.identity,
    required this.teamName,
    required this.points,
    required this.maxPoints,
    required this.priceMillions,
    this.sessions = const [],
    this.raceRange,
    this.rangeSeason,
    this.tags = const [],
    this.expanded = false,
    this.detail,
    this.onTap,
  });

  final int rank;
  final F1VisualIdentity identity;
  final String teamName;
  final double points;
  final double maxPoints;
  final double priceMillions;

  /// Vacío si el modelo no reparte los puntos por sesión.
  final List<PickSessionRow> sessions;
  final RankRange? raceRange;
  final int? rangeSeason;
  final List<PickTag> tags;
  final bool expanded;
  final Widget? detail;
  final VoidCallback? onTap;

  @override
  State<AnalysisPickCard> createState() => _AnalysisPickCardState();
}

class _AnalysisPickCardState extends State<AnalysisPickCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  )..addListener(_onFlipTick);
  late bool _shownExpanded = widget.expanded;

  void _onFlipTick() {
    if (_flip.value >= .5 && _shownExpanded != widget.expanded) {
      setState(() => _shownExpanded = widget.expanded);
    }
  }

  @override
  void didUpdateWidget(AnalysisPickCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded == widget.expanded) return;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _flip.value = 0;
      _shownExpanded = widget.expanded;
    } else {
      _flip.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final team = widget.identity.color;
    final dark = !AppColors.isLight;
    return AnimatedBuilder(
      animation: _flip,
      builder: (context, child) {
        // Media vuelta de salida (0→90°) y media de entrada (-90°→0).
        final v = _flip.value;
        final angle = v == 0 || v == 1
            ? 0.0
            : (v < .5 ? v * math.pi : (v - 1) * math.pi);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle),
          child: child,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(
            color: team.withValues(alpha: dark ? .5 : .45),
            width: 1.2,
          ),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color.alphaBlend(
                team.withValues(alpha: dark ? .24 : .12),
                AppColors.surface2,
              ),
              Color.alphaBlend(
                team.withValues(alpha: dark ? .07 : .04),
                AppColors.surface2,
              ),
            ],
          ),
          boxShadow: dark
              ? [
                  BoxShadow(
                    color: team.withValues(alpha: .16),
                    blurRadius: 18,
                    spreadRadius: -6,
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: widget.onTap != null,
              expanded: widget.expanded,
              label: _semanticLabel(),
              excludeSemantics: true,
              child: InkWell(
                onTap: widget.onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                  child: _summary(team),
                ),
              ),
            ),
            if (_shownExpanded) ...[
              if (widget.sessions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                  child: _sessionCells(),
                ),
              if (widget.detail != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  child: widget.detail!,
                ),
            ],
          ],
        ),
      ),
    );
  }

  String _semanticLabel() {
    final id = widget.identity;
    final number = id.number == null ? '' : ', dorsal ${id.number}';
    final range = widget.raceRange == null
        ? ''
        : '. En carrera suele acabar entre ${widget.raceRange!.best} '
              'y ${widget.raceRange!.worst}';
    final action = widget.onTap == null
        ? ''
        : widget.expanded
        ? '. Toca para cerrar el detalle.'
        : '. Toca para ver el detalle.';
    return 'Puesto ${widget.rank}. ${id.name}$number, ${widget.teamName}. '
        '${widget.points.toStringAsFixed(1)} puntos previstos$range$action';
  }

  Widget _summary(Color team) {
    final id = widget.identity;
    final range = widget.raceRange;
    final dorsal = id.isConstructor
        ? (id.code ?? id.name.substring(0, math.min(3, id.name.length)))
        : '${id.number ?? id.code ?? '—'}';
    final perMillion = widget.priceMillions <= 0
        ? 0.0
        : widget.points / widget.priceMillions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  widget.rank.toString().padLeft(2, '0'),
                  style: AppText.mono(
                    12,
                    color: widget.rank <= 3
                        ? AppColors.lime
                        : AppColors.textTertiary,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            Container(
              constraints: const BoxConstraints(minWidth: 34),
              margin: const EdgeInsets.only(top: 1, right: 9),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: team, width: 1.6),
                color: AppColors.background.withValues(alpha: .35),
              ),
              child: Text(
                dorsal,
                textAlign: TextAlign.center,
                style: AppText.mono(
                  13,
                  color: AppColors.textPrimary,
                  weight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    id.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(16, weight: FontWeight.w700),
                  ),
                  Text(
                    widget.teamName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(12.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  widget.points.toStringAsFixed(1),
                  style: AppText.syne(27, weight: FontWeight.w800),
                ),
                if (range != null)
                  Text(
                    'P${range.best}–P${range.worst}',
                    style: AppText.mono(
                      11,
                      color: AppColors.textSecondary,
                      weight: FontWeight.w500,
                    ),
                  )
                else
                  Text(
                    'PTS',
                    style: AppText.mono(10, color: AppColors.textTertiary),
                  ),
              ],
            ),
          ],
        ),
        if (!_shownExpanded) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: MotoSessionBar(
              segments: [for (final s in widget.sessions) (s.points, s.color)],
              total: widget.points,
              maxTotal: widget.maxPoints,
              fallbackColor: team,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${widget.priceMillions.toStringAsFixed(1)} M\$ · '
                '${perMillion.toStringAsFixed(2)} pts/M',
                style: AppText.mono(
                  11,
                  color: AppColors.textSecondary,
                  weight: FontWeight.w500,
                ),
              ),
              for (final tag in widget.tags) _tag(tag),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tag(PickTag tag) {
    final color = tag.warning ? AppColors.warning : AppColors.lime;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: .6)),
        color: color.withValues(alpha: .08),
      ),
      child: Text(
        tag.label.toUpperCase(),
        style: AppText.mono(9.5, color: color),
      ),
    );
  }

  Widget _sessionCells() {
    final cells = widget.sessions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < cells.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(child: _cell(cells[i])),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          widget.rangeSeason == null
              ? 'Habitual: la mitad central de los errores del modelo.'
              : 'Habitual: la mitad central de los errores del modelo '
                    'en ${widget.rangeSeason}.',
          style: AppText.body(11.5, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _cell(PickSessionRow row) => Container(
    padding: const EdgeInsets.fromLTRB(9, 8, 8, 8),
    decoration: BoxDecoration(
      color: AppColors.glassFill,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      border: Border.all(color: AppColors.border1),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: row.color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                row.label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.mono(9.5, color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${row.position == null ? '—' : 'P${row.position!.round()}'}'
            ' · ${row.points.toStringAsFixed(1)} pts',
            style: AppText.syne(15, weight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          row.range == null ? 'Sin rango' : 'Habitual ${row.range}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(11, color: AppColors.textTertiary),
        ),
      ],
    ),
  );
}

/// Barra gruesa por sesión de Polewise Moto: tramos con brillo separados
/// por 2 px sobre una pista translúcida. Sin reparto por sesión pinta el
/// total con el color del equipo.
class MotoSessionBar extends StatelessWidget {
  const MotoSessionBar({
    super.key,
    required this.segments,
    required this.total,
    required this.maxTotal,
    required this.fallbackColor,
  });

  final List<(double, Color)> segments;
  final double total;
  final double maxTotal;
  final Color fallbackColor;

  @override
  Widget build(BuildContext context) {
    final scale = maxTotal <= 0 ? 1.0 : maxTotal;
    final parts = segments.isEmpty
        ? [(total, fallbackColor)]
        : segments.where((s) => s.$1 > 0).toList();
    final dark = !AppColors.isLight;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final gaps = math.max(0, parts.length - 1) * 2.0;
          final usable = math.max(0.0, width - gaps);
          return Container(
            height: 12,
            decoration: BoxDecoration(
              color: AppColors.glassStrong,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Row(
              children: [
                for (var i = 0; i < parts.length; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  Container(
                    width: (parts[i].$1 / scale).clamp(0.0, 1.0) * usable,
                    decoration: BoxDecoration(
                      color: parts[i].$2,
                      borderRadius: BorderRadius.horizontal(
                        left: Radius.circular(i == 0 ? 5 : 0),
                        right: Radius.circular(i == parts.length - 1 ? 5 : 0),
                      ),
                      boxShadow: dark
                          ? [
                              BoxShadow(
                                color: parts[i].$2.withValues(alpha: .55),
                                blurRadius: 10,
                                spreadRadius: -2,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Leyenda común bajo la lista: Clasif. · Sprint · Carrera.
class SessionLegend extends StatelessWidget {
  const SessionLegend({super.key, this.withSprint = true});

  final bool withSprint;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Clasif.', AppColors.segQualifying),
      if (withSprint) ('Sprint', AppColors.segSprint),
      ('Carrera', AppColors.segRace),
    ];
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        for (final (label, color) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
            ],
          ),
      ],
    );
  }
}
