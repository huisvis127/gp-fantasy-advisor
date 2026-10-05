# Auditoría visual: Circuito y Liga

Aplica la guía común de [diseño F1](GUIA-DISENO-F1.md). Esta revisión cubre las dos pantallas y el detalle expandido de los equipos Fantasy de Liga, incluida la separación entre identidad deportiva y paleta personal del manager.

## Circuito

| Punto | Antes | Después | Comprobación |
|---|---|---|---|
| GP y calendario | Hero con tratamiento distinto y selector separado de la ficha. | Panel mate `RefCard` y cabecera de sección uniforme; la vista previa alimenta circuito, récord, ganadores y resultados sin cambiar el GP activo. | Widget a 360 px selecciona otro GP y comprueba que `selectedRoundProvider` no cambia. |
| Agenda | Sesiones en filas planas; los horarios desconocidos podían destacar igual que una hora confirmada. | Agenda en panel estándar; hora local legible y texto pendiente explícito cuando la fuente no publica hora. | `RaceSession.localDateTime == null` mantiene «hora pendiente», nunca inventa medianoche. |
| Vuelta récord | Tiempo, piloto y enlace con énfasis cromático general. | Tiempo y piloto en panel mate, piloto con placa de identidad F1 y enlace a la fuente oficial; estado no verificado conserva su explicación. | Catálogo con fuente, trazabilidad y estado sin registro. |
| Historial y dominio | Lista compacta de temporadas y ganadores. | Dominancia separada como dato de las cinco últimas ediciones; filas incluyen temporada, placa del ganador y escudería. | Los datos siguen viniendo de resultados Jolpica completados. |
| Resultados | Solo se mostraban diez filas y el equipo aparecía como texto secundario. | Tabla completa del GP, puesto final separado de placa/dorsal, puntos con unidad y escudería con identidad deportiva. La ausencia de puesto queda en «—». | No se deduce DNF de un puesto ausente; el tooltip conserva el estado oficial. |
| Mapa de puntos | Recortado a diez competidores, sin diferencia entre cero y dato no publicado. | Incluye los pilotos y constructores disponibles, todos los GP cargados y tooltips con nombre, ronda y estado. Cero oficial queda como `0`; ausencia como `—`. | Prueba widget confirma 22 filas, cero de R1 y celda pendiente de R2. |
| Telemetría y afinidad | Nombres en texto sin el sistema deportivo. | Placas F1 con número real y colores de constructor; el orden de afinidad continúa como dato independiente. | ID desconocido no recibe dorsal sintético. |

## Liga

| Punto | Antes | Después | Comprobación |
|---|---|---|---|
| Acceso y selección | Hero diferenciado, picker de liga dentro de una tarjeta con el tratamiento anterior. | Panel de acceso y selector usan el mismo `RefCard`, escala de sección, forma y tipografía. | Estados sin sesión, carga, error y límite conservan los mensajes y acciones. |
| Clasificación | Filas con panel independiente y color fuerte en el texto. El puesto se completaba con el índice visual cuando faltaba. | Cada expansión comparte el panel estándar; el color manager permanece como borde y franja identificadora. El puesto se muestra separado y ausente como «—». | Widget de detalle comprueba puesto real, marcador neutro y acento personalizado. |
| Detalle por GP | Resumen plano por equipo con nombres y puntos sin identidad deportiva. | La expansión ordena puntos de GP, pilotos y constructores con placa F1, multiplicador y desglose por sesión; puntuación pendiente continúa como «Pendiente». | No se reemplaza un dato nulo por cero; dorsal desconocido muestra «—». |
| Duelo | Diferencial y amenaza como frases compactas con poca jerarquía. | Cada activo usa placa deportiva; su porcentaje de selección queda como métrica aparte. Los colores de liga siguen asociados a la identidad del equipo Fantasy. | Porcentajes y equipo propio/no elegido se mantienen sin alterar los datos. |
| Gráficas | Leyenda, curvas y ejes compartían texto pequeño; puntos y posición tenían el mismo patrón visual. | Dos paneles `RefCard` separados para puntos y puesto. Leyenda estable mantiene los colores seleccionados para cada equipo Fantasy; ejes usan la tipografía común. | Mismos eventos y series del modelo de analítica, sin cambiar cálculos. |
| Medallero | Tabla con nombres, medallas y divisores de estilo anterior. | Cabecera y filas uniformes, cifras alineadas y colores semánticos oro/plata/bronce; el color del equipo sigue visible junto al nombre. | Orden oro, plata y bronce continúa igual. |

## Verificación

- `test/ui/circuit_screen_test.dart` cubre el viewport 360 px, la vista previa sin mutar el GP activo, 22 identidades y cero frente a dato no publicado. Incluye inicialización de locale español.
- `test/ui/league_team_weekend_details_test.dart` cubre expansión, puntos con multiplicador, dorsal desconocido separado de posición y persistencia del acento elegido.
- Revisión estática de cambios y `git diff --check` completadas durante la edición.
- Las pruebas de Circuito y Liga se ejecutaron en la suite coordinada. La cobertura de capturas, su revisión y los límites en dispositivo están en VERIFICACION-VISUAL.md.
