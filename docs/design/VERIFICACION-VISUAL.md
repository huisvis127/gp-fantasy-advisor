# Verificación visual F1

La galería se genera con `flutter test test/design/visual_review_gallery_test.dart`. Cada imagen es una captura de widgets Flutter de la app en ejecución dentro del test; no son maquetas HTML ni golden de referencia. El test usa fixtures controlados y carga las tipografías Barlow incluidas en `assets/fonts`. Las capturas se escriben en `design-previews/` y deben revisarse manualmente.

## Capturas y cobertura actual

| Archivo | Pantalla y contenido | Tema / viewport | Datos |
|---|---|---|---|
| `circuit-01-agenda-dark-360.png` | Circuito, agenda y selector | Oscuro, 360 × 820 | Fixture de calendario 2026 |
| `circuit-02-heatmap-dark-360.png` | Mapa de puntos tras desplazar la pantalla; distingue cero oficial y ausencia | Oscuro, 360 × 820 | 0 publicado en R1; dato ausente en R2 |
| `history-01-empty-light-360.png` | Historial sin capturas | Claro, 360 × 900 | Historial vacío |
| `history-02-expanded-dark-360.png` | Tarjeta de captura del asesor expandida, con puntos pendientes | Oscuro, 360 × 900 | Equipo y captura sintéticos, claramente controlados |
| `settings-01-reminders-dark-360-text-130.png` | Ajustes, recordatorios y vista previa del cierre | Oscuro, 360 × 940, texto 1,3× | Sesión F1 sintética; preferencias locales de prueba |
| `settings-02-diagnostics-dark-360-text-130.png` | Diagnóstico local habilitado y persistido | Oscuro, 360 × 940, texto 1,3× | Preferencias locales y contadores de la prueba |
| `settings-03-appearance-language-dark-360-text-130.png` | Apariencia e idiomas, selección legible | Oscuro, 360 × 940, texto 1,3× | Idioma español y preferencias de prueba |
| `analysis-01-no-results-light-360.png` | Análisis con resultados vacíos y estado previo al fin de semana | Claro, 360 × 820 | Predicciones y sesión vacías |
| `analysis-02-expanded-dark-360.png` | Análisis con clasificación poblada y desglose expandido | Oscuro, 360 × 900 | Predicciones sintéticas por piloto |
| `login-01-direct-form-light-360.png` | Acceso a F1 Fantasy, formulario experimental desplegado | Claro, 360 × 840 | Formulario sin enviar; no se realiza acceso |
| `manual-team-01-empty-dark-360.png` | Entrada manual con catálogo vacío | Oscuro, 360 × 820 | Predicciones y catálogo vacíos |
| `manual-team-02-populated-light-360.png` | Entrada manual con catálogo y proyecciones disponibles | Claro, 360 × 900 | Roster y catálogo Fantasy sintéticos |
| `league-01-current-board-dark-360.png` | Liga, clasificación actual | Oscuro, 360 × 900 | Dos equipos y dos jornadas sintéticas; sin cuenta conectada |
| `league-02-team-details-expanded-dark-360.png` | Liga, alineación del equipo desplegada | Oscuro, 360 × 900 | Activos y puntos oficiales sintéticos |
| `league-03-two-gp-chart-dark-360.png` | Liga, evolución en gráfico con dos GP | Oscuro, 360 × 900 | Puntuaciones sintéticas de dos jornadas |
| `league-04-two-gp-medals-dark-360.png` | Liga, medallero de dos GP | Oscuro, 360 × 900 | Podios derivados de puntuaciones sintéticas |
| `home-01-populated-light-360.png` | Resumen dentro del shell real, con GP y estado de liga | Claro, 360 × 900 | Calendario, clasificación y picks sintéticos |
| `home-02-picks-light-360.png` | Resumen, tarjetas de picks del GP | Claro, 360 × 900 | Proyecciones sintéticas |
| `team-01-saved-5-plus-2-dark-360.png` | Mi equipo, alineación guardada completa y proyección | Oscuro, 360 × 1000 | 5 pilotos, 2 constructores y presupuesto sintéticos |
| `team-02-decision-center-dark-360.png` | Mi equipo, tarjeta completa de 1 cambio e inicio de 2 cambios | Oscuro, 360 × 1000 | Recomendaciones y puntos sintéticos; referencia completa revisada en código |
| `ideal-01-optimal-team-light-360.png` | Equipo ideal con propuesta óptima de siete activos | Claro, 360 × 1000 | Equipo, coste y puntos sintéticos |
| `market-01-official-price-dark-360.png` | Mercado con pronóstico y movimiento de precio publicado | Oscuro, 360 × 900 | Precio, pronóstico y variación sintéticos; roster dentro de 100 M$ |
| `plan-01-first-round-light-360.png` | Plan Fantasy, primer GP del horizonte de tres rondas | Claro, 360 × 760 | Tres rondas, activos y un cambio sintéticos |
| `plan-02-third-round-light-360.png` | Plan Fantasy, tercera ronda tras desplazamiento | Claro, 360 × 760 | Mismo horizonte sintético; GP3 visible |
| `live-01-active-session-dark-360.png` | Directo con puntuaciones y activos de la alineación | Oscuro, 360 × 920 | Sesión en curso y puntuaciones sintéticas |

## Límites conocidos

