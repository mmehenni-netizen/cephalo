from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

import angle_calc as ac
import ceph_landmarks as cl

ROOT = Path(__file__).resolve().parent.parent
MODEL = cl.MODELS_DIR / cl.PRIMARY_MODEL
SAMPLE = ROOT / "samples" / "cks2ip8fp29yl0yuf6ry9266i.png"


class TestConstants(unittest.TestCase):
    def test_landmark_names(self):
        self.assertEqual(len(cl.LANDMARK_NAMES), 29)
        self.assertEqual(len(set(cl.LANDMARK_NAMES)), 29)
        self.assertEqual(set(cl.LANDMARK_NAMES), set(cl.LANDMARK_TITLES))


class TestPreprocess(unittest.TestCase):
    def test_rgb_shape_dtype_and_orig_size(self):
        image = Image.new("RGB", (100, 50), color=(255, 0, 0))
        tensor, orig = cl.preprocess(image, (64, 64), 3)
        self.assertEqual(tensor.shape, (1, 3, 64, 64))
        self.assertEqual(tensor.dtype, np.float32)
        self.assertEqual(orig, (100, 50))

    def test_imagenet_normalization_of_constant_red(self):
        image = Image.new("RGB", (32, 32), color=(255, 0, 0))
        tensor, _ = cl.preprocess(image, (16, 16), 3)
        expected_red = (1.0 - 0.485) / 0.229
        self.assertAlmostEqual(float(tensor[0, 0].mean()), expected_red, places=4)

    def test_grayscale_channel_mode(self):
        image = Image.new("L", (32, 32), color=128)
        tensor, _ = cl.preprocess(image, (16, 16), 1)
        self.assertEqual(tensor.shape, (1, 1, 16, 16))


class TestPostprocess(unittest.TestCase):
    def test_heatmap_argmax_scaled_to_original(self):
        heatmaps = np.zeros((1, 2, 4, 4), dtype=np.float32)
        heatmaps[0, 0, 1, 2] = 1.0
        heatmaps[0, 1, 3, 0] = 1.0
        coords = cl.postprocess(heatmaps, (8, 8), (40, 20))
        np.testing.assert_allclose(coords[0], [20.0, 5.0])
        np.testing.assert_allclose(coords[1], [0.0, 15.0])

    def test_direct_coordinates_scaled_to_original(self):
        coords_in = np.zeros((29, 2), dtype=np.float32)
        coords_in[0] = [4.0, 2.0]
        coords = cl.postprocess(coords_in, (8, 8), (80, 40))
        np.testing.assert_allclose(coords[0], [40.0, 10.0])

    def test_transposed_coordinates(self):
        coords_in = np.zeros((2, 29), dtype=np.float32)
        coords_in[0, 0] = 4.0
        coords_in[1, 0] = 2.0
        coords = cl.postprocess(coords_in, (8, 8), (80, 40))
        np.testing.assert_allclose(coords[0], [40.0, 10.0])


class TestOutputs(unittest.TestCase):
    def test_write_angle_csv(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "angles.csv"
            result = {"angles": {"SNA": 79.3, "ANB": 4.9}, "warnings": []}
            saved = cl.write_angle_csv(path, result, {"SNA": [82, 88]})
            self.assertEqual(saved, path)
            rows = path.read_text(encoding="utf-8").splitlines()
            self.assertEqual(rows[0], "angle,degrees,normal_min,normal_max")
            self.assertIn("SNA,79.3,82.0,88.0", rows)
            self.assertIn("ANB,4.9,,", rows)

    def test_visualize_with_angle_layer(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            image_path = tmp_path / "source.png"
            output_path = tmp_path / "annotated.png"
            Image.new("RGB", (240, 220), color=(240, 240, 240)).save(image_path)
            landmarks = [
                (60 + (index % 6) * 24, 50 + (index // 6) * 24)
                for index in range(29)
            ]
            saved = cl.visualize(
                image_path,
                landmarks,
                output_path,
                angle_result={"angles": {"SNA": 80.0}},
                landmark_index=ac.DEFAULT_LANDMARK_INDEX,
            )
            self.assertEqual(saved, output_path)
            self.assertTrue(output_path.exists())


@unittest.skipUnless(MODEL.exists(), "primary ONNX model not present")
class TestModelIntegration(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.session, cls.model_path = cl._load_primary_session("md29b")

    def test_input_output_spec(self):
        channels, height, width, dtype = cl._model_geometry(self.session)
        self.assertEqual((channels, height, width), (3, 768, 768))
        self.assertEqual(dtype, np.float32)
        outputs = self.session.get_outputs()
        self.assertEqual(len(outputs), 1)
        self.assertEqual(list(outputs[0].shape), [1, 29, 192, 192])

    def test_describe_model(self):
        info = cl.describe_model(self.session, self.model_path)
        self.assertEqual(info["inputs"][0]["name"], "input")
        self.assertEqual(info["outputs"][0]["name"], "heatmaps")
        self.assertIn("CPUExecutionProvider", info["providers"])

    @unittest.skipUnless(SAMPLE.exists(), "sample image not present")
    def test_detect_landmarks_returns_in_bounds_points(self):
        points = cl.detect_landmarks(SAMPLE, session=self.session)
        with Image.open(SAMPLE) as image:
            width, height = image.size
        self.assertEqual(len(points), 29)
        for x, y in points:
            self.assertIsInstance(x, float)
            self.assertIsInstance(y, float)
            self.assertTrue(0.0 <= x < width)
            self.assertTrue(0.0 <= y < height)


if __name__ == "__main__":
    unittest.main()
