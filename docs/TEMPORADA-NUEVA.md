# Cambio de temporada

Qué hace la app sola y qué hay que revisar a mano cada año.

## Automático

- **Temporada actual** (`lib/core/season.dart`): enero sigue siendo la
  temporada anterior. El 1 de febrero la app pasa a la del año: sincroniza
  su calendario y deja las dos anteriores como historial.
- **Clasificación de pilotos y constructores**: sale de Jolpica para la
  temporada actual. Antes de la primera carrera usa la de la temporada
  anterior; sin red, la copia de `assets/*_standings_2026.json`.
- **Liga**: la captura guarda la temporada que publica el Fantasy. Mientras
  no se capture la nueva, Resumen enseña el último GP de la liga con su año
  («Abu Dhabi Grand Prix 2026») y pide capturarla cuando abra el Fantasy. El
  refresco automático no mezcla jornadas de temporadas distintas.

## A mano, cuando el Fantasy abra la temporada (normalmente en febrero)

1. **Guardar la temporada que acaba** antes de que el Fantasy la borre:
   `node tools/fantasy_temporada.mjs --liga <id>` (ver
   `datos/fantasy/LEEME.md`). La de 2026 ya está guardada.
2. **Parrilla**: pilotos, equipos, dorsales y colores en
   `lib/core/team_colors.dart` y `lib/core/f1_visual_identity.dart`. Revisar
   también los alias de nombres del Fantasy en
   `FantasyApi._canonicalAssetId`.
3. **Reglas del Fantasy**: tabla de puntos `assets/scoring_2026.json`,
   presupuesto, límites y boosters en `lib/core/constants.dart`, y la
   variación de precios en `lib/domain/engine/price_forecast_engine.dart`.
   Si cambian, crear el fichero del año nuevo y apuntar a él en `AssetPaths`.
4. **Copia offline de la clasificación**: `assets/*_standings_2026.json` ya
   tiene la clasificación final de 2026. Al acabar 2027, cambiarla por la
   final de 2027 (`https://api.jolpi.ca/ergast/f1/<año>/driverStandings.json`
   y `constructorStandings.json`), dejando solo los pilotos de la parrilla:
   la prueba `f1_visual_identity_test` exige que todos tengan identidad.
5. **Modelo**: recalibrar con la temporada terminada (`tools/backtest.py` y
   `tools/session_weights_backtest.py`).
6. **Récords de vuelta**: `lib/data/sources/circuit_lap_record_catalog.dart`.
7. **Liga**: comprobar si el Fantasy mantiene el id de la liga o hay que crear
   una nueva o unirse a ella, y capturarla desde la app.
