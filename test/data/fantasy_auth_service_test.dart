import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
