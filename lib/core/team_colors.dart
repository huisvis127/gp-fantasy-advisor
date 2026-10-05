import 'dart:ui';

/// A constructor's stable visual identity for the 2026 grid.
class F1ConstructorPalette {
  const F1ConstructorPalette({
    required this.id,
    required this.name,
    required this.code,
    required this.color,
    required this.ink,
    required this.aliases,
  });

  final String id;
  final String name;
  final String code;
  final Color color;
  final Color ink;
  final List<String> aliases;
}

/// A driver's season identity. [number] is the race number, never standings rank.
class F1DriverPalette {
  const F1DriverPalette({
    required this.id,
    required this.name,
    required this.code,
    required this.constructorId,
    required this.number,
    required this.aliases,
  });

  final String id;
  final String name;
  final String code;
  final String constructorId;
  final int number;
  final List<String> aliases;
}

/// Single source of constructor accents and accessible foreground colors.
/// Colors are restrained UI accents inspired by the current team liveries.
const Map<String, F1ConstructorPalette> kF1Constructors = {
  'mercedes': F1ConstructorPalette(
    id: 'mercedes',
    name: 'Mercedes',
    code: 'MER',
    color: Color(0xFF27F4D2),
    ink: Color(0xFF12161A),
    aliases: [
      'Mercedes',
      'Mercedes-AMG Petronas Formula One Team',
      'Mercedes AMG Petronas F1 Team',
    ],
  ),
  'red_bull': F1ConstructorPalette(
    id: 'red_bull',
    name: 'Red Bull Racing',
    code: 'RBR',
    color: Color(0xFF3671C6),
    ink: Color(0xFFFFFFFF),
    aliases: ['Red Bull', 'Red Bull Racing', 'Oracle Red Bull Racing'],
  ),
  'ferrari': F1ConstructorPalette(
    id: 'ferrari',
    name: 'Ferrari',
    code: 'FER',
    color: Color(0xFFE8002D),
    ink: Color(0xFFFFFFFF),
    aliases: ['Ferrari', 'Scuderia Ferrari', 'Scuderia Ferrari HP'],
  ),
  'mclaren': F1ConstructorPalette(
    id: 'mclaren',
    name: 'McLaren',
    code: 'MCL',
    color: Color(0xFFFF8000),
    ink: Color(0xFF12161A),
    aliases: ['McLaren', 'McLaren Racing', 'McLaren Mastercard Formula 1 Team'],
  ),
  'aston_martin': F1ConstructorPalette(
    id: 'aston_martin',
    name: 'Aston Martin',
    code: 'AMR',
    color: Color(0xFF229971),
    ink: Color(0xFF12161A),
    aliases: ['Aston Martin', 'Aston Martin F1 Team', 'Aston Martin Aramco'],
  ),
  'alpine': F1ConstructorPalette(
    id: 'alpine',
    name: 'Alpine',
    code: 'ALP',
    color: Color(0xFF0093CC),
    ink: Color(0xFF12161A),
    aliases: ['Alpine', 'Alpine F1 Team', 'BWT Alpine F1 Team'],
  ),
  'williams': F1ConstructorPalette(
    id: 'williams',
    name: 'Williams',
    code: 'WIL',
    color: Color(0xFF64C4FF),
    ink: Color(0xFF12161A),
    aliases: ['Williams', 'Williams Racing', 'Atlassian Williams Racing'],
  ),
  'racing_bulls': F1ConstructorPalette(
    id: 'racing_bulls',
    name: 'Racing Bulls',
    code: 'RB',
    color: Color(0xFF6692FF),
    ink: Color(0xFF12161A),
    aliases: [
      'Racing Bulls',
      'RB',
      'RB F1 Team',
      'Visa Cash App Racing Bulls',
      'Visa Cash App RB',
      'AlphaTauri',
      'Scuderia AlphaTauri',
      'Toro Rosso',
    ],
  ),
  'audi': F1ConstructorPalette(
    id: 'audi',
    name: 'Audi',
    code: 'AUD',
    color: Color(0xFFA50F2D),
    ink: Color(0xFFFFFFFF),
    aliases: [
      'Audi',
      'Audi F1 Team',
      'Kick Sauber',
      'Stake F1 Team Kick Sauber',
      'Sauber',
    ],
  ),
  'haas': F1ConstructorPalette(
    id: 'haas',
    name: 'Haas',
    code: 'HAA',
    color: Color(0xFFB6BABD),
    ink: Color(0xFF12161A),
    aliases: ['Haas', 'Haas F1 Team', 'MoneyGram Haas F1 Team'],
  ),
  'cadillac': F1ConstructorPalette(
    id: 'cadillac',
    name: 'Cadillac',
    code: 'CAD',
    color: Color(0xFFB6A36A),
    ink: Color(0xFF171717),
    aliases: ['Cadillac', 'Cadillac F1 Team', 'TWG Cadillac F1 Team'],
  ),
};

