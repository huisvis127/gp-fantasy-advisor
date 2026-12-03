# Lista de subida de Polewise car

## Subida 1.6.7 (46), r4 — 4 de noviembre de 2026

Revisión de entrenamientos, captura de ligas, sustituciones, preferencias
nativas, resultados paginados y puntuaciones. Pasan 260 pruebas Flutter,
31 Node y dos comprobaciones contra las fuentes públicas reales; análisis
estático sin incidencias. La última corrección se verifica de captura a pantalla
con cuatro equipos sintéticos. La prueba posterior en el Pixel 7 confirma
cuatro alineaciones y cuatro totales con la cuenta real en la variante QA,
además de FP1/FP2/FP3. Falta validar la distribución desde Play.
**Subida y guardada como borrador en Prueba cerrada — Alpha.** Console reconoce
46 (1.6.7), con ReTrace y símbolos nativos adjuntos, y confirma «Cambios
guardados». Se conservan notas en español e inglés. No se ha enviado a revisión
ni distribuido la 46; la 45 sigue disponible para testers. La comprobación se
completó en el navegador integrado. Véanse [la subida y evidencia](SUBIDA-1.6.7-2026-11-04.md)
y [la validación de la entrega](VALIDACION-LOCAL-1.6.7.md).

## Envío 1.6.6 (45) — 31 de octubre de 2026

La versión 1.6.6 (45), con correcciones de liga y FP3, rangos y zoom en gráficas, horarios y reorganización del GP, se ha subido y enviado a revisión para prueba cerrada Alpha. Play Console muestra «Cambios en revisión» y comprobaciones rápidas en curso; todavía no confirma aprobación ni distribución. Publicación gestionada desactivada. El AAB firmado pasó la verificación de firma y 15 bibliotecas ELF; SHA-256 `33335F356432F5D0A7CB713E7F7C9054BC820D5A306971F121681EA3F7214280`. Falta validación con cuenta real en Android. Producción requiere cumplir los requisitos de testers de la cuenta.

## Cambios locales posteriores — 31 de octubre de 2026

El diagnóstico de FP3 y liga ha producido correcciones locales que **no están incluidas en el AAB 1.6.5 (44)** ya guardado en Console. No tratar esa entrega como la solución para el FP3. Ver [diagnóstico de liga y FP3](../reports/diagnostico-liga-fp3-2026-10-31.md).

## Estado vigente — 30 de octubre de 2026

Play Console muestra la versión **1.6.4 (43)** disponible en prueba cerrada Alpha desde el 21 de octubre. La **1.6.5 (44)**, con la corrección de captura parcial de la liga, está subida y guardada en el resumen de publicación, pero **aún no se ha enviado a revisión ni distribuido**. Las comprobaciones rápidas estaban en curso. Producción está inactiva: Console indica 2 testers inscritos y exige al menos 12 durante 14 días para solicitar acceso. Detalle: [Validación 1.6.5](VALIDACION-LOCAL-1.6.5.md).

## Estado vigente — 21 de octubre de 2026

La actualización **1.6.4 (43)** con ligas de hasta **30 equipos** está **subida y guardada en prueba cerrada Alpha**, pendiente de enviar a revisión. Console ha aceptado el paquete y muestra un cambio aún no enviado; comprobaciones rápidas en curso. Pruebas: 223 Flutter y 28 Node correctas, análisis sin incidencias. Prueba real de móvil pendiente (conexión sin autorizar).

Los artefactos, hashes y estado detallado están en [Validación 1.6.4](VALIDACION-LOCAL-1.6.4.md). El siguiente bloque conserva la preparación histórica de 1.6.3; sus pendientes no describen el estado actual de la consola.

## Antecedentes de 1.6.3

Revisión: 13 de octubre de 2026. **Todavía no está lista para enviar a revisión ni publicar.** Los materiales locales están preparados; los requisitos de cuenta y las pruebas de la distribución real siguen pendientes. La app y la ficha están creadas en Play Console; la ficha está lista para enviar a revisión, sin enviar ni publicar.

