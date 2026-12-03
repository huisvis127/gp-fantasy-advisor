# Preparación de Google Play (Android)

Estado de trabajo al cierre del 4 de noviembre de 2026: candidata local **1.6.7 (46), r4**,
con [verificación de entrega](../play/VALIDACION-LOCAL-1.6.7.md) e
[cierre de recuperación de datos](../reports/cierre-recuperacion-2026-11-03.md).
**Subida y guardada como borrador en Alpha**, sin envío a revisión ni distribución.
Véase [la evidencia de subida](../play/SUBIDA-1.6.7-2026-11-04.md). La
[prueba real del Pixel 7](../reports/prueba-pixel7-2026-11-04.md) confirma
cuatro alineaciones, cuatro totales y FP1/FP2/FP3 en la variante QA con el mismo
código Dart. Falta validar la distribución de la actualización desde Play.
El estado de Console no
pudo comprobarse en esta revisión. Los párrafos
siguientes conservan la preparación histórica de 1.6.3 y no describen el estado
actual de esta candidata.

Lista de trabajo principal: [LISTA-SUBIDA.md](../play/LISTA-SUBIDA.md). Materiales y formularios preparados en `docs/play/entrega/`; evidencia actual en [VALIDACION-LOCAL-1.6.3.md](../play/VALIDACION-LOCAL-1.6.3.md). El paquete de materiales se genera con `tools/prepare-play-package.ps1`. Las comprobaciones del AAB incluyen firma JAR, coincidencia con el certificado público de la clave de subida y alineación ELF, además de su estructura de bundle.

Estado verificado el 7 de octubre de 2026. La app declara nombre visible **Polewise car**, versión `1.6.3+42`, `applicationId` `com.polewisecar.fantasy`, `minSdk 26` y target API 36. El APK `dist/Polewise-car-1.6.3.apk` (sin Firebase) conserva la firma Android Debug local y tiene SHA-256 `054DC1160382B538F1268AB08E7EB797419645A4DF6B5A9439E0973939A6F5A1`. El APK de pruebas Firebase es otro archivo: `dist/Polewise-car-1.6.3-Firebase.apk`, SHA-256 `930E3FE11A4D6FF29DFBEB1E31ED712367736854FB0BC3B9604732982568F41F`; usa la misma firma Debug local de las versiones previas. Ambos APK pasan ZIP/ELF 16 KB para sus 15 bibliotecas. El AAB de tienda `dist/Polewise-car-1.6.3.aab` está firmado con el certificado de subida, pasa la validación oficial bundletool 1.18.3 y ELF 16 KB; SHA-256 `12BB9877AF048650DD280EC36071FCE6F393FFBCBF239818A92BF6812ED3F60A`. El manifiesto del bundle confirma paquete y versión, API mínima 26/objetivo 36, `allowBackup=false`, ausencia de AD_ID/AdServices y ocho valores nativos de colección/consentimiento en false. Incluye el icono C inspirado en la propuesta M v2 de Polewise Moto y gráficos de Play renovados. La 1.6.3 instala una app aparte de GP Fantasy Advisor y no migra sus datos.

El APK nuevo no declara permisos Advertising ID ni AdServices; Analytics, Crashlytics e informes automáticos de pantalla están desactivados inicialmente y las copias de seguridad Android están deshabilitadas. Firebase está configurado para el proyecto `polewise-car`: Analytics está habilitado en la consola, y el JSON oficial registra `com.polewisecar.fantasy`. La tarea `processReleaseGoogleServices` confirmó el proyecto `polewise-car`. Aún no se ha verificado recepción de eventos. La clave privada local ya creada puede firmar su AAB si este identificador todavía no se registró con otra clave en Play Console.

La conexión real con Firebase y la recepción de eventos todavía no están verificadas. El titular completó el acceso a Firebase con `lpa198401@gmail.com`; el contacto público del desarrollador permanece `mayorprietoarenal@gmail.com`. Las páginas de privacidad, ayuda y borrado aún requieren aprobación del titular para publicarse; Hosting no se ha desplegado. No se ha probado en dispositivo ni se ha enviado nada a Play. El script de Play bloquea la compilación si falta una configuración Firebase válida.

## Estado pendiente

