# Alineaciones y colores — 1.5.3

## Problema observado

El resumen no aplicaba los colores guardados para los equipos Fantasy. La captura podía descargar la clasificación sin reconocer todos los identificadores necesarios para recuperar las alineaciones. Mi liga consultaba únicamente el GP actual, aunque el GP anterior tuviera una alineación capturada, y la actualización pasaba de nuevo por la pantalla de conexión.

## Comportamiento corregido

- El resumen, Mi liga, las gráficas y el medallero resuelven el color por liga e identidad estable del equipo. Se reconocen los alias antiguos y se respeta primero la elección guardada para la identidad canónica.
- Se admiten los formatos oficiales de miembros y clasificación: `teamid`, `teamno`, `socialId`, `userTeamNo` y nombres asociados a varios equipos. Se mantienen separados los distintos equipos de un mismo mánager.
- El identificador del equipo se conserva para asociar sus datos y colores. La petición de alineación utiliza el GUID del usuario, tal como hace la pantalla oficial de ligas; no se envía el identificador del equipo ni el de la cuenta social como si fueran un GUID. Un alias solo se resuelve con una coincidencia oficial única de equipo y número.
- Los tipos privados numéricos y los nombres de liga privada clásica se reconocen tanto al capturar como al mostrar los datos.
- La captura prioriza las alineaciones del último GP completado, limita las solicitudes simultáneas y cuenta las alineaciones completas recibidas. Una captura sin alineaciones reconocibles no sustituye silenciosamente los datos anteriores.
- Mi liga puede mostrar la alineación del último GP completado cuando la siguiente no está disponible. El GP de procedencia aparece en el detalle; sus puntos nunca se toman del GP siguiente.
- Una alineación solo se considera disponible cuando sus cinco pilotos y dos constructores están identificados en el catálogo. No se sustituye un rival por el equipo propio.
- Actualizar abre directamente la web oficial conservando su sesión, pasa el identificador de la liga seleccionada y vuelve a consultar la captura y los puntos al regresar.
- Mi liga indica cuántas alineaciones llegaron para cada GP. Los datos que la web aún no publica permanecen pendientes.
- NoNegative utiliza los puntos oficiales específicos del chip para pilotos y constructores del mismo GP; el capitán se multiplica una sola vez. Con cambios de Final Fix cuyo reparto por sesiones aún no puede verificarse, la alineación y el total oficial se muestran, pero los puntos individuales afectados permanecen pendientes.

## Evidencia y límites

Se han contrastado el calendario, los identificadores de activos y los puntos con los feeds públicos oficiales. También se revisó el código público del frontend oficial para los formatos de miembros, tipos de liga y rutas de consulta.

El código oficial [de equipos](https://fantasy.formula1.com/static-assets/build/static/js/teams.9bb017d3.chunk.js) y [de ligas](https://fantasy.formula1.com/static-assets/build/static/js/leagues.d3a70c2e.chunk.js) confirma que `opponentGuid` procede de `user_guid`. El [código principal](https://fantasy.formula1.com/static-assets/build/static/js/main.e05649f5.js) confirma el selector de puntos NoNegative. Fuentes públicas consultadas el 5 de octubre de 2026; estos nombres de archivo corresponden al build consultado y pueden cambiar.

Las pruebas usan respuestas controladas basadas en esos formatos; verifican identidad, cobertura, separación de equipos, GP de procedencia y capitán x2. Las capturas de la galería usan datos de demostración y no representan una descarga de la cuenta del cliente.

La sesión del teléfono no está disponible en el navegador de Codex y no hay un teléfono conectado para una prueba física. La interacción con la web oficial quedó bloqueada por un fallo de la revisión automática por límite de uso. Por tanto, la captura completa de la cuenta real sigue pendiente y no se declara validada.

Las reglas deportivas, el presupuesto, las transferencias y los chips de F1 Fantasy se mantienen. Esta corrección no modifica la app MotoGP.
