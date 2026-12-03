# Configurar las estadísticas de Google

La app usa Firebase Analytics y Crashlytics. No necesita un servidor del desarrollador.

Revisión: 13 de octubre de 2026.

## Proyecto y cuenta de Firebase

1. El titular inició sesión con `lpa198401@gmail.com`, creó el proyecto `polewise-car` y aceptó personalmente los términos. La cuenta usada para administrar Firebase no es el contacto público del desarrollador: ese contacto sigue siendo `mayorprietoarenal@gmail.com`. Firebase CLI 15.32.1 está autenticada; el estado de autenticación se conserva en `.local/firebase-auth-polewise-car`, una ruta privada excluida del repositorio. No leer, copiar ni publicar sus credenciales.
2. La consola confirma **Google Analytics habilitado**. La app Android **Polewise car** está registrada con el paquete exacto `com.polewisecar.fantasy`.
3. El JSON oficial ya está guardado en `android/app/google-services.json`. La configuración generada por `processReleaseGoogleServices` confirma el proyecto `polewise-car` y el paquete indicado. El archivo está excluido de Git; no inventes IDs ni edites a mano la configuración.
4. Gradle fija explícitamente las tareas Google Services al JSON validado. Se conserva `android/app/src/google-services.json` (configuración antigua de `Priare.app`), pero no puede prevalecer sobre el archivo oficial seleccionado.
5. El AAB `dist/Polewise-car-1.6.3.aab` y el instalador de prueba `dist/Polewise-car-1.6.3-Firebase.apk` están compilados. El AAB pasó la validación oficial bundletool 1.18.3, la comprobación de firma con el certificado de subida y la revisión ELF de 16 KB para 15 bibliotecas; SHA-256: `12BB9877AF048650DD280EC36071FCE6F393FFBCBF239818A92BF6812ED3F60A`. El APK Firebase contiene el proyecto `polewise-car`; SHA-256: `930E3FE11A4D6FF29DFBEB1E31ED712367736854FB0BC3B9604732982568F41F`. La recepción real de eventos y el comportamiento de consentimiento aún no se han verificado en un dispositivo. Cuando se pruebe, usar una instalación limpia, comprobar primero que no llegan eventos con ambas opciones apagadas, activar Analytics y los informes de fallos por separado, comprobar eventos de prueba y retirar cada consentimiento para confirmar que cesa la recopilación.

## Qué se puede consultar

- Analytics: pantallas abiertas, usuarios activos y participación; funciones como abrir los detalles del GP, cambiar entre pilotos/constructores y resultado de una captura. Las subpantallas de Fantasy se identifican por nombres fijos.
- Crashlytics: fallos técnicos agrupados. Los errores enviados por la capa Dart llevan categorías fijas, sin el mensaje original ni la traza original. El SDK nativo puede añadir trazas y datos técnicos según su documentación.
- Las pantallas que no se usan se comparan con el catálogo de pantallas documentado en `UsageTelemetry`; que una pantalla no tenga eventos no significa por sí solo que todos los usuarios la hayan rechazado. Solo se mide a las instalaciones que aceptan compartir estadísticas.

No se establecen identificadores de usuario personalizados ni campos de managers, equipos, ligas, contraseñas o tokens. Analytics utiliza un identificador de instalación y Google procesa datos técnicos: no debe describirse como información totalmente anónima. La colección publicitaria y el permiso AD_ID están desactivados.

## Hosting y publicación

El sitio de Firebase Hosting se desplegó con Firebase CLI 15.32.1 al proyecto `polewise-car`. La política pública está en https://polewise-car.web.app/; también se desplegaron y comprobaron https://polewise-car.web.app/ayuda.html y https://polewise-car.web.app/borrar-datos.html. La URL raíz de la política ya está guardada en Play Console. No se ha enviado la app a revisión. El encabezado del APK Firebase coincide con `Polewise car`.

El AAB verificado está en `dist/Polewise-car-1.6.3.aab`; para recrearlo, usa `tools/build-play-release.ps1`, que exige una configuración correcta de Firebase y una clave privada de subida. El APK `dist/Polewise-car-1.6.3-Firebase.apk` es solo para pruebas locales y no se sube a Play. `dist/Polewise-car-1.6.3.apk` es una APK anterior sin Firebase.

## Consentimiento y Data safety

Analytics y Crashlytics están configurados para empezar desactivados y requieren consentimientos separados. Analytics puede transmitir interacciones con la app, un identificador de instalación y ubicación aproximada derivada de IP cuando se habilita. Crashlytics puede transmitir registros de fallos, diagnósticos e identificadores técnicos cuando se habilita. Los errores enviados por la capa Dart llevan categorías fijas, sin mensaje ni traza originales; el SDK nativo puede adjuntar trazas y metadatos técnicos. La recepción real de eventos en un dispositivo sigue pendiente de verificación.

En la declaración actual de Play Console se marcaron estos tipos como recogidos y opcionales: correo e IDs de usuario para funcionalidad/gestión de cuentas; ubicación aproximada, interacciones, registros de fallos, diagnósticos e IDs de dispositivo para análisis. No se declara compartición por las exenciones de proveedor de servicios y de transferencias esperadas iniciadas por la persona usuaria. El cifrado en tránsito se declaró como sí. No hay cuentas propias creadas por Polewise car; el usuario inicia sesión en una cuenta externa de Formula1.com. No se prometió un mecanismo general de solicitud de borrado de datos. Mantener estas respuestas revisadas si cambia la app o el SDK.

- https://firebase.google.com/docs/flutter/setup
- https://firebase.google.com/docs/analytics/get-started
- https://firebase.google.com/docs/crashlytics/flutter/get-started
- https://developers.google.com/tag-platform/security/guides/app-consent?platform=android
- https://support.google.com/analytics/answer/11582702?hl=en-40
- https://support.google.com/googleplay/android-developer/answer/10787469?hl=en-EN
