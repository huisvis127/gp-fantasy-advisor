import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/f1_visual_identity.dart';
import 'racing_identity_badge.dart';

/// All panels share a solid surface, one-pixel border and eight-pixel radius.
class RefCard extends StatelessWidget {
  const RefCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.borderColor,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Material(
      color: AppColors.surface1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(color: borderColor ?? AppColors.border1),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

/// Tarjeta hero de Polewise Moto: degradado ambiental violeta, cian y
/// magenta sobre la superficie, sin franjas decorativas.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final dark = !AppColors.isLight;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border2),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              AppColors.violet.withValues(alpha: dark ? .16 : .07),
              AppColors.surface1,
            ),
            Color.alphaBlend(
              AppColors.cyan.withValues(alpha: dark ? .05 : .03),
              AppColors.surface1,
            ),
            Color.alphaBlend(
              AppColors.magenta.withValues(alpha: dark ? .09 : .04),
              AppColors.surface1,
            ),
          ],
          stops: const [0, .55, 1],
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: child,
    );
  }
}

class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    // Antetítulo de Polewise Moto: lima, mayúsculas y muy espaciado.
    return Text(
      text.toUpperCase(),
      style: AppText.mono(
        11,
        color: color ?? AppColors.lime,
      ).copyWith(letterSpacing: 2.2),
    );
  }
}

