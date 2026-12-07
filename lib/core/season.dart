/// Temporada de F1 que la app trata como actual en [now].
///
/// Enero sigue siendo la temporada anterior: el último GP fue en diciembre,
/// el Fantasy nuevo abre a mediados de febrero y la primera carrera es en
/// marzo. Desde el 1 de febrero la app pasa a la temporada del año, con su
/// calendario ya publicado y tiempo para preparar el primer GP.
int seasonForDate(DateTime now) {
  final local = now.toLocal();
  return local.month >= DateTime.february ? local.year : local.year - 1;
}
