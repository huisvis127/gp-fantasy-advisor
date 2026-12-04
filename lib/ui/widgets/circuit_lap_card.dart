import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/circuit_lap_provider.dart';
import '../../core/f1_visual_identity.dart';
import '../../core/theme.dart';
import '../../domain/lap_ghosts.dart';
import '../../domain/models/race.dart';
import 'ref_widgets.dart';

const _sessionLabels = {
  'Qualifying': 'Clasificación',
  'Sprint Qualifying': 'Clasificación Sprint',
  'Sprint Shootout': 'Clasificación Sprint',
  'Practice 1': 'Libres 1',
  'Practice 2': 'Libres 2',
  'Practice 3': 'Libres 3',
};

String _shortName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.length > 1
      ? '${parts.first[0]}. ${parts.sublist(1).join(' ')}'
      : name;
}

/// Trazado del circuito con la vuelta comparada de dos pilotos (Polewise
/// Moto 88, Resumen). Sale sólo si OpenF1 tiene vueltas para este GP o, si
/// aún no ha empezado, de la clasificación del año anterior en el circuito.
class CircuitLapCard extends ConsumerStatefulWidget {
  const CircuitLapCard({super.key, required this.race});

  final Race race;

  @override
  ConsumerState<CircuitLapCard> createState() => _CircuitLapCardState();
}

