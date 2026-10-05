# Guía de diseño F1 — Racing editorial

Versión 1.5.3. Aplicable a toda la app, incluidas las funciones nuevas. Referencia: «Análisis GP · Fantasy MotoGP.html» y comparación de las dos APK en las capturas de teléfono aportadas por el cliente. Paneles mates, cabeceras condensadas, identidad deportiva y números grandes, adaptados a F1. Las reglas deportivas y cálculos Fantasy permanecen separados del diseño.

## Colores de interfaz

Estos valores son los de `lib/core/theme.dart`. Ninguna pantalla debe crear una paleta propia.

| Uso | Modo claro | Modo oscuro | Regla |
|---|---|---|---|
| Fondo de pantalla | `#DDE1E4` | `#0E1114` | Un solo fondo, sin halos ni degradados. |
| Panel / tarjeta / modal | `#FFFFFF` | `#1A1E22` | Fondo sólido en todas las tarjetas. |
| Zona secundaria / barras sin rellenar | `#E6E9EC` | `#2A3036` | Dentro de tarjetas; no otra familia de tarjetas. |
| Zona de énfasis neutro | `#D7DDE2` | `#353D45` | Totales y bloques de detalle. |
| Texto principal / selección / acción | `#12161A` | `#EEF0F2` | Títulos, cifras, pestaña activa y botón principal. |
| Texto sobre acción | `#FFFFFF` | `#12161A` | Nunca rojo sobre rojo ni gris sobre gris. |
| Texto secundario | `#5B636B` | `#AAB3BA` | Contexto, unidades y fuentes; también sustituye el gris tenue anterior. |
| Borde de panel | `#C6CBD0` | `#3B444D` | 1 px; todos los paneles. |
| Borde de campo / foco | `#858F98` | `#697680` | Foco de campo: 2 px de tinta principal. |
| Acento de marca | `#C82A20` | `#FF6358` | Detalle racing de cabecera; no identifica a Ferrari. |
| Información / enlace | `#00677A` | `#78D5E8` | Nota informativa, fuente, acción secundaria. |
| Positivo | `#00724F` | `#62D6A7` | Ganancia, subida o estado confirmado como correcto. |
| Atención | `#865300` | `#FFCD70` | Cierre, disponibilidad limitada o revisión pendiente. |
| Error / negativo | `#B5243C` | `#FF8594` | Error real, pérdida o penalización. |
| Medalla oro | `#806000` | `#EBC66F` | Posición deportiva / medallero, no recomendación genérica. |
| Medalla plata | `#596675` | `#B9C5D0` | Medallero. |
| Medalla bronce | `#97531B` | `#DCA375` | Medallero; no usa el color de atención. |

Los antiguos nombres internos `lime`, `cyan`, `violet`, `glass` se conservan como alias de compatibilidad; ya no generan otro estilo visual. El diseño no usa resplandor, vidrio, arcoíris ni sombras de colores.

## Identidad deportiva

La fuente única es `lib/core/team_colors.dart` y el resolvedor `lib/core/f1_visual_identity.dart`. La tabla completa está en [IDENTIDADES-F1.md](IDENTIDADES-F1.md).

- Ferrari mantiene su color en placas, pilotos, constructores, históricos, tablas y gráficos deportivos. Lo mismo se aplica a todas las escuderías. Claro y oscuro no cambian la librea.
- Un piloto hereda el color de su escudería y conserva el dorsal registrado para la temporada. No se toma el puesto del ranking como dorsal. Por ejemplo, Leclerc es siempre **16** y Hamilton **44**, independientemente de su clasificación.
- IDs, nombres comerciales y alias de un mismo equipo resuelven una identidad: «Ferrari» y `ferrari`; «Red Bull Racing» y `red_bull`; «Racing Bulls» y `rb`.
- La placa deportiva usa el color de la escudería, un bloque de dorsal y nombre condensado. En espacios compactos se muestra el apellido; el lector de pantalla recibe el nombre completo. Los constructores llevan código, no un dorsal ficticio.
- Si no hay identidad o dorsal verificado se indica **—**, con color neutro. No se asigna un número por índice ni un color aleatorio.
- Los colores elegidos por usuarios para sus **equipos Fantasy de liga** permanecen estables por equipo y liga: el resumen inicial, Mi liga, las gráficas y el medallero usan el mismo color guardado. Las identidades antiguas se reconocen por sus alias. Los pilotos de sus alineaciones siguen usando sus colores deportivos.
- El registro está versionado para **2026**. Debe revisarse al cambiar de temporada, alineación o dorsal; no se presupone que la identidad deportiva sea eterna.

