# Auditoría de pruebas de captura

## Deficiencias encontradas

La suite anterior ejecutaba el JavaScript real de captura, pero las respuestas
simuladas de alineaciones devolvían el mismo equipo completo para cualquier
usuario, número, GP o fase. Una consulta incorrecta podía parecer exitosa.
Las peticiones no reconocidas lanzaban excepciones que el código de captura
podía absorber como errores de red, sin que el harness las señalase.

La prueba de siete activos contaba los IDs de su propio generador de ejemplo,
en lugar de inspeccionar el resultado capturado. La prueba denominada rechazo
de callbacks antiguos buscaba una expresión en el código Dart, sin ejecutar
el puente. Las pruebas de widgets cargan snapshots preparados; no comprueban
el recorrido completo desde el WebView hasta almacenamiento y pantalla.

## Cambios y evidencia

- El harness distingue una respuesta HTTP fallida esperada de una ruta API
  inesperada. Esta última falla la prueba incluso si producción absorbe el error.
- Un escenario sintético de cuatro equipos solo admite rutas exactas por GUID,
  número, GP y fase. Los equipos tienen activos diferentes. El GP actual oculta
  tres alineaciones y el anterior contiene las cuatro. Se comprueban los datos
  recibidos por equipo y su GP, además de los contadores de cobertura.
- El test de siete activos inspecciona el roster recibido en el snapshot.
- El test por búsqueda de texto se etiqueta expresamente como estructural.
- Una segunda suite introduce seis regresiones en copias temporales del código:
  omitir recuperación de GUID, enviar la identidad equivocada, ignorar número
  de equipo, admitir activos duplicados, usar la fase del GP actual para el
  anterior y aceptar cobertura incompleta. Las seis hacen fallar la suite.
- La suite de mutaciones exige que el código sin cambios pase y que los tests
  se ejecuten realmente. Elimina `NODE_TEST_CONTEXT` heredado al lanzar Node,
  porque podía provocar una salida exitosa sin ejecutar la suite anidada.
- Se ejecutó la suite reforzada contra el código 1.5.3 de `9d8e701`: fallan
  cuatro pruebas, incluida la liga de cuatro equipos y la recuperación de GUID
  desde miembros. Con el código corregido pasan las 26 pruebas de captura y
  la prueba de mutaciones. Esta comparación no modifica los archivos de trabajo.
- Ambas suites se incluyen en CI.

Comando de comprobación:

```powershell
node --test test/data/capture_league_limit_test.cjs test/data/capture_mutation_test.cjs
```

## Límites y criterio de validación real

El escenario es sintético y no contiene respuestas descargadas de la cuenta
del usuario. La imagen aportada muestra el fallo visible, pero no el payload
de la API ni su causa exacta. Estas pruebas demuestran recuperación y asociación
con los formatos simulados; no prueban que el servicio real publique esos datos.

Continúa pendiente ejecutar la APK en un teléfono con sesión real: capturar la
liga de cuatro equipos, regresar a Mi liga, comprobar manager, cinco pilotos,
dos constructores y GP de procedencia, y confirmar que los datos siguen tras
reiniciar la app. También hay que verificar en ejecución que una captura fallida
conserva la anterior y muestra el motivo, y que un callback obsoleto no la altera.
Si falla, se necesita conservar un ejemplo anonimizado de la estructura recibida
(sin tokens, cookies ni identificadores personales) para añadirlo a las pruebas.

Hasta completar ese recorrido, el estado correcto es «pruebas automatizadas
de captura verificadas; integración autenticada en teléfono pendiente», no
«captura real validada».
