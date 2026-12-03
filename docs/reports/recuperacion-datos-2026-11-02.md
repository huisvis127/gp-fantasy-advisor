# Recuperación de entrenamientos, ligas y puntos — 2 de noviembre de 2026

## Estado y límites

Correcciones implementadas en 1.6.7+46. Pasan 246 pruebas Flutter, 30 pruebas Node
y una prueba adicional contra las fuentes públicas reales. El análisis estático
no encuentra incidencias. La prueba pública se omite deliberadamente en la
batería normal para que una caída externa no determine el resultado de CI.

No se ha usado una cuenta privada de F1 Fantasy ni un teléfono real. El recorrido
autenticado de Android continúa pendiente. Las pruebas de captura usan respuestas
sintéticas, aunque ejecutan el JavaScript real de producción. No se afirma que
la incidencia concreta del teléfono esté reproducida ni resuelta en ese dispositivo.

El árbol de trabajo ya contenía numerosos cambios y archivos nuevos antes de esta
revisión; se han conservado. No se ha realizado commit, push ni publicación.

## Evidencia y causas comprobadas

- El código de partida indicaba 1.6.6+45. La lista de entregas documenta un envío
  de ese código a revisión el 31 de octubre, con AAB de huella
  `33335F356432F5D0A7CB713E7F7C9054BC820D5A306971F121681EA3F7214280`.
  Se prepara 1.6.7+46 para no reutilizar un código enviado. La versión instalada
  en el teléfono y el estado actual de Console no se han comprobado: la
  herramienta de navegación no pudo verificar la URL del navegador de Windows.
- Los feeds públicos de México responden: FP1 tiene 589 vueltas/22 dorsales;
  FP2, 656/22; FP3, 469/22. El índice de pilotos de FP3 devuelve 21 entradas.
  Jolpica identifica México como ronda 19 del 1 de noviembre. Fantasy está ya
  en la jornada 20, São Paulo, con 36 activos. Véase el
  [informe de consultas](data-sources-2026-11-02.json).
- Una respuesta no vacía de vueltas o pilotos se guardaba indefinidamente en
  memoria, aunque fuera parcial. Invalidar el provider no vaciaba esa caché.
- Las tres prácticas compartían el primer índice de pilotos disponible. Esto
  no respeta la participación específica de cada práctica.
- La búsqueda del total de un GP elegía un único identificador de cada fila.
  Una fila con GUID y teamId podía no coincidir con su equipo canónico.
- La captura leía una sola página de clasificación y no recuperaba los equipos
  restantes cuando el total conocido era mayor que la página recibida.
- Una captura parcial sobrescribía el snapshot anterior completo y podía borrar
  otras ligas o alineaciones que ya estaban guardadas.
- Un acumulado de temporada podía convertirse en puntuación de un GP tardío al
  faltar el histórico anterior. Directo convertía puntuaciones ausentes en cero
  y sumaba totales de equipo incompletos.
- Un fallo al descargar pilotos interrumpía las restantes descargas de esa
  temporada. La cuenta conectada solo mediante token seguía intentando importar
  el equipo por la ruta heredada en lugar de pedir una captura del navegador.

## Cambios

### Pista y predicciones

- Caché de vueltas/pilotos de cinco minutos; una actualización manual vacía la
  caché HTTP. Los resultados vacíos no se conservan. Se valida la forma JSON.
- Se consulta el índice de pilotos de cada sesión y se expone la cobertura.
  Si falla el filtro de país o devuelve vacío, se consulta el índice anual y
  se conserva la selección por fechas del GP.
- Si faltan vueltas se usa `session_result` exclusivamente como mejor vuelta,
  sin inventar ritmo de tandas. Una sesión fallida no invalida las demás.
- En una recarga fallida se conserva la última sesión válida del mismo GP,
  señalando su procedencia. No se mezclan gaps de dos descargas de una sesión.
- Al reanudar la app se refrescan entrenamientos y datos públicos de Fantasy.
- Se reintentan también timeouts de recepción y se respeta `Retry-After`, tanto
  en segundos como en formato de fecha HTTP.

### Captura y almacenamiento

- Cuando una clasificación contiene menos filas que el total explícito, se
  intenta recuperar la lista autenticada de miembros; su paginación está
  acotada y termina ante páginas vacías o repetidas.
