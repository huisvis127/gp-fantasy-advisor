import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';

double contrast(Color a, Color b) {
  final al = a.computeLuminance(), bl = b.computeLuminance();
  return (math.max(al, bl) + .05) / (math.min(al, bl) + .05);
}

void main() {
  tearDown(() => AppColors.brightness = Brightness.dark);
  test('semantic text and actions remain readable in both modes', () {
    for (final mode in Brightness.values) {
      AppColors.brightness = mode;
      for (final color in [
        AppColors.textPrimary,
        AppColors.textSecondary,
        AppColors.info,
        AppColors.ok,
        AppColors.warning,
        AppColors.error,
      ]) {
        expect(
          contrast(color, AppColors.surface1),
          greaterThanOrEqualTo(4.5),
          reason: '$mode panel text $color',
        );
      }
      expect(
        contrast(AppColors.ink, AppColors.onInk),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(AppColors.primary, AppColors.onPrimary),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
  test(
    'sporting or interface hex colors cannot be redefined in UI screens',
    () {
      final rawColor = RegExp(r'Color\s*\(\s*0x', caseSensitive: false);
      final offenders = Directory('lib/ui')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .where((file) => rawColor.hasMatch(file.readAsStringSync()))
          .map((file) => file.path)
          .toList();
      expect(
        offenders,
        isEmpty,
        reason: 'Use semantic tokens or the sporting identity registry.',
      );
    },
  );
}
