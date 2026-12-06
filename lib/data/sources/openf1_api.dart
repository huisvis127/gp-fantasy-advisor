import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../domain/models/session_laps.dart';

/// Cliente de OpenF1: tiempos por vuelta y sesiones (FP1-FP3, quali) del fin
/// de semana en curso. Se usa solo cuando hay sesión en marcha (sección 5.1);
/// el resto del tiempo el motor usa el histórico de Jolpica.
class OpenF1Api {
  OpenF1Api(
    this._dio, {
    required String baseUrl,
    Duration minimumRequestGap = const Duration(milliseconds: 350),
    int maxRequestsPerMinute = 28,
    Duration retryBaseDelay = const Duration(seconds: 10),
    Duration dataCacheTtl = const Duration(minutes: 5),
    DateTime Function()? now,
  }) : _baseUrl = baseUrl,
       _minimumRequestGap = minimumRequestGap,
       _maxRequestsPerMinute = maxRequestsPerMinute,
       _retryBaseDelay = retryBaseDelay,
       _dataCacheTtl = dataCacheTtl,
       _now = now ?? DateTime.now;

  final Dio _dio;
  final String _baseUrl;
  final Duration _minimumRequestGap;

  /// OpenF1 gratuito corta a 3 peticiones por segundo y 30 por minuto
  /// (medido: tras ~30 seguidas devuelve 429 durante el resto del minuto).
  final int _maxRequestsPerMinute;
  final List<DateTime> _recentRequests = [];
  final Map<String, ({DateTime at, List<Map<String, dynamic>> rows})>
  _responseCache = {};
  final Duration _retryBaseDelay;
  final Duration _dataCacheTtl;
  final DateTime Function() _now;
  Future<void> _requestTail = Future.value();
  DateTime? _lastRequestStarted;
  final Map<int, ({DateTime at, List<Map<String, dynamic>> rows})>
  _driverCache = {};
  final Map<int, ({DateTime at, List<Map<String, dynamic>> rows})> _lapCache =
      {};
  final Map<String, ({DateTime at, List<Map<String, dynamic>> rows})>
  _sessionCache = {};

  /// Manual refresh must reach the source even when a partial response was cached.
  void clearCache() {
    _responseCache.clear();
    _sessionCache.clear();
    _driverCache.clear();
    _lapCache.clear();
  }

  Future<List<Map<String, dynamic>>> getSessions({
    required int year,
    String? countryName,
  }) async {
    final cacheKey = '$year:${countryName ?? ''}';
    final cached = _sessionCache[cacheKey];
    if (cached != null && _now().difference(cached.at) < _dataCacheTtl) {
      return cached.rows;
    }
    final url = '$_baseUrl/sessions';
    var rows =
        await _getList(
          url,
          queryParameters: {
            'year': year,
            if (countryName != null && countryName.isNotEmpty)
              'country_name': countryName,
          },
        ).catchError((Object error) async {
          // Jolpica's 2026 calendar places the Bahrain GP at Sepang and labels
          // its country Malaysia, while OpenF1 publishes that meeting as Bahrain.
          // If a country filter has no match, retry the year index and let the
          // caller identify the meeting by its date window.
          if (countryName == null ||
              error is! DioException ||
              !{400, 404}.contains(error.response?.statusCode)) {
            throw error;
          }
          return _getList(url, queryParameters: {'year': year});
        });
    if (rows.isEmpty && countryName != null && countryName.isNotEmpty) {
      rows = await _getList(url, queryParameters: {'year': year});
    }
    if (rows.isNotEmpty) _sessionCache[cacheKey] = (at: _now(), rows: rows);
    return rows;
  }

  /// Pilotos de una sesión: driver_number, nombre y equipo. Se usa para
  /// mapear los dorsales de OpenF1 a nuestros driverId (por apellido).
  Future<List<Map<String, dynamic>>> getSessionDrivers(int sessionKey) async {
    final cached = _driverCache[sessionKey];
    if (cached != null && _now().difference(cached.at) < _dataCacheTtl) {
      return cached.rows;
    }
    final rows = await _getList(
      '$_baseUrl/drivers',
      queryParameters: {'session_key': sessionKey},
    );
    if (rows.isNotEmpty) _driverCache[sessionKey] = (at: _now(), rows: rows);
    return rows;
  }

