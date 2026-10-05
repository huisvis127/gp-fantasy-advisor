const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');

const dartPath = path.resolve(
  __dirname,
  '../../lib/ui/screens/login/fantasy_login_webview_screen.dart',
);
const dartSource = fs.readFileSync(dartPath, 'utf8');
const invocation = "await _controller.runJavaScript(r'''";
const captureMethodIndex = dartSource.indexOf('Future<void> _captureOfficialSnapshot(');
assert.notEqual(captureMethodIndex, -1, 'capture method exists');
const invocationIndex = dartSource.indexOf(invocation, captureMethodIndex);
assert.notEqual(invocationIndex, -1, 'capture script invocation exists');
const scriptStart = invocationIndex + invocation.length;
const scriptEnd = dartSource.indexOf("''');", scriptStart);
assert.notEqual(scriptEnd, -1, 'capture script terminator exists');
const captureScript = dartSource.slice(scriptStart, scriptEnd);

const fixtures = [
  {
    GamedayId: 1,
    GamedayName: 'Round 1',
    GDIsLocked: 1,
    SessionType: 'race',
    PhaseId: 1,
  },
  {
    GamedayId: 2,
    GamedayName: 'Round 2',
    GDIsCurrent: 1,
    GDIsLocked: 1,
    SessionType: 'race',
    PhaseId: 1,
  },
];

function memberRows(count) {
  return Array.from({ length: count }, (_, index) => ({
    yUserGuid: index === 0 ? 'self' : `user-${index}`,
    teamNo: 1,
    userRank: index + 1,
  }));
}

async function capture({
  leagues,
  scheduleFixtures = fixtures,
  requestedId,
  boardSizes = {},
  boardReportedSizes = {},
  malformedBoards = [],
  boardDelayMs = 0,
  hangJsonAt,
  metaFalseAt,
  fastTimeout = false,
  cancelFirstRequest = false,
}) {
  const calls = [];
  const requests = [];
  let historyInFlight = 0;
  let maxHistoryInFlight = 0;
  let posted;
  const messages = [];
  const context = {
    AbortController,
    setTimeout,
    clearTimeout,
    document: { cookie: 'TEAM_BUSTER=team-123; LEAGUE_BUSTER=league-456' },
    window: { f1RequestedLeagueId: requestedId, f1CaptureRequestId: 1 },
    F1Bridge: {
      postMessage(message) {
        posted = JSON.parse(message);
        messages.push(posted);
      },
    },
    setTimeout: (callback, delay) => setTimeout(callback, fastTimeout ? Math.min(delay, 5) : delay),
    fetch: async (url, options = {}) => {
      const pathname = String(url);
      calls.push(pathname);
      requests.push({ url: pathname, options });
      if (hangJsonAt && pathname.includes(hangJsonAt)) {
        return { ok: true, status: 200, json: () => new Promise(() => {}) };
      }
      if (metaFalseAt && pathname.includes(metaFalseAt)) {
        return jsonResponse({ Meta: { Success: false } });
      }
      if (pathname.includes('/feeds/leaderboard/privateleague/list_2_')) {
        historyInFlight++;
        maxHistoryInFlight = Math.max(maxHistoryInFlight, historyInFlight);
        await new Promise((resolve) => setTimeout(resolve, 2));
        historyInFlight--;
      }
      if (pathname.includes('/feeds/leaderboard/privateleague/list_1_')) {
        if (boardDelayMs) {
          await new Promise((resolve) => setTimeout(resolve, boardDelayMs));
        }
        const leagueId = pathname.match(/list_1_(.+?)_0_1\.json/)[1];
        if (malformedBoards.includes(leagueId)) {
          return jsonResponse({ Data: { Value: { status: 'unexpected-shape' } } });
        }
        const value = { userRank: memberRows(boardSizes[leagueId] ?? 2) };
        if (boardReportedSizes[leagueId] !== undefined) {
          value.total_records = boardReportedSizes[leagueId];
        }
        return jsonResponse({
          Data: { Value: value },
        });
      }
      if (pathname.startsWith('/services/session/login') && cancelFirstRequest) {
        return new Promise((resolve, reject) => {
          setTimeout(() => {
            context.window.f1CaptureRequestId = 2;
            context.window.f1CaptureAbortControllers.forEach((controller) => controller.abort());
          }, 1);
          options.signal.addEventListener('abort', () => reject(new Error('aborted')));
        });
      }
      if (pathname.startsWith('/services/session/login')) {
        return jsonResponse({ Data: { Value: { GUID: 'self' } } });
      }
      if (pathname.startsWith('/feeds/v2/schedule/')) {
        return jsonResponse({ Data: { fixtures: scheduleFixtures } });
      }
      if (pathname.includes('/getusergamedaysv1/')) {
        return jsonResponse({
          Data: {
            Value: [
              { teamno: 1, cugdid: 2, mddetails: { '2': { phId: 1 } } },
            ],
          },
        });
      }
      if (pathname.includes('/leaguelandingv1')) {
        return jsonResponse({ Data: { Value: leagues } });
      }
      if (pathname.includes('/getteam/') || pathname.includes('/opponentteam/')) {
        return jsonResponse({ Data: { Value: { userTeam: [{ driverId: 'd1' }] } } });
      }
      if (pathname.includes('/list_2_')) {
        return jsonResponse({ Data: { Value: { userRank: [] } } });
      }
      throw new Error(`Unexpected fetch: ${pathname}`);
    },
  };

  await vm.runInNewContext(captureScript, context, { timeout: 5000 });
  assert.ok(posted, 'capture script posts its snapshot');
  return { posted, calls, requests, messages, maxHistoryInFlight };
}

