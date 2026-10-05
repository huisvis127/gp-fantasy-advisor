class Race {
  const Race({
    required this.season,
    required this.round,
    required this.raceName,
    required this.circuitId,
    required this.circuitName,
    required this.country,
    required this.date,
    this.hasSprint = false,
    this.sessions = const [],
  });

  final int season;
  final int round;
  final String raceName;
  final String circuitId;
  final String circuitName;
  final String country;
  final DateTime date;
  final bool hasSprint;
  final List<RaceSession> sessions;

  String get objectiveKey => hasSprint ? 'sprint' : 'race';

  factory Race.fromJolpica(Map<String, dynamic> json) {
    final circuit = json['Circuit'] as Map<String, dynamic>;
    final location = circuit['Location'] as Map<String, dynamic>;

    // Fecha + hora de salida (si Jolpica la da) para la cuenta atrás exacta.
    final dateText = json['date'] as String;
    final timeText = json['time'] as String?;
    final date = timeText == null
        ? DateTime.parse(dateText)
        : DateTime.parse('${dateText}T$timeText').toLocal();

    final sessions = <RaceSession>[];
    for (final field in const [
      'FirstPractice',
      'SecondPractice',
      'ThirdPractice',
      'SprintQualifying',
      'Sprint',
      'Qualifying',
      'Race',
    ]) {
      final raw = json[field];
      if (raw is! Map<String, dynamic> || raw['date'] is! String) continue;
      final sessionDate = raw['date'] as String;
      final sessionTime = raw['time'] as String?;
      final scheduledDate = DateTime.parse(sessionDate);
      final localDateTime = sessionTime == null
          ? null
          : DateTime.parse('${sessionDate}T$sessionTime').toLocal();
      sessions.add(
        RaceSession(_sessionName(field), scheduledDate, localDateTime),
      );
    }

    return Race(
      season: int.parse(json['season'] as String),
      round: int.parse(json['round'] as String),
      raceName: json['raceName'] as String,
      circuitId: circuit['circuitId'] as String,
      circuitName: circuit['circuitName'] as String,
      country: location['country'] as String,
      date: date,
      hasSprint: json.containsKey('Sprint'),
      sessions: sessions,
    );
  }

  static String _sessionName(String field) => switch (field) {
    'FirstPractice' => 'Entrenamiento 1',
    'SecondPractice' => 'Entrenamiento 2',
    'ThirdPractice' => 'Entrenamiento 3',
    'SprintQualifying' => 'Clasificación sprint',
    'Sprint' => 'Sprint',
    'Qualifying' => 'Clasificación',
    _ => 'Carrera',
  };
}

class RaceSession {
  const RaceSession(this.name, this.date, this.localDateTime);

  final String name;
  final DateTime date;

  /// Local device time, converted from Jolpica's UTC session time.
  final DateTime? localDateTime;
}