| Requisito | Estado | Evidencia o siguiente paso |
|---|---|---|
| Nombre | Creado en Console | Polewise car; app ID `4975060258662145088` |
| Paquete permanente de Android | Declarado al crear y disponible | `com.polewisecar.fantasy`; AAB 1.6.3+42 subido al borrador de Alpha |
| Versión | Preparada | `1.6.3+42` |
| Android y bibliotecas nativas | APK comprobado | API objetivo 36, mínimo 26; 15 bibliotecas ELF alineadas a 16 KB; ZIP verificado |
| Instalador local | Preparado | `dist/Polewise-car-1.6.3.apk`; firma de desarrollo, no subir este APK a Play |
| Clave privada de subida | Creada | `android/upload-keystore.jks` y `android/key.properties`; guardar copia privada segura fuera del equipo |
| Certificado público de subida | Exportado y comprobado | `dist/play-upload-certificate.pem`; no contiene clave privada; clave/alias accesibles |
| AAB firmado para la tienda | Verificado localmente | `dist/Polewise-car-1.6.3.aab`, versión 1.6.3+42; SHA-256 `12BB9877AF048650DD280EC36071FCE6F393FFBCBF239818A92BF6812ED3F60A` |
| Firma, estructura y bibliotecas del AAB | Verificado localmente | Firma JAR coincide con el certificado de subida; 15 ELF alineados a 16 KB; bundletool 1.18.3 valida el AAB |
| Firebase | Proyecto, Analytics, app y JSON verificados | Proyecto `polewise-car` administrado con `lpa198401@gmail.com`; Analytics habilitado; cliente `com.polewisecar.fantasy`. `processReleaseGoogleServices` generó valores del proyecto esperado |
| Instalador local con Firebase | Verificado localmente | `dist/Polewise-car-1.6.3-Firebase.apk`; SHA-256 `930E3FE11A4D6FF29DFBEB1E31ED712367736854FB0BC3B9604732982568F41F`; proyecto compilado `polewise-car`, firma Debug compartida con versiones locales previas |
| Estadísticas e informes de fallos | Código preparado, prueba real pendiente | Activaciones independientes; apagadas por defecto. Comprobar llegada y retirada del consentimiento en Firebase |
| Política dentro de la app | Preparada | `assets/privacy.txt`, accesible sin conexión |
| Política en web pública | Publicada y guardada en Console | https://polewise-car.web.app/; ayuda y borrado también publicados y comprobados |
| Nombre del desarrollador y contacto | Facilitados por el titular | Luis priet arenal; mayorprietoarenal@gmail.com |
| Nombre y textos de ficha | Español e inglés guardados en Console | `entrega/ficha-es-ES.txt`, `ficha-en-US.txt`; límites 30/80/4000 verificados; vista previa `ficha-preview.html` |
| Icono de tienda | Subido y guardado | C de Polewise car, estilo de la propuesta M v2 de Moto; 512 × 512 PNG RGB |
| Gráfico destacado | Subido y guardado | 1024 × 500 PNG RGB, marca Polewise car |
| Cuatro capturas | Subidas y guardadas en la ficha | PNG RGB válidos en tamaño; contienen datos de ejemplo de la interfaz. Revisar contra el AAB instalado antes de subir |
| Revisión visual de ficha | Vista previa local preparada | HTML autónomo con icono, gráfico, capturas de ejemplo y selector de idioma; pendiente de guardar en Console |
| Notas de versión | Preparadas | `entrega/novedades-es-ES.txt` |
| Seguridad de datos | Guardado en Console | Siete tipos de datos opcionales; ver entrega/formularios-console.md |
| Acceso de Google a funciones con sesión | Console confirma completado | El titular introdujo la cuenta directamente; comprobación real en dispositivo pendiente |
| Anuncios y compras | Declaración de anuncios guardada | Sin anuncios; no hay compras integradas |
| Categoría, precio, países, edad y clasificación IARC | Deportes, gratuito, 13+ e IARC completados | PEGI 3; países de Alpha pendientes |
| Identidad del desarrollador y estado de cuenta | No comprobado | Completar lo que requiera Play Console; el correo no prueba que la cuenta esté verificada |
| Privacidad, licencias y condiciones de terceros | Revisión pendiente | Revisar el uso permitido de Formula1.com, Jolpica/OpenF1, nombres e imágenes |
| Prueba interna y reporte previo al lanzamiento | Pendiente | Instalar la versión distribuida por Play, comprobar todos los flujos y resolver incidencias |
| Prueba cerrada y acceso a producción | Depende de la cuenta | Si es personal y posterior al 13/11/2023: mínimo 12 participantes durante 14 días continuados, y solicitar acceso |
| Envío a revisión y publicación | Pendiente | Solo tras cerrar los puntos anteriores; aprobación final de Google |

