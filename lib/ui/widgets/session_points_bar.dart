import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Barra por sesión de Polewise Moto 88 adaptada a F1: Clasificación (violeta),
/// Sprint (cian) y Carrera (lima). Cada tramo mide los puntos previstos de esa
/// sesión respecto a `maxTotal`; los puntos negativos no ocupan barra y se
/// muestran en la leyenda.
class SessionPointsBar extends StatelessWidget {
  const SessionPointsBar({
    super.key,
    required this.qualifying,
    required this.race,
    required this.maxTotal,
    this.sprint,
  });

  final double qualifying;
  final double? sprint;
  final double race;
  final double maxTotal;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final segments = <(String, double, Color)>[
      ('Clasif.', qualifying, AppColors.segQualifying),
      if (sprint != null) ('Sprint', sprint!, AppColors.segSprint),
      ('Carrera', race, AppColors.segRace),
    ];
    final scale = maxTotal <= 0 ? 1.0 : maxTotal;
    final summary = segments
        .map((s) => '${s.$1} ${s.$2.toStringAsFixed(1)}')
        .join(' · ');
    return Semantics(
      label: 'Puntos previstos por sesión: $summary',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return Container(
                height: 8,
                width: width,
                decoration: BoxDecoration(
                  color: AppColors.surface3,
                  borderRadius: BorderRadius.circular(AppRadii.xs),
                ),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  children: [
                    for (final (_, value, color) in segments)
                      if (value > 0)
                        Container(
                          width: (value / scale).clamp(0.0, 1.0) * width,
                          decoration: BoxDecoration(
                            color: color,
                            boxShadow: AppColors.isLight
                                ? null
                                : [
                                    BoxShadow(
                                      color: color.withValues(alpha: .45),
                                      blurRadius: 10,
                                      spreadRadius: -1,
                                    ),
                                  ],
                          ),
                        ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              for (final (label, value, color) in segments)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$label ${value.toStringAsFixed(1)}',
                      style: AppText.mono(11),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
