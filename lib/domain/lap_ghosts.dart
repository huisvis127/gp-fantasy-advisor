import 'dart:math' as math;

/// Vuelta comparada de dos pilotos sobre el trazado real (Polewise Moto 88,
/// Resumen). A diferencia de Moto, que reparte el tiempo por la curvatura de
/// un trazado dibujado, aquí cada punto es una posición real de OpenF1
/// `location` con su instante dentro de la vuelta.

/// Mejor vuelta válida de un piloto en una sesión.
class BestLap {
  const BestLap({
    required this.driverNumber,
    required this.lapNumber,
    required this.start,
    required this.seconds,
  });

  final int driverNumber;
  final int lapNumber;
  final DateTime start;
  final double seconds;
}

/// Mejor vuelta de cada piloto, de la más rápida a la más lenta. Se ignoran
/// vueltas de salida de boxes, sin hora de inicio o con duraciones absurdas.
List<BestLap> bestLapsBySpeed(List<Map<String, dynamic>> laps) {
  final best = <int, BestLap>{};
  for (final lap in laps) {
    final driver = _int(lap['driver_number']);
    final seconds = _double(lap['lap_duration']);
    final start = DateTime.tryParse('${lap['date_start'] ?? ''}');
    final number = _int(lap['lap_number']);
    if (driver == null || seconds == null || start == null || number == null) {
      continue;
    }
    if (lap['is_pit_out_lap'] == true) continue;
    if (seconds < 50 || seconds > 200) continue;
    final current = best[driver];
    if (current == null || seconds < current.seconds) {
      best[driver] = BestLap(
        driverNumber: driver,
        lapNumber: number,
        start: start.toUtc(),
        seconds: seconds,
      );
    }
  }
  return best.values.toList()..sort((a, b) {
    final bySpeed = a.seconds.compareTo(b.seconds);
    return bySpeed != 0 ? bySpeed : a.driverNumber.compareTo(b.driverNumber);
  });
}

class TracePoint {
  const TracePoint(this.x, this.y, this.t);

  final double x;
  final double y;

  /// Segundos desde el inicio de la vuelta.
  final double t;
}

/// Recorrido de una vuelta: puntos ordenados por tiempo, con la distancia
/// acumulada para saber qué fracción de vuelta lleva el coche.
class LapTrace {
  LapTrace._(this.points, this.seconds, this._distance);

  final List<TracePoint> points;
  final double seconds;
  final List<double> _distance;

  double get length => _distance.last;

  /// Null si no hay suficientes puntos para dibujar una vuelta.
  static LapTrace? fromLocation(
    List<Map<String, dynamic>> rows, {
    required DateTime lapStart,
    required double lapSeconds,
  }) {
    final start = lapStart.toUtc();
    final points = <TracePoint>[];
    for (final row in rows) {
      final date = DateTime.tryParse('${row['date'] ?? ''}');
      final x = _double(row['x']);
      final y = _double(row['y']);
      if (date == null || x == null || y == null) continue;
      // OpenF1 manda (0, 0) cuando el coche no tiene posición.
      if (x == 0 && y == 0) continue;
      final t = date.toUtc().difference(start).inMicroseconds / 1e6;
      if (t < -0.5 || t > lapSeconds + 0.5) continue;
      points.add(TracePoint(x, y, t.clamp(0, lapSeconds).toDouble()));
    }
    points.sort((a, b) => a.t.compareTo(b.t));
    if (points.length < 20) return null;
    final distance = <double>[0];
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      distance.add(
        distance.last +
            math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2)),
      );
    }
    if (distance.last <= 0) return null;
    return LapTrace._(List.unmodifiable(points), lapSeconds, distance);
  }

  int _segmentAt(double t) {
    var lo = 0, hi = points.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (points[mid].t <= t) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  /// Posición interpolada en el instante [t] de la vuelta.
  (double, double) positionAt(double t) {
    if (t <= points.first.t) return (points.first.x, points.first.y);
    if (t >= points.last.t) return (points.last.x, points.last.y);
    final i = _segmentAt(t);
    final a = points[i], b = points[i + 1];
    final f = b.t == a.t ? 0.0 : (t - a.t) / (b.t - a.t);
    return (a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f);
  }

  /// Fracción de vuelta recorrida (0..1) en el instante [t].
  double progressAt(double t) {
    if (t <= points.first.t) return 0;
    if (t >= points.last.t) return 1;
    final i = _segmentAt(t);
    final a = points[i], b = points[i + 1];
    final f = b.t == a.t ? 0.0 : (t - a.t) / (b.t - a.t);
    return (_distance[i] + (_distance[i + 1] - _distance[i]) * f) / length;
  }

  /// Instante en que el coche alcanza la fracción [progress] de su vuelta.
  double timeAtProgress(double progress) {
    final target = progress.clamp(0.0, 1.0) * length;
    var lo = 0, hi = _distance.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (_distance[mid] <= target) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    if (lo >= points.length - 1) return points.last.t;
    final span = _distance[lo + 1] - _distance[lo];
    final f = span == 0 ? 0.0 : (target - _distance[lo]) / span;
    return points[lo].t + (points[lo + 1].t - points[lo].t) * f;
  }
}

/// Diferencia en segundos del coche de detrás respecto al de delante en el
/// instante [t]: cuánto tarda [back] en llegar al punto de la vuelta en el
/// que está [lead]. Al final de la vuelta coincide con la diferencia real.
double liveGap(LapTrace lead, LapTrace back, double t) {
  if (t >= lead.seconds) return back.seconds - lead.seconds;
  final progress = lead.progressAt(t);
  return back.timeAtProgress(progress) - t;
}

String formatLapTime(double seconds) {
  final minutes = seconds ~/ 60;
  final rest = seconds - minutes * 60;
  return '$minutes:${rest.toStringAsFixed(3).padLeft(6, '0')}';
}

int? _int(Object? value) =>
    value is num ? value.toInt() : int.tryParse('${value ?? ''}');

double? _double(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('${value ?? ''}');
