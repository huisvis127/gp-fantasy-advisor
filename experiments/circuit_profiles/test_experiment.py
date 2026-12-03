"""Focused contract tests for the isolated circuit-profile experiment."""
from __future__ import annotations

import importlib.util
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

import numpy as np


MODULE_PATH = Path(__file__).with_name("run_experiment.py")
SPEC = importlib.util.spec_from_file_location("run_experiment", MODULE_PATH)
experiment = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
sys.modules[SPEC.name] = experiment
SPEC.loader.exec_module(experiment)


SCORING = json.loads((MODULE_PATH.parents[2] / "assets" / "scoring_2026.json").read_text(encoding="utf-8"))
ASSETS = json.loads((MODULE_PATH.parents[2] / "assets" / "model_weights.json").read_text(encoding="utf-8"))
WEIGHTS = experiment.default_weights()


def lap(driver: int, number: int, duration: float, pit_out: bool = False) -> dict:
    return {"driver_number": driver, "lap_number": number,
            "lap_duration": duration, "is_pit_out_lap": pit_out}


class StintAggregationTests(unittest.TestCase):
    def test_splits_nonconsecutive_laps_and_ignores_pit_out_and_slow_outlier(self):
        rows = [lap(1, 1, 90), lap(1, 2, 91), lap(1, 3, 92),
                lap(1, 4, 130), lap(1, 5, 93), lap(1, 7, 94),
                lap(1, 8, 95), lap(1, 9, 96), lap(1, 10, 89, pit_out=True)]

        result = experiment.aggregate_stints(rows)[1]

        # Best=90, threshold=96.3. The 130s outlier splits; lap 7 starts a
        # fresh stint, so the two valid three-lap stints average 91 and 95.
        self.assertEqual(result["stints"], 2)
        self.assertAlmostEqual(result["pace"], 93.0)
        self.assertEqual(result["clean_laps"], 7)

    def test_uses_mean_of_two_fastest_stint_averages(self):
        rows = ([lap(1, i, t) for i, t in enumerate((90, 92, 94), 1)] +
                [lap(1, i, t) for i, t in enumerate((91, 93, 95), 5)] +
                [lap(1, i, t) for i, t in enumerate((94, 95, 96), 9)])

        result = experiment.aggregate_stints(rows)[1]

        self.assertEqual(result["stints"], 3)
        self.assertAlmostEqual(result["pace"], (92.0 + 93.0) / 2)

    def test_fallback_uses_up_to_five_fastest_clean_laps_without_a_full_stint(self):
        rows = [lap(1, 1, 90), lap(1, 3, 91), lap(1, 5, 92),
                lap(1, 7, 93), lap(1, 9, 94), lap(1, 11, 95)]

        result = experiment.aggregate_stints(rows)[1]

        self.assertEqual(result["stints"], 0)
        self.assertAlmostEqual(result["pace"], 92.0)

    def test_gap_and_confidence_are_relative_to_best_observed_driver(self):
        rows = [lap(1, i, 90 + i * .2) for i in range(1, 4)]
        rows += [lap(2, i, 91 + i * .2) for i in range(1, 4)]

        result = experiment.aggregate_stints(rows)

        self.assertAlmostEqual(result[1]["one_gap"], 0.0)
        self.assertGreater(result[2]["one_gap"], 0.0)
        self.assertAlmostEqual(result[1]["one_confidence"], 0.2)
        self.assertAlmostEqual(result[1]["pace_confidence"], 0.25)


class HistoricalFeatureTests(unittest.TestCase):
    def test_empty_history_defaults_match_deployed_context(self):
        features, dnf = experiment.historical_features([], [], [], "monaco", 20)

        np.testing.assert_allclose(features, [50, 50, 30, 50, 50, 50, 50, 10])
        self.assertAlmostEqual(dnf, 0.1)

    def test_qualifying_feature_is_simple_mean_by_default_and_recency_weighted_only_in_variant(self):
        q = [{"position": 1}, {"position": 20}, {"position": 20}]
        standard, _ = experiment.historical_features([], q, [], "x", 20)
        recency, _ = experiment.historical_features([], q, [], "x", 20, recency=True)
        scores = [experiment.position_score(row["position"], 20) for row in q]

        self.assertAlmostEqual(standard[1], np.mean(scores))
        self.assertAlmostEqual(recency[1], np.average(scores, weights=np.power(.65, np.arange(3))))
        self.assertNotAlmostEqual(standard[1], recency[1])

    def test_form_compares_last_three_with_previous_three_and_team_is_capped_at_43_scale(self):
        past = [{"finish": p, "fastest": False, "circuit": "elsewhere"}
                for p in (1, 2, 3, 18, 19, 20)]
        team = [{"finish": 1}] * 6

        features, _ = experiment.historical_features(past, [], team, "monaco", 20)

        expected_form = 50 + np.mean([experiment.position_score(p, 20) for p in (1, 2, 3)]) - np.mean(
            [experiment.position_score(p, 20) for p in (18, 19, 20)])
        self.assertAlmostEqual(features[4], np.clip(expected_form, 0, 100))
        self.assertAlmostEqual(features[6], 100 * 25 / 43)

    def test_dnf_uses_last_eight_and_keeps_constructor_placeholder_at_ten_percent(self):
        past = [{"finish": None if i < 4 else 10, "fastest": False, "circuit": "x"}
                for i in range(10)]

        features, dnf = experiment.historical_features(past, [], [], "x", 20)

        self.assertAlmostEqual(dnf, .6 * .5 + .4 * .1)
        self.assertAlmostEqual(features[7], dnf * 100)


