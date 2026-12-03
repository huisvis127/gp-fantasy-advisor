# Candidata 1.6.7 (46), revisión r4

Estado al 4 de noviembre de 2026: **subida y guardada como borrador en Prueba cerrada — Alpha**, después de la compilación, verificación local y prueba con cuenta real. Console reconoce 46 (1.6.7), con ReTrace y símbolos nativos adjuntos. No se ha enviado a revisión ni distribuido la 46; la 45 sigue disponible para testers. Véase [el registro de subida](SUBIDA-1.6.7-2026-11-04.md).

La entrega vigente está en `dist/Polewise-car-1.6.7-v46-r4/`. Las carpetas anteriores sin sufijo y con `r3` conservan paquetes intermedios del 2 y 3 de noviembre: **está obsoleto y no debe subirse**. Sus binarios no se han sobrescrito.

## Cambios y verificación funcional

El [cierre de recuperación](../reports/cierre-recuperacion-2026-11-03.md) explica las causas y los límites: preferencias nativas JNI/R8, paginación real de toda la temporada, alineaciones con Final Fix y sustituciones, identidad del manager, cachés FP1/FP2/FP3, cobertura, captura parcial y puntos pendientes.

- 260 pruebas Flutter correctas, incluidas interfaz, dominio, persistencia y diseño. Dos consultas públicas se omiten por defecto y se ejecutaron aparte.
- 31 pruebas Node correctas; la prueba de mutación detecta siete regresiones deliberadas.
- Dos recorridos integrados ejecutan el JavaScript real de captura, guardan una liga de cuatro equipos, reciben una captura incompleta, reinician y presentan las cuatro alineaciones y los puntos oficiales. Uno incluye Final Fix y otra sustitución durante el GP; abre el detalle y comprueba la etiqueta del piloto sustituido.
- Ocho regresiones nuevas comprueban ritmo compartido de peticiones, respuestas
  429, `Retry-After`, espera larga y acotada, reutilización persistente de
  temporadas completas, caducidad y actualización manual de la temporada actual.
- Análisis estático sin incidencias.
- Consultas públicas con los cargadores de producción: 418 resultados de carrera, 22 de México y 413 resultados de clasificación de 2026. Se recuperan FP1, FP2 y FP3 de México. Cobertura asociada: FP1 13/22, FP2 22/22, FP3 20/21. Las correspondencias que faltan generan advertencias, sin inventar datos.
- Flutter 3.44.8 y resolución de dependencias existente. La compilación avisa de una futura incompatibilidad de plugins Firebase con el modo Kotlin integrado; no falla y no se actualizan dependencias en esta reparación.

## Artefactos vigentes

| Archivo | Uso | Bytes | SHA-256 |
|---|---|---:|---|
| `Polewise-car-1.6.7-v46.aab` | Paquete firmado para subir a Google Play | 70.415.862 | `DF615270BACB561C8977F3E7D4249CB4972A568CFE57CBC4D34D765986B23F60` |
| `Polewise-car-1.6.7-v46-test.apk` | APK universal derivada del AAB, con firma local de pruebas | 72.098.577 | `39A258B6CDAAF9BA4636AA19CD5925B988130B8AB86398520B8FB1A3DCA43DCA` |

Ambos archivos están dentro de la carpeta `r4`. La APK contiene el código release optimizado del bundle y no declara depuración; su certificado es local de pruebas. No puede actualizar una instalación firmada por Play y no debe desinstalarse la versión de Play para probarla sin preservar antes los datos.

- Manifiesto: `com.polewisecar.fantasy`, nombre Polewise car, 1.6.7, código 46, API mínima 26 y objetivo 36; `allowBackup=false`; sin AD_ID ni AdServices.
- La recogida inicial de Analytics y Crashlytics sigue desactivada en el manifiesto.
- Firma JAR íntegra y certificado de subida coincidente con entregas anteriores: SHA-256 `D6705F3AD0B67AAD43C8A19A703F62BFAEF125724E79E105E462BD95AB23C309`.
- Bundletool oficial 1.18.3 valida la estructura del AAB y genera la APK.
- Las 15 bibliotecas ELF pasan alineación de 16 KB en el AAB y la APK; la APK pasa además la comprobación de ZIP y firma.
- El mapa final de R8 conserva los siete tipos Kotlin/JNI requeridos por SharedPreferences. Esta comprobación está integrada en `tools/build-play-release.ps1`.
- Se conservan `mapping.txt`, certificado público, manifiesto, hashes de los 113 archivos Dart y de configuración principales y registros. No se incluyen claves privadas, contraseñas, sesiones ni capturas de la cuenta.

## Alcance de Android y estado de publicación

La [prueba real del Pixel 7 del 4 de noviembre](../reports/prueba-pixel7-2026-11-04.md) confirma las cuatro alineaciones y los cuatro totales del GP 19 en la variante de validación, cuyos 109 archivos Dart coinciden con esta candidata. Se abrieron los cuatro managers y se confirmó el caso de ocho activos por Final Fix. La sesión y la captura sobreviven a la actualización y al reinicio. Se retiró la inspección temporal antes de dejar instalada la APK de prueba final.

La variante usa otro identificador, firma local y no lleva Firebase: no sustituye a comprobar una actualización distribuida y firmada por Play ni valida Analytics o Crashlytics. En el equipo con Final Fix se conserva el total oficial y queda pendiente su desglose por piloto; el 3/4 del análisis de activos de Resumen corresponde a ese límite y no a una alineación que falte en Liga. La evidencia privada permanece en `.local/`; aquí solo se incorpora el resumen sin identidades.

La APK final exacta se instaló sobre la revisión anterior en Android 16 (API
36), x86_64 y páginas de 4096 bytes: conserva idioma y datos; sincroniza las
tres temporadas sin errores (71 carreras y 1376 resultados), reutiliza los
datos tras reiniciar y permite forzar los actuales (23 carreras y 418
resultados) sin repetir históricos ni reproducir el 429. Análisis de México
muestra **CON FP1+FP2+FP3**. No se detectan excepciones JNI, fatales Android
ni Flutter no controladas en estos recorridos. Se guardan XML y capturas.
El arranque del emulador API 37.1 de 16 KB no se completó; no se presenta como
prueba de ejecución de 16 KB. Sí pasan las comprobaciones estáticas ELF/ZIP.

En el Pixel real también se seleccionó México: Análisis muestra **CON FP1+FP2+FP3**, con avisos de cobertura FP1 13/22 y FP3 21/22. No se detectaron excepciones JNI, fatales Android ni Flutter no controladas en el proceso final. El teléfono usa páginas de 4096 bytes.

Play Console tiene la 1.6.7 (46) cargada y guardada como borrador en Alpha, con notas en es-ES y en-US. Queda pendiente el envío a revisión y la distribución desde Play. La app original de Play del teléfono sigue en 1.6.6 (45). La documentación histórica está en [Prueba Pixel 7 del 3 de noviembre](../reports/prueba-pixel7-2026-11-03.md).
