# Corrección del Resumen y la captura — 1.5.2

La comparación de las capturas instaladas de MotoGP y F1 mostró una deficiencia real en 1.5.1: aplicar la tipografía y los colores no reprodujo la jerarquía de MotoGP. El bloque de F1 concentraba mensajes de diagnóstico, mostraba puntos pequeños y mezclaba el título del último GP oficial con una jornada privada distinta.

## Resumen

- Tabla editorial sin caja exterior: puesto, nombre y puntos de jornada grandes; tu equipo resaltado. La posición y los puntos de temporada se muestran debajo solo cuando constan en la captura.
- El título corresponde a la jornada de la liga, sin sustituirla por el último GP del calendario público.
- Los nombres percent-encoded de liga se decodifican. Un signo `+` literal se conserva.
- Destacados emparejados con nombre completo, dorsal del registro común, color de la escudería, puntos de Fantasy y número de equipos con detalle puntuado. Se respetan multiplicadores F1.
- Recomendaciones con nombre completo y cifras previstas grandes. El consejo x2 muestra su previsión multiplicada por dos.
- Estado normal de actualización reducido a una línea. Los avisos de exclusión solo aparecen si la clasificación publica una exclusión.
- Si faltan alineaciones, el botón para actualizar la liga abre el acceso oficial.

## Captura e importación

El servicio de importación ya aceptaba una captura guardada sin token legible, pero Mi equipo comprobaba exclusivamente la existencia de un token antes de llamarlo. Esa condición impedía importar capturas del WebView cuando la cookie de autenticación no era accesible a JavaScript. Ahora acepta cualquiera de los dos formatos de sesión disponibles.

La captura muestra sus fases y deshabilita el botón mientras trabaja. Cada petición y la operación total tienen límite de espera. Una respuesta tardía de una operación cancelada no reemplaza la captura vigente. Los fallos no cierran la pantalla como si hubiese habido éxito.

La captura mantiene el detalle de la jornada actual para Liga y guarda separadamente las alineaciones de la última carrera terminada. Inicio solo usa detalles que coincidan exactamente con esa jornada. Una carrera bloqueada para fichajes pero todavía en curso no cuenta como completada si el feed aporta un estado explícito.

El máximo de 20 equipos y la captura de una única liga seleccionada se conservan. La importación del equipo personal respeta cinco pilotos, dos constructores, banco y capitán F1.

## Evidencia y límites

Se revisaron capturas de widgets a 360 px en claro y oscuro y con texto ampliado a 1,3×, incluyendo nombres largos y datos ausentes. Los fixtures visuales son sintéticos; no representan una cuenta real. Hay pruebas del script de captura ejecutado en un entorno JavaScript, de importación sin token y de coincidencia de jornada.

Los endpoints y campos se contrastaron con el [calendario público oficial](https://fantasy.formula1.com/feeds/v2/schedule/raceday_en.json) y el código público de la web oficial consultado el 5 de octubre de 2026. Esa comprobación no sustituye una captura autenticada en un teléfono Android. No se han solicitado ni utilizado credenciales del cliente.
