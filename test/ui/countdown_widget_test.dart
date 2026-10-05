import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/ui/screens/home/countdown_widget.dart';

void main() {
  testWidgets(
    'countdown fits a 360 px viewport and exposes one spoken summary',
    (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: CountdownWidget(
                targetDate: DateTime.now().add(
                  const Duration(days: 4, hours: 3, minutes: 2),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('DÍAS'), findsOneWidget);
      expect(find.text('HORAS'), findsOneWidget);
      expect(find.text('MIN'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'Faltan 4 días, 3 horas')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      semantics.dispose();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets('past start time announces the race status', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CountdownWidget(
            targetDate: DateTime.now().subtract(const Duration(minutes: 1)),
          ),
        ),
      ),
    );

    expect(find.text('CARRERA EN MARCHA O FINALIZADA'), findsOneWidget);
    expect(
      find.bySemanticsLabel('La hora de inicio de la carrera ya ha pasado'),
      findsOneWidget,
    );

    semantics.dispose();
  });
}