- Se mantienen el límite de 30 equipos y tres consultas simultáneas. Las
  identidades ambiguas no se adivinan ni se sustituyen por IDs de otro tipo.
- Las capturas se combinan por cuenta, temporada, liga, equipo y GP. Las
  alineaciones retenidas conservan fecha, jornada y una marca visible.
- Una clasificación incompleta no elimina otra más completa. Esta protección
  usa totales explícitos y permite corregir capturas antiguas con filas fantasma.
- Las escrituras se serializan; una captura sustituida durante la lectura del
  almacenamiento se descarta. Cerrar sesión queda ordenado respecto a guardados.
- La liga puede guardarse aunque el servicio del equipo propio falle. Se
  conservan motivos por equipo: identidad ausente, error de consulta, alineación
  vacía o incompleta. El acceso directo conduce al navegador para capturar.

### Puntos y pantallas

- Los totales oficiales se buscan usando los alias de identidad y el número de
  equipo. Cero y puntos negativos permanecen diferenciados de un dato ausente.
- Solo se deriva un GP desde acumulados si es la primera ronda o existen
  acumulados de rondas consecutivas. Un historial incompleto no inventa medallas.
- Directo muestra `—` cuando faltan puntos; el total propio exige siete activos
  con puntuación y aplica el capitán una vez. Los pendientes se ordenan detrás
  de los valores conocidos, incluidos los negativos.
- Mi liga muestra cobertura de puntos, alineaciones y fecha de captura; los
  detalles indican cuándo una alineación procede de una captura anterior.
- Se amplía el diagnóstico local optativo con contadores de operaciones
  completas/parciales y con la versión real instalada obtenida de Android.
  No se exportan credenciales, payloads privados ni identificadores de managers.
- No hay migración de base de datos; los campos nuevos de snapshots son
  opcionales y se mantiene la lectura de capturas anteriores.

## Verificación

- Batería Flutter: 246 correctas; una omitida, la consulta pública optativa.
- Node: 29 pruebas de captura y una prueba que detecta seis mutaciones deliberadas.
- Análisis estático: sin incidencias.
- La prueba de integración ejecuta el JavaScript de producción con la liga
  sintética de cuatro equipos, guarda mediante el servicio real, recibe una
  captura incompleta, recrea el servicio y representa Mi liga. Verifica cinco
  pilotos, dos constructores, GP, procedencia y puntos cero/negativos por equipo;
  también una clasificación de refresco truncada.
- Consulta pública usando `loadWeekendData`: incorpora FP1, FP2 y FP3. En la
  ejecución registrada asocia 13/22 participantes de FP1, 22/22 de FP2 y 20/21
  de FP3; expone los participantes sin correspondencia en el catálogo Fantasy.
  Esto no equivale a cobertura de los 22 titulares en todas las prácticas.

Registros locales: `.local/tests-data-recovery-1.6.6.log`,
`.local/node-data-recovery-1.6.6.log` y `.local/analyze-data-recovery-1.6.6.log`.

```powershell
flutter analyze --no-pub
flutter test --no-pub
node --test test/data/capture_league_limit_test.cjs test/data/capture_mutation_test.cjs
flutter test --no-pub --dart-define=PUBLIC_SOURCE_CHECK=true test/data/public_sources_live_test.dart
./tools/check-data-sources.ps1 -Season 2026 -Country Mexico -Round 19
```

## Validación pendiente en Android

Instalar la APK de esta entrega y comprobar la versión en el diagnóstico.
Iniciar sesión y capturar una liga de hasta 30 equipos. Comparar todos los
equipos y puntos con la web oficial, comprobar el GP mostrado, reiniciar la app
y repetir con una respuesta parcial o sin red. Verificar también cancelar una
captura, reanudar la app y cerrar sesión. Las alineaciones ocultas por el servicio
deben aparecer como pendientes, sin reutilizar el equipo propio ni otros GP.

No distribuir esta candidata como corrección validada de la cuenta real hasta
completar ese recorrido. El estado del paquete y sus huellas se documenta en
[la entrega 1.6.7](../play/VALIDACION-LOCAL-1.6.7.md).