## Tipografía y números

**Barlow Condensed** para títulos, placas y cifras destacadas; **Barlow** para explicaciones, formularios y unidades. Ambas incluidas localmente en la APK, con licencia OFL. No se descargan al abrir una pantalla.

| Elemento | Tamaño orientativo | Peso y uso |
|---|---|---|
| Título de GP / pantalla | 28–38 px | Condensed 800; hasta dos líneas. |
| Cabecera de sección | 24 px | Condensed 800, mayúsculas. |
| Cifra principal / puntos | 34 px | Condensed 800, cifras tabulares. |
| Nombre / título de fila | 19–22 px | Condensed 700–800. |
| Cuerpo | 14–15 px | Barlow 400; interlineado 1,4. |
| Contexto, precio y fuente | 12–13 px | Barlow 400–600. |
| Etiqueta / unidad | 11–12 px | Barlow 600; espaciado moderado. |

Los datos numéricos mantienen unidad, precisión y significado: dorsal sin decimales; precio con `M$`; puntos con `pts`; fecha en hora local; `×2` como multiplicador. **Ausente no equivale a cero.** Un cero publicado puede mostrarse como 0; un dato pendiente se indica con — y su estado. Las cifras aumentan de tamaño por jerarquía, no cambian de color al azar.

## Espaciado, forma e interacción

Margen de pantalla 16 px; relleno de tarjeta 16 px, fila compacta 12 px. Escala 4 / 8 / 16 / 24 / 32 px. Separación entre tarjetas 8–16 px y entre secciones 24 px. Paneles de radio **8 px**; campos y botones **4 px**; etiquetas **2 px**; modales **12 px**.

Controles táctiles de al menos **44 × 44 px**. Los botones muestran estado deshabilitado o carga, no permiten pulsaciones que ignoren las restricciones Fantasy. Filas pulsables usan respuesta de tinta y semántica de botón; pestañas informan selección. El texto puede crecer y partirse en líneas; no se recorta para mantener una altura decorativa. Tablas anchas se desplazan horizontalmente.

## Componentes únicos

| Componente | Anatomía y uso |
|---|---|
| Panel estándar `RefCard` | Superficie sólida + borde 1 px + radio 8 + relleno común. Sin sombra ni degradado. |
| Cabecera principal `HeroCard` | Mismo panel; pequeño detalle racing y jerarquía de GP / total. No es otra paleta. |
| Sección `SectionHead` | Contexto pequeño + título condensado + acción opcional. Mismo patrón en todas las pestañas. |
| Placa `RacingIdentityBadge` | Dorsal o código + nombre, con identidad única y contraste del constructor. |
| Ranking `RankingRow` | Puesto separado + placa + contexto/precio + puntos/unidad; detalle bajo una línea divisoria. |
| Activo `AssetCard` | Rol piloto/constructor + placa + contexto. ×2 y puesto del slot no sustituyen dorsal. |
| Recomendación `RecCard` | Tipo de consejo + identidad + motivo/valor. El color del consejo no recolorea al piloto. |
| Resumen de jornada `PreviousGrandPrixSummary` | Cabecera del GP de la liga capturada, tabla editorial sin panel exterior, puestos grandes y puntos destacados. Equipo propio con fondo secundario y borde de marca. Total y posición de temporada en segundo plano, únicamente si están publicados. |
| Destacados de jornada | Dos paneles contiguos, borde superior positivo/negativo, dorsal y color del registro, nombre completo y puntos de Fantasy grandes alineados. El multiplicador del mánager se respeta; no se recalculan reglas de MotoGP. |
| Métrica / total `TotalPill` | Cifra principal y unidad sobre zona secundaria; sin luz neón. |
| Etiqueta `TagChip` | Rectángulo pequeño, radio 2; borde y texto semánticos. No equivale a control pulsable. |
| Selector / campo | Etiqueta arriba + campo sólido + foco común; opciones en modal diseñado. |
| Pestañas `SubTabs` | Inactiva panel; activa tinta y texto inverso. Selección también indicada semánticamente. |
| Nota / estado `StatusBanner` | Icono de información, correcto, atención o error + texto + reintento si procede. No se marca como correcto un dato pendiente. |
| Desplegable / histórico | Cabecera con GP, etapa/fecha y valor; expansión con activos, movimientos y fuente usando la misma tarjeta. |
| Tabla / mapa | Cabecera neutra, filas separadas, identidad deportiva, números alineados y estado explícito de ausencias. |
| Gráficos | Colores del objeto representado, leyenda estable, fondo de panel y ejes secundarios legibles. |
| Modal / diálogo / aviso | Mismos tokens y fuentes, título claro, acción principal única y cierre visible. |

