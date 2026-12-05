from __future__ import annotations

import unittest
from pathlib import Path

import numpy as np

import angle_calc as ac
from ceph_landmarks import config, evaluation, model_registry, validation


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


class TestModelRegistry(unittest.TestCase):
    def test_all_five_variants_registered(self):
        self.assertEqual(
            set(model_registry.MODEL_SPECS),
            {"md29b", "cepha29", "cepha29_fp32", "md29", "md19"},
        )
        for spec in model_registry.MODEL_SPECS.values():
            self.assertEqual(len(spec.sha256), 64)
            self.assertGreater(spec.size_bytes, 0)
            self.assertTrue(spec.filename.endswith(".onnx"))

    def test_defaults_are_production_safe(self):
        self.assertEqual(model_registry.PRIMARY_MODEL, "landmarks-md29b.int8.onnx")
        self.assertEqual(model_registry.FALLBACK_MODEL, "landmarks-cepha29.int8.onnx")
        self.assertTrue(model_registry.MODEL_SPECS["md29b"].evaluation_ready)
        self.assertTrue(model_registry.MODEL_SPECS["cepha29"].evaluation_ready)
        self.assertFalse(model_registry.MODEL_SPECS["md19"].evaluation_ready)
        self.assertTrue(model_registry.MODEL_SPECS["md29"].evaluation_ready)

    def test_alias_and_unknown_id(self):
        self.assertEqual(
            model_registry.get_spec("cepha29-fp32").id, "cepha29_fp32"
        )
        with self.assertRaises(KeyError):
            model_registry.get_spec("does-not-exist")

    def test_registry_rows_include_provenance(self):
        row = next(
            item for item in model_registry.registry_rows() if item["id"] == "md29b"
        )
        self.assertEqual(row["repo_id"], "MuhammadNabeelSh/cephalometry-landmarks")
        self.assertEqual(row["revision"], model_registry.HF_REVISION)
        self.assertEqual(row["license"], "CC-BY-4.0")
        self.assertIn("sha256", row)


class TestGeometryValidation(unittest.TestCase):
    def test_valid_incisors_pass(self):
        result = validation.incisor_orientation(
            synthetic_landmarks(), ac.DEFAULT_LANDMARK_INDEX
        )
        self.assertTrue(result["upper_valid"])
        self.assertTrue(result["lower_valid"])
        self.assertFalse(result["warnings"])

    def test_swapped_lower_incisor_is_rejected(self):
        landmarks = synthetic_landmarks()
        lower_root = ac.DEFAULT_LANDMARK_INDEX["L1_root"]
        lower_tip = ac.DEFAULT_LANDMARK_INDEX["L1"]
        landmarks[lower_tip], landmarks[lower_root] = (
            landmarks[lower_root].copy(),
            landmarks[lower_tip].copy(),
        )
        result = ac.compute_cephalometric_angles(landmarks)
        self.assertFalse(result["quality"]["incisor_geometry"]["lower_valid"])
        self.assertNotIn("IMPA", result["angles"])
        self.assertNotIn("FMIA", result["angles"])
        reasons = {w["angle"]: w["reason"] for w in result["warnings"]}
        self.assertIn("lower incisor geometry failed", reasons["IMPA"])

    def test_cepha29_failure_pattern_is_rejected(self):
        landmarks = synthetic_landmarks()
        landmarks[ac.DEFAULT_LANDMARK_INDEX["L1"]] = (384, 266)
        result = ac.compute_cephalometric_angles(landmarks)
        geometry = result["quality"]["incisor_geometry"]
        self.assertFalse(geometry["lower_valid"])
        self.assertNotIn("IMPA", result["angles"])
        self.assertNotIn("FMIA", result["angles"])

    def test_broad_valid_range_removes_implausible_angle(self):
        result = ac.compute_cephalometric_angles(
            synthetic_landmarks(),
            valid_ranges={"SNA": [0.0, 1.0]},
        )
        self.assertNotIn("SNA", result["angles"])
        warning = next(item for item in result["warnings"] if item["angle"] == "SNA")
        self.assertIn("outside broad sanity bounds", warning["reason"])

    def test_short_landmark_array_does_not_crash(self):
        result = validation.incisor_orientation(
            np.zeros((6, 2)), ac.DEFAULT_LANDMARK_INDEX
        )
        self.assertIsNone(result["upper_valid"])
        self.assertIsNone(result["lower_valid"])


class TestSdrAuc(unittest.TestCase):
    def test_perfect_and_zero_case(self):
        self.assertAlmostEqual(evaluation.sdr_curve_auc(np.zeros(10)), 1.0)
        self.assertAlmostEqual(evaluation.sdr_curve_auc(np.full(10, 10.0)), 0.0)

    def test_strict_threshold_and_summary_fields(self):
        errors = np.array([[0.5, 1.5], [2.0, 3.0]], dtype=np.float64)
        result = evaluation.summarize(errors)
        self.assertEqual(result["sdr"]["2mm"], 50.0)
        self.assertIn("sdr_auc_0_10mm", result)
        self.assertIn("not ROC-AUC", result["sdr_auc_definition"])

    def test_invalid_input(self):
        with self.assertRaises(ValueError):
            evaluation.sdr_curve_auc(np.array([]))
        with self.assertRaises(ValueError):
            evaluation.sdr_curve_auc(np.array([1.0]), max_mm=0)


class TestConfig(unittest.TestCase):
    def test_packaged_config_has_safety_fields(self):
        loaded = config.load_config()
        self.assertIn("angle_valid_ranges", loaded)
        self.assertTrue(loaded["geometry_validation"]["enabled"])
        self.assertEqual(loaded["LANDMARK_INDEX"]["L1"], 12)

    def test_package_data_exists(self):
        self.assertTrue(
            Path(
                config.resources.files("ceph_landmarks.resources")
                .joinpath("default.yaml")
                .as_posix()
            ).name
            == "default.yaml"
        )


if __name__ == "__main__":
    unittest.main()
