# Recuperación de datos: cierre de implementación sin teléfono

**Actualización posterior del 4 de noviembre:** el usuario volvió a ofrecer
el Pixel 7 y se completó la [prueba con cuenta real](prueba-pixel7-2026-11-04.md):
cuatro alineaciones, cuatro totales, reinicio y FP1/FP2/FP3 correctos en la
variante QA. Los pendientes de cuenta real descritos al cierre sin teléfono
que sigue quedan resueltos para esa variante; sigue pendiente la distribución
desde Play y el desglose por piloto del equipo con Final Fix.

Continuación autorizada el 3 de noviembre de 2026, después de la prueba del
Pixel 7. Se termina el trabajo local sin volver a usar el dispositivo físico.
La comprobación final en Android virtual termina en la madrugada del 4 de noviembre.
La entrega vigente se describe en [Validación 1.6.7](../play/VALIDACION-LOCAL-1.6.7.md).

## Correcciones

1. **Inicio y preferencias en Android.** R8 renombraba tipos Kotlin que
   SharedPreferences invoca desde JNI. Las reglas de conservación mantienen
   esos tipos y la compilación comprueba siete nombres en el mapa de R8.
   La APK r2 anterior ya había eliminado la excepción en el Pixel 7 conservando
   la sesión. La nueva entrega incorpora estas reglas, sin desactivar R8.
2. **Resultados de toda la temporada.** Jolpica limita las páginas a 100 filas.
   Ahora se recorren por su desplazamiento real, incluso si una carrera queda
   dividida entre páginas. Se aplica a carrera, clasificación, sprint y catálogos.
   Una página repetida o vacía antes del total produce un error explícito.
3. **Alineaciones con sustituciones.** La captura rechazaba cualquier respuesta
   distinta de siete activos. El cliente oficial contempla más de siete tras
   Final Fix y mantiene pilotos que entran y salen durante el GP. Ahora se
   admiten activos adicionales únicamente si existen pares explícitos de
   sustitución y quedan cinco pilotos activos y dos constructores al resolverlos.
   Se muestran también los pilotos sustituidos, con su etiqueta. Los puntos de
   esos pilotos quedan pendientes y se conserva el total oficial del equipo;
   no se suman puntuaciones de sesiones que pueden corresponder a otro tramo.
   La alineación inicial histórica (`gd_initial_team`) se trata como metadatos:
   no se mezcla con las selecciones actuales ni invalida una alineación completa.
4. **Identificación y mensajes.** Se identifica al usuario por GUID o SocialId
   y se resuelve la disponibilidad de una alineación por los mismos alias
   inequívocos que usa su detalle. El ID de una inscripción no sustituye al
   GUID del manager. Se aceptan los mismos alias de ID de activo en la captura
   y el modelo de pantalla.
5. **FP1/FP2/FP3 y capturas parciales.** Se mantienen las correcciones de la
   [revisión del 2 de noviembre](recuperacion-datos-2026-11-02.md): caducidad de
   cachés, actualización manual, identificación por sesión, cobertura visible,
   conservación de datos por GP, clasificación completa, puntos cero/negativos
   y separación entre puntuación pendiente y cero.
6. **Límite de peticiones al reabrir.** La prueba de la APK r3 en Android
   virtual mostró un 429 en clasificación 2025 y consultas de 2024 al reiniciar.
   Se espaciaban páginas, pero no todos los puntos de entrada, y cada inicio
   repetía históricos completos. En r4 todas las consultas Jolpica comparten
   una cola con 500 ms de separación. Se respeta `Retry-After` en segundos y
   fecha HTTP, con tres intentos como máximo. Una espera larga se comunica y
   bloquea consultas nuevas hasta que venza, sin mantener la pantalla cargando
   durante minutos ni lanzar más peticiones contra el bloqueo.
   Solo una temporada paginada completa, sin errores ni colecciones vacías,
   guarda un marcador persistente. Los históricos se reutilizan un día; la
   sincronización automática actual, cinco minutos. Actualizar manualmente
   fuerza la temporada actual. La caché necesita también calendario y
   resultados en SQLite, y no reutiliza marcadores de versiones anteriores.