class FantasyTargetTests(unittest.TestCase):
    def test_target_uses_frozen_app_points_without_per_driver_or_top10_bonus(self):
        row = {"finish": 1, "fastest": True, "raw": {"grid": 3}}
        quali = {"position": 1}

        points = experiment.target_points(row, quali, SCORING)

        # Qualifying P1 (10) + race P1 (25) + two gained places + fastest lap (10).
        self.assertEqual(points, 47)

    def test_lost_places_use_negative_rule_value(self):
        row = {"finish": 4, "fastest": False, "raw": {"grid": 2}}

        points = experiment.target_points(row, None, SCORING)

        self.assertEqual(points, 12 - 2)

    def test_dnf_gets_penalty_but_no_finish_points_grid_delta_or_fastest_lap(self):
        row = {"finish": None, "fastest": True, "raw": {"grid": 1}}
        quali = {"position": 1}

        points = experiment.target_points(row, quali, SCORING)

        self.assertEqual(points, 10 + SCORING["race"]["dnf"])


class ProfileAndSessionTests(unittest.TestCase):
    def test_shrinkage_is_global_at_zero_support_and_half_local_at_strength(self):
        global_params = experiment.Params(race_scale=1, qualifying_scale=1)
        local_params = experiment.Params(race_scale=2, qualifying_scale=3)

        at_zero = experiment.shrink(local_params, global_params, 0)
        at_strength = experiment.shrink(local_params, global_params, 8)

        self.assertEqual(at_zero.race_scale, 1)
        self.assertEqual(at_zero.qualifying_scale, 1)
        self.assertEqual(at_strength.race_scale, 1.5)
        self.assertEqual(at_strength.qualifying_scale, 2)

    def test_missing_or_other_stage_practice_data_leaves_historical_features_unchanged(self):
        features = np.arange(16, dtype=float).reshape(2, 8)
        base = experiment.Sample(2025, 1, "Race", "monaco", "urbano", ["a", "b"], ["x", "y"],
                                 features, features.copy(), np.zeros(2), np.zeros(2), {}, {}, False, "fp2")
        assets = ASSETS
        params = experiment.Params()

        no_data = experiment.weekend_features(base, params, assets)
        other_stage = experiment.replace(base, sessions={"fp3": {0: {"one_gap": 90, "pace_gap": 90}}})
        filtered = experiment.replace(other_stage, stage="fp2", sessions={"fp1": {0: {"one_gap": 90, "pace_gap": 90}}})
        one_session = experiment.weekend_features(filtered, params, assets)

        np.testing.assert_array_equal(no_data, features)
        np.testing.assert_array_equal(experiment.weekend_features(other_stage, params, assets), features)
        self.assertFalse(np.array_equal(one_session[0], features[0]))
        np.testing.assert_array_equal(one_session[1], features[1])

    def test_prediction_and_monte_carlo_noise_are_deterministic(self):
        sample = experiment.Sample(2025, 1, "Race", "monaco", "urbano", ["a", "b"], ["x", "y"],
                                   np.tile([80, 70, 60, 50, 50, 50, 50, 10], (2, 1)),
                                   np.tile([80, 70, 60, 50, 50, 50, 50, 10], (2, 1)),
                                   np.zeros(2), np.array([30., 20.]), {}, {}, False, "preweekend")

        first = experiment.predict(sample, experiment.Params(), WEIGHTS, ASSETS, SCORING, 128)
        second = experiment.predict(sample, experiment.Params(), WEIGHTS, ASSETS, SCORING, 128)

        np.testing.assert_array_equal(first[0], second[0])
        self.assertEqual(first[1], second[1])
        np.testing.assert_array_equal(experiment.position_matrix(np.array([1., 2.]), "determinism", 64),
                                      experiment.position_matrix(np.array([1., 2.]), "determinism", 64))

    def test_load_practices_discards_sessions_that_finish_after_team_lock(self):
        race = {"round": "1", "date": "2023-06-04", "raceName": "Test GP"}
        session_rows = [
            {"meeting_key": 7, "session_name": "Practice 1", "session_key": 11,
             "date_start": "2023-06-02T10:00:00Z", "date_end": "2023-06-02T11:00:00Z"},
            {"meeting_key": 7, "session_name": "Practice 2", "session_key": 12,
             "date_start": "2023-06-03T10:00:00Z", "date_end": "2023-06-03T12:00:00Z"},
            {"meeting_key": 7, "session_name": "Practice 3", "session_key": 13,
             "date_start": "2023-06-03T13:00:00Z", "date_end": "2023-06-03T15:00:00Z"},
            {"meeting_key": 7, "session_name": "Qualifying", "session_key": 14,
             "date_start": "2023-06-03T14:00:00Z", "date_end": "2023-06-03T15:00:00Z"},
            {"meeting_key": 7, "session_name": "Race", "session_key": 15,
             "date_start": "2023-06-04T13:00:00Z", "date_end": "2023-06-04T15:00:00Z"},
        ]
        with tempfile.TemporaryDirectory() as temp:
            cache = Path(temp)
            for year in (2023, 2024, 2025):
                rows = session_rows if year == 2023 else []
                (cache / f"sessions__year-{year}.json").write_text(json.dumps(rows), encoding="utf-8")
            for key in (11, 12, 13):
                laps = [{"driver_number": 1, "lap_number": i, "lap_duration": 90 + i / 10}
                        for i in range(1, 4)]
                (cache / f"laps__session_key-{key}.json").write_text(json.dumps(laps), encoding="utf-8")

            index, coverage = experiment.load_practices(cache, {2023: [race], 2024: [], 2025: []})

        self.assertEqual(set(index[(2023, 1)]["sessions"]), {"fp1", "fp2"})
        self.assertIn("fp3:after_lock", coverage[0]["unavailable"])


