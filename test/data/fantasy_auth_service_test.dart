import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a capture replaced while reading storage never overwrites the saved snapshot',
    () async {
      const channel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      final started = Completer<void>();
      final release = Completer<void>();
      var current = true;
      var writes = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'read') {
              started.complete();
              await release.future;
              return jsonEncode({'guid': 'account', 'gameDay': 1});
            }
            if (call.method == 'write') writes++;
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final auth = FantasyAuthService(
        Dio(),
        loginBaseUrl: 'https://example.test',
        storage: const FlutterSecureStorage(),
      );
      final pending = auth.saveSessionSnapshot(
        jsonEncode({'guid': 'account', 'gameDay': 2}),
        isCurrent: () => current,
      );
      await started.future;
      current = false;
      release.complete();
      await pending;
      expect(writes, 0);
    },
  );

  test(
    'WebView snapshot is an importable session without a readable token',
    () async {
      const storageChannel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      final values = <String, String>{
        'f1_fantasy_web_snapshot': '{"teams":{}}',
      };
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(storageChannel, (call) async {
            final args = call.arguments as Map?;
            final key = args?['key']?.toString();
            if (call.method == 'read') return values[key];
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(storageChannel, null),
      );

      final auth = FantasyAuthService(
        Dio(),
        loginBaseUrl: 'https://example.test',
        storage: const FlutterSecureStorage(),
      );

      expect(await auth.hasImportableSession(), isTrue);
      expect(await auth.readStoredToken(), isNull);
    },
  );
}
