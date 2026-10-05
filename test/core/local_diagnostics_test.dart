import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gp_fantasy_advisor/core/local_diagnostics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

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
