const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');

const dartPath = process.env.F1_CAPTURE_TEST_SOURCE || path.resolve(
  __dirname,
  '../../lib/ui/screens/login/fantasy_login_webview_screen.dart',
);
const dartSource = fs.readFileSync(dartPath, 'utf8');
const invocation = "await _webView.runJavaScript(r'''";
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
  boardRows: customBoardRows,
  historyRows = [],
  serviceMemberRows,
  serviceMemberPages,
  serviceMemberTotal,
  ownTeamsFail = false,
  rosterResponses,
  malformedBoards = [],
  boardDelayMs = 0,
  hangJsonAt,
  metaFalseAt,
  emptyRosters = false,
  rostersByGameDay = {},
  fastTimeout = false,
  cancelFirstRequest = false,
}) {
  const calls = [];
  const requests = [];
  let historyInFlight = 0;
  let maxHistoryInFlight = 0;
  let posted;
  const messages = [];
  const unexpectedRequests = [];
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
      const route = pathname.split('?')[0];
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
        const value = {
          userRank: customBoardRows ?? memberRows(boardSizes[leagueId] ?? 2),
        };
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
        return jsonResponse({ Data: { Value: { GUID: 'self', SocialId: 'self-social' } } });
      }
      if (pathname.startsWith('/feeds/v2/schedule/')) {
        return jsonResponse({ Data: { fixtures: scheduleFixtures } });
      }
      if (pathname.includes('/getusergamedaysv1/')) {
        if (ownTeamsFail) return { ok: false, status: 503 };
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
      if (/^\/services\/user\/league\/self\/getuserleaguemembers\/1\/[^/]+\/\d+\/\d+\/\d+\/100\/$/.test(route)) {
        if (serviceMemberPages) {
          const page = Number(route.split('/').at(-3));
          return jsonResponse({ Data: { Value: { memRank: serviceMemberPages[page - 1] ?? [], total_records: serviceMemberTotal } } });
        }
        return serviceMemberRows !== undefined
          ? jsonResponse({ Data: { Value: { memRank: serviceMemberRows } } })
          : { ok: false, status: 503 };
      }
      if (pathname.includes('/getteam/') || pathname.includes('/opponentteam/')) {
        if (rosterResponses) {
          if (!Object.hasOwn(rosterResponses, route)) {
            unexpectedRequests.push(route);
            return { ok: false, status: 404 };
          }
          return jsonResponse(rosterResponses[route]);
        }
        if (!/^\/services\/user\/(gameplay\/self\/getteam|opponentteam\/opponentgamedayplayerteamget)\/1\/[^/]+\/\d+\/\d+(?:\/\d+)?$/.test(route)) {
          unexpectedRequests.push(route);
          return { ok: false, status: 404 };
        }
        const segments = pathname.split('/');
        const day = Number(segments.at(-2));
        const roster = rostersByGameDay[day] ?? (emptyRosters ? [] : fullRoster());
        return jsonResponse({ Data: { Value: { userTeam: roster } } });
      }
      if (pathname.includes('/list_2_')) {
        return jsonResponse({ Data: { Value: { userRank: historyRows } } });
      }
      unexpectedRequests.push(route);
      return { ok: false, status: 404 };
    },
  };

  await vm.runInNewContext(captureScript, context, { timeout: 5000 });
  assert.ok(posted, 'capture script posts its snapshot');
  assert.deepEqual(unexpectedRequests, [], 'unexpected API routes must fail the test, even when production catches HTTP errors');
  assert.ok(requests.every(({ options }) => options.credentials === 'include'), 'requests must use the authenticated WebView session');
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

function fullRoster() {
  return Array.from({ length: 7 }, (_, index) => ({ playerId: `driver-${index + 1}` }));
}

module.exports = { capture };

