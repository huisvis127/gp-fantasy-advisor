import 'dart:convert';
import 'dart:math' as math;
import 'package:intl/intl.dart';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/app_providers.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/league_colors.dart';
import '../../../core/league_colors_provider.dart';
import '../../../core/league_current_board_provider.dart';
import '../../../core/selected_league.dart';
import '../../../core/league_team_details_provider.dart';
import '../../../domain/models/league_team_details.dart';
import '../../../domain/league_points_window.dart';
import '../../widgets/league_team_weekend_details.dart';
import '../../../core/theme.dart';
import '../../../domain/models/league_analytics.dart';
import '../../../domain/models/league_access.dart';
import '../../../domain/models/fantasy_price.dart';
import '../../../domain/models/live_fantasy.dart';
import '../../../domain/models/my_team.dart';
import '../../widgets/ref_widgets.dart';
import '../../widgets/league_podium_duel.dart';
import '../../widgets/partial_league_standings.dart';
import '../../../domain/league_partial_board.dart';
import '../../../domain/league_podium_duel.dart';
import '../../widgets/racing_identity_badge.dart';
import '../login/fantasy_login_screen.dart';
import '../login/fantasy_login_webview_screen.dart';
import '../../../core/home_insights_provider.dart';

class LeagueScreen extends ConsumerStatefulWidget {
  const LeagueScreen({super.key});

