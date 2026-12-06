import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sources/openf1_api.dart';
import '../domain/models/race.dart';
import 'fantasy_standings_provider.dart';
import 'providers.dart';
import 'selected_gp.dart';
import 'local_diagnostics.dart';

/// Datos del fin de semana en curso (o del finde de un GP pasado) desde
/// OpenF1, agregados por sesión (docs/plans/PLAN_PREDICCION_SESIONES.md).
/// Es lo que hace que la predicción mejore por etapas: pre-finde -> con FP1
/// -> con FP1+FP2 -> con FP1+FP2+FP3. Se detiene antes de clasificación.
class WeekendData {
  const WeekendData({
    this.sessions = const <String>{},
    this.byDriverId = const {},
    this.insights = const {},
    this.coverage = const {},
    this.updatedAt,
    this.error,
  });

  /// Sesiones terminadas con datos: subconjunto de {fp1, fp2, fp3}.
  final Set<String> sessions;

  /// driverId -> { 'onelap:fp1': gap%, 'pace:fp1': gap%, ... }.
  /// Gap % contra el mejor de cada sesión (0 = el más rápido).
  final Map<String, Map<String, double>> byDriverId;

  final Map<String, DriverWeekendInsight> insights;
  final Map<String, WeekendSessionCoverage> coverage;
  final DateTime? updatedAt;

  /// An unavailable session never invalidates the other usable sessions.
  final String? error;

  bool get isEmpty => sessions.isEmpty;

  /// Etiqueta de etapa para la UI.
  String get stageLabel {
    if (sessions.isEmpty) return 'PRE-FINDE';
    const order = ['fp1', 'fp2', 'fp3'];
    const labels = {'fp1': 'FP1', 'fp2': 'FP2', 'fp3': 'FP3'};
    final present = order
        .where(sessions.contains)
        .map((s) => labels[s]!)
        .toList();
    return 'CON ${present.join('+')}';
  }
}

class WeekendSessionCoverage {
  const WeekendSessionCoverage({
    required this.sessionId,
    required this.expectedDrivers,
    required this.mappedDrivers,
    required this.source,
    this.retained = false,
    this.updatedAt,
  });
  final int sessionId;
  final int expectedDrivers;
  final int mappedDrivers;

  /// laps, session_result, or unavailable.
  final String source;
  final bool retained;
  final DateTime? updatedAt;
}

final _lastWeekendDataProvider = Provider((ref) => <String, WeekendData>{});

/// Keep a whole session together: gaps from different downloads must not be
/// mixed because each download can have a different fastest reference driver.
WeekendData retainUnavailableWeekendSessions(
  WeekendData? previous,
  WeekendData current,
) {
  if (previous == null) return current;
  final retained = previous.sessions.difference(current.sessions);
  if (retained.isEmpty) return current;
  final byDriver = {
    for (final entry in current.byDriverId.entries) entry.key: {...entry.value},
  };
  for (final driver in previous.byDriverId.entries) {
    for (final value in driver.value.entries) {
      if (retained.contains(value.key.split(':').last)) {
        byDriver.putIfAbsent(driver.key, () => <String, double>{})[value.key] =
            value.value;
      }
    }
  }
  final coverage = {...current.coverage};
  for (final key in retained) {
    final old = previous.coverage[key];
    if (old != null) {
      coverage[key] = WeekendSessionCoverage(
        sessionId: old.sessionId,
        expectedDrivers: old.expectedDrivers,
        mappedDrivers: old.mappedDrivers,
        source: old.source,
        updatedAt: old.updatedAt,
        retained: true,
      );
    }
  }
  return WeekendData(
    sessions: {...current.sessions, ...retained},
    byDriverId: byDriver,
    coverage: coverage,
    updatedAt: current.updatedAt,
    insights: {...previous.insights, ...current.insights},
    error: [
      if (current.error != null) current.error!,
      'Se conservan ${retained.map((key) => key.toUpperCase()).join(', ')} de la última descarga válida.',
    ].join(' '),
  );
}

