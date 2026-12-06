import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../domain/models/constructor_team.dart';
import '../../domain/models/circuit_race_summary.dart';
import '../../domain/models/driver.dart';
import '../../domain/models/qualifying_result.dart';
import '../../domain/models/race.dart';
import '../../domain/models/race_result.dart';

/// Cliente de Jolpica-F1 (sucesor de Ergast). Resultados históricos,
/// clasificaciones y calendario. Sin autenticación. Respetar rate limit
/// (~500 req/hora sin key): agrupar peticiones y dejar que
/// `DataRepository` cachee agresivamente (sección 3 del plan).
class JolpicaApi {
  JolpicaApi(
    this._dio, {
    required String baseUrl,
    Duration minimumRequestGap = const Duration(milliseconds: 500),
    Duration responseCacheTtl = const Duration(minutes: 10),
    DateTime Function()? now,
    Future<void> Function(Duration)? wait,
  }) : _baseUrl = baseUrl,
       _minimumRequestGap = minimumRequestGap,
       _responseCacheTtl = responseCacheTtl,
       _now = now ?? DateTime.now,
       _wait = wait ?? Future<void>.delayed;

  final Dio _dio;
  final String _baseUrl;
  final Duration _minimumRequestGap;

  /// Jolpica permite ~500 peticiones por hora y marca sus respuestas con
  /// `max-age=600`. La sincronización, Campeonato y Grandes Premios piden las
  /// mismas páginas (calendario, resultados): se reutilizan 10 minutos.
  final Duration _responseCacheTtl;
  final Map<String, ({DateTime at, Response<Map<String, dynamic>> response})>
  _responseCache = {};
  final DateTime Function() _now;
  final Future<void> Function(Duration) _wait;
  Future<void> _requestTail = Future.value();
  DateTime? _lastRequest;
  DateTime? _cooldownUntil;

  Future<Response<Map<String, dynamic>>> _get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final cacheKey = queryParameters == null || queryParameters.isEmpty
        ? path
        : '$path|${(queryParameters.entries.map((e) => '${e.key}=${e.value}').toList()..sort()).join('&')}';
    Response<Map<String, dynamic>>? cached() {
      final hit = _responseCache[cacheKey];
      if (hit == null || _responseCacheTtl <= Duration.zero) return null;
      final age = _now().difference(hit.at);
      return age.isNegative || age >= _responseCacheTtl ? null : hit.response;
    }

