import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/rank_uncertainty.dart';

/// Cuartiles del backtest incluidos en la app. Si el archivo falta o no se
/// puede leer, no hay rango habitual (nunca se inventa uno).
final rankUncertaintyProvider = FutureProvider<RankUncertainty?>((ref) async {
  try {
    final raw = await rootBundle.loadString('assets/rank_uncertainty.json');
    final json = jsonDecode(raw);
    return json is Map<String, dynamic> ? RankUncertainty.fromJson(json) : null;
  } catch (_) {
    return null;
  }
});
