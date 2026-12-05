from __future__ import annotations

import unittest

import numpy as np

import angle_calc as ac


def synthetic_landmarks() -> np.ndarray:
    points = {
        "S": (150, 100),
        "N": (400, 50),
        "A": (430, 250),
        "B": (420, 300),
        "Or": (380, 180),
        "Po": (120, 200),
        "Go": (180, 380),
        "Me": (410, 440),
        "Gn": (420, 435),
        "Pog": (430, 410),
        "U1_root": (400, 270),
        "U1": (450, 330),
        "L1_root": (390, 420),
        "L1": (460, 350),
    }
    landmarks = np.zeros((29, 2), dtype=np.float64)
    for name, coordinates in points.items():
        landmarks[ac.DEFAULT_LANDMARK_INDEX[name]] = coordinates
    return landmarks


class TestAnglePrimitives(unittest.TestCase):
    def test_angle_three_points(self):
        self.assertAlmostEqual(
            ac.angle_three_points((0, 0), (1, 0), (1, 1)), 90.0, places=6
        )
        self.assertAlmostEqual(
            ac.angle_three_points((0, 0), (1, 0), (2, 1)), 135.0, places=6
        )

    def test_angle_two_lines(self):
        self.assertAlmostEqual(
            ac.angle_two_lines([(0, 0), (1, 0)], [(0, 0), (0, 1)]),
            90.0,
            places=6,
        )
        self.assertAlmostEqual(
            ac.angle_two_lines([(0, 0), (1, 0)], [(1, 0), (0, 0)]),
            180.0,
            places=6,
        )

    def test_signed_angle_line_to_line(self):
        self.assertAlmostEqual(
            ac.signed_angle_line_to_line([(0, 0), (1, 0)], [(0, 0), (0, 1)]),
            -90.0,
            places=6,
        )
        self.assertAlmostEqual(
            ac.signed_angle_line_to_line([(0, 0), (1, 0)], [(0, 0), (0, -1)]),
            90.0,
            places=6,
        )

    def test_degenerate_geometry_raises(self):
        with self.assertRaises(ValueError):
            ac.angle_three_points((0, 0), (0, 0), (1, 1))
        with self.assertRaises(ValueError):
            ac.angle_two_lines([(0, 0), (0, 0)], [(0, 0), (1, 1)])


class TestCephalometricAngles(unittest.TestCase):
    def test_computes_all_core_angles(self):
        result = ac.compute_cephalometric_angles(synthetic_landmarks())
        self.assertEqual(set(result["angles"]), set(ac.ANGLE_DEFINITIONS))
        self.assertFalse(result["warnings"])
        self.assertAlmostEqual(
            result["angles"]["ANB"],
            result["angles"]["SNA"] - result["angles"]["SNB"],
            places=1,
        )
        for value in result["angles"].values():
            self.assertGreaterEqual(value, 0.0)
            self.assertLessEqual(value, 180.0)
        self.assertEqual(result["coordinate_frame"], "input image pixel coordinates")

    def test_mirrored_landmarks_give_same_angles(self):
        landmarks = synthetic_landmarks()
        mirrored = landmarks.copy()
        mirrored[:, 0] = -mirrored[:, 0]
        first = ac.compute_cephalometric_angles(landmarks)["angles"]
        second = ac.compute_cephalometric_angles(mirrored)["angles"]
        self.assertEqual(first, second)

    def test_missing_landmark_skips_angle_and_records_reason(self):
        index_map = dict(ac.DEFAULT_LANDMARK_INDEX)
        del index_map["Or"]
        del index_map["Po"]
        result = ac.compute_cephalometric_angles(
            synthetic_landmarks(), landmark_index=index_map
        )
        self.assertNotIn("FMA", result["angles"])
        self.assertNotIn("FMIA", result["angles"])
        warnings = {warning["angle"]: warning for warning in result["warnings"]}
        self.assertIn("FMA", warnings)
        self.assertIn("FMIA", warnings)
        self.assertIn("Or", warnings["FMA"]["reason"])
        self.assertIn("Po", warnings["FMA"]["reason"])

    def test_missing_note_is_included_in_reason(self):
        index_map = dict(ac.DEFAULT_LANDMARK_INDEX)
        del index_map["Or"]
        result = ac.compute_cephalometric_angles(
            synthetic_landmarks(),
            landmark_index=index_map,
            missing_landmark_notes={"Or": "not present in this model"},
        )
        warning = next(item for item in result["warnings"] if item["angle"] == "FMA")
        self.assertIn("not present in this model", warning["reason"])


class TestAngleComparison(unittest.TestCase):
    def test_comparison_marks_significant_changes(self):
        session1 = {
            "angles": {"SNA": 80.0, "FMA": 20.0, "SNB": 75.0},
            "warnings": [],
            "coordinate_frame": "session1 aligned pixel frame",
        }
        session2 = {
            "angles": {"SNA": 83.0, "FMA": 21.0, "SNB": 75.0},
            "warnings": [],
            "coordinate_frame": "session1 aligned pixel frame",
        }
        result = ac.compare_cephalometric_angles(
            session1,
            session2,
            normal_ranges={"SNA": [82, 88], "FMA": [20, 30]},
            significance_deg=2.0,
        )
        comparisons = {item["angle"]: item for item in result["comparisons"]}
        self.assertTrue(comparisons["SNA"]["significant"])
        self.assertEqual(comparisons["SNA"]["normal_range_deg"], [82.0, 88.0])
        self.assertFalse(comparisons["FMA"]["significant"])
        self.assertEqual(result["significant_count"], 1)
        self.assertEqual(result["coordinate_frame"], "session1 aligned pixel frame")

    def test_missing_angle_is_skipped_with_warning(self):
        session1 = {"angles": {"SNA": 80.0}, "warnings": []}
        session2 = {"angles": {}, "warnings": []}
        result = ac.compare_cephalometric_angles(session1, session2)
        self.assertEqual(result["comparisons"], [])
        warning = next(item for item in result["warnings"] if item["angle"] == "SNA")
        self.assertIn("skipped comparison", warning["reason"])


if __name__ == "__main__":
    unittest.main()
