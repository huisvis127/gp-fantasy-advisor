# Paridad con Polewise Moto 1.9.30 (88)

Fecha: 2026-12-03. Referencia: `D:\codigo\local\motogp\01_proyectos_importantes\App android liga fan\PoleWiseGP`
(rama `maintenance/proyecto-ordenado-1.9.22`, `CHANGELOG.md` «Pendiente de publicar» y entregas 84–88).

Decisión: Polewise car sigue en Flutter. De Polewise Moto se copian funciones y diseño, no código
(Moto es Java + WebView `dashboard.html` + Python/Chaquopy). Las reglas, el login y los datos de F1
se mantienen.

Equivalencias de reglas: Oro/Plata de MotoGP → 5 pilotos + 2 escuderías de F1; Q2 · Sprint · Carrera →
Clasificación · Sprint · Carrera; Rider/Golden/Super Boost → DRS Boost y chips de F1
(Wildcard, Limitless, Final Fix, Extra DRS, Autopilot, No Negative).

Esta entrega (2026-12-03) añade #1, #7, #10 (temporada), #13, #17 y #18, con pruebas en
`test/domain/moto_parity_test.dart` y `test/domain/prediction_engine_test.dart`, y capturas
`design-previews/analysis-02-*.png` y `league-05-last-gp-podium-dark-360.png`. Sin probar todavía en un teléfono.

Estado: ✅ tiene · 🟡 parcial · ❌ falta · ➕ sólo en F1.

| # | Función de Moto 88 | Polewise car | Dónde / nota |
|---|---|---|---|
| 1 | Diseño neón (Syne, DM Sans, JetBrains Mono; lima, cian, violeta, magenta; resplandor de página) | 🟡 | `lib/core/theme.dart`. JetBrains Mono no estaba incluida hasta 2026-12-04 (500 y 800, sacadas de las woff2 de Moto). Tokens, carcasa, antetítulos y Análisis ya son de Moto; el resto de pantallas conserva componentes del diseño editorial anterior |
| 2 | Resumen: próximo GP, cuenta atrás y horarios desde el lunes tras la carrera | ✅ | `home_screen.dart` |
| 3 | Resumen: enlace para editar el equipo en el Fantasy oficial | ✅ | `external_links.dart` |
| 4 | Resumen: trazado del circuito con vuelta comparada de dos pilotos animada | ✅ | `circuit_lap_card.dart` con posiciones reales de OpenF1 `location` (Moto estima por curvatura). Sesión: Clasif. > Clasif. Sprint > Libres; antes del GP, clasificación del año anterior en el mismo circuito (2026-12-04) |
| 5 | Mi liga: clasificación, puntos del último GP y equipos | ✅ | `league_screen.dart` |
| 6 | Mi liga: Tendencia y Campeonato por GP | ✅ | `_TrendSection`, `_MedalTable` |
| 7 | Mi liga: podio del último GP, animado al aparecer y al tocarlo | ✅ (esta entrega) | `league_podium_duel.dart` |
| 8 | Mi liga: ligas de más de 15 equipos (14 primeras + tu puesto) | ✅ | Hasta 30 equipos, liga completa; más de 30, vista parcial con una sola petición y sin historial (`league_partial_board.dart`, 2026-12-04) |
| 9 | Mi liga: recuperar de la API los GPs cerrados que falten a un manager | 🟡 | `sync_checkpoints.dart`; sin backfill por manager |
| 10 | Duelo: temporada en espejo y plantillas lado a lado con el rival | ✅ | `league_podium_duel.dart`; plantillas del GP mostrado en Mi liga (2026-12-04) |
| 11 | «Ver su temporada» de un manager (plantillas por GP, más usados, fichajes) | ❌ | Requiere plantillas históricas de rivales |
| 12 | Análisis GP: predicción por piloto con confianza | ✅ | `predictions_screen.dart` |
| 13 | Análisis GP: barra por sesión (Q2 · Sprint · Carrera → Clasif. · Sprint · Carrera) | ✅ (esta entrega) | `session_points_bar.dart` |
| 14 | Análisis GP: rango habitual (cuartiles del backtest) y carta que gira | ✅ | Rango de carrera con cuartiles de 2025 fuera de muestra (`tools/rank_uncertainty_backtest.py` → `assets/rank_uncertainty.json`); `session_flip_card.dart` (2026-12-04). Sin rango de clasificación ni Sprint |
| 15 | Análisis GP: pista de sesiones FP1 → FP2 → FP3 con quién sube o baja | 🟡 | «Inteligencia de sesión» en Circuito |
| 16 | Pesos Aficionado / Profesional, restaurar calibrados | ✅ | `user_weights.dart` |
| 17 | Profesional: elegir con casillas qué pareja de pesos se compensa | ✅ (esta entrega) | `user_weights.dart`, `predictions_screen.dart` |
| 18 | Aplicar pesos confirma si cambiaron posiciones o puntos previstos | ✅ (esta entrega) | `predictions_screen.dart` |
| 19 | Fantasy · Mi equipo con presupuesto, uno o dos cambios y equipo perfecto | ✅ | `my_team_screen.dart`, `ideal_screen.dart` |
| 20 | Planificador de Boosts | ✅ | `strategy_screen.dart` con chips de F1 |
| 21 | Resultados por GP y equipo propio de la app (PoleWise Team) comparado | ✅ | `history_screen.dart` («Dos trayectorias») |
| 22 | Campeonato Mundial y Campeonato Fantasy por piloto/equipo | 🟡 | Mundial sí; Fantasy en `fantasy_standings_provider` sin pantalla propia |
| 23 | Tarjeta única de piloto/equipo/constructor en todas las pantallas | 🟡 | Análisis usa la tarjeta de Moto (`analysis_pick_card.dart`: fondo y borde del equipo, dorsal en pastilla, barra gruesa por sesión, giro con celdas por sesión). `racing_identity_badge.dart` usa ya el mismo estilo (fondo del equipo, dorsal en pastilla) en Fantasy, Mi liga, Campeonato y Resumen |
| 24 | Recordatorios de cierre de equipo | ✅ | `alert_service.dart` |
| 25 | Cinco idiomas (es, en, de, it, id) | 🟡 | Configurados; quedan textos fijos en español |
| 26 | Estadísticas y fallos opcionales con consentimiento | ✅ | `usage_telemetry.dart` |
| 27 | Tablet: ancho completo y dos columnas desde 840 px | 🟡 | Adaptación desde 600 px, sin dos columnas |
| 28 | Caché offline de las vistas principales | ✅ | Drift + `sync_status.dart` |
| — | Live timing, mercado de precios, Windows | ➕ | Se conservan |

