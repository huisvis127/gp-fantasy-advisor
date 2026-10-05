import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/providers.dart';
import '../../../core/theme.dart';

/// Login Plan B (sección 3.1 del plan): el usuario se loguea en la web
/// oficial dentro de un WebView (el anti-bot ve un navegador real) y la app
/// captura el `subscriptionToken` de la sesión.
///
/// La web de F1 guarda tras el login una cookie `login` en .formula1.com
/// cuyo valor es un JSON URL-encoded con `data.subscriptionToken` (documentado
/// por la comunidad; es lo que usan los proyectos f1-fantasy-api). Estrategia:
/// tras CADA página cargada se inspeccionan document.cookie y localStorage
/// buscando `subscriptionToken`. Si no aparece solo, hay botón de captura
/// manual y una barra de estado que dice exactamente qué está pasando
/// (nada de fallos silenciosos).
class FantasyLoginWebViewScreen extends ConsumerStatefulWidget {
  const FantasyLoginWebViewScreen({super.key, this.leagueId});

  final String? leagueId;

  @override
  ConsumerState<FantasyLoginWebViewScreen> createState() =>
      _FantasyLoginWebViewScreenState();
}

class _FantasyLoginWebViewScreenState
    extends ConsumerState<FantasyLoginWebViewScreen> {
  late final WebViewController _controller;
  bool _tokenCaptured = false;
  bool _showBridgeErrors = false;
  bool _capturing = false;
  int _captureRequestId = 0;
  Timer? _captureDeadline;
  String _status =
      'Inicia sesión con tu cuenta. La app detectará la sesión sola.';

  static const _loginUrl = 'https://fantasy.formula1.com/';

  @override
  void dispose() {
    _captureDeadline?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('F1Bridge', onMessageReceived: _onBridgeMessage)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) async {
            await _fitPageToPhone();
            if (!_tokenCaptured && url.contains('formula1.com')) {
              await _tryCapture(silent: true);
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(_loginUrl));
  }

  /// Keeps a mobile viewport without applying CSS scaling: scaling the root
  /// element makes Android WebView hit targets drift away from their visuals.
  Future<void> _fitPageToPhone() async {
    try {
      await _controller.runJavaScript(r'''
(function () {
  var viewport = document.querySelector('meta[name="viewport"]');
  if (!viewport) {
    viewport = document.createElement('meta');
    viewport.name = 'viewport';
    document.head.appendChild(viewport);
  }
  viewport.content = 'width=device-width, initial-scale=1, maximum-scale=5, user-scalable=yes';
})()
''');
    } catch (_) {
      // Some intermediate identity pages block injected scripts.
    }
  }

  /// Inspecciona cookies y localStorage de la página actual buscando el
  /// subscriptionToken. Con `silent: false` informa también si no lo halla.
  Future<void> _tryCapture({required bool silent}) async {
    if (_capturing) return;
    final requestId = ++_captureRequestId;
    if (!silent) {
      setState(() {
        _capturing = true;
        _showBridgeErrors = true;
        _status = 'Comprobando la sesión oficial…';
      });
      _captureDeadline?.cancel();
      _captureDeadline = Timer(const Duration(seconds: 90), () {
        if (!mounted || requestId != _captureRequestId || !_capturing) return;
        setState(() {
          _capturing = false;
          // Discard any late bridge response from the timed-out JavaScript run.
          _captureRequestId++;
          _status =
              'La captura tardó demasiado. Revisa Mi equipo en la web y vuelve a intentarlo.';
        });
        _abortCaptureInWebView();
      });
    }
    try {
      final currentUrl = await _controller.currentUrl();
      if (requestId != _captureRequestId) return;
      final currentHost = Uri.tryParse(currentUrl ?? '')?.host;
      if (currentHost != Uri.parse(_loginUrl).host) {
        if (!silent) {
          _captureDeadline?.cancel();
          await _controller.loadRequest(Uri.parse(_loginUrl));
          if (mounted) {
            setState(() {
              _capturing = false;
              _status =
                  'Volviendo a F1 Fantasy. Espera a ver tu cuenta y pulsa Capturar.';
            });
          }
        }
        return;
      }
      final raw = await _controller.runJavaScriptReturningResult(r'''
(function () {
  var out = { cookie: document.cookie || '', ls: {} };
  try {
    for (var i = 0; i < localStorage.length; i++) {
      var k = localStorage.key(i);
      var v = localStorage.getItem(k) || '';
      if (v.indexOf('subscriptionToken') >= 0 || v.indexOf('SubscriptionToken') >= 0) {
        out.ls[k] = v.substring(0, 4000);
      }
    }
  } catch (e) {}
  return JSON.stringify(out);
})()
''');
      if (requestId != _captureRequestId) return;
      final text = _decodeJsResult(raw.toString());
      final token = _extractToken(text);
      if (token != null && token.length > 20) {
        final auth = ref.read(fantasyAuthServiceProvider);
        await auth.saveExternalToken(token);
        if (mounted) {
          setState(
            () => _status =
                'Cuenta detectada. Pulsa Capturar para copiar equipo y ligas.',
          );
        }
      }
      // La web recarga varias veces durante y después del login. No debemos
      // capturar ni cerrar el navegador desde onPageFinished: en ese momento
      // la sesión privada puede existir pero equipo y ligas aún no estar listos.
      if (silent) return;
      await _captureOfficialSnapshot(requestId);
    } catch (e) {
      if (!silent && mounted) {
        _captureDeadline?.cancel();
        setState(() {
          _capturing = false;
          _status = 'No se pudo iniciar la captura: $e';
        });
      }
    }
  }

  Future<void> _abortCaptureInWebView() async {
    try {
      await _controller.runJavaScript(r'''
if (window.f1CaptureAbortControllers) {
  window.f1CaptureAbortControllers.forEach(controller => controller.abort());
  window.f1CaptureAbortControllers.clear();
}
window.f1CaptureRequestId = null;
''');
    } catch (_) {
      // The page may have navigated away while the capture deadline expired.
    }
  }

  Future<void> _captureOfficialSnapshot(int requestId) async {
    if (requestId != _captureRequestId) return;
    await _controller.runJavaScript('''
if (window.f1CaptureAbortControllers) {
  window.f1CaptureAbortControllers.forEach(controller => controller.abort());
  window.f1CaptureAbortControllers.clear();
}
window.f1CaptureAbortControllers = new Set();
window.f1CaptureRequestId = $requestId;
''');
    if (requestId != _captureRequestId) return;
    await _controller.runJavaScript(
      'window.f1RequestedLeagueId = ${jsonEncode(widget.leagueId)};',
    );
    if (requestId != _captureRequestId) return;
    await _controller.runJavaScript(r'''
(async function () {
  let stage = 'session';
  window.f1LeagueCaptureCoverage = {};
  const requestId = window.f1CaptureRequestId;
  const activeControllers = window.f1CaptureAbortControllers || (window.f1CaptureAbortControllers = new Set());
  const setStage = value => {
    stage = value;
    F1Bridge.postMessage(JSON.stringify({captureRequestId:requestId, progressStage:value}));
  };
  try {
    const headers = {'Content-Type':'application/json', 'entity':'Wh@t$|_||>'};
    const cacheBustedUrl = (url, method) => {
      const path = String(url);
      if (String(method || 'GET').toUpperCase() === 'POST' ||
          (!path.startsWith('/services/') && !path.startsWith('/feeds/'))) return url;
      return path + (path.includes('?') ? '&' : '?') + 'buster=' + Date.now();
    };
    const readJson = async (url, options) => {
      if (requestId !== window.f1CaptureRequestId) throw new Error('Captura sustituida por una solicitud más reciente');
      const controller = new AbortController();
      activeControllers.add(controller);
      let timedOut = false;
      let timeout;
      try {
        const request = (async () => {
          const response = await fetch(cacheBustedUrl(url, options && options.method), Object.assign({
            credentials:'include', headers:headers, signal:controller.signal, cache:'no-store'
          }, options || {}));
          if (!response.ok) throw new Error('HTTP ' + response.status);
          const payload = await response.json();
          if (payload && payload.Meta && payload.Meta.Success === false) {
            throw new Error('La API oficial rechazó la consulta (Meta.Success=false)');
          }
          return payload;
        })();
        const deadline = new Promise((_, reject) => {
          timeout = setTimeout(() => {
            timedOut = true;
            controller.abort();
            reject(new Error('La web oficial tardó más de 15 segundos en responder'));
          }, 15000);
        });
        const cancelled = new Promise((_, reject) => {
          controller.signal.addEventListener('abort', () => {
            if (!timedOut) reject(new Error('Captura cancelada'));
          }, {once:true});
        });
        return await Promise.race([request, deadline, cancelled]);
      } catch (error) {
        if (requestId !== window.f1CaptureRequestId) {
          throw new Error('Captura sustituida por una solicitud más reciente');
        }
        if (timedOut) throw new Error('La web oficial tardó más de 15 segundos en responder');
        throw error;
      } finally {
        clearTimeout(timeout);
        activeControllers.delete(controller);
      }
    };
    const valueOf = value => value && value.Data && value.Data.Value !== undefined
      ? value.Data.Value : (value && value.Data !== undefined ? value.Data : value);
    const session = await readJson('/services/session/login', {
      method:'POST',
      body:JSON.stringify({optType:1, platformId:1, platformVersion:'1', platformCategory:'web', clientId:1})
    });
    const sessionValue = valueOf(session) || {};
    const guid = sessionValue.GUID || sessionValue.Guid || sessionValue.guid || sessionValue.UserGuid;
    if (!guid) throw new Error('Sesión abierta, pero no llegó el identificador de usuario');

    setStage('schedule');
    const schedule = await readJson('/feeds/v2/schedule/raceday_en.json');
    const fixtures = (schedule.Data && schedule.Data.fixtures) || [];
    const current = fixtures.find(x => Number(x.GDIsCurrent) === 1) || fixtures[0] || {};
    const gameDay = Number(current.GamedayId || current.Gameday || 1);
    const schedulePhaseId = Number(current.PhaseId || current.PhaseID || current.phaseId || 1);
    const isCompletedRace = fixture => {
      if (String(fixture.SessionType || '').toLowerCase() !== 'race') return false;
      const hasRaceStatus = fixture.MatchStatus !== undefined || fixture.GDStatus !== undefined ||
        fixture.RaceMatchStatus !== undefined;
      if (hasRaceStatus) return String(fixture.MatchStatus) === '4' && Number(fixture.GDStatus) === 4;
      return Number(fixture.GDIsLocked) === 1;
    };
    const completedFixtures = fixtures.filter(fixture =>
      Number(fixture.GamedayId || fixture.Gameday) <= gameDay && isCompletedRace(fixture)
    );
    const completedFixture = completedFixtures.reduce((latest, fixture) =>
      !latest || Number(fixture.GamedayId || fixture.Gameday) > Number(latest.GamedayId || latest.Gameday)
        ? fixture : latest, null);
    const completedGameDay = completedFixture
      ? Number(completedFixture.GamedayId || completedFixture.Gameday) : null;
    const completedPhaseId = completedFixture
      ? Number(completedFixture.PhaseId || completedFixture.PhaseID || completedFixture.phaseId || 1)
      : null;
    setStage('teams');
    const teams = await readJson('/services/user/gameplay/' + guid + '/getusergamedaysv1/1');
    setStage('leagues');
    let leagues;
    try {
      // Endpoint used by the current (2026) F1 Fantasy web application.
      leagues = await readJson('/services/user/league/' + guid + '/leaguelandingv1');
    } catch (_) {
      // Keep compatibility with snapshots from the previous API.
      leagues = await readJson('/services/user/league/' + guid + '/getuserleague/1');
    }

    const findArray = node => {
      if (!node || typeof node !== 'object') return [];
      if (Array.isArray(node)) return node;
      for (const key of ['Details','leagues','Leagues','leaguesdata','Value','results']) {
        if (Array.isArray(node[key])) return node[key];
      }
      for (const value of Object.values(node)) {
        const found = findArray(value);
        if (found.length) return found;
      }
      return [];
    };
    const teamRows = findArray(valueOf(teams));
    const teamDetails = {};
    const teamDetailErrors = [];
    for (const team of teamRows.slice(0, 3)) {
      const teamNo = Number(team.teamno || team.teamNo || team.teanNo || 1);
      const md = team.mddetails || {};
      const primaryDay = Number(team.cugdid) || gameDay;
      const primaryInfo = md[String(primaryDay)] || md[primaryDay] || {};
      const candidates = [
        {day:primaryDay, phase:Number(primaryInfo.phId || primaryInfo.phaseId || schedulePhaseId || 1)},
        ...Object.entries(md).reverse().map(([key, info]) => ({
          day:Number(key),
          phase:Number((info || {}).phId || (info || {}).phaseId || schedulePhaseId || 1)
        })),
        ...fixtures.filter(fixture => Number(fixture.GamedayId || fixture.Gameday) <= gameDay)
          .slice().reverse().map(fixture => ({
          day:Number(fixture.GamedayId || fixture.Gameday),
          phase:Number(fixture.PhaseId || fixture.PhaseID || 1)
        }))
      ];
      const seen = new Set();
      for (const candidate of candidates) {
        const candidateKey = candidate.day + ':' + candidate.phase;
        if (!candidate.day || !candidate.phase || seen.has(candidateKey)) continue;
        seen.add(candidateKey);
        try {
          const detail = await readJson(
            '/services/user/gameplay/' + guid + '/getteam/1/' + teamNo + '/' + candidate.day + '/' + candidate.phase
          );
          const detailValue = valueOf(detail) || {};
          if (Array.isArray(detailValue.userTeam) &&
              detailValue.userTeam.length > 0) {
            teamDetails[String(teamNo)] = Object.assign({}, detail, {gameDay:candidate.day});
            break;
          }
        } catch (error) {
          teamDetailErrors.push(String(error && error.message || error));
        }
      }
      if (!teamDetails[String(teamNo)]) {
        teamDetailErrors.push('NO_TEAM_DATA');
      }
    }
    const leagueRows = findArray(valueOf(leagues));
    const field = (row, keys) => {
      if (!row || typeof row !== 'object') return null;
      for (const key of keys) {
        const entry = Object.entries(row).find(([name]) =>
          name.toLowerCase().replace(/[_-]/g, '') === key);
        if (entry && entry[1] !== null && entry[1] !== undefined) return entry[1];
      }
      return null;
    };
    // These are current-count fields. Capacity fields such as MaxMembers,
    // MaximumTeams, or TeamLimit must never be mistaken for the league size.
    const teamCountFields = [
      'teamcount', 'totalteams', 'numberofteams', 'noofteams',
      'membercount', 'memcount', 'totalmembers', 'numberofmembers',
      'noofmembers', 'participantcount', 'totalparticipants',
      'entrycount', 'totalentries', 'totalrecord', 'totalrecords'
    ];
    const parseTeamCount = raw => {
      if (raw === null || raw === '') return null;
      const count = Number(raw);
      return Number.isInteger(count) && count >= 0 ? count : null;
    };
    const nestedTeamCount = node => {
      let count = null;
      const visit = value => {
        if (!value || typeof value !== 'object' || Array.isArray(value)) return;
        for (const [name, child] of Object.entries(value)) {
          const key = name.toLowerCase().replace(/[_-]/g, '');
          if (teamCountFields.includes(key)) {
            const candidate = parseTeamCount(child);
            if (candidate !== null) count = Math.max(count === null ? 0 : count, candidate);
          }
          if (child && typeof child === 'object' && !Array.isArray(child)) visit(child);
        }
      };
      visit(node);
      return count;
    };
    const actualTeamCount = row => nestedTeamCount(row);
    const leagueIdOf = row => field(row, ['leagueid', 'id']);
    const isPrivateLeague = row => {
      const rawType = field(row, ['leaguetype', 'type']);
      const type = String(rawType === null ? '' : rawType).trim().toLowerCase();
      // The official frontend maps classic private leagues to 0, H2H to 1,
      // and public leagues to 2. Older payloads use descriptive strings.
      return type === '0' || [
        'private', 'c.private', 'classic private', 'classic'
      ].includes(type);
    };
    const leagueAccess = {};
    for (const league of leagueRows) {
      const id = leagueIdOf(league);
      if (!id) continue;
      const teamCount = actualTeamCount(league);
      leagueAccess[String(id)] = {
        teamCount: teamCount,
        blocked: teamCount !== null && teamCount > 20
      };
    }
    const eventsByDay = new Map();
    for (const fixture of fixtures) {
      const day = Number(fixture.GamedayId || fixture.Gameday);
      if (!day || day > gameDay) continue;
      const label = fixture.GamedayName || fixture.RaceDayName ||
        fixture.MeetingName || fixture.CircuitName || fixture.CountryName ||
        fixture.EventName || fixture.Name || ('R' + day);
      const isComplete = isCompletedRace(fixture);
      if (!eventsByDay.has(day)) {
        eventsByDay.set(day, {gameDayId:day, label:String(label), isComplete:isComplete});
      } else if (isComplete) {
        eventsByDay.get(day).isComplete = true;
      }
    }
    if (!eventsByDay.has(gameDay)) {
      eventsByDay.set(gameDay, {gameDayId:gameDay, label:'R' + gameDay, isComplete:false});
    }
    const leagueEvents = Array.from(eventsByDay.values())
      .sort((a, b) => a.gameDayId - b.gameDayId)
      .slice(-24);
    const leaderboards = {};
    const leagueHistory = {};
    const leagueCompletedTeamDetails = {};
    // A login snapshot captures one league only. If a league was explicitly
    // selected, never silently switch to another one (especially when it is
    // blocked by the team-count policy).
    const requestedId = window.f1RequestedLeagueId && String(window.f1RequestedLeagueId);
    const activeLeague = requestedId
      ? leagueRows.find(row => String(leagueIdOf(row)) === requestedId)
      : leagueRows.find(row => {
          const access = leagueAccess[String(leagueIdOf(row))];
          return isPrivateLeague(row) && access && !access.blocked;
        });
    const activeId = activeLeague && String(leagueIdOf(activeLeague));
    const activeAccess = activeId ? leagueAccess[activeId] : null;
    const leagueTeamDetails = {};
    const boardRows = [];
    const recognizedLeagueTeams = new Map();
    let unrecognizedLeagueTeams = 0;
    const runBounded = async (items, worker, limit) => {
      let next = 0;
      await Promise.all(Array.from({length:Math.min(limit, items.length)}, async () => {
        while (next < items.length) {
          const item = items[next++];
          await worker(item);
        }
      }));
    };
    if (activeLeague && isPrivateLeague(activeLeague) && activeAccess && !activeAccess.blocked) {
      const h2h = Number(field(activeLeague, ['isthleague']) || 0);
      let board = null;
      // If metadata omits the current size, fetch one board to inspect its
      // actual entries before deciding whether any history/details are safe.
      try {
        board = await readJson(
          '/feeds/leaderboard/privateleague/list_1_' + activeId + '_0_1.json'
        );
      } catch (_) {
        try {
          board = await readJson(
            '/services/user/league/' + guid + '/getuserleaguemembers/1/' + activeId + '/' + h2h + '/' + gameDay + '/1/100/'
          );
        } catch (_) {}
      }
      const seenBoardRows = new Map();
      const collectRows = node => {
        if (!node || typeof node !== 'object' || Array.isArray(node)) return;
        for (const [name, value] of Object.entries(node)) {
          if (Array.isArray(value) && ['userrank','memrank','leaderboard','members','entries'].includes(name.toLowerCase())) {
            for (const row of value) {
              if (boardRows.length >= 21) break;
              if (!row || typeof row !== 'object') continue;
              const owner = field(row, ['teamid','yuserguid','userguid','userid','guid']);
              const socialId = field(row, ['socialid']);
              const teamNo = Number(field(row, ['teamno','teamnumber']));
              const listedTeamNos = Array.isArray(field(row, ['userteamno']))
                ? field(row, ['userteamno']).map(Number).filter(value =>
                    Number.isInteger(value) && value >= 1 && value <= 3)
                : [];
              const rowKey = owner || socialId
                ? String(owner || socialId) + ':' + (Number.isInteger(teamNo) && teamNo > 0
                    ? teamNo : listedTeamNos.join(','))
                : JSON.stringify(row);
              const existingRow = seenBoardRows.get(rowKey);
              if (existingRow) {
                for (const [name, entry] of Object.entries(row)) {
                  if (entry !== null && entry !== undefined && entry !== '') {
                    existingRow[name] = entry;
                  }
                }
                continue;
              }
              seenBoardRows.set(rowKey, row);
              boardRows.push(row);
            }
          } else if (value && typeof value === 'object') collectRows(value);
          if (boardRows.length >= 21) return;
        }
      };
      collectRows(board);
      for (const row of boardRows) {
        const teamId = field(row, ['teamid']);
        const requestOwner = field(row, ['userguid','yuserguid','guid']);
        const socialId = field(row, ['socialid']);
        const memberId = teamId || requestOwner || field(row, ['userid']) || socialId;
        const directTeamNo = Number(field(row, ['teamno','teamnumber']));
        const rawTeamNos = field(row, ['userteamno']);
        const teamNos = Number.isInteger(directTeamNo) && directTeamNo >= 1 && directTeamNo <= 3
          ? [directTeamNo]
          : Array.isArray(rawTeamNos)
            ? rawTeamNos.map(value => Number(value)).filter(value =>
                Number.isInteger(value) && value >= 1 && value <= 3)
            : [];
        if (!memberId || !teamNos.length) {
          unrecognizedLeagueTeams++;
          continue;
        }
        const isCurrentUser = (sessionValue.SocialId !== undefined && socialId !== null &&
            String(socialId) === String(sessionValue.SocialId)) ||
          (guid && (String(requestOwner) === String(guid) || String(socialId) === String(guid)));
        for (const teamNo of teamNos) {
          const memberKey = String(memberId) + ':' + teamNo;
          recognizedLeagueTeams.set(memberKey, {
            owner:requestOwner === null ? null : String(requestOwner), teamNo:teamNo, row:row,
            memberKey:memberKey, teamId:teamId === null ? null : String(teamId),
            socialId:socialId === null ? null : String(socialId), isCurrentUser:isCurrentUser
          });
        }
      }
      const reportedBoardCount = nestedTeamCount(board);
      const boardTeamCount = Math.max(reportedBoardCount || 0, boardRows.length);
      const expandedTeamCount = recognizedLeagueTeams.size + unrecognizedLeagueTeams;
      if (!board || (boardRows.length === 0 && reportedBoardCount === null && activeAccess.teamCount !== 0)) {
        setStage('league');
        throw new Error('No se pudo verificar el tamaño de la liga; se conserva la captura anterior');
      }
      if (activeAccess.teamCount === null && boardTeamCount > 0) {
        activeAccess.teamCount = boardTeamCount;
      }
      // A board can reveal that stale/partial metadata understated the size.
      if (boardTeamCount > 20 || expandedTeamCount > 20) {
        activeAccess.teamCount = Math.max(activeAccess.teamCount || 0, boardTeamCount, expandedTeamCount);
        activeAccess.blocked = true;
      }
      if (!activeAccess.blocked && board) {
        leaderboards[activeId] = board;
        const history = {};
        await runBounded(
          [...leagueEvents].sort((a, b) => b.gameDayId - a.gameDayId),
          async event => {
            try {
              history[String(event.gameDayId)] = await readJson(
                '/feeds/leaderboard/privateleague/list_2_' + activeId + '_' + event.gameDayId + '_1.json'
              );
            } catch (_) {
              try {
                history[String(event.gameDayId)] = await readJson(
                  '/services/user/league/' + guid + '/getuserleaguemembers/1/' + activeId + '/' + h2h + '/' + event.gameDayId + '/1/100/'
                );
              } catch (_) {}
            }
          },
          3
        );
        const historyMemberRows = (node, rows) => {
          if (!node || typeof node !== 'object') return;
          for (const [name, value] of Object.entries(node)) {
            if (Array.isArray(value) &&
                ['userrank','memrank','leaderboard','members','entries'].includes(
                  name.toLowerCase().replace(/[_-]/g, '')
                )) {
              for (const row of value) {
                if (row && typeof row === 'object') rows.push(row);
              }
            } else if (value && typeof value === 'object') {
              historyMemberRows(value, rows);
            }
          }
        };
        const aliasRows = [...boardRows];
        for (const historicalBoard of Object.values(history)) {
          historyMemberRows(historicalBoard, aliasRows);
        }
        for (const job of recognizedLeagueTeams.values()) {
          if (job.owner) continue;
          const matchingGuids = new Set();
          for (const row of aliasRows) {
            const rowTeamId = field(row, ['teamid']);
            const rowSocialId = field(row, ['socialid']);
            const sameAlias = (job.teamId && rowTeamId !== null &&
                String(rowTeamId) === job.teamId) ||
              (job.socialId && rowSocialId !== null &&
                String(rowSocialId) === job.socialId);
            if (!sameAlias) continue;
            const directTeamNo = Number(field(row, ['teamno','teamnumber']));
            const rowTeamNos = Array.isArray(field(row, ['userteamno']))
              ? field(row, ['userteamno']).map(Number)
              : Number.isInteger(directTeamNo) ? [directTeamNo] : [];
            if (!rowTeamNos.includes(job.teamNo)) continue;
            const resolvedGuid = field(row, ['userguid','yuserguid','guid']);
            if (resolvedGuid !== null && resolvedGuid !== '') {
              matchingGuids.add(String(resolvedGuid));
            }
          }
          if (matchingGuids.size === 1) {
            job.owner = matchingGuids.values().next().value;
            if (guid && job.owner === String(guid)) job.isCurrentUser = true;
          }
        }
        leagueHistory[activeId] = history;
      }
    }
    // Opponent team details are requested only for the one permitted league.
    if (activeId && activeAccess && !activeAccess.blocked && leaderboards[activeId]) {
      const unique = recognizedLeagueTeams;
      const unrecognizedTeams = unrecognizedLeagueTeams;
      const jobs = Array.from(unique.entries()).sort((a,b) =>
        Number(field(a[1].row, ['ovrank','curank','currank','userrank','rank','position']) || 999) -
        Number(field(b[1].row, ['ovrank','curank','currank','userrank','rank','position']) || 999)).slice(0,20);
      const expectedTeams = Math.max(
        unique.size + unrecognizedTeams,
        Number(activeAccess.teamCount || 0)
      );
      leagueTeamDetails[activeId] = {};
      const leagueCompletedDetails = {};
      leagueCompletedTeamDetails[activeId] = leagueCompletedDetails;
      const failures = {
        current: {request_failed:0, empty_roster:0, partial_roster:0},
        completed: {request_failed:0, empty_roster:0, partial_roster:0}
      };
      const userTeamRows = detail => {
        const find = node => {
          if (!node || typeof node !== 'object') return null;
          for (const [name, value] of Object.entries(node)) {
            if (name.toLowerCase().replace(/[_-]/g, '') === 'userteam' && Array.isArray(value)) {
              return value;
            }
          }
          for (const value of Object.values(node)) {
            const found = find(value);
            if (found) return found;
          }
          return null;
        };
        return find(valueOf(detail)) || [];
      };
      const completeRoster = detail => {
        const rows = userTeamRows(detail);
        const ids = new Set();
        for (const row of rows) {
          if (row === null || row === undefined) continue;
          if (typeof row !== 'object') {
            ids.add(String(row));
            continue;
          }
          const id = field(row, ['playerid','driverid','constructorid','assetid']);
          if (id !== null && id !== '') ids.add(String(id));
        }
        return {rows:rows, ids:ids, complete:ids.size === 7};
      };
      const fetchRoster = async (job, day, phase, bucket) => {
        if (!job.isCurrentUser && !job.owner) {
          failures[bucket].request_failed++;
          return null;
        }
        const url = job.isCurrentUser
          ? '/services/user/gameplay/' + encodeURIComponent(guid) +
            '/getteam/1/' + job.teamNo + '/' + day + '/' + phase
          : '/services/user/opponentteam/opponentgamedayplayerteamget/1/' +
            encodeURIComponent(job.owner) + '/' + job.teamNo + '/' + day + '/' + phase;
        try {
          const detail = await readJson(url);
          const roster = completeRoster(detail);
          if (!roster.rows.length) {
            failures[bucket].empty_roster++;
            return null;
          }
          if (!roster.complete) {
            failures[bucket].partial_roster++;
            return null;
          }
          return Object.assign({}, detail, {gameDay:day});
        } catch (_) {
          failures[bucket].request_failed++;
          return null;
        }
      };
      // The last completed GP is the most useful fallback when this weekend's
      // opponent lineups are still hidden. Keep all service calls bounded.
      if (completedGameDay && completedPhaseId) {
        setStage('completed-teams');
        await runBounded(jobs, async ([, job]) => {
          const ownDetail = job.isCurrentUser && teamDetails[String(job.teamNo)];
          if (ownDetail && Number(ownDetail.gameDay) === completedGameDay) {
            if (completeRoster(ownDetail).complete) {
              leagueCompletedDetails[job.memberKey] = ownDetail;
              return;
            }
          }
          const detail = await fetchRoster(job, completedGameDay, completedPhaseId, 'completed');
          if (detail) leagueCompletedDetails[job.memberKey] = detail;
        }, 3);
      }
      setStage('teams');
      await runBounded(jobs, async ([, job]) => {
        const own = job.isCurrentUser && teamDetails[String(job.teamNo)];
        if (own && Number(own.gameDay) === gameDay && completeRoster(own).complete) {
          leagueTeamDetails[activeId][job.memberKey] = own;
          return;
        }
        const completed = leagueCompletedDetails[job.memberKey];
        if (completed && Number(completed.gameDay) === gameDay) {
          leagueTeamDetails[activeId][job.memberKey] = completed;
          return;
        }
        const detail = await fetchRoster(job, gameDay, schedulePhaseId, 'current');
        if (detail) leagueTeamDetails[activeId][job.memberKey] = detail;
      }, 3);
      const currentTeams = Object.keys(leagueTeamDetails[activeId]).length;
      const completedTeams = Object.keys(leagueCompletedDetails).length;
      const captureCoverage = {
        expectedTeams:expectedTeams,
        currentTeams:currentTeams,
        completedTeams:completedTeams,
        completedGameDay:completedGameDay,
        unrecognizedTeams:unrecognizedTeams,
        failures:failures
      };
      const leagueCaptureCoverage = {[activeId]:captureCoverage};
      window.f1LeagueCaptureCoverage = leagueCaptureCoverage;
      const coveredTeams = new Set([
        ...Object.keys(leagueTeamDetails[activeId]),
        ...Object.keys(leagueCompletedDetails)
      ]).size;
      if (expectedTeams === 0 || coveredTeams < expectedTeams) {
        setStage('league');
        throw new Error(expectedTeams === 0
          ? 'La clasificación llegó, pero no incluye identificadores de manager/equipo reconocibles; no se importó una liga incompleta.'
          : 'La clasificación llegó, pero faltan alineaciones completas (7 pilotos/constructores únicos) para ' +
            String(expectedTeams - coveredTeams) + ' equipo(s), incluso contando el último GP completado. No se importó una liga incompleta; vuelve a intentarlo más tarde.');
      }
    }
    if (activeLeague && isPrivateLeague(activeLeague) && activeAccess &&
        !activeAccess.blocked && !leaderboards[activeId]) {
      setStage('league');
      throw new Error('La liga seleccionada no devolvió su clasificación; se conserva la captura anterior');
    }
    F1Bridge.postMessage(JSON.stringify({
      captureRequestId:requestId, capturedAt:new Date().toISOString(), guid:guid, gameDay:gameDay,
      session:session, teams:teams, teamDetails:teamDetails,
      teamDetailErrors:teamDetailErrors,
      leagues:leagues, leagueAccess:leagueAccess, leaderboards:leaderboards,
      leagueEvents:leagueEvents, leagueHistory:leagueHistory, leagueTeamDetails:leagueTeamDetails,
      leagueCompletedTeamDetails:leagueCompletedTeamDetails,
      leagueCaptureCoverage:window.f1LeagueCaptureCoverage || {}
    }));
  } catch (error) {
    F1Bridge.postMessage(JSON.stringify({
      captureRequestId:requestId, errorStage:stage,
      error:String(error && error.message || error),
      leagueCaptureCoverage:window.f1LeagueCaptureCoverage || {}
    }));
  }
})()
''');
  }

  Future<void> _onBridgeMessage(JavaScriptMessage message) async {
    try {
      final decoded = jsonDecode(message.message);
      if (decoded is Map && decoded['captureRequestId'] != _captureRequestId) {
        return;
      }
      if (decoded is Map && decoded['progressStage'] != null) {
        if (_capturing && mounted) {
          final stage = decoded['progressStage'].toString();
          final label = switch (stage) {
            'session' => 'Validando la sesión con F1…',
            'schedule' => 'Consultando el calendario oficial…',
            'teams' => 'Leyendo tus equipos…',
            'leagues' => 'Consultando tus ligas…',
            'league' => 'Comprobando el tamaño y los datos de la liga…',
            'completed-teams' =>
              'Recuperando las alineaciones del último GP completado…',
            _ => 'Capturando datos oficiales…',
          };
          setState(() => _status = label);
        }
        return;
      }
      if (kDebugMode) {
        debugPrint(
          '[F1_CAPTURE_STRUCTURE] ${jsonEncode(_structureOf(decoded))}',
        );
        final board = _firstLeagueBoard(
          decoded is Map ? decoded['leagueHistory'] : null,
        );
        if (board != null) _logLeagueBoardShape(board);
      }
      if (decoded is Map && decoded['error'] != null) {
        if (kDebugMode) {
          debugPrint('[F1_CAPTURE_ERROR_STAGE] ${decoded['errorStage']}');
        }
        if (_showBridgeErrors && mounted) {
          _captureDeadline?.cancel();
          setState(() {
            _capturing = false;
            final stage = decoded['errorStage']?.toString();
            _status = switch (stage) {
              'session' =>
                'F1 no reconoció una sesión activa. Inicia sesión en la web y vuelve a capturar.',
              'teams' =>
                'No se pudieron leer tus equipos. Abre “Mi equipo” en la web y vuelve a capturar.',
              'league' =>
                'No se pudo verificar la liga. La captura anterior se conserva; vuelve a intentarlo.',
              _ =>
                'La web oficial no pudo completar la captura: ${decoded['error']}',
            };
          });
        }
        return;
      }
      final details = decoded is Map ? decoded['teamDetails'] : null;
      if (details is! Map || details.isEmpty) {
        if (mounted) {
          _captureDeadline?.cancel();
          setState(() {
            _capturing = false;
            _status =
                'La cuenta está abierta, pero no llegó el equipo. Abre “Mi equipo”, espera unos segundos y vuelve a capturar.';
          });
        }
        return;
      }
      final auth = ref.read(fantasyAuthServiceProvider);
      await auth.saveSessionSnapshot(message.message);
      _captureDeadline?.cancel();
      _tokenCaptured = true;
      _showBridgeErrors = false;
      if (mounted) {
        setState(() {
          _capturing = false;
          _status =
              'Equipo y ligas guardados. Volviendo para importar el equipo…';
        });
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) {
        _captureDeadline?.cancel();
        setState(() {
          _capturing = false;
          _status = 'No se pudieron guardar los datos recibidos: $error';
        });
      }
    }
  }

  dynamic _structureOf(dynamic value, [int depth = 0]) {
    if (depth >= 4) return value.runtimeType.toString();
    if (value is Map) {
      return <String, dynamic>{
        for (final entry in value.entries.take(30))
          entry.key.toString(): _structureOf(entry.value, depth + 1),
      };
    }
    if (value is List) {
      return <String, dynamic>{
        'length': value.length,
        if (value.isNotEmpty) 'first': _structureOf(value.first, depth + 1),
      };
    }
    return value.runtimeType.toString();
  }

  dynamic _firstLeagueBoard(dynamic history) {
    if (history is! Map || history.isEmpty) return null;
    final league = history.values.first;
    if (league is! Map || league.isEmpty) return null;
    return league.values.first;
  }

  void _logLeagueBoardShape(
    dynamic value, [
    String path = r'$',
    int depth = 0,
  ]) {
    if (depth > 5) return;
    if (value is Map) {
      debugPrint('[F1_LEAGUE_SHAPE] $path keys=${value.keys.join('|')}');
      for (final entry in value.entries) {
        if (entry.value is Map || entry.value is List) {
          _logLeagueBoardShape(entry.value, '$path.${entry.key}', depth + 1);
        }
      }
    } else if (value is List) {
      debugPrint('[F1_LEAGUE_SHAPE] $path length=${value.length}');
      if (value.isNotEmpty && value.first is Map) {
        final first = value.first as Map;
        debugPrint(
          '[F1_LEAGUE_SHAPE] $path[0] fields=${first.entries.map((entry) => '${entry.key}:${entry.value.runtimeType}').join('|')}',
        );
      }
    }
  }

  /// runJavaScriptReturningResult devuelve el JSON con comillas escapadas
  /// según plataforma; se decodifica de forma tolerante.
  String _decodeJsResult(String raw) {
    var text = raw;
    for (var i = 0; i < 2; i++) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is String) {
          text = decoded;
          continue;
        }
        return jsonEncode(decoded);
      } catch (_) {
        break;
      }
    }
    return text;
  }

  String? _extractToken(String haystack) {
    // El valor puede venir URL-encoded (cookie) y/o con comillas escapadas.
    var text = haystack;
    try {
      text = Uri.decodeFull(text);
    } catch (_) {}
    text = text.replaceAll(r'\"', '"');
    final match =
        RegExp('"subscriptionToken"\\s*:\\s*"([^"]+)"').firstMatch(text) ??
        RegExp('subscriptionToken=([A-Za-z0-9._-]+)').firstMatch(text);
    return match?.group(1);
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conectar F1 Fantasy'),
        actions: [
          IconButton(
            tooltip: 'Volver a F1 Fantasy',
            onPressed: () => _controller.loadRequest(Uri.parse(_loginUrl)),
            icon: const Icon(Icons.home_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface1,
              border: Border(bottom: BorderSide(color: AppColors.border1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _status,
                    style: AppText.body(13, color: AppColors.textSecondary),
                  ),
                ),
                const SizedBox(width: 6),
                ElevatedButton(
                  onPressed: _capturing
                      ? null
                      : () => _tryCapture(silent: false),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  child: _capturing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('CAPTURAR'),
                ),
              ],
            ),
          ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
