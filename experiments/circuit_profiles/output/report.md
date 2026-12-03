# Experimento de perfiles por circuito — sin integración

Fecha: 14 de octubre de 2026. Fuentes: respuestas locales de Jolpica (2021–2025) y OpenF1 (2023–2025).

## Resultado para decidir

**Esta prueba no demuestra una ventaja suficiente para integrar el cambio.** En 18 GP de 2025 con prácticas, los perfiles por familia ganan +5,39 puntos proxy/GP tras FP2 y +1,33 tras FP3, pero sus intervalos incluyen cero. Los perfiles por circuito ganan +3,44 tras FP2 y pierden -0,83 tras FP3; con más simulaciones, la pérdida de FP3 pasa a -3,22. Las variantes elegidas previamente con 2024 pierden puntos en 2025. No se ha integrado nada en la app.

Son alineaciones simuladas sin presupuesto histórico. La ventaja económica real en Fantasy sigue sin medirse. Han pasado 17 pruebas, una reproducción exacta y un control con 10.000 simulaciones.

## Qué se compara

La referencia reproduce las características, agregados de tandas y puntos esperados del motor actual, con los pesos predeterminados de la interfaz. No usa los scripts antiguos como referencia. Los pesos personalizados de un dispositivo no están disponibles.

Desarrollo: ajuste con 2023 y selección de variante con 2024. Después se reajustan los perfiles con 2023–2024 y se evalúan todas las variantes en 2025, sin elegir la ganadora con 2025. Esta temporada ya se había utilizado en validaciones anteriores del proyecto: los resultados son evidencia exploratoria, no una confirmación prospectiva independiente.

Los perfiles se regularizan hacia el global mediante n/(n+8). Las familias son hipótesis fijas de diseño, no una clasificación deportiva oficial. Confianza: recuento de vueltas limpias y vueltas en tandas; no estima combustible, neumáticos ni meteorología.

## Resultados de 2025

Puntos = proxy con la tabla de reglas de la app congelada: clasificación, carrera, posiciones ganadas/perdidas, vuelta rápida y DNF. Se eligen cinco pilotos, dos constructores y un piloto ×2 **sin presupuesto ni costes de cambios**. Estas cifras no equivalen a una ganancia real de F1 Fantasy. No se reconstruyen adelantamientos, DOTD, boxes ni Sprint.

### preweekend

Variante seleccionada antes de 2025: **Familias + confianza + mayor recencia**.

| Variante | GP | Spearman | Acierto top-5 | Puntos proxy/GP | Δ puntos/GP | IC 95 % de Δ | G/E/P |
|---|---:|---:|---:|---:|---:|---|---|
| Actual (pesos predeterminados) | 24 | 0.584 | 70.8% | 218.88 | — | — | — |
| Recalibración global | 24 | 0.584 | 70.0% | 219.38 | +0.50 | [-1.83, +3.79] | 2/19/3 |
| Perfiles por familia | 24 | 0.584 | 70.0% | 219.79 | +0.92 | [-1.17, +4.12] | 2/20/2 |
| Perfiles por circuito con regularización | 24 | 0.585 | 70.0% | 219.38 | +0.50 | [-1.83, +3.79] | 2/19/3 |
| Confianza de prácticas | 24 | 0.584 | 70.8% | 218.88 | +0.00 | [+0.00, +0.00] | 0/24/0 |
| Familias + confianza | 24 | 0.584 | 70.0% | 219.79 | +0.92 | [-1.17, +4.12] | 2/20/2 |
| Familias + confianza + mayor recencia | 24 | 0.581 | 70.0% | 217.71 | -1.17 | [-5.71, +3.75] | 2/17/5 |

La variante elegida con 2024 obtiene -1.17 puntos proxy/GP en 2025; IC 95 % [-5.71, +3.75].

#### Carrera a carrera: variante seleccionada