  @override
  ConsumerState<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends ConsumerState<LeagueScreen> {
  int _refreshKey = 0;
  late Future<List<String?>> _session;

  @override
  void initState() {
    super.initState();
    _reloadSession();
  }

  void _reloadSession() {
    final auth = ref.read(fantasyAuthServiceProvider);
    _session = Future.wait([
      auth.readStoredToken(),
      auth.readSessionSnapshot(),
    ]);
  }

  void _sessionUpdated() {
    setState(() {
      _refreshKey++;
      _reloadSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return FutureBuilder<List<String?>>(
      key: ValueKey(_refreshKey),
      future: _session,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
        final token = snapshot.data?[0];
        final snapshotRaw = snapshot.data?[1];
        if ((token == null || token.isEmpty) &&
            (snapshotRaw == null || snapshotRaw.isEmpty)) {
          return _signedOut();
        }
        return _LeagueDashboard(
          token: token ?? '',
          snapshotRaw: snapshotRaw,
          onSessionUpdated: _sessionUpdated,
        );
      },
    );
  }

  Widget _signedOut() {
    return ListView(
      padding: AppSpacing.screen,
      children: [
        RefCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Kicker('Clasificación privada'),
              const SizedBox(height: 6),
              Text('Tu liga', style: AppText.syne(32)),
              const SizedBox(height: 8),
              Text(
                'Accede con tu cuenta para elegir liga, ver su evolución y consultar el medallero.',
                style: AppText.body(13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.login_rounded, size: 18),
                  label: const Text('INICIAR SESIÓN'),
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const FantasyLoginScreen(),
                      ),
                    );
                    if (mounted) _sessionUpdated();
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LeagueDashboard extends ConsumerStatefulWidget {
  const _LeagueDashboard({
    required this.token,
    required this.snapshotRaw,
    required this.onSessionUpdated,
  });

  final String token;
  final String? snapshotRaw;
  final VoidCallback onSessionUpdated;

  @override
  ConsumerState<_LeagueDashboard> createState() => _LeagueDashboardState();
}

class _LeagueDashboardState extends ConsumerState<_LeagueDashboard> {
  late Future<Map<String, dynamic>> _request;
  Map<String, dynamic>? _snapshot;
  String? _selectedLeagueId;
  bool _needsCapture = false;
  String? _duelRivalKey;

  @override
  void initState() {
    super.initState();
    _readSnapshot(widget.snapshotRaw);
    _load();
  }

  void _selectLeague(String? id) {
    setState(() => _selectedLeagueId = id);
    ref.read(selectedLeagueIdProvider.notifier).select(id);
  }

  void _readSnapshot(String? raw) {
    _snapshot = null;
    if (raw == null || raw.isEmpty) return;
    try {
      _snapshot = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      _snapshot = null;
    }
  }

  @override
  void didUpdateWidget(covariant _LeagueDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.snapshotRaw != widget.snapshotRaw ||
        oldWidget.token != widget.token) {
      _readSnapshot(widget.snapshotRaw);
      _load();
    }
  }

  void _load() {
    final cachedLeagues = _snapshot?['leagues'];
    _needsCapture = cachedLeagues is! Map;
    if (cachedLeagues is Map) {
      _request = Future.value(Map<String, dynamic>.from(cachedLeagues));
      return;
    }
    // The legacy /2026/league_entrants route now serves HTML, not league JSON.
    // A token alone cannot supply the authenticated Fantasy snapshot.
    _request = Future.value(const {});
  }

  Future<void> _captureHistory() async {
    final captured = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FantasyLoginWebViewScreen(leagueId: _selectedLeagueId),
      ),
    );
    if (!mounted || captured != true) return;
    ref.invalidate(leagueWeekendAssetsProvider);
    ref.invalidate(leagueCurrentBoardProvider);
    ref.invalidate(homeInsightsProvider);
    widget.onSessionUpdated();
  }

  String? _captureCoverageLabel(String? leagueId) {
    final root = _snapshot?['leagueCaptureCoverage'];
    final coverage = root is Map ? root[leagueId] : null;
    if (coverage is! Map) return null;
    final expected = int.tryParse('${coverage['expectedTeams']}');
    if (expected == null || expected <= 0) return null;
    final current = int.tryParse('${coverage['currentTeams']}') ?? 0;
    final completed = int.tryParse('${coverage['completedTeams']}') ?? 0;
    final day = int.tryParse('${coverage['completedGameDay']}');
    final incomplete = current < expected && completed < expected;
    final retainedCurrent =
        int.tryParse('${coverage['retainedCurrentTeams']}') ?? 0;
    final retainedCompleted =
        int.tryParse('${coverage['retainedCompletedTeams']}') ?? 0;
    return 'Alineaciones: $current/$expected del GP actual'
        '${day == null ? '' : ' · $completed/$expected del GP $day'}'
        '${retainedCurrent + retainedCompleted == 0 ? '' : ' · Se conservan alineaciones de capturas anteriores.'}'
        '${incomplete ? ' · Algunas alineaciones no están disponibles.' : ''}';
  }

  String? _captureTimeLabel(String leagueId) {
    final times = _snapshot?['leagueCapturedAt'];
    final raw = times is Map ? times[leagueId] : _snapshot?['capturedAt'];
    final date = DateTime.tryParse('$raw');
    return date == null
        ? null
        : 'Captura de la liga: ${DateFormat('dd/MM HH:mm').format(date.toLocal())}';
  }

  LeagueAccess _accessFor(Map<String, dynamic> league, String id) {
    final boards = _snapshot?['leaderboards'];
    final captured = _snapshot?['leagueAccess'];
    return LeagueAccess.inspect(
      league: league,
      board: boards is Map ? boards[id] : null,
      capturedAccess: captured is Map && captured[id] is Map
          ? captured[id] as Map
          : null,
    );
  }

  Widget _checkingView(
    List<Map<String, dynamic>> leagues,
    Map<String, LeagueAccess> accessById,
  ) => ListView(
    padding: const EdgeInsets.all(AppSpacing.md),
    children: [
      _LeagueSelector(
        leagues: leagues,
        selectedId: _selectedLeagueId,
        accessById: accessById,
        onChanged: _selectLeague,
      ),
      const SizedBox(height: 18),
      const StatusBanner(
        message: 'Comprobando el tamaño de la liga antes de cargarla…',
      ),
      const Center(child: CircularProgressIndicator(strokeWidth: 2)),
    ],
  );

  Widget _partialView(
    WidgetRef colorRef,
    List<Map<String, dynamic>> leagues,
    Map<String, LeagueAccess> accessById,
    String selectedId,
    Map<String, dynamic> selectedLeague,
    LeagueAccess access,
    AsyncValue<Map<String, dynamic>> boardAsync,
  ) {
    final oldRoot = _snapshot?['leaderboards'];
    final board =
        boardAsync.valueOrNull ?? (oldRoot is Map ? oldRoot[selectedId] : null);
    final analytics = board == null
        ? const LeagueAnalytics(events: [], members: [])
        : LeagueAnalytics.fromSnapshot(
            {
              ...?_snapshot,
              'leaderboards': {selectedId: board},
            },
            selectedId,
            currentBoardOnly: true,
          );
    final teamColors = colorRef.watch(leagueTeamColorsProvider(selectedId));
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async =>
          colorRef.invalidate(leagueCurrentBoardProvider(selectedId)),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          const SectionHead(kicker: 'Competición', title: 'Tu liga F1'),
          const SizedBox(height: 12),
          _LeagueSelector(
            leagues: leagues,
            selectedId: selectedId,
            accessById: accessById,
            onChanged: _selectLeague,
          ),
          const SizedBox(height: 12),
          StatusBanner(
            message:
                'Liga de ${access.teamCount} equipos: se ven las 14 primeras '
                'y tu puesto oficial. En ligas de más de '
                '${LeagueAccess.maxTeams} equipos no se descargan historial '
                'ni alineaciones, así que no hay Tendencia, Campeonato, podio '
                'ni Duelo.',
          ),
          const SizedBox(height: 16),
          if (boardAsync.isLoading && board == null)
            const Center(child: CircularProgressIndicator(strokeWidth: 2))
          else if (analytics.members.isEmpty)
            StatusBanner(
              message: 'No llegó la clasificación de esta liga.',
              onRetry: () =>
                  colorRef.invalidate(leagueCurrentBoardProvider(selectedId)),
            )
          else
            PartialLeagueStandings(
              name: _leagueName(selectedLeague),
              board: buildPartialLeagueBoard(
                analytics,
                teamCount: access.teamCount,
              ),
              colorOf: (key) => _memberColor(selectedId, key, teamColors),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return FutureBuilder<Map<String, dynamic>>(
      future: _request,
      builder: (context, requestSnapshot) {
        if (requestSnapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
        if (requestSnapshot.hasError) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              StatusBanner(
                message:
                    'No se pudieron cargar tus ligas. Vuelve a conectar la cuenta.',
                isError: true,
                onRetry: _captureHistory,
              ),
            ],
          );
        }

        if (_needsCapture) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              const StatusBanner(
                message:
                    'Tu cuenta está conectada, pero falta importar las '
                    'ligas desde F1 Fantasy. Abre la web y pulsa Capturar.',
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _captureHistory,
                icon: const Icon(Icons.sync_rounded),
                label: const Text('CONECTAR Y CAPTURAR LIGAS'),
              ),
            ],
          );
        }

        final allLeagues = _extractLeagues(requestSnapshot.data);
        final privateLeagues = allLeagues
            .where((league) => _leagueType(league) == 'private')
            .toList();
        final leagues = privateLeagues;
        if (leagues.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              StatusBanner(
                message: 'La cuenta no devolvió ligas privadas.',
                onRetry: _captureHistory,
              ),
            ],
          );
        }

        final accessById = <String, LeagueAccess>{
          for (final league in leagues)
            if (_leagueId(league) case final id?) id: _accessFor(league, id),
        };
        // Las ligas grandes también se eligen: se abren en vista parcial.
        final eligible = leagues;
        final ids = eligible.map(_leagueId).whereType<String>().toList();
        final remembered = ref.watch(selectedLeagueIdProvider).valueOrNull;
        _selectedLeagueId ??= ids.contains(remembered) ? remembered : null;
        if (_selectedLeagueId == null || !ids.contains(_selectedLeagueId)) {
          _selectedLeagueId = ids.firstOrNull;
        }
        final selectedId = _selectedLeagueId;
        if (selectedId == null) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              StatusBanner(
                message:
                    'La web oficial devolvió ligas sin identificador. '
                    'Actualiza la captura para volver a intentarlo.',
                isError: true,
                onRetry: _captureHistory,
              ),
            ],
          );
        }
        final selectedLeague = leagues.firstWhere(
          (league) => _leagueId(league) == selectedId,
          orElse: () => eligible.first,
        );

        return Consumer(
          builder: (context, colorRef, child) {
            final boardAsync = colorRef.watch(
              leagueCurrentBoardProvider(selectedId),
            );
            final liveBoard = boardAsync.valueOrNull;
            final access = liveBoard == null
                ? accessById[selectedId]!
                : LeagueAccess.inspect(
                    league: selectedLeague,
                    board: liveBoard,
                    capturedAccess: {
                      'teamCount': accessById[selectedId]?.teamCount,
                    },
                  );
            final shownAccess = {...accessById, selectedId: access};
            if (access.isBlocked) {
              return _partialView(
                colorRef,
                leagues,
                shownAccess,
                selectedId,
                selectedLeague,
                access,
                boardAsync,
              );
            }
            if (boardAsync.isLoading && access.teamCount == null) {
              return _checkingView(leagues, shownAccess);
            }
            if (access.teamCount == null) {
              return ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  _LeagueSelector(
                    leagues: leagues,
                    selectedId: selectedId,
                    accessById: shownAccess,
                    onChanged: _selectLeague,
                  ),
                  const SizedBox(height: 18),
                  StatusBanner(
                    message:
                        'No se pudo comprobar el tamaño de la liga. '
                        'Su historial no se cargará hasta verificar el límite de ${LeagueAccess.maxTeams} equipos.',
                    onRetry: () => colorRef.invalidate(
                      leagueCurrentBoardProvider(selectedId),
                    ),
                  ),
                ],
              );
            }
            final myTeam = colorRef.watch(myTeamProvider).valueOrNull;
            final liveAssets =
                colorRef.watch(liveFantasyProvider).valueOrNull?.assets ??
                const [];
            final dashboardSnapshot = {...?_snapshot};
            final oldBoardRoot = _snapshot?['leaderboards'];
            final oldBoard = oldBoardRoot is Map
                ? oldBoardRoot[selectedId]
                : null;
            final liveRows = extractLeagueRows(liveBoard);
            final previousRows = extractLeagueRows(oldBoard);
            final coverageRoot = _snapshot?['leagueCaptureCoverage'];
            final capturedCoverage = coverageRoot is Map
                ? coverageRoot[selectedId]
                : null;
            final explicitCount =
                LeagueAccess.reportedTeamCount(liveBoard) ??
                (capturedCoverage is Map
                    ? int.tryParse('${capturedCoverage['expectedTeams']}')
                    : null) ??
                LeagueAccess.reportedTeamCount(selectedLeague);
            final partialLiveBoard =
                liveBoard != null &&
                explicitCount != null &&
                liveRows.length < explicitCount;
            if (liveBoard != null &&
                liveRows.isNotEmpty &&
                (!partialLiveBoard || liveRows.length >= previousRows.length)) {
              final boards = _snapshot?['leaderboards'];
              final mergedBoards = boards is Map
                  ? Map<String, dynamic>.from(boards)
                  : <String, dynamic>{};
              final previous = mergedBoards[selectedId];
              mergedBoards[selectedId] =
                  previous is Map && previous['rounds'] is Map
                  ? {
                      ...Map<String, dynamic>.from(previous),
                      'current': liveBoard,
                    }
                  : liveBoard;
              dashboardSnapshot['leaderboards'] = mergedBoards;
            }
            final fullAnalytics = LeagueAnalytics.fromSnapshot(
              dashboardSnapshot,
              selectedId,
            );
            final analytics = fullAnalytics.limitedForDisplay;

            final savedColors = colorRef.watch(
              leagueTeamColorsProvider(selectedId),
            );
            final teamColors = {...savedColors};
            for (final alias in analytics.identityAliases.entries) {
              final index = savedColors[alias.key];
              if (index != null) {
                teamColors.putIfAbsent(alias.value, () => index);
              }
            }
            final gameDay =
                int.tryParse(_snapshot?['gameDay']?.toString() ?? '') ?? 0;
            final weekendAssets = gameDay > 0
                ? colorRef
                          .watch(leagueWeekendAssetsProvider(gameDay))
                          .valueOrNull ??
                      const <Map<String, dynamic>>[]
                : const <Map<String, dynamic>>[];
            final completedEvents =
                analytics.events.where((event) => event.isComplete).toList()
                  ..sort((a, b) => b.gameDayId.compareTo(a.gameDayId));
            final completedDay = completedEvents.firstOrNull?.gameDayId;
            final displayDay =
                leagueDisplayGameDay(
                  races:
                      colorRef
                          .watch(leaguePointsCalendarProvider)
                          .valueOrNull ??
                      [],
                  now:
                      colorRef.watch(leaguePointsNowProvider).valueOrNull ??
                      DateTime.now(),
                  completedGameDays: {
                    for (final event in completedEvents) event.gameDayId,
                  },
                ) ??
                completedDay ??
                gameDay;
            final displayAssets = displayDay == gameDay
                ? weekendAssets
                : colorRef
                          .watch(leagueWeekendAssetsProvider(displayDay))
                          .valueOrNull ??
                      const <Map<String, dynamic>>[];
            LeagueTeamDetails detailsFor(LeagueMemberTrend member) {
              final eventSnapshot = leagueDetailsSnapshotForEvent(
                _snapshot ?? const {},
                selectedId,
                member.key,
                displayDay,
              );
              final effectiveSnapshot =
                  eventSnapshot ??
                  {
                    ...?_snapshot,
                    'gameDay': displayDay,
                    if (displayDay != gameDay) ...{
                      'teams': const {},
                      'teamDetails': const {},
                      'leagueTeamDetails': const {},
                    },
                  };
              return LeagueTeamDetails.fromSnapshot(
                effectiveSnapshot,
                selectedId,
                member,
                displayAssets,
              );
            }

            final shownDetails = {
              for (final member in analytics.members)
                member.key: detailsFor(member),
            };
            final scoredTeams = shownDetails.values
                .where((details) => details.weekendPoints != null)
                .length;

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _captureHistory,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  const SectionHead(kicker: 'Competición', title: 'Tu liga F1'),
                  const SizedBox(height: 6),
                  Text(
                    leagues.length == 1
                        ? 'Tienes una liga capturada.'
                        : 'Tienes ${leagues.length} ligas. Elige cuál quieres analizar.',
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  _LeagueSelector(
                    leagues: leagues,
                    selectedId: selectedId,
                    accessById: shownAccess,
                    onChanged: _selectLeague,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _captureHistory,
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: const Text('ACTUALIZAR LIGAS E HISTORIAL'),
                  ),
                  if (_captureCoverageLabel(selectedId) case final label?) ...[
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: AppText.body(12, color: AppColors.textSecondary),
                    ),
                  ],
                  if (_captureTimeLabel(selectedId) case final capturedAt?) ...[
                    const SizedBox(height: 6),
                    Text(
                      capturedAt,
                      style: AppText.body(11, color: AppColors.textTertiary),
                    ),
                  ],
                  if (analytics.members.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Puntos del GP $displayDay: $scoredTeams/${analytics.members.length} equipos',
                      style: AppText.body(12, color: AppColors.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (partialLiveBoard)
                    const StatusBanner(
                      message:
                          'La clasificación recibida está incompleta. Se conserva la información disponible; actualiza la captura para recuperar los equipos que faltan.',
                    ),
                  if (boardAsync.hasError)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StatusBanner(
                        message:
                            'No llegó la clasificación actual. Se muestra la última captura disponible.',
                        onRetry: () => colorRef.invalidate(
                          leagueCurrentBoardProvider(selectedId),
                        ),
                      ),
                    ),
                  if (analytics.members.isEmpty)
                    StatusBanner(
                      message:
                          'Esta captura aún no incluye el historial por GP. Pulsa actualizar para añadir gráficas y medallero.',
                      onRetry: _captureHistory,
                    )
                  else ...[
                    _LeagueSummary(
                      name: _leagueName(selectedLeague),
                      analytics: analytics,
                    ),
                    const SizedBox(height: 20),
                    _CurrentStandings(
                      analytics: analytics,
                      leagueId: selectedId,
                      teamColors: teamColors,
                      details: shownDetails,
                      onRefreshDetails: _captureHistory,
                      onColorSelected: (memberKey, colorIndex) async {
                        try {
                          await colorRef
                              .read(
                                leagueTeamColorsProvider(selectedId).notifier,
                              )
                              .select(memberKey, colorIndex);
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'No se pudo guardar el color. Vuelve a elegirlo.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                    if (lastLeaguePodium(analytics) case final podium?) ...[
                      const SizedBox(height: 22),
                      LeaguePodiumCard(
                        podium: podium,
                        colorOf: (key) =>
                            _memberColor(selectedId, key, teamColors),
                      ),
                    ],
                    if (analytics.members.any((m) => m.key == _duelRivalKey) ||
                        defaultDuelRival(analytics) != null) ...[
                      const SizedBox(height: 22),
                      LeagueDuelCard(
                        analytics: analytics,
                        rivalKey:
                            analytics.members.any((m) => m.key == _duelRivalKey)
                            ? _duelRivalKey!
                            : defaultDuelRival(analytics)!,
                        onRivalChanged: (key) =>
                            setState(() => _duelRivalKey = key),
                        colorOf: (key) =>
                            _memberTextColor(selectedId, key, teamColors),
                        myDetails:
                            shownDetails[analytics.members
                                .where((m) => m.isCurrentUser)
                                .firstOrNull
                                ?.key],
                        rivalDetails:
                            shownDetails[analytics.members.any(
                                  (m) => m.key == _duelRivalKey,
                                )
                                ? _duelRivalKey
                                : defaultDuelRival(analytics)],
                        rosterEventLabel:
                            analytics.events
                                .where((e) => e.gameDayId == displayDay)
                                .firstOrNull
                                ?.label ??
                            'GP $displayDay',
                      ),
                    ],
                    const SizedBox(height: 22),
                    _RivalStrategy(
                      analytics: analytics,
                      team: myTeam,
                      liveAssets: liveAssets,
                      leagueId: selectedId,
                      teamColors: teamColors,
                    ),
                    const SizedBox(height: 22),
                    _TrendSection(
                      analytics: analytics,
                      leagueId: selectedId,
                      teamColors: teamColors,
                    ),
                    const SizedBox(height: 22),
                    _MedalTable(
                      analytics: analytics,
                      leagueId: selectedId,
                      teamColors: teamColors,
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _LeagueSelector extends StatelessWidget {
  const _LeagueSelector({
    required this.leagues,
    required this.selectedId,
    required this.onChanged,
    required this.accessById,
  });

  final Map<String, LeagueAccess> accessById;
  final List<Map<String, dynamic>> leagues;
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return RefCard(
      child: DropdownButtonFormField<String>(
        key: ValueKey(selectedId),
        initialValue: selectedId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Liga activa',
          prefixIcon: Icon(Icons.emoji_events_rounded),
        ),
        items: [
          for (final league in leagues)
            if (_leagueId(league) case final id?)
              DropdownMenuItem(
                value: id,
                child: Text(
                  accessById[id]?.isBlocked == true
                      ? '${_leagueName(league)} · vista parcial'
                      : _leagueName(league),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class _LeagueSummary extends StatelessWidget {
  const _LeagueSummary({required this.name, required this.analytics});

  final String name;
  final LeagueAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return RefCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Kicker('Liga seleccionada'),
          const SizedBox(height: 5),
          Text(name, style: AppText.syne(26)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TagChip(
                '${analytics.members.length} equipos',
                color: AppColors.textSecondary,
              ),
              TagChip('${analytics.events.length} GP', color: AppColors.info),
              if (analytics.hasHistory)
                TagChip('Historial disponible', color: AppColors.ok),
            ],
          ),
        ],
      ),
    );
  }
}

class _CurrentStandings extends StatelessWidget {
  const _CurrentStandings({
    required this.analytics,
    required this.leagueId,
    required this.teamColors,
    required this.onColorSelected,
    required this.details,
    required this.onRefreshDetails,
  });

  final Map<String, LeagueTeamDetails> details;
  final VoidCallback onRefreshDetails;
  final LeagueAnalytics analytics;
  final String leagueId;
  final Map<String, int> teamColors;
  final Future<void> Function(String memberKey, int colorIndex) onColorSelected;

  Future<void> _chooseColor(
    BuildContext context,
    LeagueMemberTrend member,
  ) async {
    final currentIndex =
        teamColors[member.key] ??
        teamColors[member.key.split(':').first] ??
        LeagueColors.indexForIdentity(leagueId, member.key);
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Color de ${member.name} · Neón y normal',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        content: SizedBox(
          width: 340,
          height: 360,
          child: GridView.builder(
            itemCount: LeagueColors.palette.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              mainAxisExtent: 78,
            ),
            itemBuilder: (context, displayIndex) {
              final index = LeagueColors.displayOrder[displayIndex];
              final choice = LeagueColors.palette[index];
              final isSelected = index == currentIndex;
              return Tooltip(
                message: choice.name,
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: choice.name,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    onTap: () => Navigator.of(dialogContext).pop(index),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).dividerColor,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: choice.color,
                            child: isSelected
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: choice.color.computeLuminance() > .45
                                        ? Colors.black
                                        : Colors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            choice.name,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('CERRAR'),
          ),
        ],
      ),
    );
    if (selected != null) await onColorSelected(member.key, selected);
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHead(kicker: 'Ahora', title: 'Clasificación'),
        const SizedBox(height: 10),
        Text(
          '${LeagueColors.palette.length} colores · ${analytics.members.length}/${LeagueAnalytics.maxDisplayedTeams} equipos visibles como máximo.',
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < analytics.members.length; i++) ...[
          LeagueTeamStandingCard(
            key: ValueKey('$leagueId:${analytics.members[i].key}'),
            name: analytics.members[i].name,
            rank: analytics.members[i].currentRank,
            totalPoints:
                analytics.members[i].currentTotal ??
                _lastValue(analytics.members[i].cumulativePoints),
            color: _memberColor(leagueId, analytics.members[i].key, teamColors),
            details: details[analytics.members[i].key]!,
            onChooseColor: () => _chooseColor(context, analytics.members[i]),
            onRefresh: onRefreshDetails,
          ),
          if (i != analytics.members.length - 1) const SizedBox(height: 7),
        ],
      ],
    );
  }
}

