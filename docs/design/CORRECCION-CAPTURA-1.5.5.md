# Captura de alineaciones — 1.5.5

La 1.5.4 del teléfono indicó que llegó la clasificación pero no se reconoció
una alineación completa de ninguno de los cuatro equipos. La consulta pública
del frontend oficial reveló un formato que las pruebas anteriores no cubrían:
`userTeam` contiene filas de equipo, cada una con `teamno` y una colección
`playerid: [{id, playerpostion}, ...]`. El capturador contaba esa colección como
un solo identificador y el parser Dart no reconocía sus campos `id` internos.

Se corrigieron ambos lectores. Solo se considera `id` como identificador de
activo dentro de la colección `playerid`; los IDs de metadatos de equipo no
cuentan. Se filtra por número de equipo para no mezclar los jugadores, capitán
o chip de distintas filas de una misma respuesta. Se mantienen los formatos
anteriores y el rechazo de alineaciones incompletas o duplicadas.

Fuente primaria consultada el 5 de octubre de 2026: el conversor `mt` del
[frontend oficial](https://fantasy.formula1.com/static-assets/build/static/js/main.e05649f5.js)
lee `userTeam`, `teamno`, `playerid` y cada `id` de esa colección. El calendario
público consultado devuelve fase 1 para el GP 16 completado y la jornada 17
actual, de modo que no se cambió la selección de fase por una hipótesis.

Las pruebas nuevas reprodujeron el fallo antes de corregirlo. La prueba
JavaScript admite el formato anidado para cuatro managers con alineaciones
distintas; la prueba Dart verifica selección de equipo, siete activos,
capitán x2 y GP de procedencia. Se añade una mutación que rompe deliberadamente
la lectura del formato anidado y debe ser detectada por la suite.

Los errores del puente WebView ahora se registran en el diagnóstico local si
está habilitado. Se guarda únicamente la etapa y contadores de cobertura por
GP (solicitud fallida, roster vacío o parcial). No se conserva el mensaje bruto,
la sesión, tokens, identificadores de liga o managers, ni los jugadores. Las
pruebas comprueban tanto el registro como la ausencia de esos datos privados.

Validación: 27 comprobaciones JavaScript de captura más la suite de siete
mutaciones; 21 pruebas Flutter de alineación, diagnóstico y widgets de liga.
Todas pasan. La validación autenticada en el teléfono sigue pendiente; el
payload real de esa cuenta no está disponible en este entorno.

APK entregada: `dist/GP-Fantasy-Advisor-1.5.5.apk`, versionCode 38. Firma
verificada e idéntica a la 1.5.4; hash de la copia idéntico al de la compilación.
Se comprobó dentro de `lib/arm64-v8a/libapp.so` la presencia del lector nuevo
`addPick` y del marcador `f1-capture`, además de la versión del manifiesto.
El análisis completo de Flutter termina sin incidencias.