| Ronda | GP | Δ puntos proxy | Δ Spearman |
|---:|---|---:|---:|
| 1 | Australian Grand Prix | +0.0 | +0.021 |
| 2 | Chinese Grand Prix | +0.0 | -0.007 |
| 3 | Japanese Grand Prix | +0.0 | +0.031 |
| 4 | Bahrain Grand Prix | +0.0 | +0.014 |
| 5 | Saudi Arabian Grand Prix | +0.0 | -0.010 |
| 6 | Miami Grand Prix | -2.0 | -0.015 |
| 7 | Emilia Romagna Grand Prix | +0.0 | +0.011 |
| 8 | Monaco Grand Prix | +0.0 | +0.004 |
| 9 | Spanish Grand Prix | -6.0 | -0.017 |
| 10 | Canadian Grand Prix | +0.0 | +0.000 |
| 11 | Austrian Grand Prix | +3.0 | +0.012 |
| 12 | British Grand Prix | +0.0 | +0.055 |
| 13 | Belgian Grand Prix | +0.0 | +0.014 |
| 14 | Hungarian Grand Prix | +39.0 | -0.026 |
| 15 | Dutch Grand Prix | +0.0 | +0.047 |
| 16 | Italian Grand Prix | +0.0 | -0.055 |
| 17 | Azerbaijan Grand Prix | +0.0 | +0.056 |
| 18 | Singapore Grand Prix | -8.0 | -0.068 |
| 19 | United States Grand Prix | +0.0 | -0.002 |
| 20 | Mexico City Grand Prix | +0.0 | +0.004 |
| 21 | São Paulo Grand Prix | -36.0 | -0.053 |
| 22 | Las Vegas Grand Prix | -18.0 | -0.017 |
| 23 | Qatar Grand Prix | +0.0 | +0.011 |
| 24 | Abu Dhabi Grand Prix | +0.0 | -0.065 |

#### Selección con 2024

| Variante | Objetivo de selección | Puntos proxy/GP |
|---|---:|---:|
| Actual (pesos predeterminados) | 0.8671 | 202.29 |
| Recalibración global | 0.8705 | 203.46 |
| Perfiles por familia | 0.8740 | 203.12 |
| Perfiles por circuito con regularización | 0.8705 | 203.46 |
| Confianza de prácticas | 0.8671 | 202.29 |
| Familias + confianza | 0.8740 | 203.12 |
| Familias + confianza + mayor recencia | 0.8821 | 212.58 |

### fp2

Variante seleccionada antes de 2025: **Familias + confianza + mayor recencia**.

| Variante | GP | Spearman | Acierto top-5 | Puntos proxy/GP | Δ puntos/GP | IC 95 % de Δ | G/E/P |
|---|---:|---:|---:|---:|---:|---|---|
| Actual (pesos predeterminados) | 18 | 0.588 | 72.2% | 211.22 | — | — | — |
| Recalibración global | 18 | 0.583 | 72.2% | 214.39 | +3.17 | [-0.50, +8.94] | 3/14/1 |
| Perfiles por familia | 18 | 0.590 | 73.3% | 216.61 | +5.39 | [-0.50, +12.72] | 4/12/2 |
| Perfiles por circuito con regularización | 18 | 0.587 | 72.2% | 214.67 | +3.44 | [+0.00, +9.17] | 3/15/0 |
| Confianza de prácticas | 18 | 0.574 | 70.0% | 213.22 | +2.00 | [-4.11, +9.72] | 2/13/3 |
| Familias + confianza | 18 | 0.572 | 68.9% | 215.83 | +4.61 | [-3.39, +14.28] | 3/12/3 |
| Familias + confianza + mayor recencia | 18 | 0.575 | 68.9% | 210.00 | -1.22 | [-5.33, +3.11] | 2/10/6 |

La variante elegida con 2024 obtiene -1.22 puntos proxy/GP en 2025; IC 95 % [-5.33, +3.11].

#### Carrera a carrera: variante seleccionada

| Ronda | GP | Δ puntos proxy | Δ Spearman |
|---:|---|---:|---:|
| 1 | Australian Grand Prix | +0.0 | +0.015 |
| 3 | Japanese Grand Prix | +0.0 | +0.017 |
| 4 | Bahrain Grand Prix | -22.0 | -0.015 |
| 5 | Saudi Arabian Grand Prix | +0.0 | +0.002 |
| 7 | Emilia Romagna Grand Prix | +0.0 | +0.013 |
| 8 | Monaco Grand Prix | +0.0 | +0.018 |
| 9 | Spanish Grand Prix | -6.0 | -0.093 |
| 10 | Canadian Grand Prix | -3.0 | -0.016 |
| 11 | Austrian Grand Prix | +0.0 | +0.002 |
| 12 | British Grand Prix | +0.0 | +0.065 |
| 14 | Hungarian Grand Prix | +24.0 | -0.002 |
| 15 | Dutch Grand Prix | +0.0 | -0.093 |
| 16 | Italian Grand Prix | +0.0 | -0.014 |
| 17 | Azerbaijan Grand Prix | +0.0 | +0.025 |
| 18 | Singapore Grand Prix | -15.0 | -0.023 |
| 20 | Mexico City Grand Prix | -8.0 | -0.018 |
| 22 | Las Vegas Grand Prix | +10.0 | -0.056 |
| 24 | Abu Dhabi Grand Prix | -2.0 | -0.075 |

