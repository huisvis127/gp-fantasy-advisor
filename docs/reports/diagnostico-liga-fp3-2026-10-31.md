# Diagnóstico de liga y FP3 — 31 de octubre de 2026

## Evidencia

- El usuario ve «no se puede cargar tu liga» y un HTTP 404 de OpenF1 en `/v1/laps` para FP3.
- A las 19:55 UTC, OpenF1 identificaba el FP3 de México como sesión 11399. Sus vueltas devolvían HTTP 404; FP1 y FP2 sí devolvían datos. El servicio `session_result` devolvía los resultados de FP3, con 77,600 y 77,601 segundos para los dos primeros, coincidentes con el resultado publicado por F1. El ritmo de tandas no se puede derivar de esos resultados.
- La consulta antigua `https://fantasy.formula1.com/2026/league_entrants` devuelve HTTP 200 con HTML de la web, no JSON de ligas. La pantalla la usaba cuando había token pero no existía una captura de ligas, por lo que podía mostrar un error de carga.
- La app no repetía automáticamente la consulta de sesiones durante el fin de semana. Un resultado vacío o parcial podía mantenerse hasta actualizar manualmente o reiniciar.
- No hay acceso a la sesión real del usuario ni prueba de extremo a extremo en su Android. No se ha establecido que la ruta antigua sea la única causa del fallo de su liga.

## Cambios locales

- Si faltan vueltas, consulta el resultado de la sesión y usa únicamente la mejor vuelta disponible; avisa de que falta el ritmo de tandas. Vuelve a consultar durante el fin de semana cada cinco minutos, sin caché permanente de respuestas vacías.
- Cuando hay token pero no hay captura de ligas, ofrece abrir F1 Fantasy y capturar, en lugar de consultar el endpoint obsoleto. También evita un fallo cuando una liga no tiene identificador y conserva el tamaño ya capturado al recibir una clasificación actual.
- Pruebas con respuestas simuladas de FP3 parcial, reintento, token sin captura y liga sin identificador, además de las pruebas existentes. La validación del servicio real no sustituye una prueba con la cuenta privada.

Estos cambios son posteriores al AAB 1.6.5 (44) guardado en Play. No forman parte de ese paquete y no se han subido ni distribuido. Antes de una entrega hay que compilar una nueva versión, verificarla y probar la captura con una cuenta real.

Fuentes: [resultados FP3 de F1](https://www.formula1.com/en/latest/article/fp3-norris-pips-antonelli-and-leclerc-to-top-spot-in-final-practice-for-mexico-city-gp.1s5lDqpwmCBl5aqSGq4Ffn), [documentación de resultados de sesión de OpenF1](https://openf1.org/docs/).