`GlassCard` y `NeonBadge` delegan en los componentes actuales; no pueden conservar un segundo diseño. Los widgets Material de apoyo (campos, chips, tablas, diálogos, switches y desplegables) reciben el mismo tema global.

## Jerarquía del Resumen

La tabla pertenece al GP indicado por la captura privada, aunque el calendario público ya tenga otra carrera terminada. El encabezado nunca presenta los puntos de Bahrain como resultados de Azerbaijan. La clasificación muestra puesto de jornada, nombre y puntos de jornada; debajo, posición y total de temporada si constan en la fuente. No se fabrican totales ni se convierte una puntuación ausente en cero.

El estado normal de sincronización ocupa una línea: «Actualizado (hora)». No muestra recuentos internos de calendarios/resultados ni párrafos sobre feeds sin incidencias. Las exclusiones oficiales solo aparecen si existen registros explícitos, con el GP al que pertenecen. Si faltan alineaciones, se ofrece una acción «Actualizar liga»; no se dibujan destacados ficticios.

Las recomendaciones utilizan nombres completos y cifras previstas con unidad. El consejo «Capitán x2» presenta el doble de la previsión del piloto. En tarjetas editoriales, `RacingNumberBadge` identifica dorsal o código con la misma paleta que las placas del resto de la app.

## Cobertura punto por punto

Esta guía cubre **Resumen, Análisis, Mi equipo, Equipo ideal, Mercado, Plan, Directo, Historial, Circuito, Liga, Ajustes, entrada manual, acceso y controles nativos del navegador oficial**. Incluye carga, error, sin datos, caché, sesión caducada, captura parcial, selección, expansión y formularios deshabilitados. La web oficial incrustada conserva el diseño de F1; sus controles nativos sí siguen esta guía.

Los inventarios específicos registran la revisión de cada bloque: [Inicio/Análisis/Mercado](AUDITORIA-INICIO-ANALISIS-MERCADO.md), [Fantasy](AUDITORIA-FANTASY.md), [Circuito/Liga](AUDITORIA-CIRCUITO-LIGA.md) y [Shell/Ajustes/Directo/Acceso](AUDITORIA-SHELL-AJUSTES-DIRECTO-ACCESO.md).

## Comprobación antes de entregar

La revisión de código confirma uso de componentes y registro; no sustituye a una comprobación visual. La entrega distingue capturas reales de widgets con datos de prueba de una prueba instalada en un móvil. Se revisan capturas en claro y oscuro, anchura 360 px, escala de texto ampliada, tarjetas expandidas y datos ausentes. Los cambios de identidad, contraste o controles requieren pruebas correspondientes. Las reglas, cuotas y puntuación F1 no se ajustan para encajar en el diseño.
