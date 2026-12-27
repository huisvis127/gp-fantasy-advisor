import 'dart:convert';

import 'dart:convert';

import 'package:dio/dio.dart';

import '../repositories/league_board_refresh.dart';
import '../../domain/models/fantasy_price.dart';
import '../../domain/models/fantasy_points.dart';
import '../../domain/models/fantasy_round_snapshot.dart';
import '../../domain/models/live_fantasy.dart';

/// Cliente de la API no oficial de F1 Fantasy (sección 3.1 del plan).
/// - Endpoints públicos (`players`, `teams`): precios de mercado, sin auth.
/// - Endpoints privados (`picked_teams`, `league_entrants`, `leaderboards`,
///   `boosters`): requieren el token de sesión obtenido por el login
///   (Plan A en `FantasyAuthService`, o Plan B WebView en la UI).
///
/// Riesgo alto: API no documentada, puede cambiar sin aviso. Todas las URLs
/// se leen de `RemoteConfig` para poder corregirlas sin publicar versión.
class FantasyApi {
  FantasyApi(this._dio, {required String publicBaseUrl})
    : _publicBaseUrl = publicBaseUrl;

  final Dio _dio;
  final String _publicBaseUrl;

  /// Feed que utiliza la web oficial para la clasificación general de una
  /// liga privada. Permite refrescar la tabla sin repetir el login.
  Future<Map<String, dynamic>> getPrivateLeagueStandings(
    String leagueId,
  ) async {
    final id = Uri.encodeComponent(leagueId);
    final response = await _dio.get<Map<String, dynamic>>(
      '$_publicBaseUrl/feeds/leaderboard/privateleague/list_1_${id}_0_1.json',
      queryParameters: {'buster': DateTime.now().millisecondsSinceEpoch},
    );
    return response.data ?? {};
  }

  /// Tabla de una liga privada en un GP (`list_2`), la misma que enseña la
  /// web al elegir una carrera. `cur_points` son los puntos de ese GP.
  Future<Map<String, dynamic>> getPrivateLeagueGameDayStandings(
    String leagueId,
    int gameDay,
  ) async {
    final id = Uri.encodeComponent(leagueId);
    final response = await _dio.get<Map<String, dynamic>>(
      '$_publicBaseUrl/feeds/leaderboard/privateleague/'
      'list_2_${id}_${gameDay}_1.json',
      queryParameters: {'buster': DateTime.now().millisecondsSinceEpoch},
    );
    return response.data ?? {};
  }

