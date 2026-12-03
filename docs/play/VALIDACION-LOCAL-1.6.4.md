# Actualización 1.6.4 (43) — ligas de 30 equipos

Fecha: 21 de octubre de 2026. Paquete: `com.polewisecar.fantasy`.
Canal: prueba cerrada Alpha (`4699072379050975895`).

## Cambio

Se amplía de 20 a 30 el máximo de equipos por liga. Se actualizan el control de acceso, la captura de clasificación/historial/alineaciones, los límites de expansión de equipos de cada mánager y los mensajes de interfaz. Las ligas con más de 30 equipos siguen bloqueadas antes de descargar su historial o alineaciones.

## Verificación

- 31 pruebas Flutter específicas correctas: acceso, visualización, datos del inicio y bloqueo de interfaz.
- 28 pruebas Node correctas, incluidas regresiones deliberadas de la captura. La prueba de frontera confirma que se conservan las alineaciones de los 30 equipos, y los casos de 31/32 se bloquean.
- Batería completa: 223 pruebas Flutter correctas. Registro local: `.local/tests-1.6.4.log`.
- Análisis estático Flutter sin incidencias.
- Prueba real en móvil pendiente: la conexión ADB disponible aparece sin autorizar. No se ha validado login, captura real ni recepción de eventos en esta versión.

## Estado de la entrega

Play Console ha aceptado el AAB 43 (1.6.4), con API mínimo 26 y objetivo 36, tres ABIs y los archivos ReTrace/símbolos adjuntos reconocidos. La revisión de entrega indicó «Ya se puede publicar», sin errores ni advertencias visibles. Se guardó la entrega 2 de Alpha y Console confirmó «Tu cambio se ha guardado».

Estado final: **subido y guardado; pendiente de enviar a revisión**. El Resumen de publicación muestra 1 cambio aún no enviado: Alpha 1.6.4 (43). Comprobaciones rápidas en curso, hasta 14 minutos en el momento de la comprobación. Publicación gestionada desactivada. No se pulsó «Enviar 1 cambio a revisión», ya que el encargo fue subir la actualización; no se afirma distribución de esta versión. La versión anterior 1.6.3 (42) constaba publicada el 13 de octubre.

Consola: https://play.google.com/console/u/0/developers/7120131941271076278/app/4975060258662145088/publishing

## Artefactos y validación binaria

Carpeta de entrega: `dist/Polewise-car-1.6.4-v43/`.

- AAB exacto subido: `Polewise-car-1.6.4-v43.aab`, 70.129.874 bytes. SHA-256: `3C0CC4530D11A741447F39D74AC45C9D08572E1288C01FDA69BBB7F72CA183D1`.
- Certificado de subida SHA-256: `D6705F3AD0B67AAD43C8A19A703F62BFAEF125724E79E105E462BD95AB23C309`, coincide con el de la entrega anterior. Firma JAR íntegra y sin entradas sin firmar.
- Bundletool oficial 1.18.3 valida la estructura. Manifiesto extraído en `manifest.xml`: paquete/versión correctos, backup desactivado, sin permisos AD_ID/AdServices y recogida Analytics/Crashlytics apagada por defecto.
- 15 bibliotecas ELF verificadas con alineación de 16 KB.
- APK universal derivada del mismo AAB: `Polewise-car-1.6.4-v43-debug.apk`. SHA-256: `64250C5E1F121D1F42C58EF748F593672A9D981141B52149D4637A219D0B2958`. Firma Debug verificada, certificado habitual de pruebas locales. Pasa ZIP 16 KB y las 15 comprobaciones ELF. Es un instalador local; la entrega a Play es el AAB firmado con la clave de subida.
- `mapping.txt` corresponde a esta compilación. No se reutiliza el ZIP local de símbolos del 7 de octubre; Console reconoce los adjuntos del AAB nuevo.
- Evidencia: `play-console-guardado.jpg`. Inventario: `archivos.json`.
- Se conservan las imágenes de la ficha anterior; no se atribuyen nuevas capturas de dispositivo a esta versión. No hay prueba real en móvil disponible.

Referencias de requisitos consultadas: https://developer.android.com/google/play/requirements/target-sdk y https://developer.android.com/guide/practices/page-sizes.