class _RivalStrategy extends StatelessWidget {
  const _RivalStrategy({
    required this.analytics,
    required this.team,
    required this.liveAssets,
    required this.leagueId,
    required this.teamColors,
  });

  final LeagueAnalytics analytics;
  final MyTeam? team;
  final List<LiveAssetScore> liveAssets;
  final String leagueId;
  final Map<String, int> teamColors;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final me = analytics.members
        .where((member) => member.isCurrentUser)
        .firstOrNull;
    LeagueMemberTrend? rival;
    if (me?.currentRank != null) {
      final ahead =
          analytics.members
              .where(
                (member) =>
                    member.currentRank != null &&
                    member.currentRank! < me!.currentRank!,
              )
              .toList()
            ..sort((a, b) => b.currentRank!.compareTo(a.currentRank!));
      rival = ahead.firstOrNull;
    }
    final gap = me?.currentTotal != null && rival?.currentTotal != null
        ? rival!.currentTotal! - me!.currentTotal!
        : null;
    final ownedIds = team == null
        ? const <String>{}
        : {...team!.driverIds, ...team!.constructorIds};
    final owned =
        liveAssets.where((asset) => ownedIds.contains(asset.assetId)).toList()
          ..sort(
            (a, b) => a.selectedPercentage.compareTo(b.selectedPercentage),
          );
    final unownedPopular =
        liveAssets.where((asset) => !ownedIds.contains(asset.assetId)).toList()
          ..sort(
            (a, b) => b.selectedPercentage.compareTo(a.selectedPercentage),
          );
    Widget liveAssetBadge(LiveAssetScore asset) => RacingIdentityBadge(
      identity: visualIdentityFor(
        asset.assetId,
        name: asset.displayName,
        isConstructor: asset.assetType == FantasyAssetType.constructor,
      ),
      compact: true,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHead(
          kicker: 'Diferenciales',
          title: 'Estrategia contra rivales',
        ),
        const SizedBox(height: 8),
        RefCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (me != null && rival != null) ...[
                Text(
                  'Objetivo: ${rival.name}',
                  style: AppText.syne(
                    14,
                    color: _memberTextColor(leagueId, rival.key, teamColors),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  gap == null
                      ? 'Está justo por delante en la clasificación.'
                      : 'Necesitas recuperar ${gap.toStringAsFixed(0)} puntos.',
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
              ] else
                Text(
                  'La liga no identifica todavía cuál es tu fila. Actualiza '
                  'la captura para activar el rival directo.',
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
              if (owned.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Tu diferencial · menor selección global',
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(child: liveAssetBadge(owned.first)),
                    const SizedBox(width: 8),
                    Text(
                      '${owned.first.selectedPercentage.toStringAsFixed(0)}%',
                      style: AppText.body(12, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
              if (unownedPopular.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Amenaza · mayor selección entre tus no elegidos',
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(child: liveAssetBadge(unownedPopular.first)),
                    const SizedBox(width: 8),
                    Text(
                      '${unownedPopular.first.selectedPercentage.toStringAsFixed(0)}%',
                      style: AppText.body(12, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Los porcentajes son oficiales globales. Las alineaciones '
                'privadas de rivales solo se usarán si el servicio oficial '
                'las devuelve después del cierre.',
                style: AppText.body(12, color: AppColors.textTertiary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TrendSection extends StatefulWidget {
  const _TrendSection({
    required this.analytics,
    required this.leagueId,
    required this.teamColors,
  });

  final LeagueAnalytics analytics;
  final String leagueId;
  final Map<String, int> teamColors;

  @override
  State<_TrendSection> createState() => _TrendSectionState();
}

class _TrendSectionState extends State<_TrendSection> {
  int? _lastRaces;
  int _rangeRevision = 0;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final analytics = widget.analytics;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHead(kicker: 'Campeonato', title: 'Evolución por GP'),
        const SizedBox(height: 5),
        Text(
          analytics.hasHistory
              ? 'Puntos acumulados y posición de cada equipo.'
              : 'Se necesitan dos GPs capturados para dibujar una tendencia.',
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (final option in [
              (null, 'Todo'),
              (6, 'Últimos 6'),
              (3, 'Últimos 3'),
            ])
              ChoiceChip(
                label: Text(option.$2),
                selected: _lastRaces == option.$1,
                visualDensity: VisualDensity.compact,
                labelStyle: AppText.body(11),
                onSelected: (_) => setState(() {
                  _lastRaces = option.$1;
                  _rangeRevision++;
                }),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Pellizca cada gráfica para ampliar los últimos GP. Usa los botones para recuperar el rango.',
          style: AppText.body(11, color: AppColors.textTertiary),
        ),
        const SizedBox(height: 12),
        _LeagueChartCard(
          key: ValueKey(
            'points:${widget.leagueId}:$_lastRaces:$_rangeRevision',
          ),
          title: 'Puntos de Fantasy',
          analytics: analytics,
          positions: false,
          leagueId: widget.leagueId,
          teamColors: widget.teamColors,
          range: _lastRaces,
        ),
        const SizedBox(height: 12),
        _LeagueChartCard(
          key: ValueKey(
            'positions:${widget.leagueId}:$_lastRaces:$_rangeRevision',
          ),
          title: 'Posición en la liga',
          analytics: analytics,
          positions: true,
          leagueId: widget.leagueId,
          teamColors: widget.teamColors,
          range: _lastRaces,
        ),
      ],
    );
  }
}

class _LeagueChartCard extends StatefulWidget {
  const _LeagueChartCard({
    required this.title,
    required this.analytics,
    required this.positions,
    required this.leagueId,
    required this.teamColors,
    required this.range,
    super.key,
  });

  final String title;
  final LeagueAnalytics analytics;
  final bool positions;
  final String leagueId;
  final Map<String, int> teamColors;
  final int? range;

  @override
  State<_LeagueChartCard> createState() => _LeagueChartCardState();
}

class _LeagueChartCardState extends State<_LeagueChartCard> {
  final Map<int, Offset> _pointers = {};
  double? _pinchDistance;
  int? _pinchCount;
  int? _zoomCount;

  int get _rangeCount => math.min(
    widget.range ?? widget.analytics.events.length,
    widget.analytics.events.length,
  );
  int get _visibleCount => math.min(_zoomCount ?? _rangeCount, _rangeCount);

  void _pointerDown(PointerDownEvent event) {
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length == 2 && _rangeCount > 2) {
      _pinchDistance =
          (_pointers.values.first - _pointers.values.last).distance;
      _pinchCount = _visibleCount;
    }
  }

  void _pointerMove(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length != 2 ||
        _pinchDistance == null ||
        _pinchDistance! < 1) {
      return;
    }
    final distance = (_pointers.values.first - _pointers.values.last).distance;
    if (distance < 1) return;
    final count = (_pinchCount! * _pinchDistance! / distance).round().clamp(
      2,
      _rangeCount,
    );
    if (count != _visibleCount) setState(() => _zoomCount = count);
  }

  void _pointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    _pinchDistance = null;
    _pinchCount = null;
  }

  List<FlSpot> _spotsFor(LeagueMemberTrend member, int first, int maxPosition) {
    final spots = <FlSpot>[];
    var missingAfterPoint = false;
    for (var index = first; index < widget.analytics.events.length; index++) {
      final value = widget.positions
          ? member.positions[index]?.toDouble()
          : member.cumulativePoints[index];
      if (value == null) {
        if (spots.isNotEmpty) missingAfterPoint = true;
        continue;
      }
      if (missingAfterPoint) spots.add(FlSpot.nullSpot);
      spots.add(
        FlSpot(
          index.toDouble(),
          widget.positions ? maxPosition + 1 - value : value,
        ),
      );
      missingAfterPoint = false;
    }
    return spots;
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final members = widget.analytics.members;
    final firstEvent = math.max(
      0,
      widget.analytics.events.length - _visibleCount,
    );
    final hasData = members.any(
      (member) => _spotsFor(member, firstEvent, 1).isNotEmpty,
    );
    return RefCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: AppText.body(14, weight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 5,
            children: [
              for (final member in members)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _memberColor(
                          widget.leagueId,
                          member.key,
                          widget.teamColors,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      member.name,
                      style: AppText.body(
                        10,
                        color: _memberTextColor(
                          widget.leagueId,
                          member.key,
                          widget.teamColors,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Últimos $_visibleCount GP · escala completa en vertical',
            style: AppText.body(10, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 6),
          if (!hasData)
            const Text('No hay datos para este rango. Elige otro periodo.'),
          if (_zoomCount != null && _zoomCount! < _rangeCount)
            TextButton(
              onPressed: () => setState(() => _zoomCount = null),
              child: const Text('Restablecer zoom'),
            ),
          Listener(
            onPointerDown: _pointerDown,
            onPointerMove: _pointerMove,
            onPointerUp: _pointerEnd,
            onPointerCancel: _pointerEnd,
            child: SizedBox(height: 230, child: LineChart(_chartData(members))),
          ),
        ],
      ),
    );
  }

  LineChartData _chartData(List<LeagueMemberTrend> members) {
    final analytics = widget.analytics;
    final positions = widget.positions;
    final leagueId = widget.leagueId;
    final teamColors = widget.teamColors;
    final firstEvent = math.max(0, analytics.events.length - _visibleCount);
    final maxPosition = members
        .expand((member) => member.positions)
        .whereType<int>()
        .fold(math.max(1, members.length), math.max);
    final allPointValues = members
        .expand((member) => member.cumulativePoints)
        .whereType<double>()
        .toList();
    final pointMax = allPointValues.isEmpty
        ? 1.0
        : allPointValues.reduce(math.max) * 1.08;
    final pointMin = allPointValues.isEmpty
        ? 0.0
        : math.min(0.0, allPointValues.reduce(math.min) * 1.08);
    return LineChartData(
      minX: firstEvent.toDouble(),
      maxX: math.max(1, analytics.events.length - 1).toDouble(),
      minY: positions ? 1.0 : pointMin,
      maxY: positions
          ? math.max(2, maxPosition).toDouble()
          : math.max(1, pointMax),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => AppColors.surface3,
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          getTooltipItems: (spots) => [
            for (final spot in spots)
              LineTooltipItem(
                '${members[spot.barIndex].name}\n${positions ? 'P${(maxPosition + 1 - spot.y).round()}' : leaguePointsLabel(spot.y)}',
                AppText.body(
                  11,
                  color: _memberTextColor(
                    leagueId,
                    members[spot.barIndex].key,
                    teamColors,
                  ),
                ),
              ),
          ],
        ),
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: AppColors.border1, strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 38,
            interval: positions
                ? math.max(1, (maxPosition / 5).ceil()).toDouble()
                : null,
            getTitlesWidget: (value, meta) {
              if (positions && value.round() > maxPosition) {
                return const SizedBox.shrink();
              }
              final text = positions
                  ? 'P${maxPosition + 1 - value.round()}'
                  : value.round().toString();
              return SideTitleWidget(
                axisSide: meta.axisSide,
                child: Text(
                  text,
                  style: AppText.body(12, color: AppColors.textTertiary),
                ),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: math.max(1, (_visibleCount / 4).ceil()).toDouble(),
            getTitlesWidget: (value, meta) {
              final index = value.round();
              if (index < 0 || index >= analytics.events.length) {
                return const SizedBox.shrink();
              }
              final label = analytics.events[index].label;
              return SideTitleWidget(
                axisSide: meta.axisSide,
                child: Text(
                  label.length > 7 ? label.substring(0, 7) : label,
                  style: AppText.body(12, color: AppColors.textTertiary),
                ),
              );
            },
          ),
        ),
      ),
      lineBarsData: [
        for (var i = 0; i < members.length; i++)
          LineChartBarData(
            spots: _spotsFor(members[i], firstEvent, maxPosition),
            color: _memberColor(leagueId, members[i].key, teamColors),
            barWidth: 2.4,
            isCurved: false,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: false),
          ),
      ],
    );
  }
}

class _MedalTable extends StatelessWidget {
  const _MedalTable({
    required this.analytics,
    required this.leagueId,
    required this.teamColors,
  });

  final LeagueAnalytics analytics;
  final String leagueId;
  final Map<String, int> teamColors;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final rows = [...analytics.members]
      ..sort((a, b) {
        final gold = b.gold.compareTo(a.gold);
        if (gold != 0) return gold;
        final silver = b.silver.compareTo(a.silver);
        if (silver != 0) return silver;
        return b.bronze.compareTo(a.bronze);
      });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHead(kicker: 'Palmarés', title: 'Medallero'),
        const SizedBox(height: 5),
        Text(
          'Podios conseguidos por puntos en cada Gran Premio.',
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 10),
        RefCard(
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(child: Kicker('Equipo')),
                  _medalHeader('1º', AppColors.gold),
                  _medalHeader('2º', AppColors.silver),
                  _medalHeader('3º', AppColors.bronze),
                ],
              ),
              const Divider(height: 20),
              for (var i = 0; i < rows.length; i++) ...[
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: _memberColor(
                                leagueId,
                                rows[i].key,
                                teamColors,
                              ),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              rows[i].name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                12,
                                weight: FontWeight.w700,
                                color: _memberTextColor(
                                  leagueId,
                                  rows[i].key,
                                  teamColors,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _medalValue(rows[i].gold, AppColors.gold),
                    _medalValue(rows[i].silver, AppColors.silver),
                    _medalValue(rows[i].bronze, AppColors.bronze),
                  ],
                ),
                if (i != rows.length - 1) const Divider(height: 18),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _medalHeader(String text, Color color) => SizedBox(
    width: 42,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: AppText.body(12, color: color, weight: FontWeight.w700),
    ),
  );

  Widget _medalValue(int value, Color color) => SizedBox(
    width: 42,
    child: Text(
      '$value',
      textAlign: TextAlign.center,
      style: AppText.syne(17, color: color),
    ),
  );
}

List<Map<String, dynamic>> _extractLeagues(dynamic node) {
  const preferred = {
    'leagues',
    'league_entrants',
    'results',
    'details',
    'value',
    'leaguesdata',
    'user_leagues',
  };
  if (node is Map) {
    for (final entry in node.entries) {
      if (preferred.contains(entry.key.toString().toLowerCase()) &&
          entry.value is List) {
        final rows = (entry.value as List)
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
        if (rows.isNotEmpty) return rows;
      }
    }
    for (final value in node.values) {
      final rows = _extractLeagues(value);
      if (rows.isNotEmpty) return rows;
    }
  }
  return const [];
}

String? _leagueId(Map<String, dynamic> league) =>
    _first(league, const ['league_id', 'leagueid', 'id'])?.toString();

String _leagueName(Map<String, dynamic> league) => _decode(
  (_first(league, const [
            'league_name',
            'leaguename',
            'name',
            'display_name',
          ]) ??
          'Liga')
      .toString(),
);

String _leagueType(Map<String, dynamic> league) {
  final value =
      (_first(league, const ['league_type', 'leaguetype', 'type']) ?? '')
          .toString()
          .trim()
          .toLowerCase();
  return const {
        '0',
        'c.private',
        'classic private',
        'classic',
        'private',
      }.contains(value)
      ? 'private'
      : value;
}

dynamic _first(Map map, List<String> keys) {
  for (final key in keys) {
    for (final entry in map.entries) {
      if (entry.key.toString().toLowerCase() != key.toLowerCase()) continue;
      final value = entry.value;
      if (value != null && value.toString().trim().isNotEmpty) return value;
    }
  }
  return null;
}

String _decode(String value) {
  try {
    return Uri.decodeComponent(value.replaceAll('+', ' '));
  } catch (_) {
    return value;
  }
}

Color _memberColor(
  String leagueId,
  String memberKey,
  Map<String, int> teamColors,
) => LeagueColors.resolve(leagueId, memberKey, teamColors);

Color _memberTextColor(
  String leagueId,
  String memberKey,
  Map<String, int> teamColors,
) => LeagueColors.textColor(
  _memberColor(leagueId, memberKey, teamColors),
  AppColors.brightness,
);

double? _lastValue(List<double?> values) {
  for (final value in values.reversed) {
    if (value != null) return value;
  }
  return null;
}
