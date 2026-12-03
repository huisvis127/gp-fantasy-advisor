import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gp_fantasy_advisor/core/providers.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_auth_service.dart';
import 'package:gp_fantasy_advisor/ui/screens/login/fantasy_login_screen.dart';

class _AuthServiceFake extends FantasyAuthService {
  _AuthServiceFake() : super(Dio(), loginBaseUrl: 'https://example.test');

  var logoutCalled = false;

  @override
  Future<void> logout() async {
    logoutCalled = true;
  }
}

void main() {
  testWidgets('explains browser and direct credential handling', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: FantasyLoginScreen())),
    );

    expect(
      find.textContaining('La contraseña se introduce en la web oficial'),
      findsOneWidget,
    );
    expect(find.textContaining('nunca pasa por esta app'), findsNothing);

    await tester.tap(find.text('Mostrar acceso directo experimental'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('envía tu usuario y contraseña desde la app'),
      findsOneWidget,
    );
  });

  testWidgets('confirms before clearing the locally saved F1 session', (
    tester,
  ) async {
    final auth = _AuthServiceFake();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fantasyAuthServiceProvider.overrideWithValue(auth)],
        child: const MaterialApp(home: FantasyLoginScreen()),
      ),
    );

    await tester.tap(find.text('BORRAR DATOS DE F1 GUARDADOS'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Esto no elimina tu cuenta oficial'),
      findsOneWidget,
    );
    expect(auth.logoutCalled, isFalse);

    await tester.tap(find.text('CANCELAR'));
    await tester.pumpAndSettle();
    expect(auth.logoutCalled, isFalse);

    await tester.tap(find.text('BORRAR DATOS DE F1 GUARDADOS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BORRAR DATOS'));
    await tester.pumpAndSettle();
    expect(auth.logoutCalled, isTrue);
  });
}
