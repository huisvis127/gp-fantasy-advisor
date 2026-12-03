const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const test = require('node:test');

const suite = path.join(__dirname, 'capture_league_limit_test.cjs');
const source = fs.readFileSync(path.join(__dirname, '../../lib/ui/screens/login/fantasy_login_webview_screen.dart'), 'utf8');
const mutations = [
  ['omit member GUID recovery',
    "if ([...recognizedLeagueTeams.values()].some(job => !job.owner && !job.isCurrentUser)) {",
    'if (false) {'],
  ['send entry ID as opponent GUID', 'encodeURIComponent(job.owner)', 'encodeURIComponent(job.memberKey)'],
  ['ignore team number while resolving GUID', 'if (!rowTeamNos.includes(job.teamNo)) continue;', 'if (false) continue;'],
  ['accept duplicate player IDs as a complete roster', 'complete:ids.size - replaced.size === 7', 'complete:rows.length === 7'],
  ['discard valid Final Fix lineups', 'complete:ids.size - replaced.size === 7', 'complete:ids.size === 7'],
  ['ignore official nested player collection', "if (Array.isArray(id) || typeof id === 'object') addPick(id, true);", 'if (false) addPick(id, true);'],
  ['request completed roster with current phase', "fetchRoster(job, completedGameDay, completedPhaseId, 'completed')", "fetchRoster(job, completedGameDay, schedulePhaseId, 'completed')"],
];

function runSuite(sourcePath) {
  const env = { ...process.env, F1_CAPTURE_TEST_SOURCE: sourcePath };
  // A nested Node test process must start its own runner; inheriting this
  // variable can make `node --test` exit successfully without running tests.
  delete env.NODE_TEST_CONTEXT;
  const result = spawnSync(process.execPath, ['--test', suite], {
    env,
    encoding: 'utf8', timeout: 20000,
  });
  assert.equal(result.error, undefined, 'suite must finish without a process or timeout error');
  assert.equal(result.signal, null);
  const executed = result.stdout.match(/tests (\d+)\b/);
  assert.ok(executed && Number(executed[1]) >= 26, 'the behavioral suite must actually execute, including the four-team regression');
  return result;
}

test('capture tests pass on current code and detect deliberate regressions', () => {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'f1-capture-mutations-'));
  const sourcePath = path.join(directory, 'capture.dart');
  try {
    fs.writeFileSync(sourcePath, source);
    const baseline = runSuite(sourcePath);
    assert.equal(baseline.status, 0, baseline.stdout + baseline.stderr);
    for (const [name, before, after] of mutations) {
      assert.ok(source.includes(before), `mutation anchor exists: ${name}`);
      fs.writeFileSync(sourcePath, source.replace(before, after));
      const result = runSuite(sourcePath);
      assert.notEqual(result.status, 0, `tests failed to detect: ${name}`);
      assert.match(result.stdout, /fail [1-9]/, `a test assertion must detect: ${name}`);
      assert.doesNotMatch(result.stderr, /SyntaxError/, 'invalid source is not proof of regression detection');
      console.log(`Detected regression: ${name}`);
    }
  } finally {
    if (fs.existsSync(sourcePath)) fs.unlinkSync(sourcePath);
    fs.rmdirSync(directory);
  }
});