  /// Vueltas en bruto de una sesión. Se agregan localmente a
  /// `SessionLapsAggregate` con `_aggregateStints` para no guardar vuelta a
  /// vuelta en drift (demasiado volumen; sección 4: "agregados por sesión").
  Future<List<Map<String, dynamic>>> getLaps(int sessionKey) async {
    final cached = _lapCache[sessionKey];
    if (cached != null && _now().difference(cached.at) < _dataCacheTtl) {
      return cached.rows;
    }
    final rows = await _getList(
      '$_baseUrl/laps',
      queryParameters: {'session_key': sessionKey},
    );
    if (rows.isNotEmpty) _lapCache[sessionKey] = (at: _now(), rows: rows);
    return rows;
  }

  /// Posiciones x/y (unas 4 por segundo) de un coche entre [from] y [to].
  /// OpenF1 filtra fechas con `date>` y `date<` literales en la URL, que no
  /// se pueden pasar como parámetros normales.
  Future<List<Map<String, dynamic>>> getLocation({
    required int sessionKey,
    required int driverNumber,
    required DateTime from,
    required DateTime to,
  }) {
    String iso(DateTime d) => d.toUtc().toIso8601String().replaceAll('Z', '');
    return _getList(
      '$_baseUrl/location?session_key=$sessionKey'
      '&driver_number=$driverNumber'
      '&date>${iso(from)}&date<${iso(to)}',
    );
  }

  /// Resultados publicados de la sesión, incluida la mejor vuelta en libres.
  Future<List<Map<String, dynamic>>> getSessionResults(int sessionKey) =>
      _getList(
        '$_baseUrl/session_result',
        queryParameters: {'session_key': sessionKey},
      );

  Future<List<Map<String, dynamic>>> _getList(
    String url, {
    Map<String, dynamic>? queryParameters,
  }) async {
    // Varias pantallas piden lo mismo (sesiones, vueltas, pilotos): la misma
    // URL se sirve de memoria durante unos minutos y no gasta cupo.
    final cacheKey = queryParameters == null || queryParameters.isEmpty
        ? url
        : '$url|${(queryParameters.entries.map((e) => '${e.key}=${e.value}').toList()..sort()).join('&')}';
    final hit = _responseCache[cacheKey];
    if (hit != null && _now().difference(hit.at) < _dataCacheTtl) {
      return hit.rows;
    }
    final previous = _requestTail;
    final completed = Completer<void>();
    _requestTail = completed.future;
    await previous;
    try {
      final queued = _responseCache[cacheKey];
      if (queued != null && _now().difference(queued.at) < _dataCacheTtl) {
        return queued.rows;
      }
      for (var attempt = 0; attempt < 4; attempt++) {
        await _paceRequest();
        try {
          final response = await _dio.get<dynamic>(
            url,
            queryParameters: queryParameters,
          );
          final data = response.data;
          if (data is! List || data.any((row) => row is! Map)) {
            throw const FormatException(
              'OpenF1 no devolvió una lista JSON válida',
            );
          }
          final rows = data
              .map((row) => Map<String, dynamic>.from(row as Map))
              .toList();
          if (rows.isNotEmpty) {
            _responseCache[cacheKey] = (at: _now(), rows: rows);
          }
          return rows;
        } on DioException catch (error) {
          final status = error.response?.statusCode;
          final retryable =
              status == 429 ||
              status == 500 ||
              status == 502 ||
              status == 503 ||
              status == 504 ||
              error.type == DioExceptionType.connectionError ||
              error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout;
          if (!retryable || attempt == 3) rethrow;
          final retryAfter = error.response?.headers.value('retry-after');
          if (status == 429 &&
              retryAfter == null &&
              _maxRequestsPerMinute > 0) {
            // Cupo del minuto gastado: la siguiente petición espera a que se
            // libere (lo hace _paceRequest), sin otra espera encima.
            final now = DateTime.now();
            _recentRequests
              ..clear()
              ..addAll(List.filled(_maxRequestsPerMinute, now));
            continue;
          }
          await Future<void>.delayed(_retryDelay(error, attempt));
        }
      }
      throw StateError('No se pudo completar la petición a OpenF1');
    } finally {
      completed.complete();
    }
  }

