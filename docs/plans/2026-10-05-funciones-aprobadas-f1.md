# Funciones aprobadas para F1 — 5 octubre 2026

Origen: comentarios del usuario en Comparativa-funciones.xlsx, MotoGP a F1 A9:A40. MotoGP queda fuera de esta entrega.

## Contrato deportivo

F1 Fantasy conserva cinco pilotos, dos constructores, presupuesto inicial de 100 M$, multiplicador semanal ×2, fichajes netos y penalizaciones de F1. No se añaden Gold/Silver, RiderBoost, GoldenBoost ni MysteryBoost. Sprint solo en jornadas que lo incluyen. Las posiciones estimadas son salidas del modelo, distintas de los puntos Fantasy y de resultados oficiales.

Fuente verificada: [anuncio oficial F1 Fantasy 2026](https://www.formula1.com/en/latest/article/boost-the-fun-with-friends-and-family-this-season-f1-fantasy-is-back.2xVBBN90riZiaYXeYhOe0Z), 24 febrero 2026. Describe 5+2, 100 M$, dos cambios gratuitos por ronda, cambios netos, ×2 y penalización Sprint DNF de −10. Las reglas completas se enlazan desde Ajustes; su web necesita JavaScript.

## Alcance y responsables

- Inicio/Análisis/Mercado: resumen de liga, mejores y peores picks disponibles, estados oficiales con jornada y fuente, variación publicada de precios y posiciones esperadas por sesión.
- Circuito: agenda local, consulta de otros GP sin modificar el GP activo, historial y escuderías ganadoras, dominancia, récord contrastado y acceso a resultados. Mundial oficial con mapa de puntos por GP, separado de la liga Fantasy.
- Ajustes: recordatorios configurables, vista previa y registro local opcional de uso y problemas.
- Fantasy: historial personal ampliado y trayectoria independiente del asesor. Solo capturas reales antes del cierre oficial; sin reconstruir jornadas ausentes. Plantilla virtual con banco, fichajes y ×2 siguiendo F1.
- Comparativa: registrar decisiones sin modificar las pendientes ni los cambios de MotoGP.

## Fuera del alcance aprobado

Clima y reconstrucción histórica quedan pendientes. No se implementan cuatro boosts MotoGP ni comparativas Sprint/carrera y pole/carrera. Los escenarios por entrenamientos, banco, centro de fichajes y plan de tres GP ya existen; se verifican y se amplían sin duplicarlos.

## Validación y entrega

Pruebas de datos, cálculos y widgets; análisis estático; suite existente; prueba del límite de liga; APK Android de F1. Revisar especialmente datos ausentes, jornada sin Sprint, cierre pasado, puntos incompletos y ausencia de conexión. El registro de uso es local y no constituye un panel remoto de clientes.

Estado: implementación terminada en F1 1.5.0+33. No se modifican funciones MotoGP.

Validación final: análisis estático sin incidencias; 124 pruebas Flutter y 6 pruebas del límite de captura de liga aprobadas. APK release compilada, paquete `com.gpfantasyadvisor.app`, Android mínimo 26. Certificado SHA-256 idéntico al de la APK 1.4.4. La actualización instalada, acceso oficial y entrega de notificaciones requieren una comprobación en teléfono real.

El asesor guarda una plantilla de cinco pilotos y dos constructores con ×2, banco y penalizaciones. Usa dos cambios gratuitos por jornada y hasta tres cuando arrastra uno de la jornada inmediatamente anterior; no activa chips por su cuenta ni reconstruye capturas ausentes. El equipo personal permite confirmar manualmente dos o tres cambios según la cuenta oficial. Fuente adicional: [FAQ oficial F1 Fantasy](https://fantasy.formula1.com/en/faqs).

La tarjeta de sanciones se limita a DSQ/Excluded de clasificaciones oficiales terminadas. El registro de pestañas y problemas es opcional, local y exportable; no incluye recepción remota de datos de clientes. Los puntos de liga requieren capturas accesibles del mismo GP. Los datos ausentes no se convierten en cero.
