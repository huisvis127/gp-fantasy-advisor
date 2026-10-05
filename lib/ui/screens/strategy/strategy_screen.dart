import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_providers.dart';
import '../../../core/app_locale.dart';
import '../../../core/f1_visual_identity.dart';
import '../../../core/fantasy_standings_provider.dart';
import '../../../core/theme.dart';
import '../../../domain/models/strategy_plan.dart';
import '../../widgets/racing_identity_badge.dart';
import '../../widgets/ref_widgets.dart';

class StrategyScreen extends ConsumerWidget {
  const StrategyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(strategyPlanProvider);
    final chipsAsync = ref.watch(chipAdviceProvider);
    final reviewAsync = ref.watch(latestDecisionReviewProvider);
    final catalog = ref.watch(fantasyAssetNameProvider).valueOrNull ?? const {};
    final strings = AppStrings(ref.watch(appLocaleProvider));
    String nameOf(String id) => catalog[id]?.name ?? prettifyId(id);
    F1VisualIdentity identityOf(String id, {bool isConstructor = false}) =>
        visualIdentityFor(
          id,
          name: catalog[id]?.name ?? prettifyId(id),
          teamName: catalog[id]?.teamName,
          isConstructor: isConstructor,
        );

    return ListView(
      padding: AppSpacing.screen,
      children: [
        RefCard(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHead(
                kicker: strings.t('three_gp_horizon'),
                title: strings.t('season_planner'),
              ),
              const SizedBox(height: 6),
              Text(
                strings.t('planner_intro'),
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        planAsync.when(
          data: (plan) {
            if (plan.rounds.isEmpty) {
              return StatusBanner(message: strings.t('save_team_for_plan'));
            }
            return Column(
              children: [
                RefCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SummaryMetric(
                          label: strings.t('horizon_points'),
                          value:
                              '${plan.totalExpectedPoints.toStringAsFixed(0)} pts',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SummaryMetric(
                          label: strings.t('projected_value'),
                          value:
                              '${plan.totalProjectedPriceGainMillions >= 0 ? '+' : ''}${plan.totalProjectedPriceGainMillions.toStringAsFixed(1)} M\$',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                for (var index = 0; index < plan.rounds.length; index++) ...[
                  _RoundCard(
                    round: plan.rounds[index],
                    number: index + 1,
                    identityOf: identityOf,
                    nameOf: nameOf,
                    strings: strings,
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (error, _) => StatusBanner(
            message: '${strings.t('plan_failed')}: $error',
            isError: true,
            onRetry: () => ref.invalidate(strategyPlanProvider),
          ),
        ),
        const SizedBox(height: 16),
        SectionHead(
          kicker: strings.t('opportunity'),
          title: strings.t('chip_advisor'),
        ),
        const SizedBox(height: 8),
        chipsAsync.when(
          data: (advice) => advice.isEmpty
              ? StatusBanner(message: strings.t('chip_needs_plan'))
              : Column(
                  children: [
                    for (final item in advice) ...[
                      _ChipCard(advice: item, strings: strings),
                      const SizedBox(height: 7),
                    ],
                  ],
                ),
          loading: () => const LinearProgressIndicator(minHeight: 2),
          error: (error, _) => StatusBanner(
            message: '${strings.t('chips_failed')}: $error',
            isError: true,
          ),
        ),
        const SizedBox(height: 16),
        SectionHead(
          kicker: strings.t('learning'),
          title: strings.t('decision_review'),
        ),
        const SizedBox(height: 8),
        reviewAsync.when(
          data: (review) {
            if (review == null) {
              return StatusBanner(message: strings.t('review_pending'));
            }
            final bestIsConstructor =
                catalog[review.bestAssetId]?.kind ==
                FantasyAssetKind.constructor;
            final worstIsConstructor =
                catalog[review.worstAssetId]?.kind ==
                FantasyAssetKind.constructor;
            return RefCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(review.raceName, style: AppText.syne(20)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryMetric(
                          label: strings.t('your_points'),
                          value: '${review.teamPoints.toStringAsFixed(1)} pts',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SummaryMetric(
                          label: strings.t('optimal_points'),
                          value:
                              '${review.optimalPoints.toStringAsFixed(1)} pts',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SummaryMetric(
                          label: strings.t('difference'),
                          value:
                              '${review.missedPoints >= 0 ? '−' : '+'}${review.missedPoints.abs().toStringAsFixed(1)} pts',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _ReviewAsset(
                    label: strings.t('best'),
                    points: review.bestAssetPoints,
                    identity: identityOf(
                      review.bestAssetId,
                      isConstructor: bestIsConstructor,
                    ),
                  ),
                  const SizedBox(height: 7),
                  _ReviewAsset(
                    label: strings.t('worst'),
                    points: review.worstAssetPoints,
                    identity: identityOf(
                      review.worstAssetId,
                      isConstructor: worstIsConstructor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Impacto del boost ×2: +${review.boostImpact.toStringAsFixed(1)} pts',
                    style: AppText.body(12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          },
          loading: () => const LinearProgressIndicator(minHeight: 2),
          error: (error, _) => StatusBanner(
            message: '${strings.t('review_failed')}: $error',
            isError: true,
          ),
        ),
      ],
    );
  }
}

class _RoundCard extends StatelessWidget {
  const _RoundCard({
    required this.round,
    required this.number,
    required this.identityOf,
    required this.nameOf,
    required this.strings,
  });

  final PlannedRound round;
  final int number;
  final F1VisualIdentity Function(String, {bool isConstructor}) identityOf;
  final String Function(String) nameOf;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final projection = round.projection;
    final transferCount = round.transfersIn.length;
    return RefCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _RoundMarker(number: number),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GP ${projection.round} · ${projection.season}',
                      style: AppText.body(12, color: AppColors.textSecondary),
                    ),
                    Text(
                      projection.raceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.syne(20),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${round.expectedPoints.toStringAsFixed(1)} pts',
                style: AppText.body(14, weight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              TagChip(
                projection.hasSprint
                    ? 'Fin de semana Sprint'
                    : 'Fin de semana estándar',
              ),
              TagChip('$transferCount cambios'),
            ],
          ),
          const SizedBox(height: 12),
          const Kicker('5 pilotos · 2 constructores'),
          const SizedBox(height: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < round.driverIds.length; i++) ...[
                _PlanAsset(
                  identity: identityOf(round.driverIds[i]),
                  boost: round.driverIds[i] == round.boostedDriverId,
                  detail: _assetDetail(projection, round.driverIds[i]),
                ),
                if (i < round.driverIds.length - 1 ||
                    round.constructorIds.isNotEmpty)
                  const SizedBox(height: 7),
              ],
              for (var i = 0; i < round.constructorIds.length; i++) ...[
                _PlanAsset(
                  identity: identityOf(
                    round.constructorIds[i],
                    isConstructor: true,
                  ),
                  detail: _assetDetail(projection, round.constructorIds[i]),
                ),
                if (i < round.constructorIds.length - 1)
                  const SizedBox(height: 7),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (transferCount == 0)
            Text(
              strings.t('keep_team'),
              style: AppText.body(12, color: AppColors.textSecondary),
            )
          else
            for (var i = 0; i < transferCount; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: _TransferAsset(
                        identity: identityOf(
                          round.transfersOut[i],
                          isConstructor: projection.constructors.any(
                            (asset) => asset.assetId == round.transfersOut[i],
                          ),
                        ),
                        tint: AppColors.error,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 7),
                      child: Icon(Icons.arrow_forward, size: 18),
                    ),
                    Expanded(
                      child: _TransferAsset(
                        identity: identityOf(
                          round.transfersIn[i],
                          isConstructor: projection.constructors.any(
                            (asset) => asset.assetId == round.transfersIn[i],
                          ),
                        ),
                        tint: AppColors.ok,
                      ),
                    ),
                  ],
                ),
              ),
          const Divider(height: 18),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _Metric(label: 'Boost ×2', value: nameOf(round.boostedDriverId)),
              _Metric(
                label: strings.t('team_value'),
                value:
                    '${round.projectedTeamValueMillions.toStringAsFixed(1)} M\$',
              ),
              _Metric(
                label: 'Variación estimada',
                value:
                    '${round.projectedPriceGainMillions >= 0 ? '+' : ''}${round.projectedPriceGainMillions.toStringAsFixed(1)} M\$',
              ),
              _Metric(
                label: 'Penalización',
                value: round.transferPenalty == 0
                    ? '0 pts'
                    : '${round.transferPenalty} pts',
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _assetDetail(RoundProjection projection, String id) {
    final prediction = [
      ...projection.drivers,
      ...projection.constructors,
    ].where((item) => item.assetId == id).firstOrNull;
    if (prediction == null) return '— M\$ · — pts';
    return '${prediction.priceMillions.toStringAsFixed(1)} M\$ · ${prediction.expectedPoints.toStringAsFixed(1)} pts';
  }
}

class _PlanAsset extends StatelessWidget {
  const _PlanAsset({
    required this.identity,
    required this.detail,
    this.boost = false,
  });
  final F1VisualIdentity identity;
  final String detail;
  final bool boost;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 62),
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.surface3,
      border: Border.all(color: AppColors.border1),
      borderRadius: BorderRadius.circular(AppRadii.md),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: RacingIdentityBadge(identity: identity, compact: true),
            ),
            if (boost) ...[const SizedBox(width: 5), const TagChip('×2')],
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 2),
          child: Text(
            detail,
            style: AppText.body(12, color: AppColors.textSecondary),
          ),
        ),
      ],
    ),
  );
}

class _TransferAsset extends StatelessWidget {
  const _TransferAsset({required this.identity, required this.tint});
  final F1VisualIdentity identity;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 44),
    padding: const EdgeInsets.symmetric(horizontal: 7),
    decoration: BoxDecoration(
      color: AppColors.surface3,
      border: Border(left: BorderSide(color: tint, width: 3)),
      borderRadius: BorderRadius.circular(AppRadii.md),
    ),
    child: RacingIdentityBadge(identity: identity, compact: true),
  );
}

class _ChipCard extends StatelessWidget {
  const _ChipCard({required this.advice, required this.strings});
  final ChipAdvice advice;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final color = switch (advice.level) {
      ChipRecommendationLevel.use => AppColors.ok,
      ChipRecommendationLevel.consider => AppColors.warning,
      ChipRecommendationLevel.hold => AppColors.textSecondary,
    };
    final label = switch (advice.level) {
      ChipRecommendationLevel.use => strings.t('use'),
      ChipRecommendationLevel.consider => strings.t('consider'),
      ChipRecommendationLevel.hold => strings.t('hold'),
    };
    return RefCard(
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(advice.chip, style: AppText.syne(18)),
                const SizedBox(height: 3),
                Text(
                  advice.reason.isEmpty
                      ? strings.t('chip_${advice.level.name}_reason')
                      : advice.reason,
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TagChip(label, color: color),
              const SizedBox(height: 3),
              Text(
                '${advice.score}/100',
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewAsset extends StatelessWidget {
  const _ReviewAsset({
    required this.label,
    required this.points,
    required this.identity,
  });
  final String label;
  final double points;
  final F1VisualIdentity identity;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 72,
        child: Text(
          label,
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
      ),
      Expanded(child: RacingIdentityBadge(identity: identity, compact: true)),
      const SizedBox(width: 8),
      Text(
        '${points.toStringAsFixed(1)} pts',
        style: AppText.body(13, weight: FontWeight.w700),
      ),
    ],
  );
}

class _RoundMarker extends StatelessWidget {
  const _RoundMarker({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.surface3,
      border: Border.all(color: AppColors.border1),
      borderRadius: BorderRadius.circular(AppRadii.md),
    ),
    child: Text(number.toString().padLeft(2, '0'), style: AppText.syne(16)),
  );
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.body(12, color: AppColors.textSecondary)),
      const SizedBox(height: 3),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.body(15, weight: FontWeight.w700),
      ),
    ],
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.body(12, color: AppColors.textSecondary)),
      const SizedBox(height: 2),
      Text(value, style: AppText.body(13, weight: FontWeight.w700)),
    ],
  );
}
