import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gp_fantasy_advisor/core/advisor_history.dart';
import 'package:gp_fantasy_advisor/core/fantasy_standings_provider.dart';
import 'package:gp_fantasy_advisor/domain/models/advisor_capture.dart';
import 'package:gp_fantasy_advisor/ui/screens/fantasy/history_screen.dart';

class _StoredHistory extends AdvisorHistoryNotifier {
  @override
  Future<List<AdvisorCapture>> build() async => [];
}

void main() {
  testWidgets(
    'advisor history fits narrow screen and keeps pending points unavailable',
    (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final capture = AdvisorCapture(
        season: 2026,
        round: 1,
        raceName: 'Australian Grand Prix',
        stage: 'CON FP1 + FP2',
        savedAt: DateTime.utc(2026, 3, 6, 10),
        deadline: DateTime.utc(2026, 3, 7, 4),
        driverIds: const ['a', 'b', 'c', 'd', 'e'],
        constructorIds: const ['f', 'g'],
        boostedDriverId: 'a',
        bankMillions: 3.2,
        costMillions: 96.8,
        expectedPoints: 160.5,
        transfersIn: const [],
        transfersOut: const [],
        transferPenalty: 0,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            advisorHistoryProvider.overrideWith(_StoredHistory.new),
            advisorResultsProvider.overrideWith(
              (ref) async => [AdvisorHistoryRound(capture, null, 0)],
            ),
            personalHistoryProvider.overrideWith((ref) async => []),
            fantasyAssetNameProvider.overrideWith((ref) async => const {}),
          ],
          child: const MaterialApp(home: Scaffold(body: HistoryScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Puntos pendientes o incompletos'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('2026 · Australian Grand Prix'));
      await tester.tap(find.text('2026 · Australian Grand Prix'));
      await tester.pumpAndSettle();
      expect(find.text('A ×2 · B · C · D · E'), findsOneWidget);
      expect(find.text('Proyección'), findsOneWidget);
      expect(find.text('160.5 pts'), findsOneWidget);
      expect(find.bySemanticsLabel('A, dorsal no verificado'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
