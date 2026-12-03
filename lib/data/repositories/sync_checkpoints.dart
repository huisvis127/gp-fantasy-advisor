import 'package:shared_preferences/shared_preferences.dart';

abstract interface class SyncCheckpoints {
  Future<DateTime?> lastSuccessfulSeason(int season);
  Future<void> markSuccessfulSeason(int season, DateTime at);
}

/// Only a fully successful, paginated season sync earns this checkpoint.
/// The v2 key deliberately ignores pre-pagination caches from older versions.
class PreferencesSyncCheckpoints implements SyncCheckpoints {
  static String _key(int season) => 'complete_season_sync_v2_$season';

  @override
  Future<DateTime?> lastSuccessfulSeason(int season) async {
    final prefs = await SharedPreferences.getInstance();
    return DateTime.tryParse(prefs.getString(_key(season)) ?? '');
  }

  @override
  Future<void> markSuccessfulSeason(int season, DateTime at) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(season), at.toUtc().toIso8601String());
  }
}
