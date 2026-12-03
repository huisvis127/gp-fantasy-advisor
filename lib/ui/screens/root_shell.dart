import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_providers.dart';
import '../../core/local_diagnostics.dart';
import '../../core/league_team_details_provider.dart';
import '../../core/league_current_board_provider.dart';
import '../../core/usage_telemetry.dart';
import '../../core/fantasy_navigation.dart';
import '../../core/app_locale.dart';
import '../../core/theme.dart';
import '../widgets/ref_widgets.dart';
import '../widgets/lazy_tab_stack.dart';
import 'home/home_screen.dart';
import 'circuit/circuit_screen.dart';
import 'championship/championship_screen.dart';
import 'fantasy/fantasy_screen.dart';
import 'league/league_screen.dart';
import 'predictions/predictions_screen.dart';
import 'settings/settings_screen.dart';

/// Shared racing shell: solid header and navigation, no decorative glow.
class RootShell extends ConsumerStatefulWidget {
  const RootShell({super.key});

  @override
  ConsumerState<RootShell> createState() => _RootShellState();
}

class _RootShellState extends ConsumerState<RootShell>
    with WidgetsBindingObserver {
  int _index = 0;
  bool _diagnosticsReady = false;
  bool _settingsOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(usageTelemetryProvider).recordScreen('summary');
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final diagnostics = ref.read(localDiagnosticsProvider);
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(leaguePointsNowProvider);
      ref.invalidate(weekendDataProvider);
      ref.invalidate(leagueCurrentBoardProvider);
      ref.invalidate(leagueWeekendAssetsProvider);
      ref.invalidate(liveFantasyProvider);
      diagnostics.resumeLastTab();
      final last = ref.read(syncControllerProvider).lastSync;
      if (last == null ||
          DateTime.now().difference(last) > const Duration(minutes: 1)) {
        ref.read(syncControllerProvider.notifier).syncNow(forceCurrent: false);
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      diagnostics.pauseActiveTab();
    }
  }

  void _recordTab(int index) {
    _recordTabId(_tabs[index].$1);
    if (index == 2) {
      final subtab = ref.read(fantasySubtabProvider);
      _recordTabId('fantasy.${fantasyTabIds[subtab]}');
    }
  }

  void _recordTabId(String tabId) {
    ref.read(localDiagnosticsProvider).recordTab(tabId);
  }

  static const _tabs = [
    ('summary', Icons.speed_rounded),
    ('analysis', Icons.query_stats_rounded),
    ('fantasy', Icons.auto_awesome_rounded),
    ('circuit', Icons.route_rounded),
    ('league', Icons.emoji_events_rounded),
    ('championship', Icons.leaderboard_rounded),
  ];

  static const _screens = [
    HomeScreen(),
    PredictionsScreen(),
    FantasyScreen(),
    CircuitScreen(),
    LeagueScreen(),
    ChampionshipScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    ref.listen(localDiagnosticsEnabledProvider, (previous, next) {
      final isEnabled = next.valueOrNull ?? false;
      if (!_diagnosticsReady) {
        _diagnosticsReady = true;
        if (isEnabled) {
          ref.read(localDiagnosticsProvider).startSession(_tabs[_index].$1);
        }
      } else if (isEnabled && previous?.valueOrNull != true) {
        _recordTabId(_settingsOpen ? 'settings' : _tabs[_index].$1);
      }
    });
    final diagnosticsEnabled = ref.watch(localDiagnosticsEnabledProvider);
    if (!_diagnosticsReady && diagnosticsEnabled.hasValue) {
      _diagnosticsReady = true;
      if (diagnosticsEnabled.valueOrNull == true) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ref.read(localDiagnosticsProvider).startSession(_tabs[_index].$1);
          }
        });
      }
    }
    final selectedRace = ref.watch(selectedRaceProvider).valueOrNull;
    final strings = AppStrings(ref.watch(appLocaleProvider));

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // .app-header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.border1)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) => Row(
                    children: [
                      Expanded(
                        child: Text(
                          'POLEWISE · F1',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.syne(21),
                        ),
                      ),
                      const SizedBox(width: 9),
                      const TagChip('Fantasy'),
                      if (selectedRace != null &&
                          constraints.maxWidth >= 600) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            selectedRace.raceName.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.mono(
                              9,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: strings.t('settings'),
                        onPressed: () async {
                          _settingsOpen = true;
                          _recordTabId('settings');
                          try {
                            await Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => const SettingsScreen(),
                              ),
                            );
                          } finally {
                            _settingsOpen = false;
                          }
                          if (mounted) _recordTab(_index);
                        },
                        icon: Icon(
                          Icons.settings_rounded,
                          size: 19,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: LazyTabStack(index: _index, children: _screens),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface1,
          border: Border(top: BorderSide(color: AppColors.border1)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == _index,
                      child: Material(
                        color: AppColors.surface1,
                        child: InkWell(
                          onTap: () {
                            if (i == _index) return;
                            setState(() => _index = i);
                            _recordTab(i);
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                height: 3,
                                width: 26,
                                margin: const EdgeInsets.only(bottom: 6),
                                decoration: BoxDecoration(
                                  color: i == _index
                                      ? AppColors.ink
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.xs,
                                  ),
                                ),
                              ),
                              Icon(
                                _tabs[i].$2,
                                size: 20,
                                color: i == _index
                                    ? AppColors.ink
                                    : AppColors.textTertiary,
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _tabs[i].$1 == 'circuit'
                                      ? strings
                                            .t(_tabs[i].$1)
                                            .replaceFirst(' ', '\n')
                                      : strings.t(_tabs[i].$1),
                                  textAlign: TextAlign.center,
                                  style: AppText.mono(
                                    9,
                                    color: i == _index
                                        ? AppColors.ink
                                        : AppColors.textTertiary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