class SectionHead extends StatelessWidget {
  const SectionHead({
    super.key,
    required this.kicker,
    required this.title,
    this.trailing,
  });
  final String kicker, title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (kicker.isNotEmpty) ...[
                Kicker(kicker),
                const SizedBox(height: 4),
              ],
              Text(title, style: AppText.syne(24, weight: FontWeight.w800)),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

class NeonSelect<T> extends StatelessWidget {
  const NeonSelect({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.itemColor,
    this.itemIdentity,
  });
  final String label;
  final T? value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T> onChanged;
  final Color Function(T)? itemColor;
  final F1VisualIdentity Function(T)? itemIdentity;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: AppText.mono(11)),
        const SizedBox(height: 6),
        Material(
          color: AppColors.surface1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            side: BorderSide(color: AppColors.border2),
          ),
          child: InkWell(
            onTap: items.isEmpty
                ? null
                : () async {
                    final selected = await showPickerSheet<T>(
                      context: context,
                      title: label,
                      items: items,
                      itemLabel: itemLabel,
                      selected: value,
                      itemColor: itemColor,
                      itemIdentity: itemIdentity,
                    );
                    if (selected != null) onChanged(selected);
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: value != null && itemIdentity != null
                        ? RacingIdentityBadge(
                            identity: itemIdentity!(value as T),
                            compact: true,
                          )
                        : Text(
                            value == null ? '—' : itemLabel(value as T),
                            style: AppText.body(14, weight: FontWeight.w600),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.unfold_more_rounded,
                    size: 22,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Future<T?> showPickerSheet<T>({
  required BuildContext context,
  required String title,
  required List<T> items,
  required String Function(T) itemLabel,
  T? selected,
  Color Function(T)? itemColor,
  String Function(T)? itemMeta,
  F1VisualIdentity Function(T)? itemIdentity,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SizedBox(
        height: MediaQuery.of(ctx).size.height * .72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppText.syne(24, weight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: AppColors.border1),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (ctx, index) {
                  final item = items[index];
                  final active = item == selected;
                  return RefCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    borderColor: active ? AppColors.ink : null,
                    onTap: () => Navigator.pop(ctx, item),
                    child: Row(
                      children: [
                        if (itemColor != null && itemIdentity == null) ...[
                          Container(
                            width: 4,
                            height: 32,
                            color: itemColor(item),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (itemIdentity != null)
                                RacingIdentityBadge(
                                  identity: itemIdentity(item),
                                  compact: true,
                                )
                              else
                                Text(
                                  itemLabel(item),
                                  style: AppText.body(
                                    14,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              if (itemMeta != null)
                                Text(
                                  itemMeta(item),
                                  style: AppText.body(
                                    12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (active) const Icon(Icons.check_rounded, size: 20),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class SliderBox extends StatelessWidget {
  const SliderBox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.accent,
    this.onChangeStart,
    this.onChangeEnd,
    this.paired,
    this.onPairToggle,
  });
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final Color? accent;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;

  /// Casilla «compensar con» de Polewise Moto 88. Null: sin casilla.
  final bool? paired;
  final VoidCallback? onPairToggle;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Column(
      children: [
        Row(
          children: [
            if (paired != null) ...[
              Semantics(
                label: 'Compensar $label',
                child: Checkbox(
                  value: paired,
                  visualDensity: VisualDensity.compact,
                  onChanged: onPairToggle == null
                      ? null
                      : (_) => onPairToggle!(),
                ),
              ),
            ],
            Expanded(child: Text(label, style: AppText.body(13))),
            const SizedBox(width: 8),
            Text(
              '${value.round()}%',
              style: AppText.body(13, weight: FontWeight.w600),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: accent ?? AppColors.ink,
            thumbColor: accent ?? AppColors.ink,
          ),
          child: Slider(
            value: value.clamp(0, 100),
            min: 0,
            max: 100,
            onChanged: onChanged,
            onChangeStart: onChangeStart,
            onChangeEnd: onChangeEnd,
          ),
        ),
      ],
    );
  }
}

class RecCard extends StatelessWidget {
  const RecCard({
    super.key,
    required this.tag,
    required this.color,
    required this.name,
    required this.subtitle,
    required this.score,
    this.identity,
  });
  final String tag, name, subtitle, score;
  final Color color;
  final F1VisualIdentity? identity;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final team = identity?.color ?? color;
    final dark = !AppColors.isLight;
    // Tarjeta de pick de Polewise Moto: fondo teñido del equipo y dorsal en
    // pastilla.
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: team.withValues(alpha: .45)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              team.withValues(alpha: dark ? .2 : .09),
              AppColors.surface2,
            ),
            Color.alphaBlend(
              team.withValues(alpha: dark ? .05 : .02),
              AppColors.surface2,
            ),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(tag, color: color),
          const SizedBox(height: 8),
          if (identity != null) ...[
            RacingNumberBadge(identity: identity!),
            const SizedBox(height: 8),
          ],
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.textScalerOf(context).scale(17) * 2.9,
            ),
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(17, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 2),
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.textScalerOf(context).scale(12) * 2.8,
            ),
            child: Text(
              subtitle,
              style: AppText.body(12, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 10),
          Text(score, style: AppText.syne(30, weight: FontWeight.w800)),
          Text(
            'pts previstos',
            style: AppText.mono(10, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}

class TagChip extends StatelessWidget {
  const TagChip(this.label, {super.key, this.color});
  final String label;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final accent = color ?? AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        border: Border.all(color: accent.withValues(alpha: .55)),
        borderRadius: BorderRadius.circular(AppRadii.xs),
      ),
      child: Text(label.toUpperCase(), style: AppText.mono(11, color: accent)),
    );
  }
}

class ScoreBar extends StatelessWidget {
  const ScoreBar({
    super.key,
    required this.fraction,
    this.width = 60,
    this.color,
  });
  final double fraction, width;
  final Color? color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: 5,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.xs),
      child: LinearProgressIndicator(
        value: fraction.clamp(0, 1),
        backgroundColor: AppColors.surface3,
        color: color ?? AppColors.ink,
      ),
    ),
  );
}

class ValuePill extends StatelessWidget {
  const ValuePill({
    super.key,
    required this.priceMillions,
    required this.pointsPerMillion,
  });
  final double priceMillions, pointsPerMillion;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      Text(
        '${priceMillions.toStringAsFixed(1)} M\$',
        style: AppText.body(12, weight: FontWeight.w600),
      ),
      Text(
        '${pointsPerMillion.toStringAsFixed(2)} pts/M',
        style: AppText.body(12, color: AppColors.textSecondary),
      ),
    ],
  );
}

class RankingRow extends StatelessWidget {
  const RankingRow({
    super.key,
    required this.rank,
    required this.teamColor,
    required this.name,
    required this.teamName,
    required this.score,
    required this.maxScore,
    required this.priceMillions,
    this.chips = const <TagChip>[],
    this.onTap,
    this.expanded,
    this.identity,
    this.sessionBar,
  });
  final int rank;
  final Color teamColor;
  final Widget? sessionBar;
  final String name, teamName;
  final double score, maxScore, priceMillions;
  final List<TagChip> chips;
  final VoidCallback? onTap;
  final Widget? expanded;
  final F1VisualIdentity? identity;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return RefCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Column(
                    children: [
                      Text(
                        '$rank',
                        style: AppText.syne(24, color: AppColors.textSecondary),
                      ),
                      Text('POS', style: AppText.mono(11)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (identity != null)
                        RacingIdentityBadge(identity: identity!, compact: true)
                      else
                        Text(name, style: AppText.syne(22)),
                      const SizedBox(height: 6),
                      Text(
                        teamName,
                        style: AppText.body(12, color: AppColors.textSecondary),
                      ),
                      if (chips.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(spacing: 6, runSpacing: 6, children: chips),
                      ],
                      const SizedBox(height: 8),
                      ValuePill(
                        priceMillions: priceMillions,
                        pointsPerMillion: priceMillions <= 0
                            ? 0
                            : score / priceMillions,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(score.toStringAsFixed(1), style: AppText.syne(34)),
                    Text('PTS', style: AppText.mono(11)),
                    const SizedBox(height: 8),
                    ScoreBar(
                      fraction: maxScore <= 0 ? 0 : score / maxScore,
                      width: 44,
                      color: identity?.color ?? teamColor,
                    ),
                    if (onTap != null) ...[
                      const SizedBox(height: 8),
                      Icon(
                        expanded == null
                            ? Icons.expand_more_rounded
                            : Icons.expand_less_rounded,
                        size: 20,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (sessionBar != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 12, 12),
              child: sessionBar!,
            ),
          if (expanded != null) ...[
            Divider(height: 1, color: AppColors.border1),
            Padding(padding: const EdgeInsets.all(16), child: expanded!),
          ],
        ],
      ),
    );
  }
}

class FeatureBarRow extends StatelessWidget {
  const FeatureBarRow({
    super.key,
    required this.label,
    required this.value,
    this.color,
  });
  final String label;
  final double value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: AppText.body(12, color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ScoreBar(
            fraction: value / 100,
            width: double.infinity,
            color: color,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 32,
          child: Text(
            '${value.round()}',
            textAlign: TextAlign.right,
            style: AppText.body(12, weight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class TotalPill extends StatelessWidget {
  const TotalPill({super.key, required this.value, required this.label});
  final String value, label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface3,
      border: Border.all(color: AppColors.border1),
      borderRadius: BorderRadius.circular(AppRadii.md),
    ),
    child: Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(value, style: AppText.syne(34)),
        Text(label.toUpperCase(), style: AppText.mono(11)),
      ],
    ),
  );
}

class AssetCard extends StatelessWidget {
  const AssetCard({
    super.key,
    required this.tag,
    required this.name,
    required this.subtitle,
    required this.barColor,
    this.tagColor,
    this.onTap,
    this.identity,
  });
  final String tag, name, subtitle;
  final Color barColor;
  final Color? tagColor;
  final VoidCallback? onTap;
  final F1VisualIdentity? identity;
  @override
  Widget build(BuildContext context) => RefCard(
    padding: const EdgeInsets.all(12),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tag.toUpperCase(),
          style: AppText.mono(11, color: tagColor ?? AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        if (identity != null)
          RacingIdentityBadge(identity: identity!, compact: true)
        else
          Row(
            children: [
              Container(width: 4, height: 32, color: barColor),
              const SizedBox(width: 8),
              Expanded(child: Text(name, style: AppText.syne(22))),
            ],
          ),
        const SizedBox(height: 8),
        Text(subtitle, style: AppText.body(12, color: AppColors.textSecondary)),
      ],
    ),
  );
}

class TransferNote extends StatelessWidget {
  const TransferNote({super.key, required this.child, this.isError = false});
  final Widget child;
  final bool isError;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.surface3,
      border: Border(
        left: BorderSide(
          color: isError ? AppColors.error : AppColors.info,
          width: 3,
        ),
      ),
    ),
    child: DefaultTextStyle(
      style: AppText.body(13, color: AppColors.textSecondary),
      child: child,
    ),
  );
}

class SubTabs extends StatelessWidget {
  const SubTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    // Pestañas internas de Polewise Moto: pista oscura y la activa con borde
    // y texto lima.
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.border1),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == selectedIndex,
                button: true,
                child: Material(
                  color: i == selectedIndex
                      ? AppColors.lime.withValues(alpha: .12)
                      : Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    side: BorderSide(
                      color: i == selectedIndex
                          ? AppColors.lime
                          : Colors.transparent,
                    ),
                  ),
                  child: InkWell(
                    customBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    onTap: () => onSelected(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 11,
                      ),
                      child: Text(
                        labels[i].toUpperCase(),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: AppText.mono(
                          11,
                          color: i == selectedIndex
                              ? AppColors.lime
                              : AppColors.textTertiary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum BannerTone { info, success, warning, error }

class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.message,
    this.isError = false,
    this.isLoading = false,
    this.onRetry,
    this.tone = BannerTone.info,
  });
  final String message;
  final bool isError, isLoading;
  final VoidCallback? onRetry;
  final BannerTone tone;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final effectiveTone = isError ? BannerTone.error : tone;
    final color = switch (effectiveTone) {
      BannerTone.info => AppColors.info,
      BannerTone.success => AppColors.ok,
      BannerTone.warning => AppColors.warning,
      BannerTone.error => AppColors.error,
    };
    final icon = switch (effectiveTone) {
      BannerTone.info => Icons.info_outline_rounded,
      BannerTone.success => Icons.check_circle_outline_rounded,
      BannerTone.warning => Icons.warning_amber_rounded,
      BannerTone.error => Icons.error_outline_rounded,
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        border: Border.all(color: AppColors.border1),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: color,
                    ),
                  )
                : Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: AppText.body(13))),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}

class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    // --page-glow de Polewise Moto: violeta arriba a la izquierda y cian abajo
    // a la derecha. En modo claro no hay resplandor.
    if (AppColors.isLight) {
      return ColoredBox(color: AppColors.background, child: child);
    }
    return DecoratedBox(
      decoration: BoxDecoration(color: AppColors.background),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppEffects.pageGlowTop),
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppEffects.pageGlowBottom),
          child: child,
        ),
      ),
    );
  }
}
