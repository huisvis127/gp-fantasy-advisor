# Documentación

La descripción vigente de la aplicación y las instrucciones de compilación están en el [README principal](../README.md).

## Diseño de la app

- [Guía común F1](design/GUIA-DISENO-F1.md): colores, tipografía, componentes, formas e interacción.
- [Identidades deportivas 2026](design/IDENTIDADES-F1.md): colores, alias y dorsales únicos.
- [Verificación visual](design/VERIFICACION-VISUAL.md): capturas de widgets, cobertura y límites de la revisión.
- [Corrección de Resumen y captura 1.5.2](design/CORRECCION-RESUMEN-CAPTURA.md): comparación del teléfono, jerarquía editorial e importación sin token legible.

Las auditorías de `design/` describen cada bloque de Resumen, Análisis, Fantasy, Circuito, Liga, Ajustes y acceso.

## Planes técnicos

- [Predicción por sesiones](plans/PLAN_PREDICCION_SESIONES.md): metodología y ventanas de entrenamiento del modelo.
- [Integraciones 2026](plans/PLAN_INTEGRACIONES_2026.md): evaluación de funciones y alternativas realizada en agosto de 2026. Es contexto de diseño; el estado actual se describe en el README principal.

## Entregas Android

- [Candidata 1.6.7 (46): recuperación de datos](play/VALIDACION-LOCAL-1.6.7.md): paquete local y validación autenticada pendiente.
- [Actualización 1.6.4 (43): ligas de 30 equipos](play/VALIDACION-LOCAL-1.6.4.md): comprobaciones, artefactos y estado de Play Console.

## Informes de validación

- [Cierre de recuperación sin teléfono](reports/cierre-recuperacion-2026-11-03.md): correcciones finales, sustituciones, preferencias nativas, paginación, control de peticiones, pruebas y límites de la entrega r4.
- [Validación real del Pixel 7](reports/prueba-pixel7-2026-11-04.md): cuatro alineaciones, cuatro totales, persistencia y FP1/FP2/FP3; variante de prueba y límites de distribución.
- [Subida de 1.6.7 (46) a Play Console](play/SUBIDA-1.6.7-2026-11-04.md): AAB aceptado y borrador guardado en Alpha, pendiente de envío a revisión.
- [Revisión de entrenamientos, ligas y puntos](reports/recuperacion-datos-2026-11-02.md): causas comprobadas, correcciones y pruebas iniciales del 2 de noviembre de 2026.
- [Backtest completo](reports/backtest_report.md) y [datos JSON](reports/backtest_report.json): entrenamiento 2023–2024 y validación 2025. El informe indica que no se cumplió el criterio de aceptación; se conserva esa conclusión.
- [Calibración por sesiones](reports/session_weights_backtest.md) y [datos JSON](reports/session_weights_backtest.json): pesos de FP1+FP2 y FP1+FP2+FP3.
- [Prueba inicial de 2026](reports/backtest_mini_2026.md): informe histórico de una muestra pequeña.

Los informes conservan sus fechas y resultados originales. Moverlos de carpeta no equivale a volver a ejecutar ni validar el modelo.

## Archivo histórico

[Plan de desarrollo original](archive/PLAN_DESARROLLO.md): especificación de julio de 2026, mantenida porque algunos comentarios del código la referencian. Sus fases y alternativas son históricas y no sustituyen la documentación actual.

Las APK anteriores, capturas, prototipos, registros y cachés del ordenador están en `.local/archive/2026-10-02/`, fuera de Git. El resumen de recuperación local está en `.local/README.md`.