Los [límites oficiales de Jolpica](https://github.com/jolpica/jolpica-f1/blob/main/docs/rate_limits.md)
consultados durante la reparación son cuatro peticiones por segundo y 500 por
hora sin autenticación, compartidos por IP. El nuevo ritmo reduce las ráfagas
y los marcadores evitan descargas repetidas; no se garantiza que otros clientes
de la misma IP no provoquen un límite del servidor.

El formato de sustituciones se contrastó con el [JavaScript público vigente
de F1 Fantasy](https://fantasy.formula1.com/static-assets/build/static/js/main.e05649f5.js),
obtenido de la página oficial durante esta continuación. Contiene `playerid`,
`finalfxoldplayerid`, `finalfxnewplayerid`, la rama `F.length > 7` y
`player_swap_details` con `swapped_out_player`/`swapped_in_player`.
Esto verifica el contrato público; **no demuestra que esa fuera la respuesta
concreta de los managers que faltaban en la cuenta del usuario**.

## Pruebas terminadas

- 260 pruebas Flutter correctas; dos consultas públicas se omiten en la batería
  habitual y se ejecutaron aparte. Análisis estático sin incidencias.
- 31 pruebas Node correctas, incluida una prueba de mutación que detecta siete
  regresiones deliberadas, también la vuelta al rechazo de Final Fix.
- Dos recorridos integrados ejecutan el JavaScript real de captura y pasan
  por guardado, captura posterior incompleta, reinicio y pantalla de Liga con
  cuatro managers: uno normal y otro con Final Fix y sustitución de sesión.
  Conservan puntuaciones oficiales positivas, cero y negativas. La prueba
  abre el equipo y comprueba la etiqueta de sustitución.
- Los activos adicionales sin pareja y los IDs duplicados siguen siendo
  rechazados. No se reutiliza el equipo propio como alineación rival.
- Ocho regresiones nuevas comprueban ritmo compartido, `Retry-After` numérico
  y por fecha, espera larga, intentos acotados, históricos tras reiniciar y
  caducidad, ausencia de marcador tras fallos y actualización automática frente
  a manual. Los relojes de prueba evitan esperar minutos y verifican las
  llamadas realmente enviadas.
- Consulta pública con los cargadores de producción: 418 resultados de carrera
  de 2026, 22 de México y 413 registros de clasificación.
- Prácticas de México: FP1 13/22 activos asociados, FP2 22/22, FP3 20/21.
  Se recuperan las tres sesiones. FP1/FP3 muestran advertencias de cobertura y
  correspondencia con catálogo; no se inventan datos para los pilotos restantes.

Registros locales: `.local/tests-recovery-r4.log`,
`.local/analyze-recovery-r4.log`, `.local/node-recovery-r4.log`,
`.local/live-sources-recovery-r4.log` y `.local/build-recovery-r4.log`.
Los resultados de empaquetado y Android virtual se guardan con la entrega.

## Android virtual: APK final r4

Android 16, API 36, x86_64, páginas de 4096 bytes. La huella de la APK
instalada coincide con la derivada del AAB final. Se actualizó sobre r3 sin
borrar datos y se conservó el idioma español elegido en la prueba anterior.

- Primera sincronización: 71 carreras de calendario, 1376 resultados y 36
  precios; sin errores. Se completan las tres temporadas, incluida clasificación.
- Reinicio real del proceso: mantiene el idioma y los datos. Los contadores de
  descargas son cero para calendario y resultados, porque se reutilizan las
  temporadas completas guardadas; los 36 precios siguen actualizándose.
- Botón «Sincronizar ahora»: 23 carreras y 418 resultados actuales, además de
  36 precios; los históricos se conservan sin repetirse. No aparece el 429.
- Los registros de los procesos no contienen `NoSuchMethodError`,
  `ClassNotFoundException`, `UnsatisfiedLinkError`, excepción fatal Android ni
  excepción Flutter no controlada en estos recorridos.
- Se selecciona México en la aplicación y se abre Análisis: muestra
  **CON FP1+FP2+FP3**. Los avisos de cobertura FP1 13/22 y FP3 20/21 coinciden
  con los del cargador público. Se conserva la captura de esta pantalla.

Los XML, capturas y resumen se guardan en `android-runtime/` de la entrega;
los registros completos permanecen en `.local/emulator-recovery-r4/`.
El primer arranque de la imagen nueva, al probar r3, mostró lentitud y un ANR
de System UI; después se pudo continuar y el arranque de r4 fue correcto.
El intento independiente con la imagen API 37.1 de 16 KB no completó el
arranque durante la prueba acotada. No se presenta como validación ejecutada
en páginas de 16 KB: esa comprobación es estática sobre las 15 bibliotecas y
el ZIP de la APK. La instalación original del teléfono no se ha tocado.

## Alcance real y continuación

El código y las regresiones quedan terminados para los fallos reproducidos.
Se prepara un AAB firmado nuevo con el código 46, que no se ha subido en esta
tarea. Los artefactos del 2 de noviembre se conservan como históricos y no
deben usarse para esta revisión.

No se vuelve a iniciar sesión ni a consultar la cuenta real. Queda pendiente
confirmar visualmente en una instalación de esta nueva entrega que aparecen
los cuatro managers de esa cuenta y completar una actualización desde Play.
La prueba anterior del teléfono conserva su valor histórico y sus límites en
[el informe del Pixel 7](prueba-pixel7-2026-11-03.md).
Los fixtures nuevos son sintéticos basados en el contrato público; no son una
respuesta autenticada anonimizada. No se ha recogido `roster-shapes.json`.

No se publican credenciales ni datos de la cuenta. No se ha subido ningún
paquete ni cambiado la distribución en Play Console. Se conserva el trabajo
previo del repositorio sin mezclarlo en un commit ni descartarlo.
