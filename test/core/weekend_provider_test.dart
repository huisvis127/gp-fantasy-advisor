import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/fantasy_standings_provider.dart';
import 'package:gp_fantasy_advisor/core/providers.dart';
import 'package:gp_fantasy_advisor/core/selected_gp.dart';
import 'package:gp_fantasy_advisor/core/weekend_provider.dart';
import 'package:gp_fantasy_advisor/data/sources/openf1_api.dart';
import 'package:gp_fantasy_advisor/domain/models/race.dart';

class _CountingApi extends OpenF1Api {
  _CountingApi() : super(Dio(), baseUrl: 'https://example.test');
  int calls = 0;

  @override
  Future<List<Map<String, dynamic>>> getSessions({
    required int year,
    String? countryName,
  }) async {
    calls++;
    return [];
  }
}

class _SessionDriversApi extends OpenF1Api {
  _SessionDriversApi() : super(Dio(), baseUrl: 'https://example.test');
  @override
  Future<List<Map<String, dynamic>>> getSessions({
    required int year,
    String? countryName,
  }) async => [
    _session(1, 'Practice 1', '2026-10-30T18:30:00Z', '2026-10-30T19:30:00Z'),
    _session(2, 'Practice 2', '2026-10-30T22:00:00Z', '2026-10-30T23:00:00Z'),
  ];
  @override
  Future<List<Map<String, dynamic>>> getSessionDrivers(
    int sessionKey,
  ) async => [
    {'driver_number': 4, 'last_name': 'Norris', 'full_name': 'Lando Norris'},
    {
      'driver_number': 2,
      'last_name': sessionKey == 1 ? 'Reserve' : 'Piastri',
      'full_name': sessionKey == 1 ? 'Test Reserve' : 'Oscar Piastri',
    },
  ];
  @override
  Future<List<Map<String, dynamic>>> getLaps(int sessionKey) async => [
    for (var lap = 1; lap <= 3; lap++) ...[
      _lap(4, 100, lap),
      _lap(2, 101, lap),
    ],
  ];
}

