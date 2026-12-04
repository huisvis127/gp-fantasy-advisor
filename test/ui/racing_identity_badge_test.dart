import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/f1_visual_identity.dart';
import 'package:gp_fantasy_advisor/ui/widgets/racing_identity_badge.dart';

void main() {
  testWidgets('shows a separate race number and name at 360px', (tester) async {
    tester.view.physicalSize = const Size(360, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: RacingIdentityBadge(identity: visualIdentityFor('russell')),
          ),
        ),
      ),
    );

    expect(find.text('63'), findsOneWidget);
    expect(find.text('George'), findsOneWidget);
    expect(find.text('Russell'), findsOneWidget);
    expect(
      tester.getSize(find.byType(RacingIdentityBadge)).height,
      greaterThanOrEqualTo(42),
    );
    expect(
      find.bySemanticsLabel('George Russell, dorsal 63, Mercedes'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'uses a dash and a clear accessible label for an unknown number',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RacingIdentityBadge(
              compact: true,
              identity: visualIdentityFor('rookie_2026', name: 'Rookie Driver'),
            ),
          ),
        ),
      );

      expect(find.text('—'), findsOneWidget);
      expect(find.text('Driver'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Rookie Driver, dorsal no verificado'),
        findsOneWidget,
      );
    },
  );
}
