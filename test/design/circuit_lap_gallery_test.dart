import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/circuit_lap_provider.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';
import 'package:gp_fantasy_advisor/domain/lap_ghosts.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';
import 'package:gp_fantasy_advisor/ui/widgets/circuit_lap_card.dart';

import 'gallery_support.dart';

final _start = DateTime.utc(2025, 9, 6, 15);

/// Circuito inventado (no es un trazado real) para la galería. Con
/// `POLEWISE_LAP_FIXTURE=<json>` se usa en su lugar una descarga real de
/// OpenF1 (`{laps: [{lap, location}], drivers: [...]}`), que no se guarda en
/// el repositorio.
List<Map<String, dynamic>> _syntheticLap(double seconds, double wobble) => [
  for (var i = 0; i <= (seconds * 4).round(); i++)
    () {
      final t = i / 4;
      final a = 2 * math.pi * t / seconds;
      final r = 1000 * (1 + .28 * math.cos(3 * a) + .1 * math.sin(5 * a));
      return {
        'date': _start
            .add(Duration(microseconds: (t * 1e6).round()))
            .toIso8601String(),
        'x': r * math.cos(a) * 1.5 + wobble * math.sin(9 * a),
        'y': r * math.sin(a),
      };
    }(),
];

({CircuitLapSession session, Map<int, LapTrace> traces}) _data() {
  final fixture = Platform.environment['POLEWISE_LAP_FIXTURE'];
  if (fixture != null && fixture.isNotEmpty) {
    final json = jsonDecode(File(fixture).readAsStringSync()) as Map;
    final drivers = {
      for (final d in (json['drivers'] as List).cast<Map>())
        d['driver_number'] as int: d,
    };
    final laps = <LapDriver>[];
    final traces = <int, LapTrace>{};
    for (final entry in (json['laps'] as List).cast<Map>()) {
      final raw = Map<String, dynamic>.from(entry['lap'] as Map);
      final lap = bestLapsBySpeed([raw]).single;
      final d = drivers[lap.driverNumber]!;
      laps.add(
        LapDriver(
          lap: lap,
          name: '${d['full_name']}',
          acronym: '${d['name_acronym']}',
          teamName: '${d['team_name']}',
        ),
      );
      traces[lap.driverNumber] = LapTrace.fromLocation(
        (entry['location'] as List).cast<Map<String, dynamic>>(),
        lapStart: lap.start,
        lapSeconds: lap.seconds,
      )!;
    }
    laps.sort((a, b) => a.lap.seconds.compareTo(b.lap.seconds));
    return (
      session: CircuitLapSession(
        sessionKey: 1,
        sessionName: 'Qualifying',
        year: 2025,
        isPreviousYear: true,
        drivers: laps,
      ),
      traces: traces,
    );
  }
  BestLap lap(int n, double s) =>
      BestLap(driverNumber: n, lapNumber: 1, start: _start, seconds: s);
  final ver = lap(1, 78.792), nor = lap(4, 79.215);
  return (
    session: CircuitLapSession(
      sessionKey: 1,
      sessionName: 'Qualifying',
      year: 2026,
      isPreviousYear: false,
      drivers: [
        LapDriver(
          lap: ver,
          name: 'Max Verstappen',
          acronym: 'VER',
          teamName: 'Red Bull Racing',
        ),
        LapDriver(
          lap: nor,
          name: 'Lando Norris',
          acronym: 'NOR',
          teamName: 'McLaren',
        ),
      ],
    ),
    traces: {
      1: LapTrace.fromLocation(
        _syntheticLap(78.792, 0),
        lapStart: _start,
        lapSeconds: 78.792,
      )!,
      4: LapTrace.fromLocation(
        _syntheticLap(79.215, 12),
        lapStart: _start,
        lapSeconds: 79.215,
      )!,
    },
  );
}

void main() {
  setUpAll(loadBundledDesignFonts);

  testWidgets('Resumen: vuelta comparada sobre el trazado', (tester) async {
    AppColors.brightness = Brightness.dark;
    setGalleryViewport(tester, size: const Size(360, 640));
    final race = Race(
      season: 2026,
      round: 16,
      raceName: 'Italian Grand Prix',
      circuitId: 'monza',
      circuitName: (Platform.environment['POLEWISE_LAP_FIXTURE'] ?? '').isEmpty
          ? 'Circuito de prueba'
          : 'Autodromo Nazionale Monza',
      country: 'Italy',
      date: DateTime.utc(2026, 9, 6, 13),
    );
    final data = _data();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          circuitLapSessionProvider(
            race,
          ).overrideWith((ref) async => data.session),
          lapTraceProvider.overrideWith(
            (ref, request) async => data.traces[request.lap.driverNumber],
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: RepaintBoundary(
            key: const Key('review-capture'),
            child: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [CircuitLapCard(race: race)],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    // Mitad de la vuelta: 1,2 s de trazado + 4,5 s de los 9 s de vuelta.
    await tester.pump(const Duration(milliseconds: 5700));
    expect(find.textContaining('+'), findsWidgets);
    await captureReviewImage(tester, 'home-05-lap-ghosts-mid-dark-360.png');
    await tester.pumpAndSettle();
    expect(find.textContaining('toca para repetir'), findsOneWidget);
    await captureReviewImage(tester, 'home-06-lap-ghosts-end-dark-360.png');
    expect(tester.takeException(), isNull);
  });
}
