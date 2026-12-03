import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gp_fantasy_advisor/core/local_diagnostics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'successful data status is opt-in, bounded and only allows numeric metadata',
    () async {
      final diagnostics = LocalDiagnostics();
      await diagnostics.recordDataStatus('openf1', {'drivers': 22});
      expect((await diagnostics.read())['dataStatus'], isNull);
      await diagnostics.setEnabled(true);
      for (var i = 0; i < 25; i++) {
        await diagnostics.recordDataStatus('openf1', {
          'drivers': 22,
          'PRIVATE_ID': 123,
          'partial': 1,
        });
      }
      await diagnostics.recordDataStatus('PRIVATE_SOURCE', {'drivers': 22});
      expect(
        (await diagnostics.read())['dataStatus'],
        hasLength(LocalDiagnostics.maxErrors),
      );
      final exported = await diagnostics.exportText();
      expect(exported, contains('drivers: 22'));
      expect(exported, isNot(contains('PRIVATE')));
      await diagnostics.setEnabled(false);
      expect((await diagnostics.read())['dataStatus'], isNull);
    },
  );

  test('diagnostics are opt-in and sanitize private error details', () async {
    final diagnostics = LocalDiagnostics();
    await diagnostics.recordTab('summary');
    expect((await diagnostics.read())['counts'], isEmpty);

    await diagnostics.setEnabled(true);
    await diagnostics.recordTab('fantasy.ideal');
    await diagnostics.recordError(
      'sync',
      Exception(
        'https://example.test/api?token=secret user@example.test Bearer abc.def',
      ),
    );

    final exported = await diagnostics.exportText();
    expect(exported, contains('fantasy.ideal: 1 aperturas'));
    expect(exported, contains('Exception'));
    expect(exported, isNot(contains('secret')));
    expect(exported, isNot(contains('abc.def')));
  });

  test('disabling diagnostics clears locally stored data', () async {
    final diagnostics = LocalDiagnostics();
    await diagnostics.setEnabled(true);
    await diagnostics.recordTab('analysis');
    await diagnostics.setEnabled(false);
    expect((await diagnostics.read())['counts'], isEmpty);
  });

  test(
    'capture failure exports stage and coverage without session or manager data',
    () async {
      final diagnostics = LocalDiagnostics();
      final failure = {
        'errorStage': 'league',
        'error': 'Bearer SECRET_RAW_ERROR',
        'session': {'token': 'SECRET_TOKEN'},
        'leagueCaptureCoverage': {
          'PRIVATE_LEAGUE_ID': {
            'expectedTeams': 4,
            'currentTeams': 0,
            'completedTeams': 0,
            'completedGameDay': 16,
            'unrecognizedTeams': 0,
            'failures': {
              'current': {
                'request_failed': 0,
                'empty_roster': 1,
                'partial_roster': 3,
              },
              'completed': {
                'request_failed': 0,
                'empty_roster': 0,
                'partial_roster': 4,
              },
            },
            'userGuid': 'PRIVATE_MANAGER',
          },
        },
      };
      await diagnostics.recordFantasyCaptureFailure(failure);
      expect((await diagnostics.read())['errors'], isEmpty);
      await diagnostics.setEnabled(true);
      await diagnostics.recordFantasyCaptureFailure(failure);
      final exported = await diagnostics.exportText();
      expect(exported, contains('[f1-capture] etapa=league'));
      expect(exported, contains('expectedTeams=4'));
      expect(exported, contains('current.partial_roster=3'));
      expect(exported, contains('completed.partial_roster=4'));
      expect(exported, isNot(contains('SECRET')));
      expect(exported, isNot(contains('PRIVATE')));
      await diagnostics.recordFantasyCaptureFailure({
        'errorStage': 'secret-token',
      });
      expect(await diagnostics.exportText(), isNot(contains('secret-token')));
    },
  );

  test('parallel tab and error updates do not overwrite one another', () async {
    final diagnostics = LocalDiagnostics();
    await diagnostics.setEnabled(true);
    await Future.wait([
      for (var i = 0; i < 40; i++) diagnostics.recordTab('analysis'),
      for (var i = 0; i < 30; i++)
        diagnostics.recordError('sync', Exception('network timeout $i')),
    ]);

    final data = await diagnostics.read();
    expect((data['counts'] as Map)['analysis'], 40);
    expect((data['errors'] as List), hasLength(LocalDiagnostics.maxErrors));
  });
}
