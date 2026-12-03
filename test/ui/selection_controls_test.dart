import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';

void main() {
  tearDown(() => AppColors.brightness = Brightness.dark);
  for (final mode in Brightness.values) {
    testWidgets('selected reminder labels stay readable in $mode', (
      tester,
    ) async {
      AppColors.brightness = mode;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Column(
              children: [
                FilterChip(
                  label: const Text('24 h antes'),
                  selected: true,
                  onSelected: (_) {},
                ),
                FilterChip(
                  label: const Text('12 h antes'),
                  selected: false,
                  onSelected: (_) {},
                ),
                ChoiceChip(
                  label: const Text('Español'),
                  selected: true,
                  onSelected: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      for (final (label, background) in [
        ('24 h antes', AppColors.ink),
        ('12 h antes', AppColors.surface1),
        ('Español', AppColors.ink),
      ]) {
        final style = DefaultTextStyle.of(
          tester.element(find.text(label)),
        ).style;
        expect(style.fontFamily, AppText.bodyFamily);
        final foreground = style.color!.computeLuminance();
        final surface = background.computeLuminance();
        expect(
          (math.max(foreground, surface) + .05) /
              (math.min(foreground, surface) + .05),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