class _CircuitLapCardState extends ConsumerState<CircuitLapCard> {
  int _a = 0;
  int _b = 1;
  int? _sessionKey;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final session = ref
        .watch(circuitLapSessionProvider(widget.race))
        .valueOrNull;
    if (session == null || session.drivers.length < 2) {
      return const SizedBox.shrink();
    }
    if (_sessionKey != session.sessionKey) {
      _sessionKey = session.sessionKey;
      _a = 0;
      _b = 1;
    }
    final a = session.drivers[_a.clamp(0, session.drivers.length - 1)];
    final b = session.drivers[_b.clamp(0, session.drivers.length - 1)];
    final traceA = ref
        .watch(lapTraceProvider((sessionKey: session.sessionKey, lap: a.lap)))
        .valueOrNull;
    final traceB = ref
        .watch(lapTraceProvider((sessionKey: session.sessionKey, lap: b.lap)))
        .valueOrNull;
    final label = _sessionLabels[session.sessionName] ?? session.sessionName;
    Color colorOf(LapDriver d) =>
        visualIdentityFor('', name: d.name, teamName: d.teamName).color;
    final colorA = colorOf(a);
    var colorB = colorOf(b);
    if (colorB == colorA) colorB = AppColors.cyan;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: RefCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('VUELTA COMPARADA', style: AppText.mono(11)),
            const SizedBox(height: 2),
            Text(widget.race.circuitName, style: AppText.syne(20)),
            Text(
              session.isPreviousYear
                  ? 'Mejor vuelta de cada uno en la $label ${session.year} '
                        '(este GP aún no tiene tiempos)'
                  : 'Mejor vuelta de cada uno en $label',
              style: AppText.body(12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            if (traceA != null && traceB != null)
              _GhostStage(
                key: ValueKey('${session.sessionKey}:$_a:$_b'),
                a: traceA,
                b: traceB,
                aLabel: a.acronym,
                bLabel: b.acronym,
                aName: a.name,
                bName: b.name,
                colorA: colorA,
                colorB: colorB,
              )
            else
              const SizedBox(
                height: 220,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _DriverPicker(
                    label: 'Piloto A',
                    drivers: session.drivers,
                    value: _a,
                    color: colorA,
                    onChanged: (i) => setState(() => _a = i),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DriverPicker(
                    label: 'Piloto B',
                    drivers: session.drivers,
                    value: _b,
                    color: colorB,
                    onChanged: (i) => setState(() => _b = i),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Posiciones reales de cada coche en su mejor vuelta. Toca el '
              'trazado para repetirla.',
              style: AppText.body(11, color: AppColors.textTertiary),
            ),
            Text(
              'Datos: OpenF1',
              style: AppText.body(11, color: AppColors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}

class _DriverPicker extends StatelessWidget {
  const _DriverPicker({
    required this.label,
    required this.drivers,
    required this.value,
    required this.color,
    required this.onChanged,
  });

  final String label;
  final List<LapDriver> drivers;
  final int value;
  final Color color;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<int>(
          key: ValueKey('$label:$value'),
          initialValue: value,
          isExpanded: true,
          style: AppText.body(14, weight: FontWeight.w700),
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            contentPadding: const EdgeInsets.fromLTRB(10, 12, 4, 12),
          ),
          selectedItemBuilder: (context) => [
            for (final d in drivers)
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      d.acronym,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(14, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
          ],
          items: [
            for (final (i, d) in drivers.indexed)
              DropdownMenuItem(
                value: i,
                child: Text(
                  '${_shortName(d.name)} · ${formatLapTime(d.lap.seconds)}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (i) {
            if (i != null) onChanged(i);
          },
        ),
        const SizedBox(height: 4),
        Text(
          formatLapTime(drivers[value].lap.seconds),
          style: AppText.mono(12),
        ),
      ],
    );
  }
}

/// Animación: el trazado se dibuja (1,2 s) y los dos coches recorren su
/// vuelta real comprimida a 9 s. Se reproduce una vez por GP y al tocar.
class _GhostStage extends StatefulWidget {
  const _GhostStage({
    super.key,
    required this.a,
    required this.b,
    required this.aLabel,
    required this.bLabel,
    required this.aName,
    required this.bName,
    required this.colorA,
    required this.colorB,
  });

  final LapTrace a, b;
  final String aLabel, bLabel, aName, bName;
  final Color colorA, colorB;

  @override
  State<_GhostStage> createState() => _GhostStageState();
}

class _GhostStageState extends State<_GhostStage>
    with SingleTickerProviderStateMixin {
  static const _intro = 1.2;
  static const _lap = 9.0;
  static final Set<String> _played = {};

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: ((_intro + _lap) * 1000).round()),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final id =
        '${widget.a.points.first.t}:${widget.a.seconds}:'
        '${widget.b.seconds}';
    if (reduce || _played.contains(id)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _played.add(id);
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _replay() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) return;
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final lead = widget.a.seconds <= widget.b.seconds ? widget.a : widget.b;
    final back = identical(lead, widget.a) ? widget.b : widget.a;
    final leadName = identical(lead, widget.a) ? widget.aName : widget.bName;
    final backName = identical(lead, widget.a) ? widget.bName : widget.aName;
    final finalGap = back.seconds - lead.seconds;
    return Semantics(
      button: true,
      label:
          'Vuelta comparada: ${_shortName(leadName)} '
          '${finalGap.toStringAsFixed(3)} segundos más rápido. Toca para repetir.',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _replay,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            const total = _intro + _lap;
            final elapsed = _controller.value * total;
            final draw = (elapsed / _intro).clamp(0.0, 1.0);
            final lapFraction = ((elapsed - _intro) / _lap).clamp(0.0, 1.0);
            final slow = math.max(widget.a.seconds, widget.b.seconds);
            final t = lapFraction * slow;
            final done = lapFraction >= 1;
            final gap = done ? finalGap : liveGap(lead, back, t);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 1.25,
                  child: CustomPaint(
                    painter: _TrackPainter(
                      outline: lead,
                      a: widget.a,
                      b: widget.b,
                      t: t,
                      draw: Curves.easeInOut.transform(draw),
                      showCars: elapsed >= _intro || done,
                      colorA: widget.colorA,
                      colorB: widget.colorB,
                      labelA: widget.aLabel,
                      labelB: widget.bLabel,
                      base: AppColors.surface3,
                      line: AppColors.textTertiary,
                      ink: AppColors.background,
                      labelStyle: AppText.mono(9, color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'VUELTA ${formatLapTime(math.min(t, slow))}',
                  style: AppText.mono(11),
                ),
                const SizedBox(height: 2),
                Text(
                  elapsed < _intro
                      ? 'Semáforo…'
                      : '${_shortName(gap >= 0 ? leadName : backName)} '
                            '+${gap.abs().toStringAsFixed(3)} s'
                            '${done ? ' · toca para repetir' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(13, weight: FontWeight.w700),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.outline,
    required this.a,
    required this.b,
    required this.t,
    required this.draw,
    required this.showCars,
    required this.colorA,
    required this.colorB,
    required this.labelA,
    required this.labelB,
    required this.base,
    required this.line,
    required this.ink,
    required this.labelStyle,
  });

  final LapTrace outline, a, b;
  final double t, draw;
  final bool showCars;
  final Color colorA, colorB, base, line, ink;
  final String labelA, labelB;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final xs = outline.points.map((p) => p.x);
    final ys = outline.points.map((p) => p.y);
    final minX = xs.reduce(math.min), maxX = xs.reduce(math.max);
    final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
    const pad = 18.0;
    final scale = math.min(
      (size.width - 2 * pad) / math.max(1, maxX - minX),
      (size.height - 2 * pad) / math.max(1, maxY - minY),
    );
    final dx = (size.width - (maxX - minX) * scale) / 2;
    final dy = (size.height - (maxY - minY) * scale) / 2;
    // OpenF1 usa y hacia arriba; la pantalla, hacia abajo.
    Offset map(double x, double y) =>
        Offset(dx + (x - minX) * scale, size.height - dy - (y - minY) * scale);

    final path = Path();
    for (final (i, p) in outline.points.indexed) {
      final o = map(p.x, p.y);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = base
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * draw),
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }

    // Línea de meta: primer punto de la vuelta de referencia.
    final start = map(outline.points.first.x, outline.points.first.y);
    canvas.drawCircle(start, 4, Paint()..color = line);

    if (!showCars) return;
    void trail(LapTrace trace, Color color) {
      final from = math.max(0.0, t - 4);
      final trailPath = Path();
      var first = true;
      for (final p in trace.points) {
        if (p.t < from || p.t > t) continue;
        final o = map(p.x, p.y);
        first ? trailPath.moveTo(o.dx, o.dy) : trailPath.lineTo(o.dx, o.dy);
        first = false;
      }
      canvas.drawPath(
        trailPath,
        Paint()
          ..color = color.withValues(alpha: .8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }

    void car(LapTrace trace, Color color, String label, {bool below = false}) {
      final (x, y) = trace.positionAt(t);
      final o = map(x, y);
      canvas.drawCircle(o, 13, Paint()..color = color.withValues(alpha: .25));
      canvas.drawCircle(o, 9, Paint()..color = color);
      canvas.drawCircle(
        o,
        9,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      final text = TextPainter(
        text: TextSpan(text: label, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      // A encima y B debajo: no se pisan cuando van rueda con rueda.
      text.paint(
        canvas,
        o + Offset(-text.width / 2, below ? 13 : -13 - text.height),
      );
    }

    trail(b, colorB);
    trail(a, colorA);
    car(b, colorB, labelB, below: true);
    car(a, colorA, labelA);
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.t != t ||
      old.draw != draw ||
      old.showCars != showCars ||
      old.colorA != colorA ||
      old.colorB != colorB;
}
