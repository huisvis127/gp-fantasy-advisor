import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_locale.dart';
import '../../../core/theme.dart';
import '../../../core/local_diagnostics.dart';
import '../../../core/fantasy_navigation.dart';
import '../../widgets/ref_widgets.dart';
import '../../widgets/lazy_tab_stack.dart';
import '../ideal/ideal_screen.dart';
import '../my_team/my_team_screen.dart';
import '../market/market_screen.dart';
import '../strategy/strategy_screen.dart';
import '../live/live_screen.dart';
import 'history_screen.dart';

/// Reúne las dos herramientas de juego en la pestaña Fantasy, igual que la
/// aplicación de referencia: propuesta óptima y equipo real del usuario.
class FantasyScreen extends ConsumerStatefulWidget {
  const FantasyScreen({super.key});

  @override
  ConsumerState<FantasyScreen> createState() => _FantasyScreenState();
}

class _FantasyScreenState extends ConsumerState<FantasyScreen> {
  bool _initialTabRecorded = false;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final strings = AppStrings(ref.watch(appLocaleProvider));
    final tab = ref
        .watch(fantasySubtabProvider)
        .clamp(0, fantasyTabIds.length - 1)
        .toInt();
    if (!_initialTabRecorded) {
      _initialTabRecorded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref
              .read(localDiagnosticsProvider)
              .recordTab('fantasy.${fantasyTabIds[tab]}');
        }
      });
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                kicker: strings.t('strategy'),
                title: strings.t('your_game'),
              ),
              const SizedBox(height: 5),
              Text(
                strings.t('your_game_sub'),
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: math.max(570, constraints.maxWidth),
                    child: SubTabs(
                      labels: [
                        strings.t('ideal'),
                        strings.t('team'),
                        strings.t('market'),
                        strings.t('plan'),
                        strings.t('live'),
                        'Historial',
                      ],
                      selectedIndex: tab,
                      onSelected: (value) {
                        if (tab == value) return;
                        ref.read(fantasySubtabProvider.notifier).state = value;
                        ref
                            .read(localDiagnosticsProvider)
                            .recordTab('fantasy.${fantasyTabIds[value]}');
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
            ],
          ),
        ),
        Expanded(
          child: LazyTabStack(
            index: tab,
            children: const [
              IdealScreen(),
              MyTeamScreen(),
              MarketScreen(),
              StrategyScreen(),
              LiveScreen(),
              HistoryScreen(),
            ],
          ),
        ),
      ],
    );
  }
}
