# Captura de liga — 1.5.4

El mensaje «No se pudo verificar la liga» agrupaba fallos de clasificación,
tamaño y alineaciones. La captura 1.5.3 exigía alineaciones completas, pero
cuando un feed respondía correctamente sin GUID de usuario solo buscaba
esos GUID en los feeds históricos. No consultaba el servicio de miembros.

Ahora se consulta una vez el servicio autenticado de miembros si faltan GUID
de rivales, y se resuelven por una coincidencia única de identidad y número
de equipo. Nunca se envían identificadores de equipo o sociales como GUID.
También se utiliza ese servicio si el feed devuelve HTTP 200 sin filas
reconocibles. Se mantienen el límite de 20 equipos y la conservación de la
captura anterior si falta cobertura. La pantalla muestra la causa concreta.

## Historial comprobado en Git

| Versión | Commit | Captura |
| --- | --- | --- |
| 1.3.0+15 | 977bbe4 | Flujo anterior |
| 1.3.1+16 | 41dc490 | Flujo anterior |
| 1.3.2+17 | d9d02ad | Flujo anterior |
| 1.4.3+31 | cba52ac | Última versión anterior al guard de tamaño |
| 1.4.4+32 | 064f481 | Introduce verificación estricta de tamaño |
| 1.5.3+36 | 9d8e701 | Introduce rechazo por cobertura incompleta |

Esto identifica cambios en el código, no confirma funcionamiento de una
APK con la sesión real del teléfono. La imagen aportada no permite distinguir
qué comprobación falló porque ambas mostraban el mismo mensaje.

La prueba JavaScript ejecuta el script de captura real con respuestas
controladas: GUID ausente en feeds y presente en miembros, coincidencias
ambiguas, número de equipo distinto, feed malformado y liga sobredimensionada.
La captura autenticada del teléfono sigue pendiente de comprobación.

Validación local: las 25 pruebas del script de captura pasan y el analizador
Dart no encuentra problemas en el archivo modificado. Flutter no pudo ejecutar
su análisis ni generar una APK porque el SDK está fuera de las carpetas con
permiso de escritura y no puede abrir su archivo de bloqueo.

Entrega posterior: con ejecución autorizada sobre las cachés del SDK se generó
`dist/GP-Fantasy-Advisor-1.5.4.apk` (versionCode 37). Pasaron el análisis Flutter
completo, 25 pruebas Flutter de importación y liga y las suites JavaScript
reforzadas (26 comprobaciones y la suite de seis mutaciones). La firma SHA-256
del certificado coincide con la APK 1.5.3 y el hash de la copia de `dist` coincide
con el de la compilación. La instalación y la captura autenticada en el teléfono
continúan pendientes.