/// The 2026 roster, keyed by the stable asset IDs used by the application.
/// Numbers are the season's displayed competition numbers, not standings ranks
/// or blindly copied API `permanentNumber` values.
const Map<String, F1DriverPalette> kF1Drivers = {
  'antonelli': F1DriverPalette(
    id: 'antonelli',
    name: 'Kimi Antonelli',
    code: 'ANT',
    constructorId: 'mercedes',
    number: 12,
    aliases: ['Andrea Kimi Antonelli'],
  ),
  'russell': F1DriverPalette(
    id: 'russell',
    name: 'George Russell',
    code: 'RUS',
    constructorId: 'mercedes',
    number: 63,
    aliases: [],
  ),
  'hamilton': F1DriverPalette(
    id: 'hamilton',
    name: 'Lewis Hamilton',
    code: 'HAM',
    constructorId: 'ferrari',
    number: 44,
    aliases: [],
  ),
  'norris': F1DriverPalette(
    id: 'norris',
    name: 'Lando Norris',
    code: 'NOR',
    constructorId: 'mclaren',
    number: 1,
    aliases: [],
  ),
  'leclerc': F1DriverPalette(
    id: 'leclerc',
    name: 'Charles Leclerc',
    code: 'LEC',
    constructorId: 'ferrari',
    number: 16,
    aliases: [],
  ),
  'piastri': F1DriverPalette(
    id: 'piastri',
    name: 'Oscar Piastri',
    code: 'PIA',
    constructorId: 'mclaren',
    number: 81,
    aliases: [],
  ),
  'max_verstappen': F1DriverPalette(
    id: 'max_verstappen',
    name: 'Max Verstappen',
    code: 'VER',
    constructorId: 'red_bull',
    number: 3,
    aliases: ['verstappen'],
  ),
  'hadjar': F1DriverPalette(
    id: 'hadjar',
    name: 'Isack Hadjar',
    code: 'HAD',
    constructorId: 'red_bull',
    number: 6,
    aliases: [],
  ),
  'gasly': F1DriverPalette(
    id: 'gasly',
    name: 'Pierre Gasly',
    code: 'GAS',
    constructorId: 'alpine',
    number: 10,
    aliases: [],
  ),
  'lawson': F1DriverPalette(
    id: 'lawson',
    name: 'Liam Lawson',
    code: 'LAW',
    constructorId: 'racing_bulls',
    number: 30,
    aliases: [],
  ),
  'bearman': F1DriverPalette(
    id: 'bearman',
    name: 'Oliver Bearman',
    code: 'BEA',
    constructorId: 'haas',
    number: 87,
    aliases: [],
  ),
  'colapinto': F1DriverPalette(
    id: 'colapinto',
    name: 'Franco Colapinto',
    code: 'COL',
    constructorId: 'alpine',
    number: 43,
    aliases: [],
  ),
  'arvid_lindblad': F1DriverPalette(
    id: 'arvid_lindblad',
    name: 'Arvid Lindblad',
    code: 'LIN',
    constructorId: 'racing_bulls',
    number: 41,
    aliases: ['lindblad'],
  ),
  'sainz': F1DriverPalette(
    id: 'sainz',
    name: 'Carlos Sainz',
    code: 'SAI',
    constructorId: 'williams',
    number: 55,
    aliases: [],
  ),
  'albon': F1DriverPalette(
    id: 'albon',
    name: 'Alex Albon',
    code: 'ALB',
    constructorId: 'williams',
    number: 23,
    aliases: ['Alexander Albon'],
  ),
  'ocon': F1DriverPalette(
    id: 'ocon',
    name: 'Esteban Ocon',
    code: 'OCO',
    constructorId: 'haas',
    number: 31,
    aliases: [],
  ),
  'bortoleto': F1DriverPalette(
    id: 'bortoleto',
    name: 'Gabriel Bortoleto',
    code: 'BOR',
    constructorId: 'audi',
    number: 5,
    aliases: [],
  ),
  'alonso': F1DriverPalette(
    id: 'alonso',
    name: 'Fernando Alonso',
    code: 'ALO',
    constructorId: 'aston_martin',
    number: 14,
    aliases: [],
  ),
  'hulkenberg': F1DriverPalette(
    id: 'hulkenberg',
    name: 'Nico Hülkenberg',
    code: 'HUL',
    constructorId: 'audi',
    number: 27,
    aliases: ['Nico Hulkenberg'],
  ),
  'bottas': F1DriverPalette(
    id: 'bottas',
    name: 'Valtteri Bottas',
    code: 'BOT',
    constructorId: 'cadillac',
    number: 77,
    aliases: [],
  ),
  'perez': F1DriverPalette(
    id: 'perez',
    name: 'Sergio Pérez',
    code: 'PER',
    constructorId: 'cadillac',
    number: 11,
    aliases: ['Sergio Perez'],
  ),
  'stroll': F1DriverPalette(
    id: 'stroll',
    name: 'Lance Stroll',
    code: 'STR',
    constructorId: 'aston_martin',
    number: 18,
    aliases: [],
  ),
};

