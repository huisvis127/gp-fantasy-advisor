import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';
import 'package:gp_fantasy_advisor/domain/rank_uncertainty.dart';
import 'package:gp_fantasy_advisor/core/f1_visual_identity.dart';
import 'package:gp_fantasy_advisor/ui/widgets/analysis_pick_card.dart';

RankUncertainty _u({int count = 100}) => RankUncertainty.fromJson({
  'season': 2025,
  'race': {
    'head': {'error_p25': -1, 'error_p75': 3, 'count': count},
    'middle': {'error_p25': -3, 'error_p75': 5, 'count': count},
    'back': {'error_p25': -6, 'error_p75': -1, 'count': count},
  },
});

void main() {
  test('zones are thirds of the grid', () {
    // 22 coches: tercios de ceil(22 / 3) = 8, como en Polewise Moto.
    expect(RankUncertainty.zoneOf(8, 22), 'head');
    expect(RankUncertainty.zoneOf(9, 22), 'middle');
    expect(RankUncertainty.zoneOf(16, 22), 'middle');
    expect(RankUncertainty.zoneOf(17, 22), 'back');
  });

  test('range is expected position plus quartiles, clamped to the grid', () {
    final u = _u();
    expect(u.raceRange(1.2, 22), const RankRange(1, 4));
    expect(u.raceRange(10, 22), const RankRange(7, 15));
    expect(u.raceRange(8, 22), const RankRange(7, 11));
    expect(u.raceRange(21.6, 22), const RankRange(16, 21));
  });

  test('too few cases or unknown data give no range', () {
    expect(_u(count: 5).raceRange(3, 22), isNull);
    expect(RankUncertainty.fromJson(const {}).raceRange(3, 22), isNull);
    expect(_u().raceRange(double.nan, 22), isNull);
  });

  test('bundled asset is the 2025 out-of-sample backtest', () {
    final json =
        jsonDecode(File('assets/rank_uncertainty.json').readAsStringSync())
            as Map<String, dynamic>;
    final u = RankUncertainty.fromJson(json);
    expect(u.season, 2025);
    expect(u.race.keys, containsAll(['head', 'middle', 'back']));
    for (final q in u.race.values) {
      expect(q.p25, lessThanOrEqualTo(q.p75));
      expect(q.count, greaterThanOrEqualTo(RankUncertainty.minCount));
    }
  });

  testWidgets('tapping the card flips to the per-session detail', (
    tester,
  ) async {
    var expanded = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => AnalysisPickCard(
              rank: 2,
              identity: visualIdentityFor(
                'leclerc',
                name: 'Charles Leclerc',
                teamName: 'Ferrari',
              ),
              teamName: 'Ferrari',
              points: 24,
              maxPoints: 30,
              priceMillions: 20,
              raceRange: const RankRange(2, 6),
              rangeSeason: 2025,
              expanded: expanded,
              onTap: () => setState(() => expanded = !expanded),
              sessions: [
                PickSessionRow(
                  label: 'Clasif.',
                  color: AppColors.segQualifying,
                  points: 6,
                  position: 3.4,
                ),
                PickSessionRow(
                  label: 'Carrera',
                  color: AppColors.segRace,
                  points: 18,
                  position: 3.1,
                  range: const RankRange(2, 6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('P2–P6'), findsOneWidget);
    expect(find.byType(MotoSessionBar), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('Charles Leclerc')));
    await tester.pumpAndSettle();
    expect(find.text('Habitual P2–P6'), findsOneWidget);
    expect(find.text('P3 · 6.0 pts'), findsOneWidget);
    expect(find.textContaining('en 2025'), findsOneWidget);
    expect(find.byType(MotoSessionBar), findsNothing);
    await tester.tap(find.bySemanticsLabel(RegExp('Charles Leclerc')));
    await tester.pumpAndSettle();
    expect(find.byType(MotoSessionBar), findsOneWidget);
  });
}