Estas imágenes son evidencia de maquetación con datos de prueba, no validan una APK instalada, plugins Android, datos conectados a F1 Fantasy ni la fidelidad visual de la aplicación en un dispositivo físico. Los precios y el roster poblado respetan el presupuesto Fantasy de 100 M$. La galería cubre el shell y las pantallas de Resumen, Análisis, Mi equipo, Equipo ideal, Mercado, Plan, Directo, Historial, Circuito, Liga, Ajustes, acceso y entrada manual. Cada captura documenta el tema y el viewport usados; la cobertura no implica que cada pantalla se haya contrastado en ambos temas ni sustituye la revisión visual humana.

## Revisión de la entrega — 5 de octubre de 2026

Se abrieron y revisaron los **25 PNG** de esta matriz. La revisión comprobó jerarquía, color de identidad, dorsales, ancho móvil, estados sin datos, tarjetas desplegadas y controles con texto ampliado. Los encuadres muestran el viewport de una pantalla desplazable; no son capturas de página completa.

La revisión detectó y corrigió placas sin anchura acotada en selección y boost, cuadrículas que limitaban el alto de activos, paneles de agenda con distinto ancho, márgenes de estados vacíos, etiquetas seleccionadas sin contraste, palabras partidas en selectores del Ideal y marcas repetidas de posición en el eje de Liga. Plan e historiales usan alineaciones de ancho completo. Las etiquetas largas compactas pueden abreviarse; su semántica conserva el nombre completo.

La suite final pasa **159 pruebas Flutter** y las **6 pruebas Node** de captura de ligas. El análisis estático termina sin incidencias. Las pruebas verifican identidad por alias, cobertura de 22 pilotos/11 constructores, dorsales independientes del ranking, contraste en claro/oscuro y etiquetas seleccionadas realmente renderizadas con Barlow. Se conservan las pruebas de reglas, optimizadores, APIs, persistencia y límites de ligas.

La APK release 1.5.1 usa el código Android 34 y el paquete `com.gpfantasyadvisor.app`. Se verificaron firma compatible con la entrega anterior y fuentes/licencia incluidas. La comprobación instalada en móvil, notificaciones Android y acceso con una cuenta real siguen pendientes; estas capturas no afirman esa validación. La web oficial conserva su diseño.

## Corrección 1.5.2 — comparación con las capturas del teléfono

La evidencia instalada aportada por el cliente mostró que el bloque de Inicio seguía siendo demasiado textual. Se rehizo su anatomía, no solo su paleta: tabla editorial sin panel exterior, puntos grandes, equipo propio resaltado y destacados emparejados. El nombre del GP pertenece a los datos de liga presentados. El estado de sincronización normal no muestra recuentos internos ni explicaciones del feed.

Se regeneró la galería y se añadieron cuatro capturas `home-previous-gp-{dark,light}-360-scale-{1.0,1.3}.png`, con los cuatro nombres largos de la comparación y datos controlados. Se revisaron en ambos temas y tamaños de texto. Los puestos no se parten en dos líneas y los puntos grandes de las tarjetas emparejadas se alinean. Las recomendaciones de Inicio muestran nombres completos; el constructor ocupa todo el ancho disponible.

La suite completa pasa **170 pruebas Flutter y 11 pruebas Node**, y el análisis estático termina sin incidencias. Las nuevas pruebas cubren la importación desde Mi equipo con snapshot sin token, cuerpo JSON bloqueado, rechazo explícito del servicio, cancelación de petición, límite de liga, detalles de jornada terminada frente a jornada actual y consejo x2 con su previsión duplicada.

La captura autenticada en un teléfono Android sigue sin verificarse en este entorno. Las comprobaciones de código y fixtures corrigen fallos concretos y no se presentan como evidencia de una conexión real con la cuenta del cliente. Más detalle en [CORRECCION-RESUMEN-CAPTURA.md](CORRECCION-RESUMEN-CAPTURA.md).

## Corrección 1.5.3 — equipos de liga y captura completa

El resumen usa el color persistido del mismo equipo Fantasy que Mi liga, incluyendo identidades antiguas enlazadas por un alias oficial. Se regeneraron las cuatro capturas de resumen, con cuatro colores distintos, y la galería de Mi liga con cinco pilotos y dos constructores. Se revisaron el resumen oscuro a 360 px, el claro con texto al 130 % y el detalle expandido de la alineación. Las placas de pilotos y constructores conservan sus colores y dorsales deportivos.

Las **187 pruebas Flutter y 21 pruebas Node** pasan; el análisis estático termina sin incidencias. Se verifican la separación entre identificador de equipo y GUID de consulta, la recuperación por alias exacto, alineaciones completas y parciales, cobertura de GP actual y anterior, ligas de más de 20 equipos tras expandir varios equipos por mánager, concurrencia limitada, puntos NoNegative, capitán x2 y visualización de datos del GP correcto. Las pruebas conservan la cobertura de las reglas y de las demás pestañas.

Los campos y las llamadas se contrastaron con los feeds y los chunks públicos oficiales de equipos y ligas. La prueba de captura con la cuenta real sigue pendiente: no hay teléfono conectado ni sesión autenticada disponible en este entorno, y la interacción con el navegador quedó bloqueada por un fallo de la revisión automática por límite de uso. Los puntos individuales de pilotos con cambios por sesiones de Final Fix permanecen pendientes cuando no hay un reparto verificable; el total oficial y la alineación siguen disponibles.

Detalles en [CORRECCION-ALINEACIONES-COLORES.md](CORRECCION-ALINEACIONES-COLORES.md). La APK 1.5.3 mantiene `com.gpfantasyadvisor.app`, código Android 36 y firma compatible para actualizar la instalación anterior. No cambia la aplicación MotoGP.
