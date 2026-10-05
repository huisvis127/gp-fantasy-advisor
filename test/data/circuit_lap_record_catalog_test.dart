import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/data/sources/circuit_lap_record_catalog.dart';

void main() {
  test('catalog entries carry a valid race record and an official F1 source', () {
    expect(CircuitLapRecordCatalog.records.length, greaterThanOrEqualTo(20));
    for (final record in CircuitLapRecordCatalog.records.values) {
      expect(record.time, matches(RegExp(r'^\d+:\d{2}\.\d{3}$')));
      expect(record.driver, isNotEmpty);
      expect(record.year, inInclusiveRange(1950, 2026));
      final uri = Uri.parse(record.sourceUrl);
      expect(uri.scheme, 'https');
      expect(uri.host, 'www.formula1.com');
      expect(record.checkedOn, '2026-10-05');
    }
  });

  test('Madring record comes from its first completed F1 race', () {
    final record = CircuitLapRecordCatalog.records['madring'];

    expect(record?.time, '1:35.587');
    expect(record?.driver, 'George Russell');
    expect(record?.year, 2026);
  });
}
