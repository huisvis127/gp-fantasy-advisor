import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/rank_uncertainty.dart';
import 'session_points_bar.dart';

/// Una sesión de la cara trasera: puesto y puntos previstos.
class SessionFlipRow {
  const SessionFlipRow({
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

/// Carta de Análisis GP (Polewise Moto 88): delante, la barra por sesión y el
/// rango habitual de carrera; al tocarla gira y enseña puesto, puntos y rango
/// de cada sesión. Respeta la reducción de movimiento.
class SessionFlipCard extends StatefulWidget {
  const SessionFlipCard({
    super.key,
    required this.bar,
    required this.rows,
    this.raceRange,
    this.rangeSeason,
  });

  final SessionPointsBar bar;
  final List<SessionFlipRow> rows;
  final RankRange? raceRange;

  /// Temporada del backtest de la que salen los rangos.
  final int? rangeSeason;

  @override
  State<SessionFlipCard> createState() => _SessionFlipCardState();
}

class _SessionFlipCardState extends State<SessionFlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _flip() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final toBack =
        _controller.status == AnimationStatus.dismissed ||
        _controller.status == AnimationStatus.reverse;
    if (reduceMotion) {
      _controller.value = toBack ? 1 : 0;
    } else if (toBack) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final range = widget.raceRange;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _flip,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final angle = _controller.value * math.pi;
          final back = angle > math.pi / 2;
          return Semantics(
            button: true,
            label: back
                ? 'Detalle por sesión. Toca para volver.'
                : 'Puntos por sesión'
                      '${range == null ? '' : '. En carrera suele acabar entre ${range.best} y ${range.worst}'}'
                      '. Toca para ver el detalle.',
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(back ? angle - math.pi : angle),
              child: back ? _back() : _front(range),
            ),
          );
        },
      ),
    );
  }

  Widget _front(RankRange? range) => ExcludeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        widget.bar,
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                range == null
                    ? 'Toca para ver el detalle por sesión'
                    : 'Carrera: suele acabar entre P${range.best} y P${range.worst}',
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
            ),
            Icon(Icons.flip_rounded, size: 16, color: AppColors.textTertiary),
          ],
        ),
      ],
    ),
  );

  Widget _back() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final row in widget.rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: row.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 64,
                child: Text(row.label, style: AppText.body(12)),
              ),
              SizedBox(
                width: 52,
                child: Text(
                  row.position == null
                      ? '—'
                      : 'P${row.position!.toStringAsFixed(1)}',
                  style: AppText.mono(12),
                ),
              ),
              Expanded(
                child: Text(
                  row.range == null ? '' : 'habitual ${row.range}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
              ),
              Text(
                '${row.points.toStringAsFixed(1)} pts',
                style: AppText.body(12, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
      const SizedBox(height: 4),
      Text(
        widget.rangeSeason == null
            ? 'Rango habitual: la mitad central de los errores del modelo.'
            : 'Rango habitual: la mitad central de los errores del modelo '
                  'en ${widget.rangeSeason}.',
        style: AppText.body(11, color: AppColors.textTertiary),
      ),
    ],
  );
}
