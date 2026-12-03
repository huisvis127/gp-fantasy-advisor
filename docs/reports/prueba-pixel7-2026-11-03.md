# Prueba real en Pixel 7 — 3 de noviembre de 2026

**Continuación posterior autorizada sin teléfono:** se completaron las
correcciones y las pruebas locales. Véase el
[cierre de implementación](cierre-recuperacion-2026-11-03.md) y la
[entrega reconstruida](../play/VALIDACION-LOCAL-1.6.7.md).
Los pendientes y el cierre por cinco minutos que siguen son el estado histórico
al terminar la prueba física, no el estado final del código.

## Dispositivo y versión de partida

- Pixel 7 conectado y autorizado mediante ADB, Android 17, páginas de 4096 bytes.
- Instalación existente: `com.polewisecar.fantasy`, 1.6.6 (45), instalador Google Play.
- No se ha desinstalado ni borrado la aplicación existente.
- Hay una sesión activa de F1 Fantasy en su navegador integrado.

## Reproducción en la versión de Play

- La captura real termina y muestra una liga de cuatro equipos.
- Se recuperan los puntos del GP de México de los cuatro equipos.
- La cobertura de alineaciones es 1/4 de la jornada actual y 3/4 del GP 19.
- El inicio muestra «No se pudo cargar tu liga» aunque la pestaña Liga presenta
  los cuatro equipos y sus puntuaciones.
- Análisis muestra PRE-FINDE para Brasil, el siguiente GP. Esa etiqueta por sí
  sola no demuestra un fallo: sus prácticas todavía no se han celebrado.

## Candidata de prueba independiente

La APK local de 1.6.7 (46) no puede actualizar la instalación de Play porque
las firmas son distintas. Se prepara una copia aislada en `.local/` con
identificador `com.polewisecar.fantasy.validation` y nombre «Polewise car prueba».
Los 108 archivos Dart coinciden con la candidata. El paquete de tienda y su
configuración no se modifican. La copia no incorpora claves privadas ni
configuración Firebase, por lo que no valida Analytics ni Crashlytics.

## Hallazgos en la candidata y cambios realizados

- La captura autenticada funciona y muestra puntos del GP 19 para los cuatro
  equipos. **Las alineaciones de managers siguen incompletas**: cobertura
  declarada 3/4 del GP terminado y 1/4 del actual. Se ha observado un detalle
  con «La alineación recibida está incompleta» y otro sin alineación.
- El inicio fallaba por `NoSuchMethodError` de
  `SharedPreferencesApiRegistrar.getAll(... kotlin.coroutines.Continuation)`.
  R8 conservaba el método pero renombraba el parámetro Continuation a `e7.c`.
  Se añaden reglas acotadas de conservación de los tipos Kotlin utilizados por
  JNI y `tools/check-android-jni-abi.ps1`, integrado en la compilación de tienda.
- La APK de validación r2 pasa la comprobación de siete tipos JNI. Tras
  actualizar sin borrar datos mantiene la sesión, deja de emitir la excepción
  y el inicio muestra México y la clasificación real de la liga.
- Jolpica devuelve un máximo de 100 registros aunque se soliciten 2000:
  `total=418`, primera página hasta Canadá. Se implementa paginación por filas
  de resultado, incluida una carrera partida entre páginas, para resultados,
  clasificación, sprint y catálogos. Consulta real corregida: 418 resultados,
  22 de México y 413 registros de clasificación. Pruebas específicas correctas.
- Se identifica al usuario por GUID o SocialId de la sesión, sin usar el ID
  del equipo como sustituto. Prueba de dominio correcta.
- El análisis final queda sin incidencias. Falta ejecutar de nuevo toda la
  batería tras estos cambios y reconstruir el AAB: el paquete del 2 de
  noviembre **no incorpora estas correcciones y no debe subirse**.

## Continuación para el próximo día

**Cierre por indicación del usuario:** la incidencia de alineaciones permanece
abierta. Se ha respetado el límite de cinco minutos para recopilar y cerrar.
La compilación diagnóstica temporal quedó preparada, pero no se llegó a recoger
el payload de alineaciones: no afirmar que existe `roster-shapes.json`.
Se restaura la APK r2 verificada, conservando sesión y datos. Los flags temporales
de depuración se retiran del Gradle de la copia. No hay compilación pendiente ni
trabajo programado que continúe después del cierre.

APK r2 conservada: `.local/phone-validation-2026-11-03/validated-r2.apk`,
SHA-256 `D16563ACF7AAABB4D89B3F0D73B48865AAFBF94BE977790F427D274789B02A14`.
El script local `collect-roster-shapes.cjs` está preparado para interceptar
respuestas de equipos dentro del WebView de pruebas y guardar solo tipos,
claves, cantidades y flags numéricos, sin tokens ni valores de identificadores.
Requiere primero verificar una APK diagnóstica con WebView debugging activo;
no está validado todavía y no debe confundirse con evidencia recogida.

1. Investigar primero la captura/normalización de alineaciones, no los puntos:
   `completeRoster` exige siete IDs únicos y descarta el resto. Contrastar la
   estructura real del servicio con las variantes del modelo, swaps/Final Fix,
   número de equipo, identidades y fases. No atribuir la ausencia al servidor
   sin comprobar el payload. La evidencia local de estructuras, si se consigue
   recoger, estará en `roster-shapes.json` del directorio de prueba.
2. Añadir un fixture anonimizado de la respuesta real que falla y una regresión
   desde JavaScript hasta pantalla. La simulación anterior no reproduce todos
   los formatos autenticados que aparecen en el teléfono.
3. Repetir captura y apertura de los cuatro managers, persistencia tras
   reiniciar y FP1/FP2/FP3 de México en Android. Esta última comprobación visual
   todavía no se ha completado en el teléfono.
4. Ejecutar suites completas y las comprobaciones nativas; reconstruir una
   candidata de tienda en carpeta nueva. El código 46 aún no se ha subido en
   esta tarea; no reemplazar los artefactos anteriores sin conservar evidencia.

Rutas de trabajo: `.local/android-device-validation-1.6.7-v46/` contiene la copia
aislada; `.local/phone-validation-2026-11-03/` contiene registros, XML y capturas.
La aplicación original de Play se mantiene instalada. El identificador de la
prueba es distinto, por lo que no se debe confundir su resultado con una
actualización instalada desde Play. El teléfono usa páginas de 4 KB, no 16 KB.

Los XML y capturas de pantalla de la cuenta se conservan únicamente en
`.local/phone-validation-2026-11-03/`, fuera de Git. No se añaden a este informe
identificadores privados, credenciales ni respuestas autenticadas.
