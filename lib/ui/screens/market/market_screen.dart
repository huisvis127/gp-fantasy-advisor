import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_providers.dart';
import '../../../core/app_locale.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/published_prices_provider.dart';
import '../../../core/theme.dart';
import '../../../domain/models/published_price_movement.dart';
import '../../../domain/models/price_forecast.dart';
import '../../widgets/racing_identity_badge.dart';
import '../../widgets/ref_widgets.dart';

class MarketScreen extends ConsumerStatefulWidget {
  const MarketScreen({super.key});

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final forecastsAsync = ref.watch(priceForecastsProvider);
    final publishedMovements =
        ref.watch(publishedPriceMovementsProvider).valueOrNull ??
        const <String, PublishedPriceMovement>{};
    final catalog = ref.watch(fantasyAssetNameProvider).valueOrNull ?? const {};
    final strings = AppStrings(ref.watch(appLocaleProvider));

    return ListView(
      padding: AppSpacing.screen,
      children: [
        RefCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                kicker: strings.t('market_window'),
                title: strings.t('market_prices'),
              ),
              const SizedBox(height: 6),
              Text(
                strings.t('market_intro'),
                style: AppText.body(12, color: AppColors.textTertiary),
              ),
              const SizedBox(height: 12),
              SubTabs(
                labels: [strings.t('drivers'), strings.t('constructors')],
                selectedIndex: _tab,
                onSelected: (value) => setState(() => _tab = value),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        forecastsAsync.when(
          data: (forecasts) {
            final filtered = forecasts.where((forecast) {
              final kind = catalog[forecast.assetId]?.kind;
              return _tab == 0
                  ? kind == FantasyAssetKind.driver
                  : kind == FantasyAssetKind.constructor;
            }).toList();
            if (filtered.isEmpty) {
              return StatusBanner(message: strings.t('no_market'));
            }
            return Column(
              children: [
                if (filtered.every(
                  (item) => publishedMovements[item.assetId] == null,
                )) ...[
                  const StatusBanner(
                    message:
                        'No hay dos precios oficiales publicados para comparar. Las cifras PREVISIÓN son proyecciones del modelo.',
                  ),
                  const SizedBox(height: 10),
                ],
                if (filtered.any((item) => !item.hasOfficialHistory)) ...[
                  StatusBanner(message: strings.t('estimated_history_note')),
                  const SizedBox(height: 10),
                ],
                for (final forecast in filtered) ...[
                  _MarketCard(
                    forecast: forecast,
                    publishedMovement: publishedMovements[forecast.assetId],
                    strings: strings,
                    name:
                        catalog[forecast.assetId]?.name ??
                        prettifyId(forecast.assetId),
                    teamName: catalog[forecast.assetId]?.teamName,
                    isConstructor:
                        catalog[forecast.assetId]?.kind ==
                        FantasyAssetKind.constructor,
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            );
          },
          loading: () => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.ink,
              ),
            ),
          ),
          error: (error, _) => StatusBanner(
            message: '${strings.t('market_failed')}: $error',
            isError: true,
            onRetry: () => ref.invalidate(priceForecastsProvider),
          ),
        ),
      ],
    );
  }
}

class _MarketCard extends StatelessWidget {
  const _MarketCard({
    required this.forecast,
    required this.publishedMovement,
    required this.name,
    required this.teamName,
    required this.isConstructor,
    required this.strings,
  });

  final PriceForecast forecast;
  final PublishedPriceMovement? publishedMovement;
  final String name;
  final String? teamName;
  final bool isConstructor;
  final AppStrings strings;

  String get _publishedLabel => switch (strings.languageCode) {
    'en' => 'PUBLISHED',
    'it' => 'PUBBLICATO',
    'de' => 'VERÖFFENTLICHT',
    'id' => 'TERBIT',
    _ => 'PUBLICADO',
  };

  String get _forecastLabel => switch (strings.languageCode) {
    'en' => 'FORECAST',
    'it' => 'PREVISIONE',
    'de' => 'PROGNOSE',
    'id' => 'PROYEKSI',
    _ => 'PREVISIÓN',
  };

  String get _currentPriceLabel => switch (strings.languageCode) {
    'en' => 'Current price',
    'it' => 'Prezzo attuale',
    'de' => 'Aktueller Preis',
    'id' => 'Harga saat ini',
    _ => 'Precio actual',
  };

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final delta = forecast.projectedDeltaMillions;
    final identity = visualIdentityFor(
      forecast.assetId,
      name: name,
      teamName: teamName,
      isConstructor: isConstructor,
    );
    final forecastColor = AppColors.ink;
    final history = forecast.previousPoints.join(' · ');
    return RefCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RacingIdentityBadge(identity: identity, compact: true),
                    const SizedBox(height: 3),
                    Text(
                      '$_currentPriceLabel '
                      '${forecast.currentPriceMillions.toStringAsFixed(1)} M\$ '
                      '· ${strings.t('last_points')} $history',
                      style: AppText.body(12, color: AppColors.textTertiary),
                    ),
                    if (publishedMovement case final movement?) ...[
                      const SizedBox(height: 4),
                      Text(
                        '$_publishedLabel · R${movement.fromRound} a R${movement.toRound}  '
                        '${movement.deltaMillions >= 0 ? '+' : ''}'
                        '${movement.deltaMillions.toStringAsFixed(1)} M\$',
                        style: AppText.body(12, color: AppColors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _forecastLabel,
                    style: AppText.body(12, color: AppColors.textTertiary),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface3,
                      border: Border.all(color: AppColors.border1),
                      borderRadius: BorderRadius.circular(AppRadii.xs),
                    ),
                    child: Text(
                      '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} M\$',
                      style: AppText.body(
                        12,
                        color: AppColors.textPrimary,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.xs),
            child: LinearProgressIndicator(
              minHeight: 6,
              value: forecast.riseProbability.clamp(0, 1),
              backgroundColor: AppColors.surface3,
              valueColor: AlwaysStoppedAnimation<Color>(forecastColor),
            ),
          ),
          const SizedBox(height: 7),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${strings.t('rise')} ${(forecast.riseProbability * 100).toStringAsFixed(0)}%',
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
              Text(
                forecast.bandProbabilities.any((band) => band.priceDeltaMillions > 0)
                    ? '${strings.t('rises_at')} ≥${forecast.requiredForGood} pts · '
                '${strings.t('maximum_at')} ≥${forecast.requiredForGreat} pts'
                    : '${strings.t('rise')} —',
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
            ],
          ),
          if (!forecast.hasOfficialHistory) ...[
            const SizedBox(height: 5),
            Text(
              strings.t('estimated_history'),
              style: AppText.body(12, color: AppColors.warning),
            ),
          ],
        ],
      ),
    );
  }
}