class _WeekendAdapter implements HttpClientAdapter {
  _WeekendAdapter({this.fp3Results = false});
  final bool fp3Results;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path.endsWith('/sessions') &&
        options.queryParameters['country_name'] == 'Malaysia') {
      return ResponseBody.fromString(
        jsonEncode({'detail': 'No sessions found'}),
        404,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    final data = switch (options.path.split('/').last) {
      'sessions' => [
        _session(
          11700,
          'Practice 1',
          '2026-09-28T06:30:00Z',
          '2026-09-28T07:30:00Z',
        ),
        _session(
          11727,
          'Practice 1',
          '2026-10-02T06:30:00Z',
          '2026-10-02T07:30:00Z',
        ),
        _session(
          11728,
          'Practice 2',
          '2026-10-02T10:00:00Z',
          '2026-10-02T11:00:00Z',
        ),
        _session(
          11729,
          'Practice 3',
          '2026-10-03T06:30:00Z',
          '2026-10-03T07:30:00Z',
        ),
        _session(
          11730,
          'Qualifying',
          '2026-10-03T10:00:00Z',
          '2026-10-03T11:00:00Z',
        ),
        _session(
          11732,
          'Practice 1',
          '2026-10-05T06:30:00Z',
          '2026-10-05T07:30:00Z',
        ),
      ],
      'drivers' => [
        {
          'driver_number': 4,
          'last_name': 'Norris',
          'full_name': 'Lando NORRIS',
        },
      ],
      'laps' when options.queryParameters['session_key'] == 11728 => null,
      'laps' when options.queryParameters['session_key'] == 11729 =>
        <dynamic>[],
      'session_result'
          when fp3Results && options.queryParameters['session_key'] == 11729 =>
        [
          {'driver_number': 4, 'duration': 100.0},
        ],
      'session_result' => <dynamic>[],
      'laps' => [_lap(4, 100.0, 1), _lap(4, 101.0, 2), _lap(4, 102.0, 3)],
      _ => throw StateError('Unexpected OpenF1 path: ${options.path}'),
    };
    if (options.path.endsWith('/laps') &&
        options.queryParameters['session_key'] == 11728) {
      return ResponseBody.fromString(
        jsonEncode({'detail': 'Not found'}),
        404,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode(data),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _SessionCatalogUnavailableAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode({'detail': 'Not found'}),
    404,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _session(int key, String name, String start, String end) =>
    {
      'session_key': key,
      'session_name': name,
      'date_start': start,
      'date_end': end,
    };

Map<String, dynamic> _lap(int driver, double seconds, int lapNumber) => {
  'driver_number': driver,
  'lap_number': lapNumber,
  'lap_duration': seconds,
  'is_pit_out_lap': false,
};

FantasyAssetInfo _driver(String id, String name) => FantasyAssetInfo(
  id: id,
  name: name,
  teamName: 'McLaren',
  position: 1,
  seasonPoints: 0,
  wins: 0,
  priceMillions: 25,
  expectedPoints: 20,
  kind: FantasyAssetKind.driver,
);

void main() {
  test(
    'maps each practice independently and exposes unknown reserve drivers',
    () async {
      final data = await loadWeekendData(
        api: _SessionDriversApi(),
        race: Race(
          season: 2026,
          round: 19,
          raceName: 'Mexico',
          circuitId: 'rodriguez',
          circuitName: 'Mexico',
          country: 'Mexico',
          date: DateTime.utc(2026, 11, 1, 20),
        ),
        now: DateTime.utc(2026, 10, 31),
        catalog: {
          'norris': _driver('norris', 'Lando Norris'),
          'piastri': _driver('piastri', 'Oscar Piastri'),
        },
      );
      expect(data.sessions, {'fp1', 'fp2'});
      expect(data.byDriverId['piastri']!.keys, {'onelap:fp2', 'pace:fp2'});
      expect(data.coverage['fp1']!.mappedDrivers, 1);
      expect(data.coverage['fp2']!.mappedDrivers, 2);
      expect(data.error, contains('FP1: Reserve no está en el Fantasy'));
      expect(data.error, contains('ocupó el coche de un titular'));
      expect(data.error, isNot(contains('sin correspondencia')));
    },
  );

  test(
    'transient failure keeps complete session metrics and their provenance',
    () {
      final previous = WeekendData(
        sessions: {'fp1', 'fp2'},
        byDriverId: {
          'norris': {'onelap:fp1': 1, 'onelap:fp2': 2, 'pace:fp2': 3},
        },
        coverage: {
          'fp2': WeekendSessionCoverage(
            sessionId: 2,
            expectedDrivers: 22,
            mappedDrivers: 22,
            source: 'laps',
            updatedAt: DateTime.utc(2026, 10, 30),
          ),
        },
      );
      const current = WeekendData(
        sessions: {'fp1'},
        byDriverId: {
          'norris': {'onelap:fp1': 0.5},
        },
        error: 'FP2 HTTP 503',
      );
      final merged = retainUnavailableWeekendSessions(previous, current);
      expect(merged.byDriverId['norris'], {
        'onelap:fp1': 0.5,
        'onelap:fp2': 2,
        'pace:fp2': 3,
      });
      expect(merged.coverage['fp2']!.retained, isTrue);
      expect(
        merged.coverage['fp2']!.updatedAt,
        previous.coverage['fp2']!.updatedAt,
      );
      expect(merged.error, contains('última descarga válida'));
      expect(retainUnavailableWeekendSessions(null, current), same(current));
    },
  );
  testWidgets('vuelve a consultar sesiones durante el fin de semana', (
    tester,
  ) async {
    final api = _CountingApi();
    final race = Race(
      season: 2026,
      round: 19,
      raceName: 'GP',
      circuitId: 'circuit',
      circuitName: 'Circuit',
      country: 'Mexico',
      date: DateTime.now().add(const Duration(days: 1)),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedRaceProvider.overrideWith((ref) async => race),
          fantasyAssetNameProvider.overrideWith((ref) async => {}),
          openF1ApiProvider.overrideWithValue(api),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            ref.watch(weekendDataProvider);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(api.calls, 1);
    await tester.pump(const Duration(minutes: 5));
    await tester.pump();
    await tester.pump();
    expect(api.calls, 2);
    await tester.pumpWidget(const SizedBox());
  });

  test('informa si falla el catálogo anual de sesiones', () async {
    final api = OpenF1Api(
      Dio()..httpClientAdapter = _SessionCatalogUnavailableAdapter(),
      baseUrl: 'https://example.test/v1',
      minimumRequestGap: Duration.zero,
    );
    final weekend = await loadWeekendData(
      api: api,
      race: Race(
        season: 2026,
        round: 16,
        raceName: 'Bahrain Grand Prix in Malaysia',
        circuitId: 'sepang',
        circuitName: 'Sepang International Circuit',
        country: 'Malaysia',
        date: DateTime.utc(2026, 10, 4, 9),
      ),
      now: DateTime.utc(2026, 10, 3, 8),
      catalog: {'norris': _driver('norris', 'Lando Norris')},
    );

    expect(weekend.isEmpty, isTrue);
    expect(weekend.error, contains('catálogo de sesiones'));
    expect(
      weekend.error,
      contains('Bahrain Grand Prix in Malaysia (Malaysia)'),
    );
    expect(weekend.error, contains('HTTP 404 en /v1/sessions'));
  });

  test('el 404 de Malaysia usa sesiones del año y conserva FP1', () async {
    final adapter = _WeekendAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final api = OpenF1Api(
      dio,
      baseUrl: 'https://example.test/v1',
      minimumRequestGap: Duration.zero,
    );
    final weekend = await loadWeekendData(
      api: api,
      race: Race(
        season: 2026,
        round: 16,
        raceName: 'Bahrain Grand Prix in Malaysia',
        circuitId: 'sepang',
        circuitName: 'Sepang International Circuit',
        country: 'Malaysia',
        date: DateTime.utc(2026, 10, 4, 9),
      ),
      now: DateTime.utc(2026, 10, 3, 8),
      catalog: {'norris': _driver('norris', 'Lando Norris')},
    );

    expect(weekend.sessions, {'fp1'});
    expect(weekend.stageLabel, 'CON FP1');
    expect(weekend.byDriverId.keys, {'norris'});
    expect(weekend.byDriverId['norris']!.keys, {'onelap:fp1', 'pace:fp1'});
    expect(weekend.error, contains('FP2 (HTTP 404'));
    expect(weekend.error, contains('FP3'));
    expect(weekend.error, contains('Bahrain Grand Prix in Malaysia'));
    expect(adapter.requests.map((request) => request.path.split('/').last), [
      'sessions',
      'sessions',
      'drivers',
      'laps',
      'drivers',
      'laps',
      'session_result',
      'drivers',
      'laps',
      'session_result',
    ]);
    expect(adapter.requests[0].queryParameters['country_name'], 'Malaysia');
    expect(adapter.requests[1].queryParameters, {'year': 2026});
  });

  test('usa solo la mejor vuelta cuando faltan las vueltas de FP3', () async {
    final api = OpenF1Api(
      Dio()..httpClientAdapter = _WeekendAdapter(fp3Results: true),
      baseUrl: 'https://example.test/v1',
      minimumRequestGap: Duration.zero,
    );
    final weekend = await loadWeekendData(
      api: api,
      race: Race(
        season: 2026,
        round: 16,
        raceName: 'Bahrain Grand Prix in Malaysia',
        circuitId: 'sepang',
        circuitName: 'Sepang International Circuit',
        country: 'Malaysia',
        date: DateTime.utc(2026, 10, 4, 9),
      ),
      now: DateTime.utc(2026, 10, 3, 8),
      catalog: {'norris': _driver('norris', 'Lando Norris')},
    );
    expect(weekend.sessions, {'fp1', 'fp3'});
    expect(weekend.byDriverId['norris']!['onelap:fp3'], 0);
    expect(weekend.byDriverId['norris']!.containsKey('pace:fp3'), isFalse);
    expect(weekend.error, contains('FP3: se usa la mejor vuelta'));
    expect(weekend.error, contains('ritmo de tandas'));
  });
}
