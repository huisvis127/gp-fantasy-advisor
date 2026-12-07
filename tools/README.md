# Herramientas de validación

Ejecuta los scripts desde la raíz del repositorio. Son herramientas de desarrollo; no se incluyen en la aplicación Android.

`check-data-sources.ps1` consulta exclusivamente feeds públicos de Jolpica,
OpenF1 y Fantasy, con pausas entre peticiones. Comprueba calendario, prácticas,
vueltas y catálogo actual; no usa sesión privada ni demuestra la captura de ligas.
Ejemplo: `./tools/check-data-sources.ps1 -Season 2026 -Country Mexico -Round 19`.
`-OutputPath` guarda el informe JSON. Requiere PowerShell 7.

`fantasy_temporada.mjs` (Node 18+) guarda los datos públicos de una
temporada de F1 Fantasy en `datos/fantasy/<temporada>/`: precios, puntos,
desglose, estadísticas y la liga. Hay que lanzarlo al acabar cada temporada,
antes de que el Fantasy abra la siguiente. Ver `datos/fantasy/LEEME.md`.
Ejemplo: `node tools/fantasy_temporada.mjs --liga <id-de-tu-liga>`.

```bash
python -m venv tools/.venv
```

Activa el entorno creado: en Windows, `tools/.venv/Scripts/Activate.ps1`; en Linux/macOS, `source tools/.venv/bin/activate`. Después instala los paquetes:

```bash
python -m pip install -r tools/requirements.txt
```

| Script | Uso | Salida |
|---|---|---|
| `backtest.py` | Backtest general walk-forward: entrena en 2023–2024 y valida en 2025 | `docs/reports/backtest_report.md`, JSON de detalle y actualización de `assets/model_weights.json` |
| `session_weights_backtest.py` | Calibración independiente de las ventanas de prácticas con OpenF1 | `docs/reports/session_weights_backtest.json`; consulta sus opciones para exportar pesos |
| `mini_backtest_2026.py` | Experimento histórico pequeño de 2026 | Resultados por consola; conserva su informe histórico en `docs/reports/` |

```bash
python tools/backtest.py --help
python tools/session_weights_backtest.py --help
```

Las calibraciones descargan datos y pueden tardar. El backtest general modifica los pesos del modelo; revisa los informes y el diff antes de incorporar un nuevo resultado. Las cachés locales están excluidas de Git.

## Publicación Android en Google Play

Consulta [`docs/release/GOOGLE-PLAY-ANDROID.md`](../docs/release/GOOGLE-PLAY-ANDROID.md) para el estado y la lista de requisitos. `prepare-play-signing.ps1` crea una clave privada local una vez; `build-play-release.ps1` exige una configuración Firebase para `com.polewisecar.fantasy` y la clave privada para compilar un AAB. `check-android-elf-16k.ps1` comprueba la alineación de segmentos ELF de las bibliotecas nativas dentro de un APK o AAB.

`export-play-upload-certificate.ps1` exporta solo el certificado público y comprueba que la clave/alias pueden abrirse, sin imprimir la contraseña. `check-play-bundle.ps1` comprueba estructura del AAB, firma JAR, coincidencia del certificado de subida y alineación ELF. `prepare-play-package.ps1` reúne una lista explícita de materiales de ficha y revisión en `dist/`; no incluye secretos. Para incorporar el AAB final, pasar `-PlayBundle` con su ruta tras compilarlo y comprobar su identidad en Console. La lista principal está en [`docs/play/LISTA-SUBIDA.md`](../docs/play/LISTA-SUBIDA.md).

`check-android-jni-abi.ps1 -MappingPath build/app/outputs/mapping/release/mapping.txt`
comprueba que R8 conserva los nombres Kotlin que SharedPreferences usa mediante
JNI. `build-play-release.ps1` lo ejecuta automáticamente después de comprobar
el AAB. Esta comprobación detecta el mapa de la compilación que fallaba en el
Pixel 7; no sustituye a probar lectura y escritura de preferencias en Android.

## Rango habitual de puesto

`python tools/rank_uncertainty_backtest.py --season 2025` reutiliza las muestras
y la caché de `backtest.py`, aplica los pesos de `assets/model_weights.json` a una
temporada no usada para calibrarlos y guarda en `assets/rank_uncertainty.json` los
cuartiles del error de puesto en carrera (real − previsto) por tercio de parrilla.
Análisis GP los usa para «suele acabar entre P… y P…». Vuelve a ejecutarlo tras
recalibrar los pesos.

