import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/app_providers.dart';
import 'package:gp_fantasy_advisor/core/providers.dart';
import 'package:gp_fantasy_advisor/data/sources/fantasy_api.dart';
import 'package:gp_fantasy_advisor/domain/models/live_fantasy.dart';

class _Intermittent extends FantasyApi {
  _Intermittent() : super(Dio(), publicBaseUrl: 'https://example.test');
  int attempts = 0;

  @override
  Future<LiveFantasySnapshot> getLiveSnapshot(int season) async {
    attempts++;
    if (attempts == 2) throw StateError('offline');
    return LiveFantasySnapshot(
      season: season, round: 1, meetingName: 'Australia', sessionName: 'Race',
      isLive: true, isLocked: true,
      updatedAt: DateTime.utc(season, 3, 1, 0, attempts), assets: const [],
    );
  }
}

void main() {
  testWidgets('Directo conserves the last timestamp and retries automatically',
      (tester) async {
    final api = _Intermittent();
    final container = ProviderContainer(overrides: [
      fantasyApiProvider.overrideWithValue(api),
      currentSeasonProvider.overrideWithValue(2026),
    ]);
    try {
      container.listen(liveFantasyProvider, (_, _) {});
      await tester.pump();
      final first = container.read(liveFantasyProvider).requireValue;
      expect(first.isStale, isFalse);
      await tester.pump(const Duration(seconds: 20));
      final stale = container.read(liveFantasyProvider).requireValue;
      expect(stale.isStale, isTrue);
      expect(stale.updatedAt, first.updatedAt);
      await tester.pump(const Duration(seconds: 5));
      expect(container.read(liveFantasyProvider).requireValue.isStale, isFalse);
      expect(api.attempts, 3);
    } finally {
      container.dispose();
    }
    await tester.pump(const Duration(minutes: 5));
    expect(api.attempts, 3);
  });
}
