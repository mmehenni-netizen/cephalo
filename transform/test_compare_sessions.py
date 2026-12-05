from __future__ import annotations

import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path

import numpy as np

import compare_sessions as cs

ROOT = Path(__file__).resolve().parent.parent
MODEL = cs.cl.MODELS_DIR / cs.cl.PRIMARY_MODEL
SESSION1 = ROOT / "samples" / "session1.png"
SESSION2 = ROOT / "samples" / "session2_synth.png"


def similarity_matrix(scale: float, angle_deg: float, tx: float, ty: float) -> np.ndarray:
    angle = np.deg2rad(angle_deg)
    a = scale * np.cos(angle)
    b = scale * np.sin(angle)
    return np.array([[a, -b, tx], [b, a, ty]], dtype=np.float64)


class TestSimilarityAlignment(unittest.TestCase):
    def test_recovers_known_similarity_transform(self):
        points = np.array(
            [[10, 20], [120, 30], [40, 140], [150, 150], [70, 80], [90, 40]],
            dtype=np.float64,
        )
        matrix = similarity_matrix(1.2, 15.0, 8.0, -4.0)
        target = cs.apply_similarity(matrix, points)
        result = cs.estimate_similarity(
            points, target, estimator="least_squares"
        )
        np.testing.assert_allclose(result["matrix"], matrix, atol=1e-6)
        self.assertAlmostEqual(result["scale"], 1.2, places=6)
        self.assertAlmostEqual(result["rotation_deg"], 15.0, places=6)
        self.assertLess(result["rms_px"], 1e-3)
        self.assertEqual(result["inlier_count"], len(points))


class TestComparison(unittest.TestCase):
    def setUp(self):
        self.names = ["L0", "L1", "L2", "L3", "L4", "L5"]
        self.points1 = np.array(
            [[10, 20], [120, 30], [40, 140], [150, 150], [70, 80], [90, 40]],
            dtype=np.float64,
        )
        self.matrix = similarity_matrix(1.1, 5.0, 3.0, -2.0)
        self.points2 = cs.apply_similarity(self.matrix, self.points1)
        self.points2[5] += np.array([6.0, 0.0])

    def test_mm_threshold_and_records(self):
        result, aligned = cs.compare_landmarks(
            self.points1,
            self.points2,
            self.names,
            stable_idx=[0, 1, 2, 3, 4],
            threshold=2.0,
            use_mm=True,
            mm_per_pixel=0.5,
            alignment_config={"estimator": "least_squares"},
        )
        summary = result["summary"]
        self.assertFalse(summary["calibration_missing"])
        self.assertEqual(summary["threshold_unit"], "mm")
        self.assertEqual(summary["significant_count"], 1)
        self.assertEqual(summary["significant_landmarks"][0]["name"], "L5")
        expected_px = 6.0 / 1.1
        self.assertAlmostEqual(result["landmarks"][5]["distance_px"], expected_px, places=3)
        self.assertAlmostEqual(
            result["landmarks"][5]["distance_mm"], expected_px * 0.5, places=3
        )
        self.assertAlmostEqual(result["landmarks"][0]["distance_px"], 0.0, places=3)
        np.testing.assert_allclose(
            aligned[[0, 1, 2, 3, 4]], self.points1[[0, 1, 2, 3, 4]], atol=1e-4
        )
        json.dumps(result)

    def test_pixel_threshold_when_calibration_missing(self):
        result, _ = cs.compare_landmarks(
            self.points1,
            self.points2,
            self.names,
            stable_idx=[0, 1, 2, 3, 4],
            threshold=5.0,
            use_mm=False,
            mm_per_pixel=None,
            alignment_config={"estimator": "least_squares"},
        )
        summary = result["summary"]
        self.assertTrue(summary["calibration_missing"])
        self.assertEqual(summary["threshold_unit"], "px")
        self.assertEqual(summary["significant_count"], 1)
        self.assertIsNone(result["landmarks"][5]["distance_mm"])


class TestConfigHelpers(unittest.TestCase):
    def test_parse_indices(self):
        self.assertEqual(cs._parse_indices("0, 1,2"), [0, 1, 2])
        self.assertEqual(cs._parse_indices([3, 4, 5]), [3, 4, 5])
        with self.assertRaises(ValueError):
            cs._parse_indices("0")

    def test_load_config_merges_defaults(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "config.yaml"
            path.write_text(
                "threshold_mm: 3.5\nalignment:\n  estimator: lmeds\n",
                encoding="utf-8",
            )
            config = cs.load_config(path)
            self.assertEqual(config["threshold_mm"], 3.5)
            self.assertEqual(config["alignment"]["estimator"], "lmeds")
            self.assertEqual(config["alignment"]["method"], "similarity")
            self.assertEqual(config["LANDMARK_INDEX"]["S"], 23)
            self.assertEqual(config["angle_significance_deg"], 2.0)


@unittest.skipUnless(
    MODEL.exists() and SESSION1.exists() and SESSION2.exists(),
    "model or sample sessions not present",
)
class TestCliIntegration(unittest.TestCase):
    def test_end_to_end_outputs(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp)
            stdout = io.StringIO()
            stderr = io.StringIO()
            with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
                code = cs.main(
                    [
                        "--session1", str(SESSION1),
                        "--session2", str(SESSION2),
                        "--patient-id", "test-patient",
                        "--session1-date", "2025-01-01",
                        "--session2-date", "2025-09-01",
                        "--stable-idx", "2,14,16,17,19,23",
                        "--mm-per-pixel", "0.1",
                        "--threshold-mm", "2",
                        "--show-angles",
                        "--out", str(out),
                    ]
                )
            self.assertEqual(code, 0)
            json_files = list(out.glob("*.json"))
            self.assertEqual(len(json_files), 1)
            result = json.loads(json_files[0].read_text(encoding="utf-8"))
            self.assertEqual(result["patient_id"], "test-patient")
            self.assertEqual(len(result["landmarks"]), 29)
            self.assertTrue(result["calibration"]["available"])
            self.assertEqual(result["threshold"]["unit"], "mm")
            self.assertEqual(len(result["stable_idx"]), 6)
            self.assertEqual(result["landmark_index"]["S"], 23)
            self.assertIn("SNA", result["angles"]["session1"]["angles"])
            self.assertIn("SNA", result["angles"]["session2"]["angles"])
            self.assertGreater(len(result["angle_comparison"]["comparisons"]), 0)
            self.assertEqual(
                result["angle_comparison"]["coordinate_frame"],
                "session1 aligned pixel frame",
            )
            for name in ("overlay", "side_by_side", "session1_annotated", "session2_annotated"):
                self.assertTrue(Path(result["outputs"][name]).exists())


if __name__ == "__main__":
    unittest.main()