/// Shared by manual refresh controls; invalidating only the provider leaves
/// the HTTP client's cached partial response intact.
void refreshWeekendData(WidgetRef ref) {
  ref.read(openF1ApiProvider).clearCache();
  ref.invalidate(weekendDataProvider);
}

class DriverWeekendInsight {
  const DriverWeekendInsight({
    required this.driverId,
    required this.sessionCount,
    required this.totalLaps,
    required this.oneLapGapPercent,
    required this.paceGapPercent,
    required this.longRunSpreadPercent,
  });

  final String driverId;
  final int sessionCount;
  final int totalLaps;
  final double oneLapGapPercent;
  final double paceGapPercent;
  final double longRunSpreadPercent;
}

/// Nombres de país Jolpica -> OpenF1 cuando difieren.
const _countryNameMap = {
  'UK': 'United Kingdom',
  'USA': 'United States',
  'United States': 'United States',
  'UAE': 'United Arab Emirates',
};

String? _sessionKeyOf(String sessionName) {
  switch (sessionName) {
    case 'Practice 1':
      return 'fp1';
    case 'Practice 2':
      return 'fp2';
    case 'Practice 3':
      return 'fp3';
    default:
      return null; // Quali / SQ / Race / Sprint no alimentan la predicción.
  }
}

String _normalize(String text) {
  const accents = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const plain = 'aaaaaeeeeiiiiooooouuuunc';
  var out = text.toLowerCase().trim();
  for (var i = 0; i < accents.length; i++) {
    out = out.replaceAll(accents[i], plain[i]);
  }
  return out;
}

/// Agregados del finde para el GP seleccionado. Se cachea en memoria y se
/// refresca con el pull-to-refresh de Pulso (invalidate).
final weekendDataProvider = FutureProvider<WeekendData>((ref) async {
  final race = await ref.watch(selectedRaceProvider.future);
  if (race == null) return const WeekendData();

  // Solo tiene sentido si el finde ya empezó (o el GP es pasado): las
  // sesiones existen desde ~2 días antes de la carrera.
  final now = DateTime.now();
  if (race.date.subtract(const Duration(days: 3)).isAfter(now)) {
    return const WeekendData();
  }

  // La respuesta puede llegar antes de que termine una sesión o antes de que
  // OpenF1 publique sus vueltas. No conservarla durante todo el fin de semana.
  if (now.isBefore(race.date.add(const Duration(hours: 4)))) {
    final retry = Timer(const Duration(minutes: 5), ref.invalidateSelf);
    ref.onDispose(retry.cancel);
  }

  final api = ref.watch(openF1ApiProvider);
  final cache = ref.watch(_lastWeekendDataProvider);
  final cacheKey = '${race.season}:${race.round}';
  try {
    final catalog = await ref.watch(fantasyAssetNameProvider.future);
    final downloaded = await loadWeekendData(
      api: api,
      race: race,
      now: now,
      catalog: catalog,
    );
    final data = retainUnavailableWeekendSessions(cache[cacheKey], downloaded);
    if (!data.isEmpty) {
      cache[cacheKey] = data;
      if (cache.length > 8) cache.remove(cache.keys.first);
    }
    unawaited(
      ref
          .read(localDiagnosticsProvider)
          .recordDataStatus('openf1', {
            'season': race.season,
            'round': race.round,
            'sessions': data.sessions.length,
            'drivers': data.byDriverId.length,
            'partial': data.error == null ? 0 : 1,
          })
          .catchError((Object _) {}),
    );
    return data;
  } catch (e) {
    return retainUnavailableWeekendSessions(
      cache[cacheKey],
      WeekendData(
        error:
            'OpenF1 no pudo preparar la predicción para ${race.raceName}: '
            '${_describeOpenF1Error(e)}. Predicción en modo pre-finde.',
      ),
    );
  }
});

