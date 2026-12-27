import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/published_price_movement.dart';
import 'fantasy_standings_provider.dart';
import 'providers.dart';
import 'sync_status.dart';
import 'selected_gp.dart';

final publishedPriceMovementsProvider =
    FutureProvider<Map<String, PublishedPriceMovement>>((ref) async {
      ref.watch(syncControllerProvider);
      final catalog = await ref.watch(fantasyAssetNameProvider.future);
      final repo = ref.watch(dataRepositoryProvider);
      final race = await ref.watch(selectedRaceProvider.future);
      if (race == null) return const {};
      final movements = <String, PublishedPriceMovement>{};
      for (final asset in catalog.values) {
        final rows = await repo.recentPriceRows(
          asset.id,
          isConstructor: asset.kind == FantasyAssetKind.constructor,
          season: race.season, round: race.round,
          limit: 3,
        );
        final movement = movementFromPublishedSnapshots(
          rows.map(
            (row) => PublishedPriceSnapshot(
              season: row.season,
              round: row.round,
              priceMillions: row.priceMillions,
            ),
          ),
        );
        if (movement != null && movement.toRound == race.round) {
          movements[asset.id] = movement;
        }
      }
      return Map.unmodifiable(movements);
    });
