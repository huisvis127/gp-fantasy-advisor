# Pruebas de la distribución de Play

No son pruebas completadas. Registrar fecha, dispositivo, versión distribuida por Play, resultado e incidencia en cada fila. Las pruebas automatizadas locales no demuestran acceso real a Formula1.com ni recepción de Firebase.

| Caso | Resultado pendiente |
|---|---|
| Instalar AAB mediante pista interna; verificar nombre, paquete y versión | |
| Iniciar en dispositivo Android 8 compatible y Android 16; revisar reporte de Play/16 KB | |
| Abrir todas las pestañas en claro/oscuro, cambiar idioma y reiniciar | |
| Consultar campeonatos de pilotos y constructores | |
| Expandir GP por nombre/fecha y consultar horario local y detalles | |
| Consultar otro GP y volver al activo | |
| Conectar cuenta de prueba, capturar liga y comprobar equipos/puntos reales | |
| Captura incompleta o sin conexión: preservar datos y explicar fallo | |
| Revisar puntos del último GP y corte a dos días de la clasificación principal | |
| Crear equipo manual, ejecutar equipo ideal, guardar historial y reiniciar | |
| Recibir recordatorio con permiso; denegar notificaciones sin bloquear la app | |
| Instalación limpia: confirmar Analytics y Crashlytics apagados por defecto y que no aparece ningún evento en Firebase antes de consentir | |
| Activar Analytics: comprobar pantallas/acciones de prueba en Google; retirar consentimiento y confirmar que cesa la recepción | |
| Activar Crashlytics: comprobar fallo controlado en compilación de prueba; retirar consentimiento y confirmar que se eliminan los informes pendientes | |
| Cerrar sesión: comprobar borrado de token/copia de sesión y limpieza del navegador | |
| Reiniciar sin red: política y datos locales accesibles, mensajes de fuentes no disponibles | |
| Actualizar desde una versión previa distribuida por Play con mismo paquete/firma | |
| Revisar y resolver reporte previo al lanzamiento de Google | |

Para la prueba de fallos usar una compilación de prueba controlada: no añadir un botón de caída a la versión pública. El cambio de paquete hace que la APK antigua GP Fantasy Advisor no sirva como prueba de actualización de Polewise car.

Si Console exige prueba cerrada, registrar feedback real y mantener al menos 12 participantes inscritos durante los 14 días continuados exigidos; no inventar resultados ni afirmar que la instalación local satisface ese requisito.