/// Compatibility view derived from the constructor registry.
Map<String, Color> get kTeamColors => Map.unmodifiable({
  for (final entry in kF1Constructors.entries) entry.key: entry.value.color,
});

/// Normalize display names and asset IDs to the same alias lookup key.
String normalizeF1IdentityKey(String value) {
  final folded = value
      .trim()
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('à', 'a')
      .replaceAll('ä', 'a')
      .replaceAll('é', 'e')
      .replaceAll('è', 'e')
      .replaceAll('ë', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ï', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ö', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u')
      .replaceAll('ñ', 'n');
  return folded
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
}

F1ConstructorPalette? constructorPaletteFor(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final key = normalizeF1IdentityKey(value);
  for (final constructor in kF1Constructors.values) {
    if (normalizeF1IdentityKey(constructor.id) == key ||
        normalizeF1IdentityKey(constructor.code) == key ||
        constructor.aliases.any(
          (alias) => normalizeF1IdentityKey(alias) == key,
        )) {
      return constructor;
    }
  }
  return null;
}

F1DriverPalette? driverPaletteFor(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final key = normalizeF1IdentityKey(value);
  for (final driver in kF1Drivers.values) {
    if (normalizeF1IdentityKey(driver.id) == key ||
        normalizeF1IdentityKey(driver.name) == key ||
        normalizeF1IdentityKey(driver.code) == key ||
        driver.aliases.any((alias) => normalizeF1IdentityKey(alias) == key)) {
      return driver;
    }
  }
  return null;
}

Color teamColor(String? constructorId) {
  final direct = constructorPaletteFor(constructorId);
  if (direct != null) return direct.color;
  final driver = driverPaletteFor(constructorId);
  return constructorPaletteFor(driver?.constructorId)?.color ??
      const Color(0xFF64748B);
}

/// Name fallback for identifiers that are absent from the 2026 catalog.
String prettifyId(String id) {
  return id
      .split('_')
      .map((s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}')
      .join(' ');
}
