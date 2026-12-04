import 'package:flutter/material.dart';
import 'package:gp_fantasy_advisor/core/f1_visual_identity.dart';
import 'package:gp_fantasy_advisor/core/team_colors.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';

/// Small identity mark for editorial cards where the full name sits below it.
/// Dorsal de Polewise Moto: pastilla con borde del color del equipo.
class RacingNumberBadge extends StatelessWidget {
  const RacingNumberBadge({super.key, required this.identity});
  final F1VisualIdentity identity;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: identity.color, width: 1.6),
      color: identity.color.withValues(alpha: .10),
    ),
    child: Text(
      identity.isConstructor
          ? identity.code ?? 'EQ'
          : identity.number == null
          ? '—'
          : '#${identity.number}',
      style: AppText.mono(13, color: AppColors.textPrimary),
    ),
  );
}

/// A compact driver or constructor label with a separate, slanted number plate.
class RacingIdentityBadge extends StatelessWidget {
  const RacingIdentityBadge({
    required this.identity,
    this.compact = false,
    super.key,
  });

  final F1VisualIdentity identity;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final team = constructorPaletteFor(identity.constructorId);
    final numberLabel = identity.number == null
        ? 'dorsal no verificado'
        : 'dorsal ${identity.number}';
    final constructorLabel = identity.isConstructor
        ? 'constructor'
        : team == null
        ? ''
        : ', ${team.name}';

    return Semantics(
      container: true,
      label: identity.isConstructor
          ? '${identity.name}, constructor'
          : '${identity.name}, $numberLabel$constructorLabel',
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 42),
          padding: EdgeInsets.fromLTRB(compact ? 8 : 10, 6, 10, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            border: Border.all(color: identity.color.withValues(alpha: .5)),
            gradient: LinearGradient(
              colors: [
                Color.alphaBlend(
                  identity.color.withValues(
                    alpha: AppColors.isLight ? .10 : .22,
                  ),
                  AppColors.surface2,
                ),
                Color.alphaBlend(
                  identity.color.withValues(
                    alpha: AppColors.isLight ? .03 : .06,
                  ),
                  AppColors.surface2,
                ),
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                constraints: BoxConstraints(minWidth: compact ? 32 : 36),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: identity.color, width: 1.6),
                  color: AppColors.background.withValues(alpha: .35),
                ),
                child: Text(
                  identity.isConstructor
                      ? identity.code ?? 'EQ'
                      : identity.number?.toString() ?? '—',
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: AppText.mono(13, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(child: _names()),
            ],
          ),
        ),
      ),
    );
  }

  /// Nombre de pila pequeño sobre el apellido, como en Moto.
  Widget _names() {
    final parts = identity.name.trim().split(RegExp(r'\s+'));
    if (identity.isConstructor || parts.length < 2) {
      return Text(
        identity.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.body(compact ? 15 : 16, weight: FontWeight.w700),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          parts.sublist(0, parts.length - 1).join(' '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
        Text(
          parts.last,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(compact ? 15 : 16, weight: FontWeight.w700),
        ),
      ],
    );
  }
}
