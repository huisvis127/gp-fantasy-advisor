# Polewise car 1.6.7 (46): subida a Play Console

Estado comprobado el **4 de noviembre de 2026**: **AAB aceptado y versión
guardada como borrador en Prueba cerrada — Alpha**. No se ha enviado a
revisión ni distribuido la 46. La 1.6.6 (45) sigue disponible para testers.

## Paquete y comprobaciones

- Skill aplicada: `publicar-android-play`, con sus referencias de checklist y
  entrega. La subida se completa en el navegador integrado tras el bloqueo
  de identificación de URL del navegador nativo.
- App: Polewise car, `com.polewisecar.fantasy`; nombre de entrega: `1.6.7 (46)`.
- Archivo: `dist/Polewise-car-1.6.7-v46-r4/Polewise-car-1.6.7-v46.aab`.
- Tamaño verificado antes de cargar: 70.415.862 bytes.
- SHA-256: `DF615270BACB561C8977F3E7D4249CB4972A568CFE57CBC4D34D765986B23F60`.
- Se confirma en la biblioteca de Console que el último bundle anterior era
  el 45. La nueva tabla reconoce **46 (1.6.7)**, API mínima 26, objetivo 36 y
  tres ABIs. Se mantienen el paquete, nombre, firma y canal existentes.
- Console indica que el bundle tiene adjuntos el **archivo de asignación
  ReTrace y los símbolos de depuración nativos**. No se suben archivos de
  diagnóstico de la cuenta ni se incluyen claves privadas.
- Notas guardadas en **es-ES y en-US**, incluida la limitación del desglose
  individual en Final Fix. Copia: `notas-console-es-en.txt` en la entrega.

Se revisaron los [requisitos oficiales de API objetivo](https://developer.android.com/google/play/requirements/target-sdk)
y [memoria de 16 KB](https://developer.android.com/guide/practices/page-sizes).
El bundle declara objetivo 36 y conserva la verificación de sus 15 bibliotecas
ELF y de la APK derivada. Las pruebas reales se hicieron con páginas de 4 KB;
no se extrapolan a una ejecución de 16 KB. Las pruebas locales y de cuenta
real están en [Validación 1.6.7](VALIDACION-LOCAL-1.6.7.md).

## Resultado visible y alcance

La operación «Guardar como borrador» termina con el mensaje:

> Cambios guardados. Ahora puedes previsualizar tu versión antes de enviarla a revisión.

La misma vista muestra el bundle **46 (1.6.7)**. Evidencia:
`dist/Polewise-car-1.6.7-v46-r4/play-console/alpha-46-borrador-guardado.png`.
La consola queda abierta en la preparación de la entrega 5 del canal Alpha.

Se atiende la petición de **subir** y se deja la entrega guardada. No se pulsa
el envío a revisión ni se cambia el lanzamiento, los países, los testers o la
publicación gestionada. No se modifican formularios de privacidad o ficha:
no apareció un bloqueo de esos formularios durante la carga y guardado.

El siguiente paso es revisar y confirmar la entrega y enviarla a revisión
cuando el usuario solicite ese alcance. La aceptación del archivo y el
guardado del borrador no equivalen a aprobación ni a distribución.