- El JSON oficial está guardado en `android/app/google-services.json` y corresponde al proyecto `polewise-car` y al paquete `com.polewisecar.fantasy`. Gradle fija explícitamente las tareas Google Services a este archivo validado; conserva el JSON antiguo de `android/app/src/google-services.json` (`Priare.app`), pero este no puede prevalecer ni se reutiliza.
- Se generó localmente `android/key.properties` y `android/upload-keystore.jks` con contraseña aleatoria y ACL restringidas a la cuenta actual. Guarda copias cifradas de ambos fuera del equipo: si se pierden, no se podrán firmar actualizaciones con esta clave. Play App Signing usa esta clave como clave de carga; conserva aparte la clave de firma administrada por Google. El script no reemplaza archivos existentes.
- Completa en Play Console la ficha de tienda, clasificación de contenido, público objetivo, política de privacidad pública, formulario de seguridad de datos, declaraciones de anuncios y acceso a la app para revisión. Alinea las respuestas con los datos que efectivamente recogen Analytics y Crashlytics.
- La firma privada de Play es distinta de la firma Debug de los APK locales. La instalación de Play no podrá actualizar esos APK directamente. Antes de cambiar de distribución, preservar los datos que se necesiten y verificar la instalación en una pista interna; Android requiere desinstalar la versión con la otra firma, lo que borra sus datos locales.
- Publica primero en una pista de prueba interna y verifica instalación/actualización, inicio de sesión, notificaciones, consentimiento, y recepción de eventos y fallos en Firebase. Haz una prueba de fallo controlada en una compilación de prueba antes de habilitar Crashlytics para usuarios.
- Si la cuenta personal de Play se creó después del 13 de noviembre de 2023, se requiere una prueba cerrada con al menos 12 participantes inscritos durante 14 días consecutivos antes de solicitar acceso a producción. El correo de la cuenta no permite saber si esa condición aplica; consultar su estado en Play Console.

## Crear y compilar

1. El proyecto `polewise-car`, Google Analytics y la app Android `com.polewisecar.fantasy` ya están configurados. Conserva Analytics y Crashlytics desactivados inicialmente; la app requiere consentimiento antes de habilitar la recopilación. La configuración Gradle fija Google Services al JSON oficial validado, aunque se conserva el archivo legado de `Priare.app`.
2. La clave local ya está creada para este workspace. En un equipo nuevo ejecuta `pwsh -File tools/prepare-play-signing.ps1` una sola vez. El script genera contraseña aleatoria, limita ACL de Windows a la cuenta actual y nunca imprime la contraseña. `android/key.properties` contiene la contraseña para que Gradle firme; mantenlo privado junto con el keystore. Los patrones ya están excluidos de Git.
3. Ejecuta `pwsh -File tools/build-play-release.ps1`. El script valida que el JSON contenga el package correcto y que los cuatro valores de firma y el archivo de clave existan, y construye el AAB de la versión declarada en `pubspec.yaml`. Gradle también bloquea cualquier tarea `bundleRelease` si falta Firebase correcto o firma privada, aunque se invoque Flutter/Gradle por separado.
4. El AAB verificado está en `dist/Polewise-car-1.6.3.aab`. Antes de distribuir, probar en dispositivo y en Firebase el inicio limpio sin eventos antes del consentimiento y la activación/revocación independiente. Luego revisa el AAB en Play Console > Prueba interna; Console debe aceptar la versión y marcar compatibilidad con páginas de memoria de 16 KB antes de promoverla.

## Compatibilidad de 16 KB

Google Play comenzó a exigir compatibilidad con páginas de memoria de 16 KB para actualizaciones que apuntan a Android 15 o posterior desde el 1 de noviembre de 2025. Flutter y cada dependencia nativa deben tener bibliotecas ELF alineadas para 16 KB; verificar únicamente `targetSdk` o el tamaño del APK no demuestra compatibilidad. La documentación de Android recomienda comprobar los segmentos `PT_LOAD` ELF y la alineación ZIP del APK. Para repetir la revisión ELF en un APK o AAB, usa `pwsh -File tools/check-android-elf-16k.ps1 <artifact>`. Para APK, ejecuta además `zipalign -c -P 16 4 <artifact>` con Android Build Tools y revisa la validación de Play Console para el AAB.

## Privacidad y telemetría

El manifiesto mantiene Analytics, Crashlytics, informes automáticos de pantalla, Advertising ID y personalización desactivados al arrancar. Los valores predeterminados de consentimiento para Analytics Storage, Ad Storage, Ad User Data y Ad Personalization son denegados. El código Dart actualiza Analytics Storage según el consentimiento del usuario, conserva los consentimientos publicitarios denegados y habilita Analytics solo después de esa decisión. `AD_ID` y los permisos `ACCESS_ADSERVICES_AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION` y `ACCESS_ADSERVICES_TOPICS` se eliminan del manifiesto combinado; `allowBackup=false` evita copiar datos locales de sesión a copias de seguridad de Android. Revisa también el manifiesto y las etiquetas de Play del AAB definitivo.

## Referencias oficiales

- [Política de nivel de API objetivo de Google Play](https://support.google.com/googleplay/android-developer/answer/11926878)
- [Compatibilidad con páginas de 16 KB](https://developer.android.com/guide/practices/page-sizes)
- [Configurar la recolección de datos de Analytics](https://firebase.google.com/docs/analytics/android/configure-data-collection)
- [Consent Mode para aplicaciones Android](https://developers.google.com/tag-platform/security/guides/app-consent?platform=android)
- [Configurar Crashlytics para Flutter](https://firebase.google.com/docs/crashlytics/flutter/get-started)
- [Configurar Firebase Android y Google Services Gradle Plugin](https://firebase.google.com/docs/android/setup)
