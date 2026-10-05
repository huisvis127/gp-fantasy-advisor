import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'ref_widgets.dart';

/// Legacy API delegated to the common solid panel. No second card style.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.borderRadius = AppRadii.md,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return RefCard(padding: padding, onTap: onTap, child: child);
  }
}

/// Legacy badge API delegated to the common status label.
class NeonBadge extends StatelessWidget {
  const NeonBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return TagChip(label, color: color);
  }
}