  /// Temporada del Fantasy y sus jornadas hasta la actual, con nombre y si
  /// su carrera ya está cerrada, con el mismo criterio que la captura.
  Future<({int? season, List<Map<String, dynamic>> events})>
  getLeagueEvents() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_publicBaseUrl/feeds/v2/schedule/raceday_en.json',
      queryParameters: {'buster': DateTime.now().millisecondsSinceEpoch},
    );
    final data = response.data?['Data'];
    final fixtures = data is Map
        ? (data['fixtures'] as List<dynamic>? ?? const []).whereType<Map>()
        : const <Map>[];
    return (
      season: int.tryParse('${fixtures.firstOrNull?['Season']}'),
      events: leagueEventsFromFixtures(fixtures),
    );
  }

  /// Precios actuales de pilotos y constructores. Público, sin token.
  Future<List<FantasyPrice>> getCurrentPrices(int season) async {
    final assets = await _getOfficialAssets(season);
    return _pricesFromAssets(assets, season: season);
  }

  /// La jornada visible al terminar la temporada también puede estar cerrada.
  Future<List<FantasyRoundSnapshot>> getRecentRoundSnapshots(
    int season, {
    int count = 3,
  }) async {
    final fixtures = await _schedule(season);
    final current = _visibleFixture(fixtures);
    final last = int.parse('${current['GamedayId']}');
    final closed = <int>{
      for (final f in fixtures)
        if ('${f['SessionType']}'.toLowerCase() == 'race' &&
            '${f['MatchStatus']}' == '4' && '${f['GDStatus']}' == '4')
          int.parse('${f['GamedayId']}'),
    };
    final snapshots = <FantasyRoundSnapshot>[];
    for (var round = (last - count + 1).clamp(1, last).toInt();
        round <= last; round++) {
      final rows = await _getOfficialAssetsForGameDay(round);
      snapshots.add(_snapshot(season, round, rows, closed.contains(round)));
    }
    return snapshots;
  }

  Future<FantasyRoundSnapshot> closedRound(int season, int round) async {
    final fixtures = await _schedule(season);
    if (!fixtures.any((f) =>
        '${f['GamedayId']}' == '$round' &&
        '${f['SessionType']}'.toLowerCase() == 'race' &&
        '${f['MatchStatus']}' == '4' && '${f['GDStatus']}' == '4')) {
      throw const FormatException('La jornada no está cerrada');
    }
    return _snapshot(season, round, await _getOfficialAssetsForGameDay(round), true);
  }

  List<FantasyRoundSnapshot> archive2026(String source) {
    final days = jsonDecode(source) as List;
    if (days.length != 23) throw const FormatException('Archivo incompleto');
    return List.generate(days.length, (index) {
      final raw = (days[index] as List).map((a) => {
        'PlayerId': a[0], 'Skill': a[1], 'FUllName': a[2],
        'TeamName': a[3], 'Value': a[4], 'GamedayPoints': a[5],
      }).toList();
      final rows = _normalizeAssets(raw, index + 1);
      if (rows.length != 33) throw const FormatException('Parrilla incompleta');
      return _snapshot(2026, index + 1, rows, true);
    });
  }

  FantasyRoundSnapshot _snapshot(int season, int round,
      List<Map<String, dynamic>> assets, bool complete) {
    final prices = _pricesFromAssets(assets, season: season, round: round);
    final points = assets
        .where((json) {
          final raw = json['GamedayPoints'] ?? json['gameday_points'];
          final value = raw is num
              ? raw.toDouble()
              : double.tryParse(raw?.toString() ?? '');
          return value != null && value.isFinite;
        })
        .map((json) {
          final isConstructor = json['is_constructor'] == true;
          final rawPoints = json['GamedayPoints'] ?? json['gameday_points'];
          return FantasyPoints(
            assetId: json['canonical_id'].toString(),
            assetType: isConstructor
                ? FantasyAssetType.constructor
                : FantasyAssetType.driver,
            season: season,
            round: round,
            points:
                (rawPoints is num
                        ? rawPoints
                        : double.tryParse(rawPoints.toString()) ?? 0)
                    .round(),
          );
        })
        .toList();
    return FantasyRoundSnapshot(
      season: season, round: round, prices: prices, points: points,
      isCurrent: !complete,
      entries: {
        for (final a in assets)
          a['canonical_id'] as String: (
            player: a['id'].toString(),
            team: a['is_constructor'] == true ? a['canonical_id'].toString()
              : _canonicalAssetId(a['team_name'].toString(), isConstructor: true),
          ),
      },
    );
  }

  List<FantasyPrice> _pricesFromAssets(
    List<Map<String, dynamic>> assets, {
    required int season,
    int? round,
  }) {
    return assets.map((json) {
      final isConstructor = json['is_constructor'] == true;
      final rawPrice = double.tryParse('${json['price']}');
      if (rawPrice == null || !rawPrice.isFinite || rawPrice <= 0) {
        throw const FormatException('Precio de Fantasy no válido');
      }
      return FantasyPrice(
        assetId: json['canonical_id'].toString(),
        assetType: isConstructor
            ? FantasyAssetType.constructor
            : FantasyAssetType.driver,
        season: season,
        round: round ?? (json['round'] as num?)?.toInt() ?? 0,
        priceMillions: rawPrice > 40 ? rawPrice / 10.0 : rawPrice,
      );
    }).toList();
  }

  /// Cabeceras de autenticación tolerantes: esta API no oficial ha usado a
  /// lo largo del tiempo Bearer, la cookie `login-session` y la cabecera
  /// `X-F1-COOKIE-DATA` (base64 del mismo JSON). Se envían las tres formas;
  /// las que sobren el servidor las ignora.
  Options _authOptions(String token) {
    final cookieJson = jsonEncode({
      'data': {'subscriptionToken': token},
    });
    return Options(
      headers: {
        'Authorization': 'Bearer $token',
        'Cookie': 'login-session=${Uri.encodeComponent(cookieJson)}',
        'X-F1-COOKIE-DATA': base64Encode(utf8.encode(cookieJson)),
      },
    );
  }

  /// Lista cruda de jugadores/constructores del juego (público, sin token):
  /// ids internos del Fantasy, nombres, precios y si es constructor. Se usa
  /// para mapear los ids del equipo importado a nuestros ids de Jolpica.
  Future<List<Map<String, dynamic>>> getPlayersRaw(int season) async {
    return _getOfficialAssets(season);
  }

  Future<List<Map<String, dynamic>>> getGameDayAssets(int gameDay) {
    if (gameDay < 1) throw ArgumentError.value(gameDay, 'gameDay');
    return _getOfficialAssetsForGameDay(gameDay);
  }

  /// La web 2026 publica precios y catálogo como feeds JSON. Primero se
  /// resuelve la jornada actual desde el calendario y después se descarga
  /// `drivers/{gameday}_en.json`, que incluye pilotos y constructores.
  Future<List<Map<String, dynamic>>> _getOfficialAssets(int season) async {
    final gameDayId = await _getCurrentGameDayId(season);
    return _getOfficialAssetsForGameDay(gameDayId);
  }

  /// Puntuación pública oficial de la jornada. Durante las sesiones puede
  /// cambiar y se etiqueta siempre como provisional en la interfaz.
  Future<LiveFantasySnapshot> getLiveSnapshot(int season) async {
    final fixture = await _getCurrentFixture(season);
    final round = int.tryParse(fixture['GamedayId'].toString()) ?? 1;
    final assets = await _getOfficialAssetsForGameDay(round);
    double number(dynamic value) => value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '') ?? 0;
    double? score(dynamic value) {
      final parsed = value is num
          ? value.toDouble()
          : double.tryParse('$value');
      return parsed != null && parsed.isFinite ? parsed : null;
    }

    final scores = assets.map((asset) {
      final rawSessions = asset['SessionWisePoints'];
      final sessions = rawSessions is List
          ? rawSessions.whereType<Map>().map((session) {
              final raw = session['points'];
              return LiveSessionScore(
                sessionName: session['sessiontype']?.toString() ?? 'Sesión',
                points: score(raw),
              );
            }).toList()
          : const <LiveSessionScore>[];
      return LiveAssetScore(
        assetId: asset['canonical_id'].toString(),
        assetType: asset['is_constructor'] == true
            ? FantasyAssetType.constructor
            : FantasyAssetType.driver,
        displayName: asset['display_name']?.toString() ?? '',
        points: score(asset['GamedayPoints']),
        projectedPoints: number(asset['ProjectedGamedayPoints']),
        selectedPercentage: number(asset['SelectedPercentage']),
        captainSelectedPercentage: number(asset['CaptainSelectedPercentage']),
        sessions: sessions,
      );
    }).toList()..sort(compareLiveAssetScores);
    return LiveFantasySnapshot(
      season: season,
      round: round,
      meetingName: fixture['MeetingName']?.toString() ?? 'Gran Premio',
      sessionName: fixture['SessionName']?.toString() ?? 'Jornada',
      isLive: fixture['IsLive'] == 1 || fixture['IsLive'] == '1',
      isLocked: fixture['GDIsLocked'] == 1 || fixture['GDIsLocked'] == '1',
      deadline: DateTime.tryParse(
        fixture['SessionStartDateISO8601']?.toString() ?? '',
      )?.toLocal(),
      updatedAt: DateTime.now(),
      assets: scores,
    );
  }

  Future<int> _getCurrentGameDayId(int season) async {
    final current = await _getCurrentFixture(season);
    return int.tryParse(current['GamedayId'].toString()) ?? 1;
  }

  Future<List<Map<String, dynamic>>> _schedule(int season) async {
    final scheduleResponse = await _dio.get<Map<String, dynamic>>(
      '$_publicBaseUrl/feeds/v2/schedule/raceday_en.json',
    );
    final scheduleData = scheduleResponse.data?['Data'];
    final fixtures = scheduleData is Map
        ? (scheduleData['fixtures'] as List<dynamic>? ?? const [])
        : const <dynamic>[];
    if (fixtures.isEmpty) {
      throw const FormatException(
        'F1 Fantasy no devolvió un calendario válido',
      );
    }
    final rows = fixtures.map((f) => Map<String, dynamic>.from(f as Map)).toList();
    if (rows.any((f) => int.tryParse('${f['Season']}') != season)) {
      throw FormatException('El Fantasy todavía no confirma la temporada $season');
    }
    return rows;
  }

  Future<Map<String, dynamic>> _getCurrentFixture(int season) async =>
      _visibleFixture(await _schedule(season));

  Map<String, dynamic> _visibleFixture(List<Map<String, dynamic>> fixtures) {
    final current = fixtures.cast<Map>().firstWhere(
      (row) => row['GDIsCurrent'] == 1 || row['GDIsCurrent'] == '1',
      orElse: () => fixtures.cast<Map>().lastWhere(
        (row) => row['GDIsLocked'] == 1 || row['GDIsLocked'] == '1',
        orElse: () => throw const FormatException(
          'F1 Fantasy no identificó la jornada actual',
        ),
      ),
    );
    if ((int.tryParse('${current['GamedayId']}') ?? 0) <= 0) {
      throw const FormatException('Jornada no válida');
    }
    return Map<String, dynamic>.from(current);
  }

  Future<List<Map<String, dynamic>>> _getOfficialAssetsForGameDay(
    int gameDayId,
  ) async {
    final assetsResponse = await _dio.get<Map<String, dynamic>>(
      '$_publicBaseUrl/feeds/drivers/${gameDayId}_en.json',
    );
    final data = assetsResponse.data?['Data'];
    final rawAssets = data is Map
        ? (data['Value'] as List<dynamic>? ?? const [])
        : const <dynamic>[];
    if (rawAssets.isEmpty) {
      throw FormatException(
        'F1 Fantasy no publicó el catálogo de la jornada $gameDayId',
      );
    }

    return _normalizeAssets(rawAssets, gameDayId);
  }

  List<Map<String, dynamic>> _normalizeAssets(List<dynamic> rawAssets, int gameDayId) {
    final ids = <String>{};
    final rows = rawAssets.whereType<Map>().where((row) {
      final active = row['IsActive'];
      return active == null || active == true || '$active' == '1';
    }).map((raw) {
      final item = Map<String, dynamic>.from(raw);
      final skill = int.tryParse(item['Skill'].toString()) ?? 1;
      final isConstructor =
          skill == 2 ||
          item['PositionName']?.toString().toUpperCase() == 'CONSTRUCTOR';
      final name =
          (item['FUllName'] ??
                  item['FullName'] ??
                  item['TeamName'] ??
                  item['DisplayName'] ??
                  '')
              .toString();
      final canonical = _canonicalAssetId(name, isConstructor: isConstructor);
      if (canonical.isEmpty || !ids.add(canonical)) {
        throw FormatException('Ficha activa ambigua en GP $gameDayId');
      }
      return <String, dynamic>{
        ...item,
        'id': (item['PlayerId'] ?? item['id']).toString(),
        'canonical_id': canonical,
        'is_constructor': isConstructor,
        'position': isConstructor ? 'constructor' : 'driver',
        'price': item['Value'] ?? item['price'] ?? 0,
        'round': gameDayId,
        'display_name': name,
        'team_name': (item['TeamName'] ?? name).toString(),
      };
    }).toList();
    if (rows.isEmpty) throw const FormatException('Catálogo sin activos');
    return rows;
  }

  String _canonicalAssetId(String name, {required bool isConstructor}) {
    final normalized = _normalize(name);
    if (isConstructor) {
      const aliases = {
        'alpine': 'alpine',
        'aston martin': 'aston_martin',
        'audi': 'audi',
        'cadillac': 'cadillac',
        'ferrari': 'ferrari',
        'haas': 'haas',
        'mclaren': 'mclaren',
        'mercedes': 'mercedes',
        'racing bulls': 'rb',
        'red bull': 'red_bull',
        'williams': 'williams',
      };
      for (final entry in aliases.entries) {
        if (normalized.contains(entry.key)) return entry.value;
      }
    }
    if (normalized.contains('max verstappen')) return 'max_verstappen';
    if (normalized.contains('arvid lindblad')) return 'arvid_lindblad';
    final parts = normalized
        .split(' ')
        .where((part) => part.isNotEmpty)
        .toList();
    return parts.isEmpty ? normalized.replaceAll(' ', '_') : parts.last;
  }

  String _normalize(String value) {
    const accented = 'áàäâãéèëêíìïîóòöôõúùüûñç';
    const plain = 'aaaaaeeeeiiiiooooouuuunc';
    var result = value.toLowerCase().trim();
    for (var i = 0; i < accented.length; i++) {
      result = result.replaceAll(accented[i], plain[i]);
    }
    return result
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<Map<String, dynamic>> getPickedTeams({
    required int season,
    required String bearerToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_publicBaseUrl/$season/picked_teams',
      queryParameters: {
        'my_current_picked_teams': 'true',
        'my_next_picked_teams': 'true',
      },
      options: _authOptions(bearerToken),
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> getLeagueEntrants({
    required int season,
    required String bearerToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_publicBaseUrl/$season/league_entrants',
      options: Options(headers: {'Authorization': 'Bearer $bearerToken'}),
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> getLeagueLeaderboard({
    required int season,
    required String leagueId,
    required String bearerToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_publicBaseUrl/$season/leaderboards/leagues',
      queryParameters: {'league_id': leagueId},
      options: Options(headers: {'Authorization': 'Bearer $bearerToken'}),
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> getBoosters({
    required int season,
    required String bearerToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_publicBaseUrl/$season/boosters',
      options: Options(headers: {'Authorization': 'Bearer $bearerToken'}),
    );
    return response.data ?? {};
  }
}