function jsonResponse(body) {
  return {
    ok: true,
    status: 200,
    async json() {
      return body;
    },
  };
}

test('known oversized requested league is marked blocked before board/history/team requests', async () => {
  const { posted, calls } = await capture({
    requestedId: 'large',
    leagues: [
      { LeagueId: 'large', LeagueType: 'private', TeamCount: 21, MaxTeams: 50 },
      { LeagueId: 'small', LeagueType: 'private', TeamCount: 2 },
    ],
  });

  assert.deepEqual(posted.leagueAccess.large, { teamCount: 21, blocked: true });
  assert.deepEqual(posted.leaderboards, {});
  assert.deepEqual(posted.leagueHistory, {});
  assert.deepEqual(posted.leagueTeamDetails, {});
  assert.equal(calls.some((url) => url.includes('list_1_large_')), false);
  assert.equal(calls.some((url) => url.includes('list_2_large_')), false);
  assert.equal(calls.some((url) => url.includes('/opponentteam/')), false);
  assert.equal(calls.some((url) => url.includes('list_1_small_')), false);
});

test('unknown size is checked from one board and oversized league data is not cached', async () => {
  const { posted, calls } = await capture({
    requestedId: 'unknown',
    boardSizes: { unknown: 20 },
    boardReportedSizes: { unknown: 21 },
    leagues: [{ LeagueId: 'unknown', LeagueType: 'private', MaxTeams: 100 }],
  });

  assert.deepEqual(posted.leagueAccess.unknown, { teamCount: 21, blocked: true });
  assert.deepEqual(posted.leaderboards, {});
  assert.deepEqual(posted.leagueHistory, {});
  assert.deepEqual(posted.leagueTeamDetails, {});
  assert.equal(calls.filter((url) => url.includes('list_1_unknown_')).length, 1);
  assert.equal(calls.some((url) => url.includes('list_2_unknown_')), false);
  assert.equal(calls.some((url) => url.includes('/opponentteam/')), false);
});

test('nested board total overrides a first page of only twenty entries', async () => {
  const { posted, calls } = await capture({
    requestedId: 'paged',
    boardSizes: { paged: 20 },
    boardReportedSizes: { paged: 5000 },
    leagues: [{ LeagueId: 'paged', LeagueType: 'private' }],
  });

  assert.deepEqual(posted.leagueAccess.paged, { teamCount: 5000, blocked: true });
  assert.deepEqual(posted.leaderboards, {});
  assert.deepEqual(posted.leagueHistory, {});
  assert.deepEqual(posted.leagueTeamDetails, {});
  assert.equal(calls.filter((url) => url.includes('list_1_paged_')).length, 1);
  assert.equal(calls.some((url) => url.includes('list_2_paged_')), false);
  assert.equal(calls.some((url) => url.includes('/opponentteam/')), false);
});

test('captures only the requested permitted league with bounded sequential history', async () => {
  const { posted, calls, requests, messages, maxHistoryInFlight } = await capture({
    requestedId: 'selected',
    boardSizes: { selected: 2, other: 3 },
    leagues: [
      { LeagueId: 'other', LeagueType: 'private', TeamCount: 3 },
      { LeagueId: 'selected', LeagueType: 'private', TeamCount: 2 },
    ],
  });

  assert.deepEqual(posted.leagueAccess.selected, { teamCount: 2, blocked: false });
  assert.deepEqual(posted.leagueAccess.other, { teamCount: 3, blocked: false });
  assert.ok(posted.leaderboards.selected);
  assert.equal(posted.leaderboards.other, undefined);
  assert.ok(posted.leagueHistory.selected);
  assert.equal(posted.leagueHistory.other, undefined);
  assert.equal(calls.some((url) => url.includes('list_1_other_')), false);
  assert.equal(calls.some((url) => url.includes('list_2_other_')), false);
  assert.equal(calls.filter((url) => url.includes('list_2_selected_')).length, 2);
  assert.equal(maxHistoryInFlight, 1);
  assert.ok(requests.filter((request) => request.url.includes('/services/user/gameplay/'))
    .every((request) => /buster=\d+/.test(request.url) && request.options.cache === 'no-store'));
  assert.ok(requests.filter((request) => request.url.includes('list_1_selected_') || request.url.includes('list_2_selected_'))
    .every((request) => /buster=\d+/.test(request.url) && request.options.cache === 'no-store'));
  assert.deepEqual(
    messages.filter((message) => message.progressStage).map((message) => message.progressStage),
    ['schedule', 'teams', 'leagues', 'completed-teams'],
  );
});

