"""Offline experiment. Never imports the app or writes production weights.

Requires Python 3.11+ and numpy. Run from any directory. Cached Jolpica and
OpenF1 responses are read only; unavailable sessions remain unavailable.
"""
from __future__ import annotations

import argparse
from collections import defaultdict
from dataclasses import dataclass, asdict, replace
from datetime import datetime, timezone
from hashlib import sha256
from itertools import product
import json
from pathlib import Path
import re

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
FEATURES = ("ritmo_carrera", "ritmo_clasificacion", "vuelta_rapida",
            "consistencia", "forma", "afinidad_circuito", "forma_equipo", "riesgo_dnf")
FAMILIES = {
    "urbano": {"monaco", "baku", "marina_bay", "jeddah", "vegas", "miami"},
    "rapido": {"monza", "spa", "silverstone", "suzuka", "red_bull_ring"},
    "traccion": {"hungaroring", "zandvoort", "bahrain", "yas_marina"},
}
VARIANTS = ("actual", "global_recalibrado", "familias", "circuitos",
            "confianza", "familias_confianza", "familias_confianza_recencia")
LABELS = dict(zip(VARIANTS, (
    "Actual (pesos predeterminados)", "Recalibración global", "Perfiles por familia",
    "Perfiles por circuito con regularización", "Confianza de prácticas",
    "Familias + confianza", "Familias + confianza + mayor recencia")))