#### Selección con 2024

| Variante | Objetivo de selección | Puntos proxy/GP |
|---|---:|---:|
| Actual (pesos predeterminados) | 0.8898 | 220.67 |
| Recalibración global | 0.8895 | 221.61 |
| Perfiles por familia | 0.8918 | 221.28 |
| Perfiles por circuito con regularización | 0.8896 | 221.28 |
| Confianza de prácticas | 0.8888 | 220.89 |
| Familias + confianza | 0.8869 | 218.61 |
| Familias + confianza + mayor recencia | 0.9091 | 226.33 |

### fp3

Variante seleccionada antes de 2025: **Recalibración global**.

| Variante | GP | Spearman | Acierto top-5 | Puntos proxy/GP | Δ puntos/GP | IC 95 % de Δ | G/E/P |
|---|---:|---:|---:|---:|---:|---|---|
| Actual (pesos predeterminados) | 18 | 0.588 | 73.3% | 217.83 | — | — | — |
| Recalibración global | 18 | 0.584 | 74.4% | 217.00 | -0.83 | [-8.28, +6.78] | 4/8/6 |
| Perfiles por familia | 18 | 0.586 | 74.4% | 219.17 | +1.33 | [-7.39, +10.94] | 4/9/5 |
| Perfiles por circuito con regularización | 18 | 0.585 | 74.4% | 217.00 | -0.83 | [-8.28, +6.78] | 4/8/6 |
| Confianza de prácticas | 18 | 0.581 | 72.2% | 218.61 | +0.78 | [-6.11, +9.11] | 4/9/5 |
| Familias + confianza | 18 | 0.582 | 71.1% | 217.50 | -0.33 | [-8.39, +8.67] | 5/7/6 |
| Familias + confianza + mayor recencia | 18 | 0.579 | 70.0% | 214.17 | -3.67 | [-10.11, +3.28] | 2/10/6 |

La variante elegida con 2024 obtiene -0.83 puntos proxy/GP en 2025; IC 95 % [-8.28, +6.78].

#### Carrera a carrera: variante seleccionada

| Ronda | GP | Δ puntos proxy | Δ Spearman |
|---:|---|---:|---:|
| 1 | Australian Grand Prix | -3.0 | -0.042 |
| 3 | Japanese Grand Prix | +0.0 | -0.014 |
| 4 | Bahrain Grand Prix | -5.0 | -0.014 |
| 5 | Saudi Arabian Grand Prix | -6.0 | +0.005 |
| 7 | Emilia Romagna Grand Prix | +0.0 | +0.001 |
| 8 | Monaco Grand Prix | +5.0 | +0.010 |
| 9 | Spanish Grand Prix | -43.0 | +0.008 |
| 10 | Canadian Grand Prix | +43.0 | +0.011 |
| 11 | Austrian Grand Prix | -2.0 | +0.007 |
| 12 | British Grand Prix | +14.0 | -0.008 |
| 14 | Hungarian Grand Prix | +0.0 | -0.016 |
| 15 | Dutch Grand Prix | +0.0 | -0.040 |
| 16 | Italian Grand Prix | +0.0 | +0.011 |
| 17 | Azerbaijan Grand Prix | +0.0 | +0.004 |
| 18 | Singapore Grand Prix | -21.0 | -0.046 |
| 20 | Mexico City Grand Prix | +3.0 | +0.026 |
| 22 | Las Vegas Grand Prix | +0.0 | +0.009 |
| 24 | Abu Dhabi Grand Prix | +0.0 | +0.029 |

#### Selección con 2024

| Variante | Objetivo de selección | Puntos proxy/GP |
|---|---:|---:|
| Actual (pesos predeterminados) | 0.8903 | 222.33 |
| Recalibración global | 0.9029 | 220.33 |
| Perfiles por familia | 0.9001 | 226.28 |
| Perfiles por circuito con regularización | 0.9026 | 226.83 |
| Confianza de prácticas | 0.8801 | 214.78 |
| Familias + confianza | 0.8848 | 218.78 |
| Familias + confianza + mayor recencia | 0.9007 | 223.78 |

