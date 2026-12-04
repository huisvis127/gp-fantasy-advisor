import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Un entrenamiento del fin de semana en la pista de sesiones.
class TrackSession {
  const TrackSession({required this.label, required this.done, this.day});

  final String label;
  final bool done;

  /// Día de la semana, p. ej. «VIERNES».
  final String? day;
}

/// Pista de sesiones de Análisis GP (Polewise Moto 88): un nodo por
/// entrenamiento unido por una línea lima que avanza con los analizados.
class WeekendSessionTrack extends StatelessWidget {
  const WeekendSessionTrack({
    super.key,
    required this.sessions,
    required this.footer,
    this.trailing,
  });

  final List<TrackSession> sessions;
  final String footer;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final doneCount = sessions.where((s) => s.done).length;
    final lastDone = sessions.lastIndexWhere((s) => s.done);
    final n = sessions.length;
    return Semantics(
      container: true,
      label:
          'Sesiones del fin de semana: '
          '${sessions.map((s) => '${s.label} ${s.done ? 'analizado' : 'pendiente'}').join(', ')}',
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
        decoration: BoxDecoration(
          color: AppColors.surface3,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.border1),
        ),
        child: Column(
          children: [
            ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cell = constraints.maxWidth / n;
                  final lineStart = cell / 2;
                  final lineLength = constraints.maxWidth - cell;
                  final progress = n <= 1 || doneCount == 0
                      ? 0.0
                      : lastDone / (n - 1);
                  return Stack(
                    children: [
                      if (n > 1)
                        Positioned(
                          left: lineStart,
                          top: 11,
                          width: lineLength,
                          height: 3,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.surface4,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      if (n > 1 && progress > 0)
                        Positioned(
                          left: lineStart,
                          top: 11,
                          width: lineLength * progress,
                          height: 3,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              gradient: LinearGradient(
                                colors: [AppColors.lime, AppColors.lime2],
                              ),
                              boxShadow: AppEffects.glow(
                                AppColors.lime,
                                blur: 12,
                              ),
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          for (var i = 0; i < n; i++)
                            Expanded(
                              child: _node(sessions[i], active: i == lastDone),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border1)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      footer,
                      style: AppText.body(12, color: AppColors.textSecondary),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _node(TrackSession s, {required bool active}) {
    final dot = Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: s.done ? AppColors.lime : AppColors.surface2,
        border: Border.all(
          color: s.done ? AppColors.lime : AppColors.textTertiary,
          width: 2,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: AppColors.lime.withValues(alpha: .25),
                  spreadRadius: 5,
                ),
                ...AppEffects.glow(AppColors.lime, blur: 16),
              ]
            : null,
      ),
      child: s.done
          ? Icon(Icons.check_rounded, size: 15, color: AppColors.onPrimary)
          : null,
    );
    return Column(
      children: [
        Transform.scale(scale: active ? 1.14 : 1, child: dot),
        const SizedBox(height: 6),
        Text(
          s.label,
          style: AppText.mono(
            12,
            color: active
                ? AppColors.lime
                : s.done
                ? AppColors.textPrimary
                : AppColors.textSecondary,
          ),
        ),
        if (s.day != null)
          Text(
            s.day!,
            style: AppText.mono(
              9,
              color: AppColors.textTertiary,
              weight: FontWeight.w500,
            ),
          ),
      ],
    );
  }
}