## Orden de trabajo restante

1. ~~Plantillas lado a lado en el Duelo (#10)~~ hecho 2026-12-04 (captura `league-06-duel-rosters-dark-360.png`).
2. ~~Ligas grandes (#8)~~ hecho 2026-12-04 (captura `league-07-large-league-dark-360.png`). Falta el backfill por manager (#9).
3. ~~Rango por cuartiles y carta que gira (#14)~~ hecho 2026-12-04 (la carta que gira está ahora dentro de la tarjeta de Moto; capturas `analysis-02/03`). Pendiente: rangos de clasificación y Sprint (el backtest sólo tiene puestos de carrera por piloto).
4. ~~Trazado y vuelta comparada (#4)~~ hecho 2026-12-04 (capturas `home-05/06-lap-ghosts-*.png`; comprobado con la clasificación real de Monza 2025, sin guardar esos datos).
5. Diseño de Moto pantalla a pantalla (#1, #23). Hecho 2026-12-04: carcasa (marca en lima, ajustes en botón cuadrado, iconos de contorno), antetítulos lima, títulos sin mayúsculas, tarjeta hero con degradado, y Análisis completo (pista FP1→FP3, tarjeta de piloto, leyenda; capturas `analysis-02/03`). También hecho 2026-12-04: Resumen (GP anterior en tarjetas de manager con franja del equipo, «Lo mejor y lo más flojo» con acento verde/rojo, picks con fondo del equipo), dorsal en pastilla y nombre de pila sobre apellido en todas las pantallas (`racing_identity_badge.dart`), pestañas internas con pista oscura y activa en lima, y títulos de las traducciones sin mayúsculas. Pendiente: repasar pantalla a pantalla en el móvil.
6. «Ver su temporada» (#11), tablet a dos columnas (#27), textos traducidos (#25).
