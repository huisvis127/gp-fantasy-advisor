# Validación con cuenta real en Pixel 7 — 4 de noviembre de 2026

**Resultado:** la captura recupera las cuatro alineaciones del GP 19 y los
puntos oficiales de los cuatro equipos. Se han abierto los cuatro managers.
La sesión y la captura se mantienen después de actualizar y reiniciar la app.
Análisis de México muestra **CON FP1+FP2+FP3** en el teléfono.

## Versión probada y alcance

Se actualiza «Polewise car prueba», paquete
`com.polewisecar.fantasy.validation`, 1.6.7 (46), mediante instalación sobre la
anterior, sin borrar sus datos. Sus **109 archivos Dart coinciden** con los de
la candidata de tienda r4. Se mantiene R8 y pasan los siete tipos JNI exigidos
por SharedPreferences. La variante no lleva Firebase y usa firma local de
pruebas; no valida Analytics, Crashlytics ni la distribución desde Play.

La inspección del navegador se habilita temporalmente solo en esa variante
para recoger tipos, claves y cantidades de respuestas. Después se reconstruye
con el MainActivity original, se retira la conexión de inspección y se instala
esa APK final conservando la sesión. Su SHA-256 es:
`A22381C376318F0D8ED16942C51366E1104A6D5529D9882DC2C4E804A593D6C4`.
Se comprueba que coincide con la APK instalada.

La aplicación original `com.polewisecar.fantasy` de Google Play permanece en
1.6.6 (45), sin desinstalarla, borrarla ni modificar su sesión. La candidata
r4 de tienda no se ha subido ni distribuido en esta prueba.

## Comprobaciones con la liga real

- Antes de recapturar, el código nuevo ya reconoce tres alineaciones del
  archivo anterior donde antes se reconocían dos en el desglose.
- La nueva captura muestra **4/4 alineaciones del GP 19** y **4/4 puntuaciones**.
  Se abren los cuatro detalles: tres equipos con cinco pilotos y dos
  constructores; el equipo con Final Fix conserva también el piloto sustituido.
- La respuesta que antes se descartaba tiene ocho activos y booster 3.
  Esto confirma en la cuenta real el formato de Final Fix contrastado
  previamente con el cliente público. La pantalla presenta la sustitución
  y conserva el total oficial de ese equipo, sin sustituir su alineación por
  la propia ni sumar puntuaciones inventadas.
- Los otros tres detalles muestran sus pilotos, constructores, multiplicador
  y puntos positivos, cero o negativos según el feed oficial.
- Se actualiza a la APK final sin inspección y se reinicia el proceso: sigue
  la sesión activa, el inicio presenta los cuatro totales y Liga conserva
  las cuatro alineaciones del GP 19, con la fecha de la captura nueva.
- No se detectan excepciones JNI, fatales Android ni Flutter no controladas
  en el proceso final.

## Entrenamientos y límites que siguen visibles

Se selecciona México y se abre Análisis en el Pixel: aparecen FP1, FP2 y FP3.
Los avisos informan FP1 13/22 asociados al catálogo y FP3 21/22 con vueltas.
No se asignan vueltas de pilotos sin correspondencia a otros pilotos.

El GP actual es el 20: su captura contiene la alineación propia, pero las
tres respuestas de rivales no traen alineación. La app mantiene el GP 19
completo como referencia, identificado en pantalla. No se confunde ese
1/4 actual con la recuperación completa 4/4 del GP terminado.

En Final Fix queda **pendiente el desglose por piloto de ese equipo**; el
total oficial sí está disponible. Por ese motivo el Resumen puede indicar
«Alineaciones con puntos: 3/4» en su análisis de activos, aunque Liga ya tenga
las cuatro alineaciones y los cuatro totales. No se presenta ese desglose
como una puntuación calculada ni se oculta esta limitación.

## Evidencia y cierre

Los XML y capturas con nombres de la liga permanecen únicamente en
`.local/phone-validation-2026-11-04/`, fuera de Git. `verification.json` resume
las comprobaciones; `roster-shapes.json` contiene estructuras y cantidades,
sin contraseñas, tokens ni valores de identidad. No es un fixture completo
de respuesta autenticada y no sustituye al fixture sintético de las pruebas.

No se introducen nuevos cambios funcionales en el código de tienda después
de esta validación: sigue vigente el AAB r4 documentado en
[Validación 1.6.7](../play/VALIDACION-LOCAL-1.6.7.md). Queda pendiente validar
la actualización distribuida y firmada por Play.

El usuario ha revocado el apagado. No hay un apagado de esta tarea pendiente;
el script local está desactivado mediante la marca de cancelación. Se deja
el ordenador encendido y la app de prueba en la pantalla de Liga.