test('blocked selected league does not fall back to another allowed league', async () => {
  const { posted, calls } = await capture({
    requestedId: 'large',
    leagues: [
      { LeagueId: 'large', LeagueType: 'private', MemberCount: 30 },
      { LeagueId: 'allowed', LeagueType: 'private', MemberCount: 2 },
    ],
  });

  assert.equal(posted.error, undefined);
  assert.deepEqual(posted.leagueAccess.large, { teamCount: 30, blocked: true });
  assert.equal(calls.some((url) => url.includes('list_1_allowed_')), false);
  assert.equal(calls.some((url) => url.includes('list_2_allowed_')), false);
  assert.deepEqual(posted.leaderboards, {});
});

test('unverifiable board fails visibly without requesting history or opponent teams', async () => {
  const { posted, calls } = await capture({
    requestedId: 'unknown-shape',
    malformedBoards: ['unknown-shape'],
    leagues: [
      { LeagueId: 'unknown-shape', LeagueType: 'private', TeamCount: 4 },
    ],
  });

  assert.equal(posted.errorStage, 'league');
  assert.match(posted.error, /verificar el tamaño/);
  assert.equal(posted.teams, undefined);
  assert.equal(calls.some((url) => url.includes('list_2_unknown-shape_')), false);
  assert.equal(calls.some((url) => url.includes('/opponentteam/')), false);
});

test('captures last-completed GP lineups using that fixture phase without exceeding twenty', async () => {
  const scheduleFixtures = [
    {
      GamedayId: 2,
      GamedayName: 'Round 2',
      GDIsLocked: 1,
      SessionType: 'Race',
      MatchStatus: 4,
      GDStatus: 4,
      PhaseId: 9,
    },
    {
      GamedayId: 3,
      GamedayName: 'Singapore',
      GDIsCurrent: 1,
      GDIsLocked: 1,
      SessionType: 'Race',
      MatchStatus: 1,
      GDStatus: 1,
      PhaseId: 11,
    },
  ];
  const { posted, calls } = await capture({
    requestedId: 'selected',
    scheduleFixtures,
    boardSizes: { selected: 20 },
    leagues: [{ LeagueId: 'selected', LeagueType: 'private', TeamCount: 20 }],
  });

  assert.equal(posted.leagueCompletedTeamDetails.selected['self:1'].gameDay, 2);
  const completedDetailCalls = calls.filter((url) =>
    url.includes('/getteam/1/') || url.includes('/opponentteam/'),
  ).filter((url) => /\/2\/9(?:\?|$)/.test(url));
  assert.ok(completedDetailCalls.length <= 20);
  assert.ok(completedDetailCalls.length > 0);
  assert.equal(calls.some((url) => /\/3\/11(?:\?|$)/.test(url)), true);
  assert.deepEqual(posted.leagueEvents.filter((event) => event.isComplete).map((event) => event.gameDayId), [2]);
});

test('fails safely when the official API returns Meta.Success=false', async () => {
  const { posted, calls } = await capture({
    requestedId: 'selected',
    metaFalseAt: '/getusergamedaysv1/',
    leagues: [],
  });

  assert.equal(posted.errorStage, 'teams');
  assert.match(posted.error, /Meta\.Success=false/);
  assert.equal(calls.some((url) => url.includes('/leaguelandingv1')), false);
});

test('times out if a response body never resolves', async () => {
  const { posted } = await capture({
    hangJsonAt: '/services/session/login',
    fastTimeout: true,
    leagues: [],
  });

  assert.equal(posted.errorStage, 'session');
  assert.match(posted.error, /15 segundos/);
});

test('aborts and rejects a stale request when a newer capture starts', async () => {
  const { posted, calls, messages, requests } = await capture({
    cancelFirstRequest: true,
    leagues: [],
  });

  assert.equal(posted.errorStage, 'session');
  assert.match(posted.error, /sustituida por una solicitud más reciente/);
  assert.equal(calls.length, 1);
  assert.equal(posted.captureRequestId, 1);
  assert.equal(messages.some((message) => message.captureRequestId === 2), false);
  assert.equal(requests[0].options.signal.aborted, true);
});

test('Dart bridge rejects callbacks from an obsolete capture id', () => {
  assert.match(dartSource, /decoded\['captureRequestId'\] != _captureRequestId/);
});
