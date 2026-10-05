import 'package:flutter/material.dart';
import 'package:gp_fantasy_advisor/core/f1_visual_identity.dart';
import 'package:gp_fantasy_advisor/core/team_colors.dart';
import 'package:gp_fantasy_advisor/core/theme.dart';

/// Small identity mark for editorial cards where the full name sits below it.
class RacingNumberBadge extends StatelessWidget {
  const RacingNumberBadge({super.key, required this.identity});
  final F1VisualIdentity identity;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    color: identity.color,
    child: Text(
      identity.isConstructor
          ? identity.code ?? 'EQ'
          : identity.number == null
          ? '—'
          : '#${identity.number}',
      style: AppText.syne(20, color: identity.ink),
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 42),
          child: ClipPath(
            clipper: const _SlantedPlateClipper(),
            child: ColoredBox(
              color: identity.color,
              child: Row(
                mainAxisSize: MainAxisSize.max,
                children: [
                  Container(
                    width: compact ? 38 : 48,
                    height: 42,
                    alignment: Alignment.center,
                    color: Colors.black.withValues(alpha: .13),
                    child: Text(
                      identity.isConstructor
                          ? identity.code ?? 'EQ'
                          : identity.number?.toString() ?? '—',
                      maxLines: 1,
                      style: AppText.syne(compact ? 24 : 28).copyWith(
                        color: identity.ink,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      (compact && !identity.isConstructor
                              ? identity.name.split(' ').last
                              : identity.name)
                          .toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.syne(
                        compact ? 19 : 22,
                        color: identity.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SlantedPlateClipper extends CustomClipper<Path> {
  const _SlantedPlateClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width - 8, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant _SlantedPlateClipper oldClipper) => false;
}