/// Separa la descarga de OpenF1 del provider para probar selección de sesión,
/// correspondencia de pilotos y degradación cuando falla una sesión.
Future<WeekendData> loadWeekendData({
  required OpenF1Api api,
  required Race race,
  required DateTime now,
  required Map<String, FantasyAssetInfo> catalog,
}) async {
  final countryName = _countryNameMap[race.country] ?? race.country;
  late final List<Map<String, dynamic>> sessions;
  try {
    sessions = await api.getSessions(
      year: race.season,
      countryName: countryName,
    );
  } catch (error) {
    return WeekendData(
      error:
          'OpenF1 no pudo cargar el catálogo de sesiones para '
          '${race.raceName} (${race.country}): '
          '${_describeOpenF1Error(error)}. Predicción en modo pre-finde.',
    );
  }

  // Filtrar al meeting correcto por fecha (España tiene 2 GPs en 2026) y
  // quedarnos con las sesiones terminadas que alimentan la predicción.
  final windowStart = race.date.subtract(const Duration(days: 5));
  final completed = <String, int>{}; // sessionKey lógico -> session_key OpenF1
  for (final s in sessions) {
    final key = _sessionKeyOf(s['session_name']?.toString() ?? '');
    if (key == null) continue;
    final start = DateTime.tryParse(s['date_start']?.toString() ?? '');
    final end = DateTime.tryParse(s['date_end']?.toString() ?? '');
    if (start == null || end == null) continue;
    if (start.isBefore(windowStart) || start.isAfter(race.date)) continue;
    if (end.isAfter(now)) continue; // aún no terminada
    final sessionId = int.tryParse('${s['session_key']}');
    if (sessionId != null) completed[key] = sessionId;
  }
  if (completed.isEmpty) return const WeekendData();

  // Mapa dorsal -> driverId usando los nombres del catálogo.
  final driverNames = <String, String>{
    for (final e in catalog.entries)
      if (e.value.kind == FantasyAssetKind.driver)
        e.key: _normalize(e.value.name),
  };
  final driverLookupErrors = <String>[];
  Future<({Map<String, String> ids, int expected, List<String> outside})>
  driversFor(String key, int sessionId) async {
    List<Map<String, dynamic>> openF1Drivers = const [];
    try {
      openF1Drivers = await api.getSessionDrivers(sessionId);
    } catch (error) {
      // A practice reserve driver must never be mapped using another session.
      driverLookupErrors.add(
        '${key.toUpperCase()} (${_describeOpenF1Error(error)})',
      );
    }
    final numberToDriverId = <String, String>{};
    final outside = <String>[];
    for (final d in openF1Drivers) {
      final number = d['driver_number']?.toString();
      final lastName = _normalize(d['last_name']?.toString() ?? '');
      final fullName = _normalize(d['full_name']?.toString() ?? '');
      if (number == null || lastName.isEmpty) continue;
      for (final entry in driverNames.entries) {
        if (_matchesDriverName(entry.value, lastName, fullName)) {
          numberToDriverId[number] = entry.key;
          break;
        }
      }
      if (!numberToDriverId.containsKey(number)) {
        final team = d['team_name']?.toString();
        outside.add(
          '${d['last_name'] ?? '#$number'}'
          '${team == null || team.isEmpty ? '' : ' ($team)'}',
        );
      }
    }
    return (
      ids: numberToDriverId,
      expected: openF1Drivers.length,
      outside: outside,
    );
  }

  // Descargar vueltas de cada sesión terminada y convertir a gaps %.
  final byDriverId = <String, Map<String, double>>{};
  final insightBuilders = <String, _InsightBuilder>{};
  final withData = <String>{};
  final failedSessions = <String>[];
  final emptySessions = <String>[];
  final partialSessions = <String>[];
  var hasAggregates = false;
  var hasMappedDrivers = false;
  final coverage = <String, WeekendSessionCoverage>{};
  final coverageWarnings = <String>[];
  var numberToDriverId = <String, String>{};

  Future<bool> useSessionResults(String key, int sessionKey) async {
    try {
      final results = await api.getSessionResults(sessionKey);
      final timed = <String, double>{};
      for (final row in results) {
        final number = row['driver_number']?.toString();
        final duration = row['duration'];
        if (number != null &&
            duration is num &&
            duration.isFinite &&
            duration > 0) {
          timed[number] = duration.toDouble();
        }
      }
      if (timed.isEmpty) return false;
      final best = timed.values.reduce((a, b) => a < b ? a : b);
      var mapped = false;
      for (final entry in timed.entries) {
        final driverId = numberToDriverId[entry.key];
        if (driverId == null) continue;
        final values = byDriverId.putIfAbsent(
          driverId,
          () => <String, double>{},
        );
        values['onelap:$key'] = (entry.value - best) / best * 100;
        mapped = true;
      }
      if (!mapped) return false;
      hasAggregates = true;
      hasMappedDrivers = true;
      withData.add(key);
      partialSessions.add(key.toUpperCase());
      final previous = coverage[key]!;
      coverage[key] = WeekendSessionCoverage(
        sessionId: sessionKey,
        expectedDrivers: previous.expectedDrivers > timed.length
            ? previous.expectedDrivers
            : timed.length,
        mappedDrivers: timed.keys.where(numberToDriverId.containsKey).length,
        source: 'session_result',
        updatedAt: now,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  for (final entry in completed.entries) {
    final drivers = await driversFor(entry.key, entry.value);
    numberToDriverId = drivers.ids;
    coverage[entry.key] = WeekendSessionCoverage(
      sessionId: entry.value,
      expectedDrivers: drivers.expected,
      mappedDrivers: 0,
      source: 'unavailable',
      updatedAt: now,
    );
    if (drivers.outside.isNotEmpty) {
      // Pilotos que no están en el Fantasy: en libres suelen ser reservas o
      // novatos que ocupan el coche de un titular. No falta ningún dato.
      final n = drivers.outside.length;
      coverageWarnings.add(
        '${entry.key.toUpperCase()}: ${drivers.outside.join(', ')} '
        '${n == 1 ? 'no está' : 'no están'} en el Fantasy: '
        '${n == 1 ? 'ocupó el coche de un titular' : 'ocuparon el coche de titulares'}, '
        'que no tienen tiempos en esta sesión',
      );
    } else if (drivers.ids.length < drivers.expected) {
      coverageWarnings.add(
        '${entry.key.toUpperCase()}: ${drivers.ids.length}/${drivers.expected} pilotos asociados al catálogo',
      );
    }
    List<Map<String, dynamic>> laps;
    try {
      laps = await api.getLaps(entry.value);
    } catch (error) {
      // Una respuesta ausente para FP2/FP3 no invalida vueltas ya recibidas
      // en FP1. Se conserva la etapa parcial y se indica el dato faltante.
      if (!await useSessionResults(entry.key, entry.value)) {
        failedSessions.add(_sessionFailureLabel(entry.key, error));
      }
      continue;
    }
    final aggregates = api.aggregateStints(
      laps: laps,
      season: race.season,
      round: race.round,
      sessionKey: entry.key,
    );
    if (aggregates.isEmpty) {
      if (!await useSessionResults(entry.key, entry.value)) {
        emptySessions.add(entry.key.toUpperCase());
      }
      continue;
    }
    hasAggregates = true;

    double bestLap = double.infinity;
    double bestPace = double.infinity;
    for (final a in aggregates.values) {
      if (a.bestLapMs < bestLap) bestLap = a.bestLapMs;
      if (a.top2StintsAvgMs < bestPace) bestPace = a.top2StintsAvgMs;
    }
    if (bestLap <= 0 || bestLap.isInfinite) continue;
    aggregates.forEach((driverNumber, a) {
      final driverId = numberToDriverId[driverNumber];
      if (driverId == null) return;
      hasMappedDrivers = true;
      final map = byDriverId.putIfAbsent(driverId, () => <String, double>{});
      map['onelap:${entry.key}'] = (a.bestLapMs - bestLap) / bestLap * 100.0;
      map['pace:${entry.key}'] =
          (a.top2StintsAvgMs - bestPace) / bestPace * 100.0;
      final insight = insightBuilders.putIfAbsent(
        driverId,
        () => _InsightBuilder(driverId),
      );
      insight.sessionCount++;
      insight.totalLaps += a.lapCount;
      insight.oneLapGapPercent = map['onelap:${entry.key}']!;
      insight.paceGapPercent = map['pace:${entry.key}']!;
      insight.spreads.add(
        (a.top2StintsAvgMs - a.bestLapMs) / a.bestLapMs * 100,
      );
    });
    if (aggregates.keys.any(numberToDriverId.containsKey)) {
      withData.add(entry.key);
      final mapped = aggregates.keys.where(numberToDriverId.containsKey).length;
      coverage[entry.key] = WeekendSessionCoverage(
        sessionId: entry.value,
        expectedDrivers: drivers.expected > aggregates.length
            ? drivers.expected
            : aggregates.length,
        mappedDrivers: mapped,
        source: 'laps',
        updatedAt: now,
      );
      if (mapped < drivers.ids.length) {
        coverageWarnings.add(
          '${entry.key.toUpperCase()}: vueltas disponibles de $mapped/${drivers.ids.length} pilotos del catálogo',
        );
      }
      final unmatched = aggregates.keys
          .where((number) => !numberToDriverId.containsKey(number))
          .length;
      if (unmatched > drivers.outside.length) {
        coverageWarnings.add(
          '${entry.key.toUpperCase()}: $unmatched pilotos con vueltas sin correspondencia en el catálogo',
        );
      }
    }
  }

  return WeekendData(
    sessions: withData,
    byDriverId: byDriverId,
    coverage: coverage,
    updatedAt: now,
    error: hasAggregates && !hasMappedDrivers
        ? 'OpenF1 no pudo asociar las vueltas de ${race.raceName} '
              'a los pilotos del catálogo'
              '${driverLookupErrors.isEmpty ? '.' : ': ${driverLookupErrors.join(', ')}.'}'
        : (failedSessions.isEmpty &&
                  emptySessions.isEmpty &&
                  partialSessions.isEmpty &&
                  coverageWarnings.isEmpty
              ? null
              : [
                  if (failedSessions.isNotEmpty || emptySessions.isNotEmpty)
                    'OpenF1 no devolvió datos de '
                        '${[...failedSessions, ...emptySessions].join(', ')} '
                        'para ${race.raceName}; se usan las sesiones disponibles.',
                  if (partialSessions.isNotEmpty)
                    '${partialSessions.join(', ')}: se usa la mejor vuelta publicada; '
                        'las vueltas detalladas y el ritmo de tandas aún no están disponibles.',
                  ...coverageWarnings,
                ].join(' ')),
    insights: {
      for (final entry in insightBuilders.entries)
        entry.key: entry.value.build(),
    },
  );
}

String _sessionFailureLabel(String sessionKey, Object error) =>
    '${sessionKey.toUpperCase()} (${_describeOpenF1Error(error)})';

String _describeOpenF1Error(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    final path = error.requestOptions.uri.path;
    if (status != null) return 'HTTP $status en $path';
    final message = error.message;
    if (message != null && message.isNotEmpty) return message;
    return error.type.name;
  }
  return error.toString().split('\n').first;
}

bool _matchesDriverName(String catalogName, String lastName, String fullName) {
  if (catalogName == fullName) return true;
  final catalogTokens = catalogName.split(RegExp(r'[^a-z0-9]+'))
    ..removeWhere((token) => token.isEmpty);
  final surnameTokens = lastName.split(RegExp(r'[^a-z0-9]+'))
    ..removeWhere((token) => token.isEmpty);
  if (surnameTokens.isEmpty || surnameTokens.length > catalogTokens.length) {
    return false;
  }
  final suffix = catalogTokens.sublist(
    catalogTokens.length - surnameTokens.length,
  );
  return List.generate(
    surnameTokens.length,
    (i) => suffix[i] == surnameTokens[i],
  ).every((matches) => matches);
}

class _InsightBuilder {
  _InsightBuilder(this.driverId);

  final String driverId;
  int sessionCount = 0;
  int totalLaps = 0;
  double oneLapGapPercent = 0;
  double paceGapPercent = 0;
  final List<double> spreads = [];

  DriverWeekendInsight build() => DriverWeekendInsight(
    driverId: driverId,
    sessionCount: sessionCount,
    totalLaps: totalLaps,
    oneLapGapPercent: oneLapGapPercent,
    paceGapPercent: paceGapPercent,
    longRunSpreadPercent: spreads.isEmpty
        ? 0
        : spreads.reduce((a, b) => a + b) / spreads.length,
  );
}
