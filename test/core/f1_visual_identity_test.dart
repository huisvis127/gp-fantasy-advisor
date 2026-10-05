import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/core/f1_visual_identity.dart';
import 'package:gp_fantasy_advisor/core/team_colors.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('F1 visual identities', () {
    test(
      'mixed transfer lists resolve known constructor IDs without fake dorsals',
      () {
        final identity = visualIdentityFor('ferrari');
        expect(identity.isConstructor, isTrue);
        expect(identity.number, isNull);
        expect(identity.color, constructorPaletteFor('ferrari')!.color);
        expect(identity.code, 'FER');
      },
    );
    test(
      'the identity registry covers the local 2026 driver standings',
      () async {
        final raw = await rootBundle.loadString(
          'assets/driver_standings_2026.json',
        );
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final standings =
            ((json['MRData'] as Map<String, dynamic>)['StandingsTable']
                    as Map<String, dynamic>)['StandingsLists']
                as List<dynamic>;
        final drivers =
            (standings.single as Map<String, dynamic>)['DriverStandings']
                as List<dynamic>;
        final assetIds = drivers
            .map(
              (row) =>
                  ((row as Map<String, dynamic>)['Driver']
                          as Map<String, dynamic>)['driverId']
                      as String,
            )
            .toSet();

        expect(kF1Drivers.keys.toSet(), assetIds);
        for (final driver in kF1Drivers.values) {
          expect(constructorPaletteFor(driver.constructorId), isNotNull);
        }
      },
    );

    test(
      'official season numbers are separate from standings position',
      () async {
        final raw = await rootBundle.loadString(
          'assets/driver_standings_2026.json',
        );
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final mrData = decoded['MRData'] as Map<String, dynamic>;
        final table = mrData['StandingsTable'] as Map<String, dynamic>;
        final standings = table['StandingsLists'] as List<dynamic>;
        final rows =
            (standings.single as Map<String, dynamic>)['DriverStandings']
                as List<dynamic>;
        final norrisRow = rows.cast<Map<String, dynamic>>().singleWhere(
          (row) =>
              (row['Driver'] as Map<String, dynamic>)['driverId'] == 'norris',
        );
        final norris = visualIdentityFor('norris');
        final max = visualIdentityFor('max_verstappen');

        expect(norris.number, 1);
        expect(
          norris.number,
          isNot(int.parse(norrisRow['position'] as String)),
        );
        expect(max.number, 3);
        expect(max.code, 'VER');
        expect(max.constructorId, 'red_bull');
      },
    );

    test('driver ID, full name, and code resolve to the same identity', () {
      final byId = visualIdentityFor('max_verstappen');
      final byName = visualIdentityFor('Max Verstappen');
      final byCode = visualIdentityFor('VER');

      for (final candidate in [byName, byCode]) {
        expect(candidate.id, byId.id);
        expect(candidate.name, byId.name);
        expect(candidate.constructorId, byId.constructorId);
        expect(candidate.color, byId.color);
        expect(candidate.ink, byId.ink);
        expect(candidate.number, byId.number);
      }
    });

    test('constructor aliases normalize to one registered color', () {
      final redBullById = visualIdentityFor('red_bull', isConstructor: true);
      final redBullByName = visualIdentityFor(
        'Red Bull Racing',
        isConstructor: true,
      );
      final bullsById = visualIdentityFor('rb', isConstructor: true);
      final bullsByName = visualIdentityFor(
        'Racing Bulls',
        isConstructor: true,
      );

      expect(redBullByName.id, redBullById.id);
      expect(redBullByName.color, redBullById.color);
      expect(bullsByName.id, bullsById.id);
      expect(bullsByName.color, bullsById.color);
      expect(
        visualIdentityFor('Aston Martin', isConstructor: true).id,
        'aston_martin',
      );
      expect(visualIdentityFor('Audi', isConstructor: true).id, 'audi');
      expect(visualIdentityFor('Haas F1 Team', isConstructor: true).id, 'haas');
    });

    test('legacy teamColor resolves constructor aliases and driver IDs', () {
      expect(teamColor('Red Bull Racing'), kF1Constructors['red_bull']!.color);
      expect(teamColor('rb'), kF1Constructors['racing_bulls']!.color);
      expect(teamColor('max_verstappen'), kF1Constructors['red_bull']!.color);
    });

    test(
      'a driver keeps its registered constructor color despite stale team text',
      () {
        final driver = visualIdentityFor('norris', teamName: 'Ferrari');
        final mclaren = visualIdentityFor('McLaren', isConstructor: true);

        expect(driver.constructorId, 'mclaren');
        expect(driver.color, mclaren.color);
        expect(driver.ink, mclaren.ink);
      },
    );

    test(
      'unknown assets keep their label and do not receive an invented number',
      () {
        final unknown = visualIdentityFor(
          'rookie_2026',
          name: 'Rookie Driver',
          teamName: 'Haas F1 Team',
        );

        expect(unknown.id, 'rookie_2026');
        expect(unknown.name, 'Rookie Driver');
        expect(unknown.constructorId, 'haas');
        expect(unknown.color, kF1Constructors['haas']!.color);
        expect(unknown.number, isNull);
      },
    );

    test(
      'a fully unknown identity gets a neutral accent and no constructor',
      () {
        final unknown = visualIdentityFor('new_asset');

        expect(unknown.name, 'New Asset');
        expect(unknown.constructorId, isNull);
        expect(unknown.color, const Color(0xFF64748B));
        expect(unknown.number, isNull);
      },
    );

    test('registered constructor foreground colors meet readable contrast', () {
      for (final constructor in kF1Constructors.values) {
        expect(
          _contrastRatio(constructor.color, constructor.ink),
          greaterThanOrEqualTo(4.5),
          reason: constructor.name,
        );
      }
    });
  });
}

double _contrastRatio(Color first, Color second) {
  final luminance = [_relativeLuminance(first), _relativeLuminance(second)]
    ..sort();
  return (luminance[1] + 0.05) / (luminance[0] + 0.05);
}

double _relativeLuminance(Color color) {
  double channel(int value) {
    final normalized = value / 255;
    return normalized <= 0.04045
        ? normalized / 12.92
        : math.pow((normalized + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel((color.r * 255).round()) +
      0.7152 * channel((color.g * 255).round()) +
      0.0722 * channel((color.b * 255).round());
}
