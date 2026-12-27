import 'dart:async';

import '../../core/providers.dart' show currentSeasonProvider;
import '../../core/season.dart';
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

/// Carcasa de Polewise Moto: marca en lima, ajustes en un botón cuadrado y
/// navegación inferior con iconos de contorno y etiquetas mono.
class RootShell extends ConsumerStatefulWidget {
  const RootShell({super.key});

  @override
  ConsumerState<RootShell> createState() => _RootShellState();
}

class _RootShellState extends ConsumerState<RootShell>
    with WidgetsBindingObserver {
  int _index = 0;
  Timer? _seasonTimer;

  void _checkSeason() {
    if (!mounted) return;
    final now = DateTime.now();
    final year = seasonForDate(now);
    final previous = ref.read(currentSeasonProvider);
    if (previous != year) {
      final selected = ref.read(selectedSeasonProvider);
      final round = ref.read(selectedRoundProvider);
      ref.invalidate(currentSeasonProvider);
      if ((selected != previous || round != null) &&
          ref.read(availableSeasonsProvider).contains(selected)) {
        ref.read(selectedSeasonProvider.notifier).state = selected;
        ref.read(selectedRoundProvider.notifier).state = round;
      }
      unawaited(ref.read(syncControllerProvider.notifier).syncNow());
    }
    _seasonTimer?.cancel();
    _seasonTimer = Timer(DateTime(year + 1, 2).difference(now), _checkSeason);
  }

  bool _diagnosticsReady = false;
  bool _settingsOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSeason();
      if (mounted) ref.read(usageTelemetryProvider).recordScreen('summary');
    });
  }

  @override
  void dispose() {
    _seasonTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final diagnostics = ref.read(localDiagnosticsProvider);
    if (state == AppLifecycleState.resumed) {
      _checkSeason();
      ref.invalidate(leaguePointsNowProvider);
      ref.invalidate(weekendDataProvider);
      ref.invalidate(leagueCurrentBoardProvider);
      ref.invalidate(leagueBoardsRefreshProvider);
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
    ('summary', Icons.home_outlined),
    ('analysis', Icons.show_chart_rounded),
    ('fantasy', Icons.star_outline_rounded),
    ('circuit', Icons.route_outlined),
    ('league', Icons.emoji_events_outlined),
    ('championship', Icons.public_rounded),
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
                padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.border1)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) => Row(
                    children: [
                      // Marca de Polewise Moto: Syne en lima y contexto
                      // técnico en mono.
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Polewise Car',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    AppText.syne(
                                      22,
                                      color: AppColors.lime,
                                      weight: FontWeight.w800,
                                    ).copyWith(
                                      shadows: AppEffects.textGlow(
                                        AppColors.lime,
                                      ),
                                    ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'F1 FANTASY',
                              style: AppText.mono(
                                10,
                                color: AppColors.textSecondary,
                                weight: FontWeight.w500,
                              ).copyWith(letterSpacing: 2.4),
                            ),
                          ],
                        ),
                      ),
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
                      const SizedBox(width: 8),
                      Tooltip(
                        message: strings.t('settings'),
                        child: Material(
                          color: AppColors.surface2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                            side: BorderSide(color: AppColors.border2),
                          ),
                          child: InkWell(
                            customBorder: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadii.sm),
                            ),
                            onTap: () async {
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
                            child: SizedBox(
                              width: 42,
                              height: 42,
                              child: Semantics(
                                button: true,
                                label: strings.t('settings'),
                                child: Icon(
                                  Icons.settings_outlined,
                                  size: 20,
                                  color: AppColors.cyan,
                                ),
                              ),
                            ),
                          ),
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
          color: AppColors.background.withValues(alpha: .94),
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
                        color: Colors.transparent,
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