  Future<void> _paceRequest() async {
    final last = _lastRequestStarted;
    if (last != null) {
      final remaining = _minimumRequestGap - DateTime.now().difference(last);
      if (!remaining.isNegative) await Future<void>.delayed(remaining);
    }
    const window = Duration(minutes: 1);
    _recentRequests.removeWhere((t) => DateTime.now().difference(t) >= window);
    if (_maxRequestsPerMinute > 0 &&
        _recentRequests.length >= _maxRequestsPerMinute) {
      final wait = window - DateTime.now().difference(_recentRequests.first);
      if (!wait.isNegative) await Future<void>.delayed(wait);
      _recentRequests.removeWhere(
        (t) => DateTime.now().difference(t) >= window,
      );
    }
    _lastRequestStarted = DateTime.now();
    _recentRequests.add(_lastRequestStarted!);
  }

  Duration _retryDelay(DioException error, int attempt) {
    final retryAfter = error.response?.headers.value('retry-after');
    final seconds = int.tryParse(retryAfter ?? '');
    if (seconds != null) {
      return Duration(seconds: seconds < 1 ? 1 : seconds);
    }
    if (retryAfter != null) {
      try {
        final remaining = HttpDate.parse(retryAfter).difference(_now().toUtc());
        if (remaining > Duration.zero) return remaining;
      } on FormatException {
        // Invalid server headers use the normal bounded retry count.
      }
    }
    return _retryBaseDelay * (attempt + 1);
  }

  /// Calcula mejor stint, media de los dos mejores stints y mejor vuelta por
  /// piloto. Las vueltas consecutivas limpias forman un stint.
  Map<String, SessionLapsAggregate> aggregateStints({
    required List<Map<String, dynamic>> laps,
    required int season,
    required int round,
    required String sessionKey,
  }) {
    final byDriver =
        <String, List<({int lapNumber, double durationMs, bool isPitOut})>>{};
    for (final lap in laps) {
      final driverNumber = lap['driver_number']?.toString();
      final lapDuration = (lap['lap_duration'] as num?)?.toDouble();
      final lapNumber = (lap['lap_number'] as num?)?.toInt();
      final isPitOut = lap['is_pit_out_lap'] == true;
      if (driverNumber == null ||
          lapDuration == null ||
          !lapDuration.isFinite ||
          lapDuration <= 0 ||
          lapNumber == null) {
        continue;
      }
      byDriver.putIfAbsent(driverNumber, () => []).add((
        lapNumber: lapNumber,
        durationMs: lapDuration * 1000,
        isPitOut: isPitOut,
      ));
    }

    final result = <String, SessionLapsAggregate>{};
    byDriver.forEach((driverNumber, rows) {
      final validRows = rows.where((row) => !row.isPitOut).toList();
      if (validRows.isEmpty) return;
      validRows.sort((a, b) => a.lapNumber.compareTo(b.lapNumber));
      final bestLap = validRows
          .map((row) => row.durationMs)
          .reduce((a, b) => a < b ? a : b);
      final cleanLimit = bestLap * 1.07;
      final stintAverages = <double>[];
      var current = <double>[];
      int? previousLap;

      void closeStint() {
        if (current.length >= 3) {
          stintAverages.add(current.reduce((a, b) => a + b) / current.length);
        }
        current = <double>[];
      }

      for (final row in validRows) {
        final consecutive =
            previousLap == null || row.lapNumber == previousLap + 1;
        final clean = row.durationMs <= cleanLimit;
        if (!consecutive || !clean) closeStint();
        if (clean) current.add(row.durationMs);
        previousLap = row.lapNumber;
      }
      closeStint();

      final cleanTimes =
          validRows
              .where((row) => row.durationMs <= cleanLimit)
              .map((row) => row.durationMs)
              .toList()
            ..sort();
      if (cleanTimes.isEmpty) return;
      // FP puede contener segmentos cortos sin tres vueltas consecutivas.
      if (stintAverages.isEmpty) {
        final fallback = cleanTimes.take(5).toList();
        stintAverages.add(fallback.reduce((a, b) => a + b) / fallback.length);
      }
      stintAverages.sort();
      final bestStintAvg = stintAverages.first;
      final top2 = stintAverages.take(2).toList();
      final top2Avg = top2.reduce((a, b) => a + b) / top2.length;

      result[driverNumber] = SessionLapsAggregate(
        season: season,
        round: round,
        sessionKey: sessionKey,
        driverId: driverNumber, // se mapea a driverId real en DataRepository
        bestStintAvgMs: bestStintAvg,
        top2StintsAvgMs: top2Avg,
        bestLapMs: bestLap,
        lapCount: validRows.length,
      );
    });
    return result;
  }
}
