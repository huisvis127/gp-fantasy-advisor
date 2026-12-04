#!/usr/bin/env python3
"""Rango habitual de puesto en carrera (cuartiles del error del modelo).

Reutiliza las muestras walk-forward de `tools/backtest.py` y los pesos
publicados en `assets/model_weights.json`. Para cada piloto de cada GP de la
temporada de validación (no usada para calibrar los pesos) compara el puesto
previsto (orden por puntuación del modelo) con el puesto final real.

El error es `puesto real - puesto previsto` (positivo: acabó peor de lo
previsto). Se agrupa por zona del puesto previsto, en tercios de la parrilla:
`head`, `middle` y `back`, como `model_base_v1.json` de Polewise Moto.

Uso:
    python tools/rank_uncertainty_backtest.py --season 2025
"""

from __future__ import annotations

import argparse
import json
import math
import sys
import time
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import backtest  # noqa: E402

WEIGHT_KEYS = (
    "w1_ritmo_carrera",
    "w2_ritmo_clasificacion",
    "w3_vuelta_rapida",
    "w4_consistencia",
    "w5_forma",
    "w6_afinidad_circuito",
    "w7_forma_equipo",
    "w8_riesgo_dnf",
)


def zone_of(predicted_rank: int, grid: int) -> str:
    third = max(1, math.ceil(grid / 3))
    if predicted_rank <= third:
        return "head"
    return "middle" if predicted_rank <= 2 * third else "back"


def quantile(values: list[int], q: float) -> int:
    # Mismo criterio que Moto: índice entero sobre la lista ordenada.
    return values[int(q * (len(values) - 1))]


def summarize(errors: list[int]) -> dict:
    values = sorted(errors)
    return {
        "count": len(values),
        "error_p10": quantile(values, 0.10),
        "error_p25": quantile(values, 0.25),
        "error_p75": quantile(values, 0.75),
        "error_p90": quantile(values, 0.90),
        "mean_error": round(float(np.mean(values)), 3),
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--season", type=int, default=2025)
    parser.add_argument("--history-start", type=int, default=2021)
    parser.add_argument("--cache", type=Path, default=Path("tools/.cache/backtest"))
    parser.add_argument("--weights", type=Path, default=Path("assets/model_weights.json"))
    parser.add_argument("--out", type=Path, default=Path("assets/rank_uncertainty.json"))
    args = parser.parse_args()

    published = json.loads(args.weights.read_text(encoding="utf-8"))
    weights = backtest.normalized_weights(
        np.asarray([published["feature_weights"][key] for key in WEIGHT_KEYS], dtype=float)
    )
    results, qualifying = backtest.download_history(
        range(args.history_start, args.season + 1), args.cache
    )
    samples = backtest.build_samples(results, qualifying, [args.season])

    buckets: dict[str, list[int]] = {"head": [], "middle": [], "back": []}
    for sample in samples:
        scores = backtest.score_features(sample.features, weights)
        grid = len(scores)
        order = np.argsort(-scores, kind="stable")
        predicted_rank = np.empty(grid, dtype=int)
        predicted_rank[order] = np.arange(1, grid + 1)
        actual_order = np.argsort(sample.actual_finish, kind="stable")
        actual_rank = np.empty(grid, dtype=int)
        actual_rank[actual_order] = np.arange(1, grid + 1)
        for i in range(grid):
            zone = zone_of(int(predicted_rank[i]), grid)
            buckets[zone].append(int(actual_rank[i] - predicted_rank[i]))

    payload = {
        "_comment": (
            "Cuartiles del error de puesto en carrera (real - previsto) por "
            "zona del puesto previsto. Generado por "
            "tools/rank_uncertainty_backtest.py con los pesos publicados y "
            "una temporada no usada para calibrarlos."
        ),
        "method": "walk-forward-jolpica-v2-rank-error",
        "generated_at": time.strftime("%Y-%m-%d"),
        "weights_version": published.get("version"),
        "season": args.season,
        "gp_count": len(samples),
        "race": {zone: summarize(errors) for zone, errors in buckets.items() if errors},
    }
    args.out.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps(payload, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
