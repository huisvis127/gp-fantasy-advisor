import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme.dart';

/// Cuenta atrás compacta y accesible para la próxima carrera.
class CountdownWidget extends StatefulWidget {
  const CountdownWidget({super.key, required this.targetDate});

  final DateTime targetDate;

  @override
  State<CountdownWidget> createState() => _CountdownWidgetState();
}

class _CountdownWidgetState extends State<CountdownWidget> {
  late Timer _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _update();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _update());
  }

  void _update() {
    if (!mounted) return;
    setState(() {
      _remaining = widget.targetDate.difference(DateTime.now());
    });
  }

  @override
  void didUpdateWidget(covariant CountdownWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetDate != widget.targetDate) _update();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative) {
      return Semantics(
        label: 'La hora de inicio de la carrera ya ha pasado',
        child: ExcludeSemantics(
          child: Text(
            'CARRERA EN MARCHA O FINALIZADA',
            style: AppText.body(12, color: AppColors.textSecondary),
          ),
        ),
      );
    }
    final days = _remaining.inDays;
    final hours = _remaining.inHours % 24;
    final minutes = _remaining.inMinutes % 60;

    return Semantics(
      container: true,
      label:
          'Faltan $days días, $hours horas y $minutes minutos para la carrera',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Expanded(child: _timeBlock('$days', 'DÍAS')),
              _separator(),
              Expanded(child: _timeBlock('$hours', 'HORAS')),
              _separator(),
              Expanded(child: _timeBlock('$minutes', 'MIN')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _separator() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Text(':', style: AppText.syne(22, color: AppColors.textTertiary)),
  );

  Widget _timeBlock(String value, String label) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.surface3,
      border: Border.all(color: AppColors.border1),
      borderRadius: BorderRadius.circular(AppRadii.sm),
    ),
    child: Column(
      children: [
        Text(
          value,
          style: AppText.syne(22, color: AppColors.textPrimary),
          maxLines: 1,
        ),
        const SizedBox(height: 2),
        Text(label, style: AppText.body(12, color: AppColors.textSecondary)),
      ],
    ),
  );
}