    final early = cached();
    if (early != null) return early;
    final previous = _requestTail;
    final completed = Completer<void>();
    _requestTail = completed.future;
    await previous;
    try {
      // Otra pantalla pudo descargar la misma página mientras se esperaba.
      final queued = cached();
      if (queued != null) return queued;
      for (var attempt = 0; attempt < 3; attempt++) {
        final cooldown = _cooldownUntil;
        if (cooldown != null && _now().isBefore(cooldown)) {
          throw StateError(
            'Jolpica: espera del servidor hasta ${cooldown.toUtc().toIso8601String()}',
          );
        }
        final last = _lastRequest;
        if (last != null) {
          final gap = _minimumRequestGap - _now().difference(last);
          if (gap > Duration.zero) await _wait(gap);
        }
        _lastRequest = _now();
        try {
          final response = await _dio.get<Map<String, dynamic>>(
            path,
            queryParameters: queryParameters,
          );
          _responseCache[cacheKey] = (at: _now(), response: response);
          return response;
        } on DioException catch (error) {
          if (error.response?.statusCode != 429) rethrow;
          final header = error.response?.headers.value('retry-after');
          final seconds = int.tryParse(header ?? '');
          var delay = Duration(seconds: 2 * (attempt + 1));
          if (seconds != null) {
            delay = Duration(seconds: seconds < 1 ? 1 : seconds);
          } else if (header != null) {
            try {
              final remaining = HttpDate.parse(
                header,
              ).difference(_now().toUtc());
              if (remaining > Duration.zero) delay = remaining;
            } on FormatException {
              /* Use the bounded retry delay. */
            }
          }
          if (delay > const Duration(seconds: 30) || attempt == 2) {
            _cooldownUntil = _now().add(delay);
            rethrow;
          }
          await _wait(delay);
        }
      }
      throw StateError('Jolpica no pudo completar la petición');
    } finally {
      completed.complete();
    }
  }

  Future<List<Race>> getSeasonCalendar(int season) async {
    final races = await _getRows(
      '$season.json',
      table: 'RaceTable',
      collection: 'Races',
    );
    return races.map((r) => Race.fromJolpica(r)).toList();
  }

  Future<List<RaceResult>> getRaceResults(int season, int round) async {
    final response = await _get('$_baseUrl/$season/$round/results.json');
    final raceTable = _mrData(response)['RaceTable']['Races'] as List<dynamic>;
    if (raceTable.isEmpty) return [];
    final resultsJson =
        (raceTable.first as Map<String, dynamic>)['Results']
            as List<dynamic>? ??
        const [];
    return resultsJson
        .map(
          (r) =>
              RaceResult.fromJolpica(r as Map<String, dynamic>, season, round),
        )
        .toList();
  }

  /// Official race points in every completed sprint of a season.
  Future<List<RaceResult>> getSeasonSprintResults(int season) async {
    final races = await _getRows(
      '$season/sprint.json',
      table: 'RaceTable',
      collection: 'Races',
      nestedResults: 'SprintResults',
    );
    final result = <RaceResult>[];
    for (final raceRaw in races) {
      final race = raceRaw;
      final round = int.parse(race['round'].toString());
      final rows = (race['SprintResults'] as List<dynamic>?) ?? const [];
      result.addAll(
        rows.map(
          (row) => RaceResult.fromJolpica(
            row as Map<String, dynamic>,
            season,
            round,
          ),
        ),
      );
    }
    return result;
  }

  /// Winners at the selected circuit, newest first. Jolpica's position-1
  /// filter keeps this response small while retaining the real race record.
  Future<List<CircuitRaceSummary>> getCircuitWinners(String circuitId) async {
    final races = await _getRows(
      'circuits/$circuitId/results/1.json',
      table: 'RaceTable',
      collection: 'Races',
      nestedResults: 'Results',
    );
    final winners = <CircuitRaceSummary>[];
    for (final raceRaw in races) {
      final race = raceRaw;
      final results = (race['Results'] as List<dynamic>?) ?? const [];
      if (results.isEmpty) continue;
      final winner = results.first as Map<String, dynamic>;
      final driver = winner['Driver'] as Map<String, dynamic>;
      final constructor = winner['Constructor'] as Map<String, dynamic>;
      winners.add(
        CircuitRaceSummary(
          season: int.parse(race['season'].toString()),
          round: int.parse(race['round'].toString()),
          raceName: race['raceName'] as String,
          date: DateTime.parse(race['date'] as String),
          driverId: driver['driverId'] as String,
          constructorId: constructor['constructorId'] as String,
        ),
      );
    }
    winners.sort((a, b) => b.date.compareTo(a.date));
    return winners;
  }

  /// The API caps each response at 100 results, even when asked for 2000.
  /// A race can be split across pages; offsets count result rows, not races.
  Future<List<RaceResult>> getSeasonResults(int season) async {
    final races = await _getRows(
      '$season/results.json',
      table: 'RaceTable',
      collection: 'Races',
      nestedResults: 'Results',
    );
    final result = <RaceResult>[];
    for (final raceRaw in races) {
      final race = raceRaw;
      final round = int.parse(race['round'].toString());
      final rows = (race['Results'] as List<dynamic>?) ?? const [];
      result.addAll(
        rows.map(
          (row) => RaceResult.fromJolpica(
            row as Map<String, dynamic>,
            season,
            round,
          ),
        ),
      );
    }
    return result;
  }

  Future<List<QualifyingResult>> getQualifyingResults(
    int season,
    int round,
  ) async {
    final response = await _get('$_baseUrl/$season/$round/qualifying.json');
    final raceTable = _mrData(response)['RaceTable']['Races'] as List<dynamic>;
    if (raceTable.isEmpty) return [];
    final qualiJson =
        (raceTable.first as Map<String, dynamic>)['QualifyingResults']
            as List<dynamic>;
    return qualiJson
        .map(
          (q) => QualifyingResult.fromJolpica(
            q as Map<String, dynamic>,
            season,
            round,
          ),
        )
        .toList();
  }

  /// Fetch every page of the season's qualifying results.
  Future<List<QualifyingResult>> getSeasonQualifying(int season) async {
    final races = await _getRows(
      '$season/qualifying.json',
      table: 'RaceTable',
      collection: 'Races',
      nestedResults: 'QualifyingResults',
    );
    final result = <QualifyingResult>[];
    for (final raceRaw in races) {
      final race = raceRaw;
      final round = int.parse(race['round'].toString());
      final rows = (race['QualifyingResults'] as List<dynamic>?) ?? const [];
      result.addAll(
        rows.map(
          (row) => QualifyingResult.fromJolpica(
            row as Map<String, dynamic>,
            season,
            round,
          ),
        ),
      );
    }
    return result;
  }

  Future<List<Driver>> getDrivers(int season) async {
    final driversJson = await _getRows(
      '$season/drivers.json',
      table: 'DriverTable',
      collection: 'Drivers',
    );
    // Jolpica no da el constructorId en este endpoint: se completa cruzando
    // con los resultados de la última carrera conocida en DataRepository.
    return driversJson.map((d) => Driver.fromJolpica(d, '')).toList();
  }

  Future<List<ConstructorTeam>> getConstructors(int season) async {
    final json = await _getRows(
      '$season/constructors.json',
      table: 'ConstructorTable',
      collection: 'Constructors',
    );
    return json.map((c) => ConstructorTeam.fromJolpica(c)).toList();
  }

  Future<List<Map<String, dynamic>>> _getRows(
    String path, {
    required String table,
    required String collection,
    String? nestedResults,
  }) async {
    final all = <Map<String, dynamic>>[];
    var offset = 0;
    for (var page = 0; page < 100; page++) {
      final response = await _get(
        '$_baseUrl/$path',
        queryParameters: {'limit': 100, 'offset': offset},
      );
      final metadata = _mrData(response);
      final rows = metadata[table]?[collection];
      if (rows is! List || rows.any((row) => row is! Map)) {
        throw FormatException('Jolpica no devolvió $table/$collection válido');
      }
      final reportedOffset = int.tryParse('${metadata['offset']}');
      final total = int.tryParse('${metadata['total']}');
      if (reportedOffset != null && reportedOffset != offset) {
        throw const FormatException(
          'Jolpica devolvió una página distinta de la solicitada',
        );
      }
      final received = nestedResults == null
          ? rows.length
          : rows.fold<int>(
              0,
              (sum, row) =>
                  sum +
                  (row[nestedResults] is List
                      ? (row[nestedResults] as List).length
                      : 0),
            );
      if (received == 0) {
        if (total != null && offset < total) {
          throw const FormatException(
            'Jolpica devolvió una página vacía antes del final',
          );
        }
        return all;
      }
      all.addAll(rows.map((row) => Map<String, dynamic>.from(row as Map)));
      offset += received;
      if (total == null || offset >= total) return all;
    }
    throw const FormatException('Jolpica no completó la paginación');
  }

  Map<String, dynamic> _mrData(Response<Map<String, dynamic>> response) {
    return response.data!['MRData'] as Map<String, dynamic>;
  }
}
