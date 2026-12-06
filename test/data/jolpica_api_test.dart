import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/data/sources/jolpica_api.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.payload);

  final Map<String, dynamic> payload;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dioWith(_StubAdapter adapter) => Dio()..httpClientAdapter = adapter;

class _PagedAdapter implements HttpClientAdapter {
  _PagedAdapter({this.emptySecondPage = false, this.repeatFirstPage = false});
  final bool emptySecondPage;
  final bool repeatFirstPage;
  final offsets = <int>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    final offset = options.queryParameters['offset'] as int;
    offsets.add(offset);
    final reportedOffset = repeatFirstPage ? 0 : offset;
    final key = options.path.endsWith('qualifying.json')
        ? 'QualifyingResults'
        : options.path.endsWith('sprint.json')
        ? 'SprintResults'
        : 'Results';
    final races = <int, Map<String, dynamic>>{};
    for (
      var index = reportedOffset;
      index < reportedOffset + 2 && index < 6;
      index++
    ) {
      if (emptySecondPage && offset > 0) break;
      final round = index ~/ 3 + 1;
      final race = races.putIfAbsent(
        round,
        () => {'season': '2026', 'round': '$round', key: <dynamic>[]},
      );
      (race[key] as List).add({
        'position': '${index % 3 + 1}',
        'grid': '${index % 3 + 1}',
        'status': 'Finished',
        'points': '1',
        'Q1': '1:20.000',
        'Driver': {'driverId': 'd$index'},
        'Constructor': {'constructorId': 'team'},
      });
    }
    return ResponseBody.fromString(
      jsonEncode({
        'MRData': {
          'offset': '$reportedOffset',
          'limit': '2',
          'total': '6',
          'RaceTable': {'Races': races.values.toList()},
        },
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _mrData(List<Map<String, dynamic>> races) => {
  'MRData': {
    'RaceTable': {'Races': races},
  },
};

class _RateAdapter implements HttpClientAdapter {
  _RateAdapter(this.statuses, {this.retryAfter});
  final List<int> statuses;
  final String? retryAfter;
  int calls = 0, active = 0, maxActive = 0;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    final status =
        statuses[calls < statuses.length ? calls : statuses.length - 1];
    calls++;
    active++;
    if (active > maxActive) maxActive = active;
    await Future<void>.delayed(const Duration(milliseconds: 1));
    active--;
    return ResponseBody.fromString(
      jsonEncode({
        'MRData': {
          'offset': '0',
          'total': '0',
          'RaceTable': {'Races': []},
          'DriverTable': {'Drivers': []},
        },
      }),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        if (retryAfter != null) 'retry-after': [retryAfter!],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test(
    'the same page is reused for ten minutes, then downloaded again',
    () async {
      var now = DateTime.utc(2026, 11, 3, 22);
      final adapter = _RateAdapter([200, 200, 200]);
      final api = JolpicaApi(
        Dio()..httpClientAdapter = adapter,
        baseUrl: 'https://example.test',
        now: () => now,
        wait: (delay) async => now = now.add(delay),
      );
      await Future.wait([
        api.getSeasonCalendar(2026),
        api.getSeasonCalendar(2026),
      ]);
      await api.getSeasonCalendar(2026);
      expect(adapter.calls, 1);
      now = now.add(const Duration(minutes: 10));
      await api.getSeasonCalendar(2026);
      expect(adapter.calls, 2);
    },
  );

  test('all Jolpica entry points share request pacing', () async {
    var now = DateTime.utc(2026, 11, 3, 22);
    final waits = <Duration>[];
    final adapter = _RateAdapter([200]);
    final api = JolpicaApi(
      Dio()..httpClientAdapter = adapter,
      baseUrl: 'https://example.test',
      now: () => now,
      wait: (delay) async {
        waits.add(delay);
        now = now.add(delay);
      },
    );
    await Future.wait([
      api.getSeasonCalendar(2026),
      api.getDrivers(2026),
      api.getQualifyingResults(2026, 1),
    ]);
    expect(adapter.calls, 3);
    expect(adapter.maxActive, 1);
    expect(waits, [
      const Duration(milliseconds: 500),
      const Duration(milliseconds: 500),
    ]);
  });
  for (final header in ['2', 'Tue, 03 Nov 2026 22:00:05 GMT']) {
    test('retries a 429 using Retry-After $header', () async {
      var now = DateTime.utc(2026, 11, 3, 22);
      final waits = <Duration>[];
      final adapter = _RateAdapter([429, 200], retryAfter: header);
      final api = JolpicaApi(
        Dio()..httpClientAdapter = adapter,
        baseUrl: 'https://example.test',
        now: () => now,
        wait: (delay) async {
          waits.add(delay);
          now = now.add(delay);
        },
      );
      expect(await api.getSeasonCalendar(2026), isEmpty);
      expect(adapter.calls, 2);
      expect(waits.single, Duration(seconds: header == '2' ? 2 : 5));
    });
  }
  test(
    'long throttling fails promptly and suppresses other endpoints until expiry',
    () async {
      var now = DateTime.utc(2026, 11, 3, 22);
      final adapter = _RateAdapter([429, 200], retryAfter: '120');
      final api = JolpicaApi(
        Dio()..httpClientAdapter = adapter,
        baseUrl: 'https://example.test',
        now: () => now,
        wait: (delay) async {
          now = now.add(delay);
        },
      );
      await expectLater(
        api.getSeasonCalendar(2026),
        throwsA(isA<DioException>()),
      );
      await expectLater(api.getDrivers(2026), throwsStateError);
      expect(adapter.calls, 1);
      now = now.add(const Duration(seconds: 120));
      expect(await api.getDrivers(2026), isEmpty);
      expect(adapter.calls, 2);
    },
  );
  test(
    'repeated 429 retries are bounded and release the request queue',
    () async {
      var now = DateTime.utc(2026, 11, 3, 22);
      final adapter = _RateAdapter([429]);
      final api = JolpicaApi(
        Dio()..httpClientAdapter = adapter,
        baseUrl: 'https://example.test',
        now: () => now,
        wait: (delay) async {
          now = now.add(delay);
        },
      );
      await expectLater(
        api.getSeasonCalendar(2026),
        throwsA(isA<DioException>()),
      );
      await expectLater(api.getDrivers(2026), throwsStateError);
      expect(adapter.calls, 3);
    },
  );
  for (final session in ['race', 'qualifying', 'sprint']) {
    test(
      'paginates $session by result rows even when a race spans pages',
      () async {
        final adapter = _PagedAdapter();
        final api = JolpicaApi(
          Dio()..httpClientAdapter = adapter,
          baseUrl: 'https://example.test',
        );
        if (session == 'qualifying') {
          final rows = await api.getSeasonQualifying(2026);
          expect(rows.map((row) => row.driverId), [
            'd0',
            'd1',
            'd2',
            'd3',
            'd4',
            'd5',
          ]);
          expect(rows.map((row) => row.round), [1, 1, 1, 2, 2, 2]);
        } else {
          final rows = session == 'race'
              ? await api.getSeasonResults(2026)
              : await api.getSeasonSprintResults(2026);
          expect(rows.map((row) => row.driverId), [
            'd0',
            'd1',
            'd2',
            'd3',
            'd4',
            'd5',
          ]);
          expect(rows.map((row) => row.round), [1, 1, 1, 2, 2, 2]);
        }
        expect(adapter.offsets, [0, 2, 4]);
      },
    );
  }
  test(
    'rejects truncated and repeated pages instead of declaring a partial season complete',
    () async {
      for (final adapter in [
        _PagedAdapter(emptySecondPage: true),
        _PagedAdapter(repeatFirstPage: true),
      ]) {
        final api = JolpicaApi(
          Dio()..httpClientAdapter = adapter,
          baseUrl: 'https://example.test',
        );
        await expectLater(api.getSeasonResults(2026), throwsFormatException);
        expect(adapter.offsets, [0, 2]);
      }
    },
  );
  test('getSeasonResults agrupa todas las rondas en una petición', () async {
    final adapter = _StubAdapter(
      _mrData([
        {
          'round': '1',
          'Results': [
            {
              'position': '1',
              'grid': '2',
              'status': 'Finished',
              'Driver': {'driverId': 'driver_a'},
              'Constructor': {'constructorId': 'team_a'},
              'FastestLap': {'rank': '1'},
            },
          ],
        },
        {
          'round': '2',
          'Results': [
            {
              'position': '2',
              'grid': '1',
              'status': 'Finished',
              'Driver': {'driverId': 'driver_b'},
              'Constructor': {'constructorId': 'team_b'},
            },
          ],
        },
      ]),
    );
    final api = JolpicaApi(
      _dioWith(adapter),
      baseUrl: 'https://example.test/f1',
    );

    final rows = await api.getSeasonResults(2026);

    expect(rows, hasLength(2));
    expect(rows.map((r) => r.round), [1, 2]);
    expect(rows.first.fastestLap, isTrue);
    expect(
      adapter.lastRequest?.path,
      'https://example.test/f1/2026/results.json',
    );
    expect(adapter.lastRequest?.queryParameters['limit'], 100);
  });

  test('getSeasonQualifying conserva ronda y tiempos', () async {
    final adapter = _StubAdapter(
      _mrData([
        {
          'round': '4',
          'QualifyingResults': [
            {
              'position': '3',
              'Driver': {'driverId': 'driver_c'},
              'Q1': '1:22.100',
              'Q2': '1:21.900',
              'Q3': '1:21.500',
            },
          ],
        },
      ]),
    );
    final api = JolpicaApi(
      _dioWith(adapter),
      baseUrl: 'https://example.test/f1',
    );

    final rows = await api.getSeasonQualifying(2026);

    expect(rows.single.round, 4);
    expect(rows.single.driverId, 'driver_c');
    expect(rows.single.reachedQ3, isTrue);
    expect(
      adapter.lastRequest?.path,
      'https://example.test/f1/2026/qualifying.json',
    );
  });
}
