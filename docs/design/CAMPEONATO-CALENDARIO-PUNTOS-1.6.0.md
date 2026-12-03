# Campeonato, Grandes Premios y puntos de liga — 1.6.0+39

## Comportamiento

- **Campeonato** es una pestaña independiente para puntos oficiales de pilotos y constructores. Muestra el total acumulado junto al nombre y un desglose horizontal por GP, incluidas las pruebas sprint. Los datos ausentes no se presentan como cero.
- **Grandes Premios** muestra la lista de carreras con nombre y fecha. Cada fila despliega circuito y horarios locales. «Ver detalles del GP» lleva a resultados, ganadores, vuelta rápida y análisis del GP elegido; un botón permite regresar a la lista. Consultar otra carrera no altera el GP que gobierna los puntos de la liga.
- Las alineaciones y los puntos de cada manager corresponden al último GP completado hasta las 00:00 locales de dos días naturales antes de la siguiente clasificación principal. Si es el sábado, se muestran hasta el miércoles inclusive y cambia el jueves. La clasificación sprint no determina este corte.
- Después del corte se consulta la siguiente jornada. Si aún no hay datos, se muestran pendientes, sin atribuirle los puntos de la carrera anterior. El historial guardado se conserva. Tras la última carrera se mantienen sus puntos.
- El reloj se actualiza cada minuto y al volver a la aplicación. Si el calendario no publica clasificación, se asume el día anterior a la carrera. Sin calendario disponible se conserva la última jornada completada capturada.

## Validación

- `flutter analyze --no-pub`: sin incidencias.
- `flutter test --no-pub`: 200 pruebas correctas. Incluye el límite miércoles/jueves, alineación ya disponible para la siguiente jornada, navegación de calendario a detalle y selector de campeonato.
- Pruebas de captura JavaScript: 27 casos correctos; la suite de mutaciones detecta siete regresiones deliberadas, incluida la colección oficial de jugadores anidados.
- Galería de widgets a 360 px con las fuentes incluidas: pilotos y constructores en tema claro y oscuro, listado de Grandes Premios y detalle seleccionado. Capturas en `design-previews/` (fuera de Git).

Estas comprobaciones reproducen datos controlados y ejecutan el código de la aplicación. No equivalen a verificar una sesión autenticada del teléfono del usuario ni a probar la actualización instalada en ese dispositivo.

## Instalador

`dist/GP-Fantasy-Advisor-1.6.0.apk`, versión Android 39. Incluye las correcciones de captura de 1.5.5.

El manifiesto del APK confirma `com.gpfantasyadvisor.app`, versión 1.6.0 y código 39. `apksigner verify` valida la firma, que coincide con la de 1.5.5. La copia entregada y el APK compilado tienen el mismo SHA-256. La instalación sobre el teléfono aún requiere comprobación en ese dispositivo.
