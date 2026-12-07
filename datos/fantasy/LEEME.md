# Datos de temporada de F1 Fantasy

Copia de los datos públicos del F1 Fantasy oficial, una carpeta por
temporada, para sacar datos curiosos y calibrar la app. **El Fantasy reutiliza
las mismas direcciones cada temporada**: cuando arranca la nueva, los datos
de la anterior dejan de estar en la web. Esta carpeta es la única copia.

## Cómo se descarga

```powershell
node tools/fantasy_temporada.mjs --liga <id-de-tu-liga>
```

- `--liga` es el id de la liga privada; está en `<temporada>/raw/liga/liga.json`
  de la temporada anterior. Sin él se descarga todo menos la liga.
- `--salida` cambia la carpeta raíz (por defecto `datos/fantasy`).
- Sin login: solo lee los feeds públicos `fantasy.formula1.com/feeds/…` que
  usa la propia web. Son unas 90 peticiones y tarda menos de un minuto.
- Se puede repetir; sobrescribe la carpeta de la temporada en curso.
- **Hay que lanzarlo al acabar cada temporada, antes de que el Fantasy abra la
  siguiente** (normalmente en febrero).

## Privacidad: la liga no se sube a git

El repositorio es público. Los ficheros de la liga llevan los nombres e ids de
los otros mánagers, así que `.gitignore` los deja fuera:
`<temporada>/raw/liga/` y `<temporada>/csv/liga_*.csv`. **Solo existen en este
ordenador**: haz una copia aparte si quieres conservarlos.

## Qué hay en `<temporada>/`

`descarga.json`: cuándo se descargó, cuántas jornadas, la liga y el número de
peticiones.

### `csv/` — listo para analizar

| Fichero | Una fila por | Columnas clave |
|---|---|---|
| `precios_y_puntos_por_gp.csv` | piloto o constructor y GP | precio, precio_anterior, puntos_gp, puntos de clasificación/sprint/carrera, puntos_acumulados, seleccion_pct, capitan_pct, adelantamientos_pts, dnf_pts, dotd_pts, valor_por_millon |
| `resumen_temporada.csv` | piloto o constructor | puntos_total, media_por_gp, mejor_gp, peor_gp, precio_inicial, precio_final, cambio_precio, puntos_por_millon, selección y capitán medios |
| `desglose_puntos_por_gp.csv` | evento puntuable de cada GP | evento (posición, adelantamientos, DNF, pit stop, DOTD…), frecuencia, puntos |
| `liga_por_gp.csv` | equipo de la liga y GP | puesto_gp, puntos_gp, acumulado, puesto_general |
| `liga_alineaciones.csv` | elegido de cada equipo y GP | equipo, elegido (piloto o constructor) |

Notas:

- `jornada` es el número de GP del Fantasy (en 2026, del 1 al 23).
- Hay dos «Liam Lawson» (Racing Bulls y Red Bull) y pilotos reserva con 0
  puntos. Usa siempre la columna `id`, no el nombre.
- `puntos_gp` es la suma de clasificación, sprint y carrera.
- La alineación de la liga no indica el capitán. Los puntos del equipo
  (`puntos_gp`) ya incluyen capitán, boosters y penalizaciones por cambios.

### `raw/` — JSON originales tal cual

- `calendario.json`: jornadas, sesiones y estados.
- `jornadas/NN.json`: catálogo de cada GP (precios, puntos, % selección).
- `pilotos/<id>.json`: ficha de cada piloto o constructor con el desglose por
  jornada.
- `estadisticas_pilotos.json`, `estadisticas_constructores.json`: rankings
  de temporada del Fantasy.
- `fin_de_temporada.json`: resumen global (mejores mánagers, equipo ideal…).
- `boosters.json`, `limites.json`: reglas de la temporada.
- `liga/general.json`, `liga/NN.json`: clasificación general y tabla de cada
  GP de la liga, con la alineación de cada equipo.
