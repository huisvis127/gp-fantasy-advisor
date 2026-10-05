import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final selectedLeagueIdProvider =
    AsyncNotifierProvider<SelectedLeagueNotifier, String?>(
      SelectedLeagueNotifier.new,
    );

class SelectedLeagueNotifier extends AsyncNotifier<String?> {
  static const _key = 'home_selected_private_league';

  @override
  Future<String?> build() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  Future<void> select(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, id);
    }
    state = AsyncData(id);
  }
}