def read_json(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def stable_seed(value):
    return int.from_bytes(sha256(str(value).encode()).digest()[:4], "little")


def rankdata(values):
    values = np.asarray(values)
    order = np.argsort(values, kind="stable")
    ranks = np.empty(len(values), dtype=float)
    start = 0
    while start < len(values):
        end = start + 1
        while end < len(values) and values[order[end]] == values[order[start]]:
            end += 1
        ranks[order[start:end]] = (start + end - 1) / 2 + 1
        start = end
    return ranks


def correlation(a, b):
    a, b = rankdata(a), rankdata(b)
    return float(np.corrcoef(a, b)[0, 1]) if np.std(a) and np.std(b) else 0.0


def position_score(position, n):
    if n <= 1:
        return 100.0
    return float(np.clip(100 * (n - (int(position) if position is not None else n)) / (n - 1), 0, 100))


def historical_features(past, qualifying, team_past, circuit, n, recency=False):
    """Port of DataRepository contexts and PredictionEngine feature extraction."""
    recent = past[:8]
    scores = np.array([position_score(r["finish"], n) for r in recent])
    q_scores = np.array([position_score(r["position"], n) for r in qualifying[:8]])
    r5 = scores[:5]
    race_weights = np.power(0.65, np.arange(len(r5))) if recency else np.arange(5, 5-len(r5), -1)
    race_pace = float(np.average(r5, weights=race_weights)) if len(r5) else 50.0
    quali_pace = (float(np.average(q_scores, weights=np.power(0.65, np.arange(len(q_scores)))))
                  if recency and len(q_scores) else float(q_scores.mean()) if len(q_scores) else 50.0)
    gaps = [0.0 if r["fastest"] else 1.5 for r in recent]
    fast = float(np.clip(100 - np.mean(gaps)/3*100, 0, 100)) if gaps else 30.0
    consistency = 100 - float(scores.std()) if len(scores) >= 2 else 50.0
    form = 50 + float(scores[:3].mean() - scores[3:6].mean()) if len(scores) >= 4 else 50.0
    circuit_scores = [position_score(r["finish"], n) for r in past if r["circuit"] == circuit][:4]
    affinity = float(np.mean(circuit_scores)) if circuit_scores else 50.0
    race_points = {1:25, 2:18, 3:15, 4:12, 5:10, 6:8, 7:6, 8:4, 9:2, 10:1}
    team_scores = [race_points.get(r["finish"], 0) for r in team_past[:6]]
    team = float(np.clip(np.mean(team_scores)/43*100, 0, 100)) if team_scores else 50.0
    driver_dnf = sum(r["finish"] is None for r in recent)/len(recent) if recent else 0.1
    dnf = 0.6*driver_dnf + 0.4*0.1  # deployed constructor placeholder
    return np.array([race_pace, quali_pace, fast, consistency, np.clip(form,0,100),
                     affinity, team, dnf*100]), dnf


def aggregate_stints(laps):
    """Literal app aggregation plus evidence counts used only by candidates."""
    by_driver = defaultdict(list)
    for lap in laps:
        duration, number, lap_number = lap.get("lap_duration"), lap.get("driver_number"), lap.get("lap_number")
        if duration is None or number is None or lap_number is None:
            continue
        duration = float(duration)
        if not np.isfinite(duration) or duration <= 0 or lap.get("is_pit_out_lap") is True:
            continue
        by_driver[int(number)].append((int(lap_number), duration))
    raw = {}
    for number, rows in by_driver.items():
        rows.sort()
        best = min(duration for _, duration in rows)
        clean = sorted(duration for _, duration in rows if duration <= best*1.07)
        stints, current, previous = [], [], None
        for lap_number, duration in rows:
            consecutive = previous is None or lap_number == previous+1
            valid = duration <= best*1.07
            if not consecutive or not valid:
                if len(current) >= 3:
                    stints.append(current)
                current = []
            if valid:
                current.append(duration)
            previous = lap_number
        if len(current) >= 3:
            stints.append(current)
        means = sorted(float(np.mean(s)) for s in stints)
        pace = float(np.mean(means[:2])) if means else float(np.mean(clean[:5]))
        # Confidence is a fixed experimental hypothesis, not a probability.
        one_confidence = min(1.0, len(clean)/15)
        pace_confidence = min(1.0, sum(map(len, stints))/12) if stints else 0.25*min(1.0,len(clean)/5)
        raw[number] = {"best":best, "pace":pace, "clean_laps":len(clean),
                       "stints":len(stints), "one_confidence":one_confidence,
                       "pace_confidence":pace_confidence}
    if raw:
        best = min(r["best"] for r in raw.values())
        pace = min(r["pace"] for r in raw.values())
        for row in raw.values():
            row["one_gap"] = (row["best"]-best)/best*100
            row["pace_gap"] = (row["pace"]-pace)/pace*100
    return raw


def cached_races(cache, season, kind):
    first_path = cache / f"{season}_{kind}.json"
    first = read_json(first_path)
    mr = first["MRData"]
    size, total = int(mr["limit"]), int(mr["total"])
    pages = [first_path] + [cache/f"{season}_{kind}_{offset}.json" for offset in range(size,total,size)]
    merged = {}
    for path in pages:
        for race in read_json(path)["MRData"]["RaceTable"]["Races"]:
            key = (int(race["season"]),int(race["round"]))
            result_key = "Results" if kind == "results" else "QualifyingResults"
            if key not in merged:
                merged[key] = dict(race, **{result_key:[]})
            merged[key][result_key].extend(race.get(result_key,[]))
    for race in merged.values():
        result_key = "Results" if kind == "results" else "QualifyingResults"
        race[result_key] = list({row["Driver"]["driverId"]:row for row in race[result_key]}.values())
    return sorted(merged.values(), key=lambda r:int(r["round"]))


def parse_date(value):
    return datetime.fromisoformat(value.replace("Z", "+00:00")).astimezone(timezone.utc)


def load_practices(cache, races):
    index, coverage = {}, []
    for season in (2023,2024,2025):
        by_meeting = defaultdict(list)
        for session in read_json(cache/f"sessions__year-{season}.json"):
            by_meeting[int(session["meeting_key"])].append(session)
        for race in races[season]:
            race_day = datetime.fromisoformat(race["date"]).date()
            matches = []
            for sessions in by_meeting.values():
                for session in sessions:
                    if session["session_name"] == "Race" and abs((parse_date(session["date_start"]).date()-race_day).days) <= 1:
                        matches.append(sessions)
            if len(matches) != 1:
                coverage.append({"season":season,"round":int(race["round"]),"reason":"no_unique_meeting"})
                continue
            sessions = matches[0]
            qualifiers = [s for s in sessions if s["session_name"] in ("Qualifying","Sprint Shootout","Sprint Qualifying")]
            if not qualifiers:
                continue
            deadline = min(parse_date(s["date_start"]) for s in qualifiers)
            sprint = any(s["session_name"] == "Sprint" for s in sessions)
            practices = {}
            reasons = []
            for session in sessions:
                name = {"Practice 1":"fp1","Practice 2":"fp2","Practice 3":"fp3"}.get(session["session_name"])
                if name is None:
                    continue
                if parse_date(session["date_end"]) > deadline:
                    reasons.append(f"{name}:after_lock")
                    continue
                path = cache/f"laps__session_key-{session['session_key']}.json"
                if not path.exists():
                    reasons.append(f"{name}:not_cached")
                    continue
                laps = read_json(path)
                # Whole sessions must end before lock, and timestamped laps too.
                laps = [lap for lap in laps if not lap.get("date_start") or parse_date(lap["date_start"]) < deadline]
                practices[name] = aggregate_stints(laps)
            index[(season,int(race["round"]))] = {"sessions":practices,"sprint":sprint,
                                                     "deadline":deadline.isoformat()}
            coverage.append({"season":season,"round":int(race["round"]),"race":race["raceName"],
                             "sprint":sprint,"practice_drivers":{k:len(v) for k,v in practices.items()},
                             "unavailable":reasons,"deadline":deadline.isoformat()})
    return index, coverage


@dataclass
class Sample:
    season: int
    round: int
    name: str
    circuit: str
    family: str
    driver_ids: list
    constructor_ids: list
    features: np.ndarray
    recent_features: np.ndarray
    dnf: np.ndarray
    actual: np.ndarray
    actual_constructor: dict
    sessions: dict
    sprint: bool
    stage: str

    @property
    def key(self):
        return f"{self.season}-{self.round}-{self.stage}"


def family_for(circuit):
    return next((name for name, circuits in FAMILIES.items() if circuit in circuits), "mixto")


def target_points(row, qualifying, scoring):
    """Observable components under the frozen app table, not official totals."""
    q = int(qualifying["position"]) if qualifying else None
    points = float(scoring["qualifying"]["position_points"].get(str(q),0))
    if row["finish"] is None:
        points += scoring["race"]["dnf"]
    else:
        points += scoring["race"]["position_points"].get(str(row["finish"]),0)
        grid = int(row["raw"].get("grid",0))
        if grid > 0:
            delta = grid-row["finish"]
            points += delta * (scoring["race"]["positions_gained_per_place"] if delta >= 0 else -scoring["race"]["positions_lost_per_place"])
        if row["fastest"]:
            points += scoring["race"]["fastest_lap"]
    return points


def build_samples(jolpica, openf1, scoring):
    races = {year:cached_races(jolpica,year,"results") for year in range(2021,2026)}
    qualifying = {year:cached_races(jolpica,year,"qualifying") for year in range(2021,2026)}
    for year, year_races in races.items():
        dates = [race["date"] for race in year_races]
        if dates != sorted(dates) or len(dates) != len(set(dates)):
            raise ValueError(f"Race rounds do not follow unique chronological dates in {year}.")
    practices, coverage = load_practices(openf1,races)
    past, past_q, team_past = defaultdict(list), defaultdict(list), defaultdict(list)
    samples = []
    for year in range(2021,2026):
        q_by_round = {int(r["round"]):{q["Driver"]["driverId"]:q for q in r["QualifyingResults"]} for r in qualifying[year]}
        for race in races[year]:
            rnd, circuit = int(race["round"]), race["Circuit"]["circuitId"]
            rows = []
            # Freeze order independently of actual finishing positions.
            for result in sorted(race["Results"],key=lambda r:r["Driver"]["driverId"]):
                status = result.get("status","")
                finished = status == "Finished" or bool(re.fullmatch(r"\+\d+ Laps?",status))
                rows.append({"driver":result["Driver"]["driverId"],"constructor":result["Constructor"]["constructorId"],
                             "number":int(result.get("number",result["Driver"].get("permanentNumber",0))),
                             "finish":int(result["position"]) if finished else None,
                             "fastest":result.get("FastestLap",{}).get("rank") == "1", "circuit":circuit,"raw":result})
            qs = q_by_round.get(rnd,{})
            if year >= 2023:
                n, features, recent, dnfs, targets = len(rows), [], [], [], []
                for row in rows:
                    # App uses the last pre-race constructor for historical team form.
                    previous_team = past[row["driver"]][0]["constructor"] if past[row["driver"]] else row["constructor"]
                    args = (past[row["driver"]],past_q[row["driver"]],team_past[previous_team],circuit,n)
                    feature, dnf = historical_features(*args)
                    features.append(feature)
                    recent.append(historical_features(*args,recency=True)[0])
                    dnfs.append(dnf)
                    targets.append(target_points(row,qs.get(row["driver"]),scoring))
                actual_constructor = {}
                for constructor in sorted({r["constructor"] for r in rows}):
                    inds = [i for i,r in enumerate(rows) if r["constructor"] == constructor]
                    q3 = sum(int(qs.get(rows[i]["driver"],{}).get("position",99)) <= 10 for i in inds)
                    actual_constructor[constructor] = float(sum(targets[i] for i in inds) + (scoring["constructor"]["both_cars_q3_bonus"] if q3 == 2 else 0))
                practice = practices.get((year,rnd),{"sessions":{},"sprint":False})
                mapped = {name:{i:data[row["number"]] for i,row in enumerate(rows) if row["number"] in data}
                          for name,data in practice["sessions"].items()}
                sample = Sample(year,rnd,race["raceName"],circuit,family_for(circuit),
                                [r["driver"] for r in rows],[r["constructor"] for r in rows],
                                np.array(features),np.array(recent),np.array(dnfs),np.array(targets),
                                actual_constructor,mapped,practice["sprint"],"preweekend")
                samples.append(sample)
                # Only compare practiced conventional weekends. Sprint cache lacks FP1.
                for stage, required in (("fp2",{"fp1","fp2"}),("fp3",{"fp1","fp2","fp3"})):
                    if not sample.sprint and required <= set(mapped) and any(mapped[k] for k in required):
                        samples.append(replace(sample,stage=stage,sessions={k:v for k,v in mapped.items() if k in required}))
            # Append labels only AFTER features for the current event were built.
            for row in rows:
                past[row["driver"]].insert(0,row)
                team_past[row["constructor"]].insert(0,row)
                if row["driver"] in qs:
                    past_q[row["driver"]].insert(0,qs[row["driver"]])
    return samples,coverage


@dataclass(frozen=True)
class Params:
    race_scale: float = 1.0
    qualifying_scale: float = 1.0
    affinity_scale: float = 1.0
    pace_blend: float = 0.5
    session_policy: str = "actual"


def candidates(stage):
    yield Params()
    for r,q,a,b,p in product((0.85,1,1.15),(0.85,1,1.15),(1,2),
                            (0.35,0.5,0.65) if stage != "preweekend" else (0.5,),
                            ("actual","equal","last") if stage != "preweekend" else ("actual",)):
        candidate = Params(r,q,a,b,p)
        if candidate != Params():
            yield candidate


def shrink(local, global_params, support, strength=8):
    alpha = support/(support+strength)
    values = {name:getattr(global_params,name)*(1-alpha)+getattr(local,name)*alpha
              for name in ("race_scale","qualifying_scale","affinity_scale","pace_blend")}
    # Discrete session policy cannot be blended: sparse circuits inherit global.
    values["session_policy"] = local.session_policy if support >= strength else global_params.session_policy
    return Params(**values)


def session_weights(sample, params, assets):
    allowed = {"fp2":{"fp1","fp2"}, "fp3":{"fp1","fp2","fp3"}}.get(sample.stage,set())
    available = set(sample.sessions) & allowed
    if params.session_policy == "equal":
        return {k:1/len(available) for k in available} if available else {}
    if params.session_policy == "last":
        last = max(available) if available else None
        return {last:1} if last else {}
    key = "race_fp1_fp2_fp3" if "fp3" in available else "race_fp1_fp2"
    base = assets["session_weights_by_objective"][key]
    total = sum(v for k,v in base.items() if k in available)
    return {k:v/total for k,v in base.items() if k in available} if total else {}


def weekend_features(sample, params, assets, confidence=False, recency=False):
    out = (sample.recent_features if recency else sample.features).copy()
    if sample.stage == "preweekend":
        return out
    weights = session_weights(sample,params,assets)
    for driver in range(len(sample.driver_ids)):
        present = [(sample.sessions[k][driver],w) for k,w in weights.items() if driver in sample.sessions[k] and w>0]
        if not present:
            continue
        total = sum(w for _,w in present)
        one = sum(row["one_gap"]*w for row,w in present)/total
        pace = sum(row["pace_gap"]*w for row,w in present)/total
        one_score, pace_score = np.clip(100-one/3*100,0,100),np.clip(100-pace/2*100,0,100)
        one_c = sum(row["one_confidence"]*w for row,w in present)/total if confidence else 1
        pace_c = sum(row["pace_confidence"]*w for row,w in present)/total if confidence else 1
        out[driver,2] = out[driver,2]*(1-one_c)+one_score*one_c
        blend = params.pace_blend*pace_c
        out[driver,0] = out[driver,0]*(1-blend)+pace_score*blend
    return out


NOISE = {}


def position_matrix(scores, key, simulations):
    """App Monte Carlo with a fixed common seed for paired comparisons."""
    noise_key = (key, simulations, len(scores))
    if noise_key not in NOISE:
        NOISE[noise_key] = np.random.default_rng(stable_seed(key)).normal(0,8,(simulations,len(scores)))
    order = np.argsort(-(scores[None,:]+NOISE[noise_key]),axis=1,kind="stable")
    counts = np.zeros((len(scores),len(scores)))
    for position in range(len(scores)):
        counts[:,position] = np.bincount(order[:,position],minlength=len(scores))
    return counts/simulations


def predict(sample, params, baseline_weights, assets, scoring, simulations, confidence=False, recency=False):
    features = weekend_features(sample,params,assets,confidence,recency)
    weights = baseline_weights.copy()
    weights[0] *= params.race_scale
    weights[1:3] *= params.qualifying_scale
    weights[5] *= params.affinity_scale
    weights /= weights.sum()
    signed = weights.copy()
    signed[-1] *= -1
    scores = features@signed
    quali_components = np.array([1,2,4,5,6])
    quali_scores = features[:,quali_components]@weights[quali_components]/weights[quali_components].sum()
    race_matrix = position_matrix(scores,sample.key+"race",simulations)
    quali_matrix = position_matrix(quali_scores,sample.key+"qualifying",simulations)
    n = len(scores)
    race_points = np.array([scoring["race"]["position_points"].get(str(i+1),0) for i in range(n)])
    quali_points = np.array([scoring["qualifying"]["position_points"].get(str(i+1),0) for i in range(n)])
    expected = quali_matrix@quali_points + (race_matrix@race_points)*(1-sample.dnf)
    expected += sample.dnf*scoring["race"]["dnf"]
    expected += features[:,2]/100*0.15*scoring["race"]["fastest_lap"]
    # Practice cohorts exclude sprint: preweekend metrics omit sprint target AND prediction.
    top10 = race_matrix[:,:10].sum(axis=1)
    constructors = {}
    for constructor in sorted(set(sample.constructor_ids)):
        inds = [i for i,c in enumerate(sample.constructor_ids) if c == constructor]
        inds = sorted(inds,key=lambda i:(-expected[i],sample.driver_ids[i]))[:2]
        bonus = top10[inds[0]]*top10[inds[1]]*10 if len(inds)==2 else 0
        constructors[constructor] = float(sum(expected[i] for i in inds)+bonus)
    return expected,constructors


def evaluate_sample(sample, expected, constructors):
    ids = sorted(range(len(expected)),key=lambda i:(-expected[i],sample.driver_ids[i]))
    actual_ids = sorted(range(len(expected)),key=lambda i:(-sample.actual[i],sample.driver_ids[i]))
    teams = sorted(constructors,key=lambda c:(-constructors[c],c))[:2]
    chosen = ids[:5]
    actual_top5_sum = float(sum(sample.actual[i] for i in actual_ids[:5]))
    chosen_points = float(sum(sample.actual[i] for i in chosen))
    lineup = chosen_points+float(sample.actual[ids[0]])+sum(sample.actual_constructor[c] for c in teams)
    return {"season":sample.season,"round":sample.round,"race":sample.name,"circuit":sample.circuit,
            "family":sample.family,"stage":sample.stage,"sprint":sample.sprint,
            "spearman":correlation(expected,sample.actual),"mae":float(np.mean(np.abs(expected-sample.actual))),
            "top5_overlap":len(set(chosen)&set(actual_ids[:5]))/5,
            "top5_points":chosen_points,"top5_regret":actual_top5_sum-chosen_points,
            "lineup_proxy_points":float(lineup),"drivers":[sample.driver_ids[i] for i in chosen],
            "boost":sample.driver_ids[ids[0]],"constructors":teams,
            "practice_coverage":{k:len(v) for k,v in sample.sessions.items()}}


def aggregate(rows):
    keys = ("spearman","mae","top5_overlap","top5_points","top5_regret","lineup_proxy_points")
    return {"races":len(rows),**{key:float(np.mean([r[key] for r in rows])) if rows else None for key in keys}}


def objective(rows):
    # Frozen choice before reading holdout metrics. Ranking is primary.
    means = aggregate(rows)
    return means["spearman"]+0.25*means["top5_overlap"]


def tune(samples, baseline_weights, assets, scoring, simulations):
    if not samples:
        return Params()
    best, best_score = Params(), -float("inf")
    for params in candidates(samples[0].stage):
        rows = [evaluate_sample(s,*predict(s,params,baseline_weights,assets,scoring,simulations)) for s in samples]
        # Break ties towards default through enumeration order.
        score = objective(rows)
        if score > best_score+1e-12:
            best,best_score = params,score
    return best


def fit(train, baseline_weights, assets, scoring, simulations):
    global_params = tune(train,baseline_weights,assets,scoring,simulations)
    families, circuits = {},{}
    for attribute,out in (("family",families),("circuit",circuits)):
        for key in sorted({getattr(s,attribute) for s in train}):
            local = [s for s in train if getattr(s,attribute)==key]
            params = tune(local,baseline_weights,assets,scoring,simulations)
            out[key] = {"support":len(local),"local":asdict(params),
                        "effective":asdict(shrink(params,global_params,len(local)))}
    return {"global":asdict(global_params),"families":families,"circuits":circuits}


def model_params(sample,variant,fitted):
    if variant in ("actual","confianza"):
        return Params()
    table = ("circuits" if variant=="circuitos" else "families")
    if variant=="global_recalibrado":
        return Params(**fitted["global"])
    key = sample.circuit if table=="circuits" else sample.family
    return Params(**fitted[table].get(key,{"effective":fitted["global"]})["effective"])


def evaluate_models(samples,fitted,weights,assets,scoring,simulations):
    output = {}
    for variant in VARIANTS:
        rows = []
        for sample in samples:
            params = model_params(sample,variant,fitted)
            expected,constructors = predict(sample,params,weights,assets,scoring,simulations,
                                          confidence="confianza" in variant,recency="recencia" in variant)
            rows.append(evaluate_sample(sample,expected,constructors))
        output[variant] = {"summary":aggregate(rows),"races":rows}
    return output


def paired_comparison(baseline,candidate):
    base = {(r["season"],r["round"],r["stage"]):r for r in baseline}
    pairs = [(base[(r["season"],r["round"],r["stage"])],r) for r in candidate]
    deltas = np.array([c["lineup_proxy_points"]-b["lineup_proxy_points"] for b,c in pairs])
    if not len(deltas):
        return {}
    boot = np.random.default_rng(20261014).choice(deltas,(10000,len(deltas)),replace=True).mean(axis=1)
    return {"races":len(pairs),"lineup_delta_mean":float(deltas.mean()),"lineup_delta_total":float(deltas.sum()),
            "lineup_ci95":[float(x) for x in np.quantile(boot,[.025,.975])],
            "wins":int(sum(deltas>0)),"ties":int(sum(deltas==0)),"losses":int(sum(deltas<0)),
            "spearman_delta":float(np.mean([c["spearman"]-b["spearman"] for b,c in pairs])),
            "top5_points_delta":float(np.mean([c["top5_points"]-b["top5_points"] for b,c in pairs])),
            "different_driver_picks":int(sum(b["drivers"]!=c["drivers"] for b,c in pairs)),
            "per_race":[{"season":b["season"],"round":b["round"],"race":b["race"],"circuit":b["circuit"],
                         "lineup_delta":float(d),"spearman_delta":c["spearman"]-b["spearman"]} for (b,c),d in zip(pairs,deltas)]}


def default_weights():
    source = (ROOT/"lib/core/user_weights.dart").read_text(encoding="utf-8")
    block = source.split("static Map<String, double> defaultPercentages()",1)[1].split("};",1)[0]
    values = dict(re.findall(r"'([^']+)':\s*([\d.]+)",block))
    return np.array([float(values[name])/100 for name in FEATURES])


def production_hashes():
    paths = [ROOT/"assets/model_weights.json", ROOT/"assets/scoring_2026.json"]
    paths += list((ROOT/"lib/domain/engine").glob("*.dart"))
    paths += [ROOT/"lib/core/app_providers.dart",ROOT/"lib/core/user_weights.dart"]
    return {str(p.relative_to(ROOT)):sha256(p.read_bytes()).hexdigest() for p in paths}


def write_report(payload, path):
    lines = ["# Experimento de perfiles por circuito — sin integración", "",
             "Fecha: 14 de octubre de 2026. Fuentes: respuestas locales de Jolpica (2021–2025) y OpenF1 (2023–2025).",
             "", "## Qué se compara", "",
             "La referencia reproduce las características, agregados de tandas y puntos esperados del motor actual, con los pesos predeterminados de la interfaz. No usa los scripts antiguos como referencia. Los pesos personalizados de un dispositivo no están disponibles.",
             "", "Desarrollo: ajuste con 2023 y selección de variante con 2024. Después se reajustan los perfiles con 2023–2024 y se evalúan todas las variantes en 2025, sin elegir la ganadora con 2025. Esta temporada ya se había utilizado en validaciones anteriores del proyecto: los resultados son evidencia exploratoria, no una confirmación prospectiva independiente.",
             "", "Los perfiles se regularizan hacia el global mediante n/(n+8). Las familias son hipótesis fijas de diseño, no una clasificación deportiva oficial. Confianza: recuento de vueltas limpias y vueltas en tandas; no estima combustible, neumáticos ni meteorología.",
             "", "## Resultados de 2025", "",
             "Puntos = proxy con la tabla de reglas de la app congelada: clasificación, carrera, posiciones ganadas/perdidas, vuelta rápida y DNF. Se eligen cinco pilotos, dos constructores y un piloto ×2 **sin presupuesto ni costes de cambios**. Estas cifras no equivalen a una ganancia real de F1 Fantasy. No se reconstruyen adelantamientos, DOTD, boxes ni Sprint."]
    for stage,result in payload["stages"].items():
        lines += ["", f"### {stage}", "",f"Variante seleccionada antes de 2025: **{LABELS[result['selected_on_2024']]}**.", "",
                  "| Variante | GP | Spearman | Acierto top-5 | Puntos proxy/GP | Δ puntos/GP | IC 95 % de Δ | G/E/P |",
                  "|---|---:|---:|---:|---:|---:|---|---|"]
        for variant,model in result["holdout"].items():
            m = model["summary"]
            c = result["comparisons"].get(variant)
            delta = f"{c['lineup_delta_mean']:+.2f}" if c else "—"
            ci = f"[{c['lineup_ci95'][0]:+.2f}, {c['lineup_ci95'][1]:+.2f}]" if c else "—"
            outcomes = f"{c['wins']}/{c['ties']}/{c['losses']}" if c else "—"
            lines.append(f"| {LABELS[variant]} | {m['races']} | {m['spearman']:.3f} | {m['top5_overlap']:.1%} | {m['lineup_proxy_points']:.2f} | {delta} | {ci} | {outcomes} |")
        selected = result["selected_on_2024"]
        if selected == "actual":
            lines += ["", "La selección temporal conserva la referencia actual para esta etapa."]
        else:
            comparison = result["comparisons"][selected]
            lines += ["", f"La variante elegida con 2024 obtiene {comparison['lineup_delta_mean']:+.2f} puntos proxy/GP en 2025; IC 95 % [{comparison['lineup_ci95'][0]:+.2f}, {comparison['lineup_ci95'][1]:+.2f}]."]
        lines += ["", "#### Carrera a carrera: variante seleccionada", "",
                  "| Ronda | GP | Δ puntos proxy | Δ Spearman |", "|---:|---|---:|---:|"]
        for row in result["comparisons"].get(selected,{}).get("per_race",[]):
            lines.append(f"| {row['round']} | {row['race']} | {row['lineup_delta']:+.1f} | {row['spearman_delta']:+.3f} |")
        lines += ["", "#### Selección con 2024", "", "| Variante | Objetivo de selección | Puntos proxy/GP |", "|---|---:|---:|"]
        for variant,model in result["development"].items():
            lines.append(f"| {LABELS[variant]} | {objective(model['races']):.4f} | {model['summary']['lineup_proxy_points']:.2f} |")
    lines += ["", "## Cobertura y límites", "",
              "- Preweekend: todos los GP guardados; se evalúan solo clasificación y carrera incluso si el formato incluye Sprint.",
              "- FP2/FP3: fines de semana convencionales con sesiones guardadas. No se exige que cada piloto tenga todas las prácticas: los ausentes conservan su histórico. Los GP sin caché no se inventan.",
              "- Los entrenamientos se usan solo si terminan antes del primer cierre (clasificación o clasificación Sprint). FP2 posterior al cierre de Sprint se excluye.",
              "- La identidad y pertenencia al equipo de los participantes se reconstruyen con la lista final de resultados. Son metadatos, no señales de rendimiento; esto no valida detección de sustituciones/inscritos antes del GP.",
              "- Se utiliza la tabla de puntuación actual sobre resultados históricos: es una comparación contrafactual homogénea, no puntos oficiales históricos.",
              "- Los pesos de referencia son los predeterminados de la app actual, no una reconstrucción de los pesos disponibles en cada GP antiguo. No se reconstruye la penalización de clasificación sin tiempo marcado.",
              "- Se reproducen las limitaciones del motor actual: riesgo del constructor fijo en 0,1 y bonus esperado de constructor aproximado con probabilidades de top-10 en carrera.",
              "- Monte Carlo determinista con ruido común entre variantes. Misma distribución que la app, distinto generador aleatorio; las selecciones casi empatadas pueden variar.",
              "- IC mediante bootstrap pareado de GP (10.000 remuestras); la muestra es pequeña y carreras sucesivas pueden estar correlacionadas. No corrige comparaciones múltiples entre variantes.",
              "- Las etapas FP2 y FP3 comparten carreras. Sus mejoras no deben sumarse. El proxy sin presupuesto puede sobrevalorar o infravalorar la utilidad económica.",
              "- Recomendación: no integrar basándose únicamente en una mejora puntual. Exigir mejora de la variante seleccionada antes de 2025, estabilidad entre etapas y una validación futura con precios y capturas de equipos antes del cierre.",
              "", "## Reproducibilidad", "",
              "`results.json` incluye configuración elegida, métricas por carrera, picks, cobertura y sensibilidad con los pesos del asset. `protocol.json` fija las hipótesis antes de calcular resultados. Los hashes de archivos del motor y reglas se verifican al terminar.",
              "", "Se han conservado los archivos de producción. Todo el experimento y sus salidas viven en esta carpeta."]
    path.write_text("\n".join(lines)+"\n",encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--jolpica-cache",type=Path,default=ROOT/"tools/.cache/backtest")
    parser.add_argument("--openf1-cache",type=Path,default=ROOT/"tools/.cache/openf1_sessions")
    parser.add_argument("--out",type=Path,default=HERE/"output")
    parser.add_argument("--fit-simulations",type=int,default=256)
    parser.add_argument("--simulations",type=int,default=2000)
    args = parser.parse_args()
    args.out = args.out.resolve()
    if not args.out.is_relative_to(HERE):
        raise SystemExit("Output must stay inside the isolated experiment directory.")
    if args.fit_simulations < 1 or args.simulations < 1:
        raise SystemExit("Simulations must be positive.")
    args.out.mkdir(parents=True,exist_ok=True)
    before = production_hashes()
    assets, scoring = read_json(ROOT/"assets/model_weights.json"),read_json(ROOT/"assets/scoring_2026.json")
    weights = default_weights()
    protocol = {"created_for":"2026-10-14","fit_year":2023,"selection_year":2024,"evaluation_year":2025,
                "final_fit_years":[2023,2024],"selection_objective":"mean Spearman + 0.25 * mean top5 overlap",
                "families":{k:sorted(v) for k,v in FAMILIES.items()},"default_family":"mixto",
                "regularization_strength":8,"candidate_grid":{stage:[asdict(p) for p in candidates(stage)] for stage in ("preweekend","fp2","fp3")},
                "baseline_weights":dict(zip(FEATURES,weights.tolist())),"variants":list(VARIANTS),
                "fit_simulations":args.fit_simulations,"evaluation_simulations":args.simulations,
                "confidence":"one=min(clean_laps/15,1); pace=min(stint_laps/12,1), fallback=.25*min(clean_laps/5,1)",
                "recency":"race and qualifying historical weights decay by 0.65 per race",
                "target":"Frozen app rules observable proxy; excludes DOTD, overtakes, pit stops and Sprint",
                "production_hashes":before}
    (args.out/"protocol.json").write_text(json.dumps(protocol,indent=2,ensure_ascii=False),encoding="utf-8")
    print("Loading read-only caches and constructing temporal features...",flush=True)
    samples, coverage = build_samples(args.jolpica_cache,args.openf1_cache,scoring)
    payload = {"protocol":protocol,"coverage":coverage,"stages":{}}
    for stage in ("preweekend","fp2","fp3"):
        cohort = [s for s in samples if s.stage==stage]
        train = [s for s in cohort if s.season==2023]
        development = [s for s in cohort if s.season==2024]
        holdout = [s for s in cohort if s.season==2025]
        if not train or not development or not holdout:
            print(f"Skipping {stage}: insufficient cohort.",flush=True)
            continue
        print(f"{stage}: fit={len(train)}, selection={len(development)}, holdout={len(holdout)}",flush=True)
        fitted_development = fit(train,weights,assets,scoring,args.fit_simulations)
        dev = evaluate_models(development,fitted_development,weights,assets,scoring,args.simulations)
        selected = max(VARIANTS,key=lambda v:objective(dev[v]["races"]))
        print(f"{stage}: selected on 2024: {selected}. Refitting only on 2023-2024...",flush=True)
        fitted_final = fit(train+development,weights,assets,scoring,args.fit_simulations)
        final = evaluate_models(holdout,fitted_final,weights,assets,scoring,args.simulations)
        comparisons = {v:paired_comparison(final["actual"]["races"],model["races"]) for v,model in final.items() if v!="actual"}
        # Asset weights are sensitivity only; never select on holdout results.
        asset_weights = np.array([assets["feature_weights"][f"w{i+1}_{name}"] for i,name in enumerate(FEATURES)])
        sensitivity = []
        for sample in holdout:
            sensitivity.append(evaluate_sample(sample,*predict(sample,Params(),asset_weights,assets,scoring,args.simulations)))
        payload["stages"][stage] = {"selected_on_2024":selected,"development":dev,
                                    "fit_2023":fitted_development,"fit_2023_2024":fitted_final,
                                    "holdout":final,"comparisons":comparisons,
                                    "asset_weights_baseline_sensitivity":{"summary":aggregate(sensitivity),"races":sensitivity}}
        print(json.dumps({"stage":stage,"selected":selected,"comparisons":{v:{k:x for k,x in c.items() if k!="per_race"} for v,c in comparisons.items()}},ensure_ascii=False),flush=True)
        (args.out/"results.json").write_text(json.dumps(payload,indent=2,ensure_ascii=False),encoding="utf-8")
    after = production_hashes()
    if before != after:
        raise RuntimeError("Production files changed while experiment ran; inspect independently.")
    payload["production_hashes_verified"] = True
    (args.out/"results.json").write_text(json.dumps(payload,indent=2,ensure_ascii=False),encoding="utf-8")
    write_report(payload,args.out/"report.md")
    print(f"Report: {args.out/'report.md'}",flush=True)


if __name__ == "__main__":
    main()