Última pasada de lógica e interfaz: **212 pruebas Flutter correctas** y **análisis sin incidencias**, antes del cambio de icono; no se repitieron para los cambios de configuración nativa. El AAB y el APK con Firebase pasaron las comprobaciones binarias indicadas arriba. No se han hecho pruebas en dispositivo ni se ha comprobado recepción real de eventos en Firebase.

La evidencia y sus límites están en [VALIDACION-LOCAL-1.6.3.md](VALIDACION-LOCAL-1.6.3.md). La cuenta de Firebase es `lpa198401@gmail.com`; el contacto público del desarrollador sigue siendo `mayorprietoarenal@gmail.com`.

Material agrupado en `dist/Google-Play-Polewise-car-1.6.3/` y ZIP equivalente con `tools/prepare-play-package.ps1`. El ZIP de Play incluye el AAB verificado, certificado público, textos e imágenes; excluye el JSON privado/configuración local y las claves privadas, así como los APK locales. El ZIP contiene materiales; no se sube a Play como aplicación.

## Orden de trabajo

1. Las comprobaciones locales del AAB y del APK con Firebase están completas. El APK `dist/Polewise-car-1.6.3.apk` existente no contiene Firebase; el instalador local Firebase es el archivo separado `dist/Polewise-car-1.6.3-Firebase.apk`.
2. Hosting publicado con autorización del titular: privacidad, ayuda y borrado comprobados. Política guardada en Console.
3. Probar el APK en dispositivo y en Firebase: instalación limpia sin eventos antes del consentimiento, activación/revocación independiente de Analytics y Crashlytics. No se ha verificado recepción de eventos.
4. Revisar en Play Console la compatibilidad de 16 KB y APKs generados, completar ficha y formularios, luego distribuir en prueba interna y registrar resultados.
5. Completar contenido, Data safety y acceso del revisor usando la cuenta de prueba; realizar prueba cerrada si la cuenta la exige.
6. Enviar a revisión y publicar cuando Console y las pruebas indiquen que está preparada.

Firebase no es un requisito general de Google Play: es el servicio de estadísticas elegido para esta app, y este proyecto bloquea deliberadamente su AAB de publicación mientras no esté configurado.

La APK nueva usa otra identidad Android que GP Fantasy Advisor: puede coexistir con la anterior y no migra su sesión/datos. La firma de Play también será distinta de la firma de desarrollo de la APK local.

## Referencias verificadas

- [Crear y configurar una app, paquete permanente, AAB y firma](https://support.google.com/googleplay/android-developer/answer/9859152).
- [Gráficos y capturas](https://support.google.com/googleplay/android-developer/answer/9866151).
- [Privacidad y datos de usuario](https://support.google.com/googleplay/android-developer/answer/10144311).
- [Preparar el acceso del revisor](https://support.google.com/googleplay/android-developer/answer/9859455).
- [Pruebas de cuentas personales nuevas](https://support.google.com/googleplay/android-developer/answer/14151465).
- [Compatibilidad de 16 KB](https://developer.android.com/guide/practices/page-sizes).

La subida y sus límites del 12 de octubre están en `entrega/SUBIDA-CONSOLE-2026-10-12.md`. Console confirmó la ficha guardada y lista para enviar a revisión; no se ha realizado el envío.

Estado de formularios del 13 de octubre: ver entrega/CONTENIDO-CONSOLE-2026-10-13.md. Todos los formularios de contenido y la declaración de ID de publicidad están guardados. AAB 1.6.3+42 subido al borrador de Alpha; faltan países y testers, pruebas reales y envío.
