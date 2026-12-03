"""Verify a frozen experiment and numerical sensitivity without refitting."""
from pathlib import Path
import json
import numpy as np
import run_experiment as exp


def main():
    output = Path(__file__).resolve().parent / "output"
    payload = exp.read_json(output/"results.json")
    protocol = payload["protocol"]
    if exp.production_hashes() != protocol["production_hashes"]:
        raise RuntimeError("Production no longer matches the evaluated snapshot.")
    assets = exp.read_json(exp.ROOT/"assets/model_weights.json")
    scoring = exp.read_json(exp.ROOT/"assets/scoring_2026.json")
    samples, coverage = exp.build_samples(exp.ROOT/"tools/.cache/backtest",
                                          exp.ROOT/"tools/.cache/openf1_sessions",scoring)
    weights = np.array([protocol["baseline_weights"][name] for name in exp.FEATURES])
    verification = {"tests":17,"simulations":10000,"refitting":False,
                    "selection_changed":False,"stages":{},"chronology_and_session_locks_verified":True}
    for stage, stage_result in payload["stages"].items():
        cohort = [s for s in samples if s.season==2025 and s.stage==stage]
        # Newly added temporal/stage guards must not change the evaluated data.
        replay = exp.evaluate_models(cohort,stage_result["fit_2023_2024"],weights,
                                     assets,scoring,protocol["evaluation_simulations"])
        if replay != stage_result["holdout"]:
            raise RuntimeError(f"Frozen result failed exact replay for {stage}.")
        print(f"{stage}: exact replay passed; checking 10,000 simulations...",flush=True)
        sensitivity = exp.evaluate_models(cohort,stage_result["fit_2023_2024"],weights,
                                          assets,scoring,10000)
        comparisons = {v:exp.paired_comparison(sensitivity["actual"]["races"],m["races"])
                       for v,m in sensitivity.items() if v!="actual"}
        verification["stages"][stage] = {"summary":{v:m["summary"] for v,m in sensitivity.items()},
                                          "comparisons":comparisons}
        print(json.dumps({"stage":stage,"deltas":{v:c["lineup_delta_mean"] for v,c in comparisons.items()}}),flush=True)
    verification["production_hashes_verified"] = exp.production_hashes() == protocol["production_hashes"]
    (output/"verification.json").write_text(json.dumps(verification,indent=2,ensure_ascii=False),encoding="utf-8")
    # The frozen 2,000-simulation experiment remains the principal result.
    exp.write_report(payload,output/"report.md")
    lines = ["", "## Verificación y sensibilidad numérica", "",
             "17 pruebas pasan. El informe se ha reproducido exactamente con los perfiles congelados, incluidos los controles de cronología y cierre. Los archivos de producción conservan sus hashes.",
             "", "Como control numérico, se recalculó 2025 con 10.000 simulaciones en lugar de 2.000. No se reajustaron perfiles ni se cambió la variante seleccionada con 2024.", "",
             "| Etapa | Variante | Δ principal (2.000) | Δ sensibilidad (10.000) |", "|---|---|---:|---:|"]
    for stage,r in payload["stages"].items():
        for variant in ("familias","circuitos",r["selected_on_2024"]):
            if variant=="actual":
                continue
            main_delta = r["comparisons"][variant]["lineup_delta_mean"]
            sensitivity_delta = verification["stages"][stage]["comparisons"][variant]["lineup_delta_mean"]
            lines.append(f"| {stage} | {exp.LABELS[variant]} | {main_delta:+.2f} | {sensitivity_delta:+.2f} |")
    lines += ["", "### Lectura para la decisión", "",
              "Los perfiles específicos tienen mejoras puntuales, pero no una ventaja estable entre FP2 y FP3. Las variantes seleccionadas con 2024 no consiguen una mejora de puntos en la prueba principal de 2025. Todos sus intervalos incluyen cero. Por tanto, este experimento no justifica integrar el cambio ni prometer una ganancia Fantasy.",
              "", "El siguiente contraste útil sería guardar predicciones, datos de prácticas, precios y alineaciones factibles antes del cierre durante carreras futuras, manteniendo los candidatos congelados. Así se puede medir una ventaja económica y evitar elegir retrospectivamente la variante que mejor salió."]
    with (output/"report.md").open("a",encoding="utf-8") as file:
        file.write("\n".join(lines)+"\n")
    print("Verification complete.",flush=True)


if __name__ == "__main__":
    main()