if (require.main === module) {

test('recovers every team from a truncated ranking using paged membership', async () => {
  const rows = memberRows(30);
  const { posted, calls } = await capture({
    requestedId: 'paged-small',
    leagues: [{ LeagueId: 'paged-small', LeagueType: 0, TeamCount: 30 }],
    boardRows: rows.slice(0, 20),
    serviceMemberPages: [rows.slice(0, 20), rows.slice(20)],
    serviceMemberTotal: 30,
  });
  assert.equal(posted.error, undefined);
  assert.equal(posted.leagueCaptureCoverage['paged-small'].expectedTeams, 30);
  assert.equal(posted.leagueCaptureCoverage['paged-small'].currentTeams, 30);
  assert.equal(posted.leagueCaptureCoverage['paged-small'].standingsTeams, 30);
  assert.equal(Object.keys(posted.leagueTeamDetails['paged-small']).length, 30);
  assert.ok(calls.some(url => /\/2\/100\//.test(url)));
});

test('captures standings and rivals even when the own-team service fails', async () => {
  const { posted } = await capture({
    requestedId: 'independent',
    leagues: [{ LeagueId: 'independent', LeagueType: 0, TeamCount: 1 }],
    boardRows: [{ userGuid: 'rival', teamNo: 1 }],
    ownTeamsFail: true,
  });
  assert.equal(posted.error, undefined);
  assert.ok(posted.leaderboards.independent);
  assert.equal(posted.leagueCaptureCoverage.independent.currentTeams, 1);
  assert.deepEqual(posted.teamDetails, {});
});

test('known oversized requested league is marked blocked before board/history/team requests', async () => {
  const { posted, calls } = await capture({
    requestedId: 'large',
    leagues: [
      { LeagueId: 'large', LeagueType: 'private', TeamCount: 31, MaxTeams: 50 },
      { LeagueId: 'small', LeagueType: 'private', TeamCount: 2 },
    ],
  });

  assert.deepEqual(posted.leagueAccess.large, { teamCount: 31, blocked: true });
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
    boardReportedSizes: { unknown: 31 },
    leagues: [{ LeagueId: 'unknown', LeagueType: 'private', MaxTeams: 100 }],
  });

  assert.deepEqual(posted.leagueAccess.unknown, { teamCount: 31, blocked: true });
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

test('captures only the requested permitted league with bounded history concurrency', async () => {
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
  assert.ok(maxHistoryInFlight >= 2 && maxHistoryInFlight <= 3);
  assert.deepEqual(
    calls.filter((url) => url.includes('list_2_selected_'))
      .map((url) => Number(url.match(/list_2_selected_(\d+)_/)[1])),
    [2, 1],
  );
  assert.ok(requests.filter((request) => request.url.includes('/services/user/gameplay/'))
    .every((request) => /buster=\d+/.test(request.url) && request.options.cache === 'no-store'));
  assert.ok(requests.filter((request) => request.url.includes('list_1_selected_') || request.url.includes('list_2_selected_'))
    .every((request) => /buster=\d+/.test(request.url) && request.options.cache === 'no-store'));
  assert.deepEqual(
    messages.filter((message) => message.progressStage).map((message) => message.progressStage),
    ['schedule', 'teams', 'leagues', 'completed-teams', 'teams'],
  );
});

test('loads league history newest first with at most three requests in flight', async () => {
  const scheduleFixtures = Array.from({ length: 5 }, (_, index) => ({
    GamedayId: index + 1,
    GamedayName: `Round ${index + 1}`,
    GDIsCurrent: index === 4 ? 1 : 0,
    MatchStatus: index === 4 ? 1 : 4,
    GDStatus: index === 4 ? 1 : 4,
    SessionType: 'Race',
    PhaseId: index + 10,
  }));
  const { calls, maxHistoryInFlight } = await capture({
    requestedId: 'history-order',
    scheduleFixtures,
    boardRows: [{ teamid: 'manager-id', user_guid: 'manager-guid', teamNo: 1 }],
    leagues: [{ LeagueId: 'history-order', LeagueType: 0, TeamCount: 1 }],
  });

  const historyDays = calls.filter((url) => url.includes('list_2_history-order_'))
    .map((url) => Number(url.match(/list_2_history-order_(\d+)_/)[1]));
  assert.deepEqual(historyDays, [5, 4, 3, 2, 1]);
  assert.equal(maxHistoryInFlight, 3);
});

test('uses official private type, teamid opponent identity, SocialId self match, and userTeamNo teams', async () => {
  const officialRows = [
    { teamid: 'self-team-id', socialId: 'self-social', userTeamNo: [1], teamNo: 1 },
    { teamid: 'manager-team-id', user_guid: 'manager-real-guid', socialId: 'manager-social', userTeamNo: [1, 2] },
  ];
  const { posted, calls } = await capture({
    requestedId: 'official',
    boardRows: officialRows,
    leagues: [{ LeagueId: 'official', LeagueType: 0, TeamCount: 2 }],
  });

  assert.ok(posted.leaderboards.official, 'numeric official classic-private type is accepted');
  assert.ok(posted.leagueTeamDetails.official['self-team-id:1']);
  assert.ok(posted.leagueTeamDetails.official['manager-team-id:1']);
  assert.ok(posted.leagueTeamDetails.official['manager-team-id:2']);
  assert.equal(posted.leagueTeamDetails.official['manager-social:1'], undefined);
  assert.ok(calls.some((url) =>
    url.includes('/opponentteam/opponentgamedayplayerteamget/1/manager-real-guid/1/2/1')));
  assert.ok(calls.some((url) =>
    url.includes('/opponentteam/opponentgamedayplayerteamget/1/manager-real-guid/2/2/1')));
  assert.equal(calls.some((url) => url.includes('/opponentteam/') && url.includes('manager-team-id')), false);
  assert.equal(calls.some((url) => url.includes('/opponentteam/') && url.includes('manager-social')), false);
});

test('resolves an absent opponent GUID only from an exact historical team id and team number match', async () => {
  const { posted, calls } = await capture({
    requestedId: 'resolved-guid',
    boardRows: [{ teamid: 'entry-id', userTeamNo: [1] }],
    historyRows: [{ teamid: 'entry-id', user_guid: 'real-guid', teamNo: 1 }],
    leagues: [{ LeagueId: 'resolved-guid', LeagueType: 0, TeamCount: 1 }],
  });

  assert.ok(posted.leagueTeamDetails['resolved-guid']['entry-id:1']);
  assert.ok(calls.some((url) => url.includes('/opponentteam/opponentgamedayplayerteamget/1/real-guid/1/2/1')));
  assert.equal(calls.some((url) => url.includes('/opponentteam/') && url.includes('/entry-id/')), false);
});

test('blocks leagues with more than thirty expanded teams before history or opponent roster requests', async () => {
  const expandedRows = Array.from({ length: 16 }, (_, index) => ({
    teamid: `manager-${index + 1}`,
    socialId: `social-${index + 1}`,
    userTeamNo: [1, 2],
  }));
  const { posted, calls } = await capture({
    requestedId: 'expanded-too-large',
    boardRows: expandedRows,
    leagues: [{ LeagueId: 'expanded-too-large', LeagueType: 0, TeamCount: 16 }],
  });

  assert.deepEqual(posted.leagueAccess['expanded-too-large'], {
    teamCount: 32,
    blocked: true,
  });
  assert.equal(posted.leaderboards['expanded-too-large'], undefined);
  assert.equal(calls.some((url) => url.includes('list_2_expanded-too-large_')), false);
  assert.equal(calls.some((url) => url.includes('/opponentteam/')), false);
});

test('keeps league standings when no manager roster was returned', async () => {
  const { posted } = await capture({
    requestedId: 'no-rosters',
    emptyRosters: true,
    boardRows: [{ teamid: 'manager-id', user_guid: 'manager-guid', socialId: 'manager-social', teamNo: 1 }],
    leagues: [{ LeagueId: 'no-rosters', LeagueType: 'C.Private', TeamCount: 1 }],
  });

  assert.equal(posted.error, undefined);
  assert.ok(posted.leaderboards['no-rosters']);
  assert.deepEqual(posted.leagueCaptureCoverage['no-rosters'], {
    expectedTeams: 1,
    standingsTeams: 1,
    currentGameDay: 2,
    currentTeams: 0,
    completedTeams: 0,
    completedGameDay: 2,
    unrecognizedTeams: 0,
    failures: {
      current: { request_failed: 0, empty_roster: 1, partial_roster: 0 },
      completed: { request_failed: 0, empty_roster: 1, partial_roster: 0 },
    },
  });
  assert.deepEqual(posted.leagueTeamDetails['no-rosters'], {});
});

test('rejects seven roster rows when they contain fewer than seven unique player ids', async () => {
  const sixUniquePlayers = [
    ...Array.from({ length: 6 }, (_, index) => ({ playerId: `driver-${index + 1}` })),
    { playerId: 'driver-1' },
  ];
  const { posted } = await capture({
    requestedId: 'partial',
    rostersByGameDay: { 2: sixUniquePlayers },
    boardRows: [{ teamid: 'manager-id', user_guid: 'manager-guid', socialId: 'manager-social', teamNo: 1 }],
    leagues: [{ LeagueId: 'partial', LeagueType: 0, TeamCount: 1 }],
  });

  assert.equal(posted.error, undefined);
  assert.equal(posted.leagueCaptureCoverage.partial.currentTeams, 0);
  assert.equal(posted.leagueCaptureCoverage.partial.completedTeams, 0);
});

test('rejects rosters with metadata IDs or more than seven active IDs', async () => {
  for (const [leagueId, roster] of [
    ['metadata-id', [
      ...Array.from({ length: 6 }, (_, index) => ({ playerId: `driver-${index + 1}` })),
      { teamId: 'manager-metadata' },
    ]],
    ['extra-active', Array.from({ length: 9 }, (_, index) => ({ playerId: `driver-${index + 1}` }))],
  ]) {
    const { posted } = await capture({
      requestedId: leagueId,
      rostersByGameDay: { 2: roster },
      boardRows: [{ teamid: 'manager-id', user_guid: 'manager-guid', teamNo: 1 }],
      leagues: [{ LeagueId: leagueId, LeagueType: 0, TeamCount: 1 }],
    });

    assert.equal(posted.error, undefined);
    assert.equal(posted.leagueCaptureCoverage[leagueId].currentTeams, 0);
    assert.equal(posted.leagueCaptureCoverage[leagueId].completedTeams, 0);
  }
});

test('reports a team-id-only manager as missing lineup data without using that id as an opponent GUID', async () => {
  const { posted, calls } = await capture({
    requestedId: 'missing-guid',
    boardRows: [{ teamid: 'entry-id', teamNo: 1 }],
    leagues: [{ LeagueId: 'missing-guid', LeagueType: 0, TeamCount: 1 }],
  });

  assert.equal(posted.error, undefined);
  assert.ok(posted.leaderboards['missing-guid']);
  assert.equal(posted.leagueCaptureCoverage['missing-guid'].expectedTeams, 1);
  assert.equal(posted.leagueCaptureCoverage['missing-guid'].currentTeams, 0);
  assert.equal(posted.leagueCaptureCoverage['missing-guid'].completedTeams, 0);
  assert.equal(calls.some((url) => url.includes('/opponentteam/')), false);
});

test('resolves rival GUIDs from the member service when successful ranking feeds omit them', async () => {
  const { posted, calls } = await capture({
    requestedId: 'member-guids',
    boardRows: [{ teamid: 'entry-id', socialId: 'social-id', teamNo: 2 }],
    serviceMemberRows: [{ socialId: 'social-id', user_guid: 'real-guid', userTeamNo: [1, 2] }],
    leagues: [{ LeagueId: 'member-guids', LeagueType: 0, TeamCount: 1 }],
  });

  assert.equal(posted.error, undefined);
  assert.equal(posted.leagueCaptureCoverage['member-guids'].currentTeams, 1);
  assert.equal(calls.filter((url) => url.includes('/getuserleaguemembers/')).length, 1);
  assert.ok(calls.some((url) => url.includes('/opponentgamedayplayerteamget/1/real-guid/2/')));
  assert.equal(calls.some((url) => /opponentgamedayplayerteamget\/1\/(entry-id|social-id)\//.test(url)), false);
});

test('four-team league preserves every manager roster and its completed GP with strict API routes', async () => {
  const scenario = require('./fixtures/four_team_league.cjs');
  const { posted, calls } = await capture(scenario);
  assert.equal(posted.error, undefined);
  const completed = posted.leagueCompletedTeamDetails['four-teams'];
  const expected = {
    'own-entry:1': '/services/user/gameplay/self/getteam/1/1/1/9',
    'entry-a:1': '/services/user/opponentteam/opponentgamedayplayerteamget/1/guid-a/1/1/9',
    'entry-b:2': '/services/user/opponentteam/opponentgamedayplayerteamget/1/guid-b/2/1/9',
    'entry-c:3': '/services/user/opponentteam/opponentgamedayplayerteamget/1/guid-c/3/1/9',
  };
  assert.deepEqual(Object.keys(completed).sort(), Object.keys(expected).sort());
  for (const [key, route] of Object.entries(expected)) {
    assert.equal(completed[key].gameDay, 1);
    assert.deepEqual(completed[key].Data.Value.userTeam, scenario.rosterResponses[route].Data.Value.userTeam);
  }
  const coverage = posted.leagueCaptureCoverage['four-teams'];
  assert.equal(coverage.expectedTeams, 4);
  assert.equal(coverage.completedTeams, 4);
  assert.equal(coverage.currentTeams, 1);
  assert.equal(coverage.failures.current.empty_roster, 3);
  assert.equal(coverage.unrecognizedTeams, 0);
  assert.deepEqual(Object.keys(posted.leagueTeamDetails['four-teams']), ['own-entry:1']);
  assert.equal(posted.leagueTeamDetails['four-teams']['own-entry:1'].gameDay, 2);
  assert.equal(calls.filter((url) => url.includes('/getuserleaguemembers/')).length, 1);
});

test('accepts official team rows with playerid arrays of id objects for all four managers', async () => {
  const scenario = require('./fixtures/four_team_league.cjs');
  const rosterResponses = {};
  for (const [route, response] of Object.entries(scenario.rosterResponses)) {
    const own = route.includes('/gameplay/');
    const teamno = own ? 1 : route.includes('/guid-b/') ? 2 : route.includes('/guid-c/') ? 3 : 1;
    rosterResponses[route] = { Data: { Value: { userTeam: [{
      teamno, capplayerid: response.Data.Value.userTeam[0]?.playerId,
      playerid: response.Data.Value.userTeam.map((player, index) => ({ id: player.playerId, playerpostion: index + 1 })),
    }] } } };
  }
  // getteam can return other teams; they must not count as this manager's picks.
  rosterResponses['/services/user/gameplay/self/getteam/1/1/2/1'].Data.Value.userTeam.push({
    teamno: 2, playerid: [301, 302, 303, 304, 305, 401, 402].map(id => ({ id })),
  });
  rosterResponses['/services/user/gameplay/self/getteam/1/1/2/11'] = rosterResponses['/services/user/gameplay/self/getteam/1/1/2/1'];
  const { posted } = await capture({ ...scenario, rosterResponses });
  assert.equal(posted.error, undefined);
  assert.equal(posted.leagueCaptureCoverage['four-teams'].completedTeams, 4);
  assert.equal(posted.leagueCaptureCoverage['four-teams'].currentTeams, 1);
  assert.deepEqual(Object.keys(posted.leagueCompletedTeamDetails['four-teams']).sort(),
    ['own-entry:1', 'entry-a:1', 'entry-b:2', 'entry-c:3'].sort());
});

test('keeps Final Fix and session swaps, but rejects unexplained extra picks', async () => {
  const scenario = require('./fixtures/with_roster_swaps.cjs')(require('./fixtures/four_team_league.cjs'));
  const { posted } = await capture(scenario);
  assert.equal(posted.leagueCaptureCoverage['four-teams'].completedTeams, 4);
  const completed = posted.leagueCompletedTeamDetails['four-teams'];
  assert.equal(completed['entry-a:1'].Data.Value.userTeam[0].playerid.length, 8);
  assert.equal(completed['entry-b:2'].Data.Value.userTeam[0].playerid.length, 8);
  const route = '/services/user/opponentteam/opponentgamedayplayerteamget/1/guid-a/1/1/9';
  delete scenario.rosterResponses[route].Data.Value.userTeam[0].finalfxnewplayerid;
  const invalid = await capture(scenario);
  assert.equal(invalid.posted.leagueCaptureCoverage['four-teams'].completedTeams, 3);
  assert.equal(invalid.posted.leagueTeamAvailability['four-teams']['entry-a:1'].completed, 'partial_roster');
});

test('does not choose an ambiguous member GUID or a different team number', async () => {
  for (const serviceMemberRows of [
    [{ teamid: 'entry-id', user_guid: 'wrong-team-guid', userTeamNo: [3] }],
    [
      { teamid: 'entry-id', user_guid: 'guid-a', userTeamNo: [2] },
      { teamid: 'entry-id', user_guid: 'guid-b', userTeamNo: [2] },
    ],
  ]) {
    const { posted, calls } = await capture({
      requestedId: 'ambiguous',
      boardRows: [{ teamid: 'entry-id', teamNo: 2 }],
      serviceMemberRows,
      leagues: [{ LeagueId: 'ambiguous', LeagueType: 0, TeamCount: 1 }],
    });
    assert.equal(posted.error, undefined);
    assert.equal(posted.leagueCaptureCoverage.ambiguous.currentTeams, 0);
    assert.equal(calls.some((url) => url.includes('/opponentteam/')), false);
  }
});

test('recovers an HTTP-success malformed ranking through the member service', async () => {
  const { posted, calls } = await capture({
    requestedId: 'service-board',
    malformedBoards: ['service-board'],
    serviceMemberRows: [{ teamid: 'entry-id', user_guid: 'real-guid', teamNo: 1 }],
    leagues: [{ LeagueId: 'service-board', LeagueType: 0, TeamCount: 1 }],
  });
  assert.equal(posted.error, undefined);
  assert.equal(posted.leagueCaptureCoverage['service-board'].currentTeams, 1);
  assert.equal(calls.filter((url) => url.includes('/getuserleaguemembers/')).length, 1);
});

test('member enrichment revealing an oversized league keeps the previous snapshot', async () => {
  const { posted, calls } = await capture({
    requestedId: 'oversized-members',
    boardRows: [{ teamid: 'entry-id', teamNo: 1 }],
    serviceMemberRows: memberRows(31),
    leagues: [{ LeagueId: 'oversized-members', LeagueType: 0, TeamCount: 1 }],
  });
  assert.equal(posted.errorStage, 'league');
  assert.match(posted.error, /más de 30 equipos/);
  assert.equal(posted.teams, undefined);
  assert.equal(calls.some((url) => url.includes('/opponentteam/')), false);
});

test('accepts a complete last-round roster when current-round rosters are hidden', async () => {
  const scheduleFixtures = [
    {
      GamedayId: 1,
      GamedayName: 'Completed round',
      MatchStatus: 4,
      GDStatus: 4,
      SessionType: 'Race',
      PhaseId: 9,
    },
    {
      GamedayId: 2,
      GamedayName: 'Current round',
      GDIsCurrent: 1,
      MatchStatus: 1,
      GDStatus: 1,
      SessionType: 'Race',
      PhaseId: 11,
    },
  ];
  const { posted } = await capture({
    requestedId: 'completed-only',
    scheduleFixtures,
    rostersByGameDay: { 2: [] },
    boardRows: [{ teamid: 'manager-id', user_guid: 'manager-guid', socialId: 'manager-social', teamNo: 1 }],
    leagues: [{ LeagueId: 'completed-only', LeagueType: 0, TeamCount: 1 }],
  });

  assert.ok(posted.leagueTeamDetails['completed-only']);
  assert.deepEqual(posted.leagueCaptureCoverage['completed-only'], {
    expectedTeams: 1,
    standingsTeams: 1,
    currentGameDay: 2,
    currentTeams: 0,
    completedTeams: 1,
    completedGameDay: 1,
    unrecognizedTeams: 0,
    failures: {
      current: { request_failed: 0, empty_roster: 1, partial_roster: 0 },
      completed: { request_failed: 0, empty_roster: 0, partial_roster: 0 },
    },
  });
  assert.equal(posted.leagueCompletedTeamDetails['completed-only']['manager-id:1'].gameDay, 1);
});

test('records full current-roster coverage from seven unique player ids', async () => {
  const { posted } = await capture({
    requestedId: 'full-current',
    boardRows: [{ teamid: 'manager-id', user_guid: 'manager-guid', socialId: 'manager-social', teamNo: 1 }],
    leagues: [{ LeagueId: 'full-current', LeagueType: 0, TeamCount: 1 }],
  });

  assert.equal(posted.leagueCaptureCoverage['full-current'].expectedTeams, 1);
  assert.equal(posted.leagueCaptureCoverage['full-current'].currentTeams, 1);
  assert.equal(posted.leagueCaptureCoverage['full-current'].completedTeams, 1);
  assert.equal(Object.keys(posted.leagueTeamDetails['full-current']).length, 1);
  const capturedRoster = posted.leagueTeamDetails['full-current']['manager-id:1'].Data.Value.userTeam;
  assert.deepEqual(capturedRoster, fullRoster());
  assert.equal(capturedRoster.length, 7);
  assert.equal(new Set(capturedRoster.map((row) => row.playerId)).size, 7);
});

test('blocked selected league does not fall back to another allowed league', async () => {
  const { posted, calls } = await capture({
    requestedId: 'large',
    leagues: [
      { LeagueId: 'large', LeagueType: 'private', MemberCount: 31 },
      { LeagueId: 'allowed', LeagueType: 'private', MemberCount: 2 },
    ],
  });

  assert.equal(posted.error, undefined);
  assert.deepEqual(posted.leagueAccess.large, { teamCount: 31, blocked: true });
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

test('captures last-completed GP lineups using that fixture phase without exceeding thirty', async () => {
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
    boardSizes: { selected: 30 },
    leagues: [{ LeagueId: 'selected', LeagueType: 'private', TeamCount: 30 }],
  });

  assert.equal(posted.leagueCompletedTeamDetails.selected['self:1'].gameDay, 2);
  const completedDetailCalls = calls.filter((url) =>
    url.includes('/getteam/1/') || url.includes('/opponentteam/'),
  ).filter((url) => /\/2\/9(?:\?|$)/.test(url));
  assert.equal(completedDetailCalls.length, 29); // Self uses its own captured phase.
  assert.equal(Object.keys(posted.leagueCompletedTeamDetails.selected).length, 30);
  assert.deepEqual(posted.leagueAccess.selected, { teamCount: 30, blocked: false });
  assert.ok(completedDetailCalls.length > 0);
  assert.equal(calls.some((url) => /\/3\/11(?:\?|$)/.test(url)), true);
  assert.deepEqual(posted.leagueEvents.filter((event) => event.isComplete).map((event) => event.gameDayId), [2]);
});

test('fails safely when the official API returns Meta.Success=false', async () => {
  const { posted, calls } = await capture({
    requestedId: 'selected',
    metaFalseAt: '/services/session/login',
    leagues: [],
  });

  assert.equal(posted.errorStage, 'session');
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

test('Dart source contains a request-id guard (structural check, not a bridge execution)', () => {
  assert.match(dartSource, /decoded\['captureRequestId'\] != _captureRequestId/);
});

}
