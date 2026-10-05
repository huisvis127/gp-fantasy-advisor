class CircuitLapRecord {
  const CircuitLapRecord({
    required this.time,
    required this.driver,
    required this.year,
    required this.sourceUrl,
    required this.checkedOn,
    this.layoutNote,
  });

  final String time;
  final String driver;
  final int year;
  final String sourceUrl;
  final String checkedOn;
  final String? layoutNote;
}
