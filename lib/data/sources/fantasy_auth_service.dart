import 'dart:convert';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../repositories/fantasy_snapshot_merge.dart';

class FantasyAuthException implements Exception {
  FantasyAuthException(
    this.message, {
    this.likelyAntiBot = false,
    this.canTryBrowserLogin = false,
  });

  final String message;
  final bool likelyAntiBot;
  final bool canTryBrowserLogin;

  @override
  String toString() => 'FantasyAuthException: $message';
}

class FantasyAuthService {
  FantasyAuthService(
    this._dio, {
    required String loginBaseUrl,
    FlutterSecureStorage? storage,
  }) : _loginBaseUrl = loginBaseUrl,
       _storage = storage ?? const FlutterSecureStorage();

  final Dio _dio;
  final String _loginBaseUrl;
  final FlutterSecureStorage _storage;

  static const _tokenKey = 'f1_fantasy_subscription_token';
  static const _sessionKey = 'f1_fantasy_session_id';
  static const _snapshotKey = 'f1_fantasy_web_snapshot';
  Future<void> _snapshotTail = Future<void>.value();

  /// apiKey pública que usa la propia web de formula1.com para el login
  /// (documentada por la comunidad: proyectos f1-fantasy-api y el cheat
  /// sheet de endpoints referenciados en docs/archive/PLAN_DESARROLLO.md sección 3.1).
  static const _publicApiKey = 'fLRgnHF4kXTBRSPjnKSVefdWaMzTB1DP';

  Future<String> loginWithPassword({
    required String username,
    required String password,
  }) async {
    try {
      // Flujo real (Plan A, un solo paso): POST by-password con la apiKey
      // pública; la respuesta trae data.subscriptionToken.
      final response = await _dio.post<Map<String, dynamic>>(
        '$_loginBaseUrl/v2/account/subscriber/authenticate/by-password',
        data: {'Login': username, 'Password': password},
        options: Options(
          headers: {
            'apiKey': _publicApiKey,
            'Content-Type': 'application/json',
            'User-Agent': 'RaceControl',
          },
        ),
      );
      final data = response.data?['data'] as Map<String, dynamic>?;
      final token = data?['subscriptionToken']?.toString();
      if (token == null || token.isEmpty) {
        throw FantasyAuthException(
          'Login aceptado pero sin subscriptionToken en la respuesta '
          '(claves recibidas: ${response.data?.keys.join(', ') ?? 'ninguna'}). '
          'Usa el acceso con navegador.',
          canTryBrowserLogin: true,
        );
      }

      await _storage.write(key: _tokenKey, value: token);
      final subscriberId = data?['subscriberId']?.toString();
      if (subscriberId != null) {
        await _storage.write(key: _sessionKey, value: subscriberId);
      }
      return token;
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      final blocked = statusCode == 403 || statusCode == 429;
      final unauthorized = statusCode == 401;
      final message = switch (statusCode) {
        401 =>
          'No se pudo iniciar sesion. Revisa el correo y la contrasena. '
              'Si en la web oficial si funciona, usa el acceso con navegador.',
        403 || 429 =>
          'Formula1.com ha bloqueado el acceso directo. Usa el acceso con navegador.',
        _ =>
          'No se pudo conectar con Formula1.com. Revisa la conexion e intentalo de nuevo.',
      };
      throw FantasyAuthException(
        message,
        likelyAntiBot: blocked,
        canTryBrowserLogin: blocked || unauthorized,
      );
    }
  }

  Future<void> saveExternalToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<String?> readStoredToken() => _storage.read(key: _tokenKey);

  /// WebView login can save a complete team snapshot even when the site's
  /// subscription token is HttpOnly and cannot be read from JavaScript.
  Future<bool> hasImportableSession() async {
    final token = await readStoredToken();
    if (token != null && token.isNotEmpty) return true;
    final snapshot = await readSessionSnapshot();
    return snapshot != null && snapshot.isNotEmpty;
  }

  Future<void> saveSessionSnapshot(
    String snapshotJson, {
    bool Function()? isCurrent,
  }) {
    return _serializeSnapshot(() async {
      if (isCurrent != null && !isCurrent()) return;
      final incoming = jsonDecode(snapshotJson) as Map<String, dynamic>;
      Map<String, dynamic>? previous;
      try {
        final raw = await _storage.read(key: _snapshotKey);
        if (raw != null) previous = jsonDecode(raw) as Map<String, dynamic>;
      } on FormatException {
        // A malformed old capture must not prevent replacing it with valid data.
      } on TypeError {
        // Older or incomplete stored data need not have a map envelope.
      }
      if (isCurrent != null && !isCurrent()) return;
      final merged = mergeFantasySnapshots(previous, incoming);
      await _storage.write(key: _snapshotKey, value: jsonEncode(merged));
    });
  }

  /// Cambia la captura guardada sin pasar por la fusión de una captura
  /// completa. [transform] devuelve null para no escribir nada.
  Future<void> updateSessionSnapshot(
    Map<String, dynamic>? Function(Map<String, dynamic> snapshot) transform,
  ) {
    return _serializeSnapshot(() async {
      final raw = await _storage.read(key: _snapshotKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final updated = transform(Map<String, dynamic>.from(decoded));
      if (updated == null) return;
      await _storage.write(key: _snapshotKey, value: jsonEncode(updated));
    });
  }

  Future<void> _serializeSnapshot(Future<void> Function() operation) {
    final pending = _snapshotTail.then((_) => operation());
    _snapshotTail = pending.catchError((Object _) {});
    return pending;
  }

  Future<String?> readSessionSnapshot() => _storage.read(key: _snapshotKey);

  Future<void> logout() => _serializeSnapshot(() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _sessionKey);
    await _storage.delete(key: _snapshotKey);
  });
}