## Cobertura y límites

- Preweekend: todos los GP guardados; se evalúan solo clasificación y carrera incluso si el formato incluye Sprint.
- FP2/FP3: fines de semana convencionales con sesiones guardadas. No se exige que cada piloto tenga todas las prácticas: los ausentes conservan su histórico. Los GP sin caché no se inventan.
- Los entrenamientos se usan solo si terminan antes del primer cierre (clasificación o clasificación Sprint). FP2 posterior al cierre de Sprint se excluye.
- La identidad y pertenencia al equipo de los participantes se reconstruyen con la lista final de resultados. Son metadatos, no señales de rendimiento; esto no valida detección de sustituciones/inscritos antes del GP.
- Se utiliza la tabla de puntuación actual sobre resultados históricos: es una comparación contrafactual homogénea, no puntos oficiales históricos.
- Los pesos de referencia son los predeterminados de la app actual, no una reconstrucción de los pesos disponibles en cada GP antiguo. No se reconstruye la penalización de clasificación sin tiempo marcado.
- Se reproducen las limitaciones del motor actual: riesgo del constructor fijo en 0,1 y bonus esperado de constructor aproximado con probabilidades de top-10 en carrera.
- Monte Carlo determinista con ruido común entre variantes. Misma distribución que la app, distinto generador aleatorio; las selecciones casi empatadas pueden variar.
- IC mediante bootstrap pareado de GP (10.000 remuestras); la muestra es pequeña y carreras sucesivas pueden estar correlacionadas. No corrige comparaciones múltiples entre variantes.
- Las etapas FP2 y FP3 comparten carreras. Sus mejoras no deben sumarse. El proxy sin presupuesto puede sobrevalorar o infravalorar la utilidad económica.
- Recomendación: no integrar basándose únicamente en una mejora puntual. Exigir mejora de la variante seleccionada antes de 2025, estabilidad entre etapas y una validación futura con precios y capturas de equipos antes del cierre.

## Reproducibilidad

`results.json` incluye configuración elegida, métricas por carrera, picks, cobertura y sensibilidad con los pesos del asset. `protocol.json` fija las hipótesis antes de calcular resultados. Los hashes de archivos del motor y reglas se verifican al terminar.

Se han conservado los archivos de producción. Todo el experimento y sus salidas viven en esta carpeta.

## Verificación y sensibilidad numérica

17 pruebas pasan. El informe se ha reproducido exactamente con los perfiles congelados, incluidos los controles de cronología y cierre. Los archivos de producción conservan sus hashes.

Como control numérico, se recalculó 2025 con 10.000 simulaciones en lugar de 2.000. No se reajustaron perfiles ni se cambió la variante seleccionada con 2024.

| Etapa | Variante | Δ principal (2.000) | Δ sensibilidad (10.000) |
|---|---|---:|---:|
| preweekend | Perfiles por familia | +0.92 | -0.33 |
| preweekend | Perfiles por circuito con regularización | +0.50 | -0.33 |
| preweekend | Familias + confianza + mayor recencia | -1.17 | -1.88 |
| fp2 | Perfiles por familia | +5.39 | +5.39 |
| fp2 | Perfiles por circuito con regularización | +3.44 | +3.44 |
| fp2 | Familias + confianza + mayor recencia | -1.22 | -1.78 |
| fp3 | Perfiles por familia | +1.33 | +1.33 |
| fp3 | Perfiles por circuito con regularización | -0.83 | -3.22 |
| fp3 | Recalibración global | -0.83 | -0.83 |

### Lectura para la decisión

Los perfiles específicos tienen mejoras puntuales, pero no una ventaja estable entre FP2 y FP3. Las variantes seleccionadas con 2024 no consiguen una mejora de puntos en la prueba principal de 2025. Todos sus intervalos incluyen cero. Por tanto, este experimento no justifica integrar el cambio ni prometer una ganancia Fantasy.

El siguiente contraste útil sería guardar predicciones, datos de prácticas, precios y alineaciones factibles antes del cierre durante carreras futuras, manteniendo los candidatos congelados. Así se puede medir una ventaja económica y evitar elegir retrospectivamente la variante que mejor salió.
