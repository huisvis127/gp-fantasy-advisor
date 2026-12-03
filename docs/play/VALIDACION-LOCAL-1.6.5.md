# Actualización 1.6.5 (44) — captura de liga

Fecha: 30 de octubre de 2026. Paquete `com.polewisecar.fantasy`. Canal: prueba cerrada Alpha.

La captura conserva la clasificación y el historial disponibles cuando faltan alineaciones completas; la interfaz muestra la cobertura. La causa concreta del fallo de la cuenta real sigue sin confirmar.

Play Console aceptó el AAB 44 y confirmó el cambio guardado. El resumen de publicación muestra un cambio de Alpha 1.6.5 (44) aún no enviado a revisión y comprobaciones rápidas en curso. No está distribuida. La versión 1.6.4 (43) aparece disponible para testers desde el 21 de octubre. Producción está inactiva; Console muestra 2 testers inscritos de los 12 requeridos durante 14 días.

- AAB: `dist/Polewise-car-1.6.5-v44/Polewise-car-1.6.5-v44.aab`; SHA-256 `85A5515D94B9B91800A8335CB1BA316391ACCE6686D46F084CD31FD647054073`.
- Identidad del manifiesto verificada con bundletool: versión 1.6.5, código 44, mínimo API 26 y objetivo API 36. Bundletool validó el paquete.
- Firma JAR, certificado de subida y alineación ELF de 15 bibliotecas verificadas por el script de entrega. Console reconoce símbolos y archivo ReTrace.
- Pruebas: 28 Node de captura y mutaciones; 5 Flutter de pantalla de liga. La APK local anterior es 1.6.4 y no es equivalente al AAB 44.
- Pendiente: probar el AAB o una APK derivada en Android con sesión y liga reales; verificar el resultado en un dispositivo de 16 KB. No se han validado el inicio de sesión ni la captura real de esta versión.

Revisión de requisitos: [API objetivo](https://developer.android.com/google/play/requirements/target-sdk), [páginas de 16 KB](https://developer.android.com/guide/practices/page-sizes), [pruebas de cuentas personales](https://support.google.com/googleplay/android-developer/answer/14151465).