class TemporalOrderingTests(unittest.TestCase):
    @staticmethod
    def _race(year: int, finish_a: int, finish_b: int) -> dict:
        results = []
        for driver, constructor, finish, number in (("a", "x", finish_a, "1"), ("b", "y", finish_b, "2")):
            results.append({"Driver": {"driverId": driver, "permanentNumber": number},
                            "Constructor": {"constructorId": constructor}, "number": number,
                            "position": str(finish), "grid": str(finish), "status": "Finished",
                            "FastestLap": {"rank": "2"}})
        return {"season": str(year), "round": "1", "raceName": f"GP {year}",
                "date": f"{year}-03-01", "Circuit": {"circuitId": "test"}, "Results": results}

    def test_build_samples_uses_only_prior_events_for_historical_features(self):
        results = {year: [self._race(year, 1 if year == 2021 else 20, 20 if year == 2021 else 1)]
                   for year in range(2021, 2026)}
        quali = {year: [{**self._race(year, 1, 20), "QualifyingResults": [
                            {"Driver": {"driverId": "a"}, "position": "1"},
                            {"Driver": {"driverId": "b"}, "position": "20"}], "Results": []}]
                 for year in range(2021, 2026)}

        def fake_cached(_cache, season, kind):
            return results[season] if kind == "results" else quali[season]

        with patch.object(experiment, "cached_races", side_effect=fake_cached), \
             patch.object(experiment, "load_practices", return_value=({}, [])):
            samples, _ = experiment.build_samples(Path("unused"), Path("unused"), SCORING)

        by_year = {sample.season: sample for sample in samples if sample.stage == "preweekend"}
        self.assertEqual(set(by_year), {2023, 2024, 2025})
        # Driver a's 2023 feature sees 2021's P1 but not its own 2023 P20.
        expected_2023 = (5 * experiment.position_score(20, 2) + 4 * experiment.position_score(1, 2)) / 9
        self.assertAlmostEqual(by_year[2023].features[0, 0], expected_2023)
        # By 2025, the preceding P20 result has entered history.
        self.assertLess(by_year[2025].features[0, 0], by_year[2023].features[0, 0])

    def test_nonchronological_rounds_fail_before_building_any_features(self):
        races = [self._race(2021, 1, 2), self._race(2021, 2, 1)]
        races[0]["date"], races[1]["date"] = "2021-06-01", "2021-05-01"
        with patch.object(experiment, "cached_races", return_value=races):
            with self.assertRaisesRegex(ValueError, "chronological"):
                experiment.build_samples(Path("unused"), Path("unused"), SCORING)


if __name__ == "__main__":
    unittest.main()
