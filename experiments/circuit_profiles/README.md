# Experimento aislado: perfiles por circuito

Este directorio contiene una comparación offline. No se conecta a la app ni
exporta pesos a `assets/`. No modifica datos guardados, herramientas anteriores
ni preferencias del usuario.

## Ejecutar

Python 3.11 o superior con NumPy (el runtime de Codex ya lo incluye):

```powershell
python experiments/circuit_profiles/run_experiment.py
python -m unittest discover -s experiments/circuit_profiles -p 'test_*.py' -v
python experiments/circuit_profiles/verify_results.py
```

El programa lee las respuestas guardadas en `tools/.cache/backtest` y
`tools/.cache/openf1_sessions`. No descarga respuestas ni inventa sesiones
ausentes. Si faltan páginas del histórico, falla indicando el archivo necesario.
La ruta de salida siempre debe quedar dentro de este directorio.

## Diseño fijado antes de calcular resultados

- Construir características históricas solo con rondas anteriores. Replicar
  `DataRepository`, `PredictionEngine`, `ModelWeights` y `aggregateStints`.
- Referencia: pesos predeterminados reales de `user_weights.dart`, que no
  coinciden con los del asset calibrado. Pesos del asset: sensibilidad separada.
- Ajustar perfiles con 2023, elegir la variante con 2024, reajustar con 2023–2024
  y comparar en 2025. No escoger variantes ni retocar hipótesis a partir de 2025.
- Mostrar siete variantes y aislar preweekend, FP2 y FP3. Estas etapas comparten
  carreras; sus puntos no deben sumarse.
- Regularizar ajustes locales hacia el global con `n/(n+8)`. Familias:
  urbano, rápido, tracción y mixto. Son hipótesis experimentales.
- Confianza de vuelta única: mínimo de 1 y vueltas limpias / 15. Confianza de
  ritmo: mínimo de 1 y vueltas de tandas / 12; el agregado de respaldo sin tandas
  recibe como máximo 0,25. Es un peso de evidencia, no una probabilidad calibrada.
- Probar mayor recencia: decaimiento geométrico de 0,65 en el histórico de ritmo
  de carrera y clasificación.
- Usar ruido Monte Carlo común entre variantes y semillas reproducibles.
- Medir diferencias pareadas por GP con bootstrap de 10.000 remuestras.

## Salidas

- `output/protocol.json`: hipótesis, candidatos, pesos de referencia y hashes.
- `output/results.json`: perfiles ajustados, métricas, selecciones y picks por GP,
  cobertura y sensibilidad con los pesos del asset.
- `output/report.md`: comparación e interpretación en español.
- `output/verification.json`: reproducción exacta y sensibilidad con 10.000
  simulaciones, sin reajustar perfiles ni seleccionar otra variante.

## Límites para decidir sobre una integración

Los puntos reconstruyen componentes observables con la tabla vigente de la app,
aplicada de forma homogénea a las carreras antiguas. No son puntuaciones oficiales
históricas. Se omiten Sprint, DOTD, adelantamientos y boxes. La selección de cinco
pilotos, dos constructores y ×2 no usa presupuesto ni costes de cambios.

2025 ya se utilizó en pruebas anteriores del proyecto: esta comparación es
exploratoria. Los metadatos de participantes y equipos proceden de los resultados
finales; no se usan sus posiciones para calcular características, pero no se
reconstruye una lista de inscritos conocida antes del cierre. La caché de prácticas
no cubre fines de semana Sprint. Los resultados necesitan confirmación futura con
precios, alineaciones factibles y capturas anteriores al cierre.

Una ganancia puntual, o la mejor variante escogida después de ver 2025, no basta
para afirmar que el asesor mejorará en carreras futuras.
