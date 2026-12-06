import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/ui/screens/home/home_screen.dart';

void main() {
  test('names the failed sources and the server wait', () {
    final message = partialSyncMessage([
      'calendario 2025: DioException [bad response]: status 429',
      'resultados 2025: Bad state: Jolpica: espera del servidor hasta x',
    ]);
    expect(message, contains('calendario 2025, resultados 2025'));
    expect(message, contains('esperar unos minutos'));
    expect(message, contains('datos guardados'));
  });

  test('summarises long lists', () {
    final message = partialSyncMessage([
      'a: x',
      'b: x',
      'c: x',
      'd: x',
      'e: x',
    ]);
    expect(message, contains('a, b, c y 2 más'));
    expect(message, isNot(contains('esperar')));
  });
}
