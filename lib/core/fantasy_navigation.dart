import 'package:flutter_riverpod/flutter_riverpod.dart';

const fantasyTabIds = ['ideal', 'my_team', 'market', 'plan', 'live', 'history'];
final fantasySubtabProvider = StateProvider<int>((ref) => 0);
