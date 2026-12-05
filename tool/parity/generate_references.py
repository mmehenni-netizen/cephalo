"""Generate Python reference fixtures for the Dart cephalometry port.

Run with the project's reference virtual environment:

    cerphalometry_landmarks\\.venv\\Scripts\\python.exe tool/parity/generate_references.py

The script writes small JSON manifests plus a few binary tensors under
`test/parity/fixtures/`. It is a development tool only; the Flutter app never
runs Python.
"""

from __future__ import annotations

import hashlib
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "cerphalometry_landmarks" / "src"))

from ceph_landmarks import angles as ac  # noqa: E402
from ceph_landmarks import inference  # noqa: E402

MODEL = ROOT / "cerphalometry_landmarks" / "models" / "landmarks-cepha29.onnx"
CONFIG = ROOT / "cerphalometry_landmarks" / "config.yaml"
OUT = ROOT / "test" / "parity" / "fixtures"

VALID_RANGES = {
    "SNA": [40.0, 140.0],
    "SNB": [30.0, 130.0],
    "ANB": [-20.0, 60.0],
    "FMA": [0.0, 80.0],
    "IMPA": [30.0, 150.0],
    "FMIA": [0.0, 120.0],
    "U1-SN": [30.0, 160.0],
}

CASES = [
    ("radiograph_orig", "assets/images/radiograph.png", False, True, True),
    ("radiograph_mirror", "assets/images/radiograph.png", True, False, False),
    ("session1_orig", "cerphalometry_landmarks/samples/session1.png", False, True, True),
    ("session1_mirror", "cerphalometry_landmarks/samples/session1.png", True, True, False),
    ("session2_orig", "cerphalometry_landmarks/samples/session2_synth.png", False, False, False),
    ("session2_mirror", "cerphalometry_landmarks/samples/session2_synth.png", True, False, False),
    ("cks1_orig", "cerphalometry_landmarks/samples/cks2ip8fp29yl0yuf6ry9266i.png", False, False, False),
    ("cks1_mirror", "cerphalometry_landmarks/samples/cks2ip8fp29yl0yuf6ry9266i.png", True, False, False),
    ("cks2_orig", "cerphalometry_landmarks/samples/cks2ip8fq29zp0yuf7cxd3bz2.png", False, False, False),
    ("cks2_mirror", "cerphalometry_landmarks/samples/cks2ip8fq29zp0yuf7cxd3bz2.png", True, False, False),
    ("cks3_orig", "cerphalometry_landmarks/samples/cks2ip8fq29zz0yuf15jsfhlu.png", False, False, False),
    ("cks3_mirror", "cerphalometry_landmarks/samples/cks2ip8fq29zz0yuf15jsfhlu.png", True, False, False),
    ("jpeg_orig", "cerphalometry_landmarks/1 (53).jpg", False, True, False),
    ("jpeg_mirror", "cerphalometry_landmarks/1 (53).jpg", True, False, False),
]


def fnv1a32(data: bytes) -> str:
    value = 0x811C9DC5
    for byte in data:
        value ^= byte
        value = (value * 0x01000193) & 0xFFFFFFFF
    return f"{value:08x}"


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sampled(values: np.ndarray, count: int = 16) -> list[float]:
    flat = values.reshape(-1)
    if flat.size <= count:
        return [float(v) for v in flat]
    indices = np.linspace(0, flat.size - 1, count).astype(int)
    return [float(flat[i]) for i in indices]


def json_points(points: np.ndarray) -> list[dict[str, float]]:
    return [{"x": float(x), "y": float(y)} for x, y in points]


def angle_payload(points: np.ndarray) -> dict:
    result = ac.compute_cephalometric_angles(
        points,
        landmark_index=ac.DEFAULT_LANDMARK_INDEX,
        geometry_validation=True,
        valid_ranges=VALID_RANGES,
    )
    return {
        "angles": {name: float(value) for name, value in result["angles"].items()},
        "warnings": [
            {
                "angle": warning["angle"],
                "reason": warning["reason"],
                "missing_landmarks": warning.get("missing_landmarks", []),
            }
            for warning in result["warnings"]
        ],
        "quality": result["quality"],
    }


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    session = inference._load_session(str(MODEL))

    manifest: dict = {
        "generated_by": "tool/parity/generate_references.py",
        "python": sys.version.split()[0],
        "pillow": Image.__version__ if hasattr(Image, "__version__") else "unknown",
        "numpy": np.__version__,
        "model": {
            "path": str(MODEL.relative_to(ROOT)).replace("\\", "/"),
            "sha256": sha256(MODEL.read_bytes()),
            "size": MODEL.stat().st_size,
        },
        "preprocessing": {
            "input_size": 768,
            "resample": "PIL.Image.BILINEAR",
            "mean": [0.485, 0.456, 0.406],
            "std": [0.229, 0.224, 0.225],
        },
        "cases": [],
    }

    for case_id, relative, mirror, store_rgb, store_heatmap in CASES:
        path = ROOT / relative
        with Image.open(path) as opened:
            pil = opened.convert("RGB")
        if mirror:
            pil = ImageOps.mirror(pil)
        width, height = pil.size

        resized = pil.resize((768, 768), Image.BILINEAR)
        resized_rgb = np.asarray(resized, dtype=np.uint8).tobytes()
        tensor, _ = inference.preprocess(pil, (768, 768), 3, np.float32)
        heatmaps = inference._infer(session, tensor)
        points = inference.postprocess(heatmaps, (768, 768), (width, height))
        points = np.asarray(points, dtype=np.float64)
        if mirror:
            points[:, 0] = (width - 1) - points[:, 0]

        entry = {
            "id": case_id,
            "source": relative,
            "mirror": mirror,
            "width": width,
            "height": height,
            "resized_rgb_fnv1a32": fnv1a32(resized_rgb),
            "resized_rgb_sha256": sha256(resized_rgb),
            "tensor_fnv1a32": fnv1a32(tensor.astype("<f4").tobytes()),
            "tensor_samples": sampled(tensor.astype(np.float32)),
            "heatmap_fnv1a32": fnv1a32(heatmaps.astype("<f4").tobytes()),
            "heatmap_shape": list(heatmaps.shape),
            "landmarks": json_points(points),
            **angle_payload(points),
        }

        if store_rgb:
            rgb_name = f"{case_id}.rgb"
            (OUT / rgb_name).write_bytes(resized_rgb)
            entry["resized_rgb_file"] = rgb_name
        if store_heatmap:
            heat_name = f"{case_id}.heatmaps.f32"
            heatmaps.astype("<f4").tofile(OUT / heat_name)
            entry["heatmap_file"] = heat_name

        manifest["cases"].append(entry)
        print(f"{case_id}: {width}x{height} mirror={mirror}")

    # Synthetic rejection cases based on a real detection.
    base = np.asarray(
        inference.detect_landmarks(
            ROOT / "cerphalometry_landmarks" / "samples" / "session1.png",
            session=session,
        ),
        dtype=np.float64,
    )

    def case_with(name: str, mutate) -> dict:
        points = base.copy()
        mutate(points)
        return {"id": name, "landmarks": json_points(points), **angle_payload(points)}

    synthetic = []

    def swap_upper(points):
        points[[25, 26]] = points[[26, 25]]

    def swap_lower(points):
        points[[7, 12]] = points[[12, 7]]

    def degenerate_sna(points):
        points[23] = points[14]

    def out_of_range_sna(points):
        n = points[14]
        vector = points[23] - n
        # Rotate A around N so S-N-A becomes 150 degrees, outside 40..140.
        angle = math.radians(150.0)
        cos, sin = math.cos(angle), math.sin(angle)
        points[0] = n + np.array(
            [vector[0] * cos - vector[1] * sin, vector[0] * sin + vector[1] * cos]
        )

    synthetic.append(case_with("synthetic_upper_swap", swap_upper))
    synthetic.append(case_with("synthetic_lower_swap", swap_lower))
    synthetic.append(case_with("synthetic_degenerate_sna", degenerate_sna))
    synthetic.append(case_with("synthetic_out_of_range_sna", out_of_range_sna))
    manifest["synthetic_cases"] = synthetic

    # Deterministic comparison cases (least squares, then the default RANSAC).
    from ceph_landmarks import compare as cp

    first_path = ROOT / "cerphalometry_landmarks" / "samples" / "session1.png"
    second_path = ROOT / "cerphalometry_landmarks" / "samples" / "session2_synth.png"
    points1 = np.asarray(inference.detect_landmarks(first_path, session=session), dtype=np.float64)
    points2 = np.asarray(inference.detect_landmarks(second_path, session=session), dtype=np.float64)
    names = list(inference.LANDMARK_NAMES)
    stable = [2, 14, 16, 17, 19, 23]
    comparison = {}
    for estimator in ("least_squares", "ransac"):
        result, aligned = cp.compare_landmarks(
            points1,
            points2,
            names,
            stable,
            threshold=10.0,
            use_mm=False,
            mm_per_pixel=None,
            alignment_config={
                "estimator": estimator,
                "ransac_threshold_px": 5.0,
                "min_inliers": 3,
            },
            landmark_index=ac.DEFAULT_LANDMARK_INDEX,
            missing_landmark_notes={},
            angle_normal_ranges={},
            angle_valid_ranges=VALID_RANGES,
            geometry_validation=True,
            angle_significance_deg=2.0,
        )
        comparison[estimator] = {
            "points1": json_points(points1),
            "points2": json_points(points2),
            "aligned": json_points(aligned),
            "alignment": result["alignment"],
            "summary": result["summary"],
            "landmarks": result["landmarks"],
            "angle_comparison": result["angle_comparison"],
        }
    manifest["comparison"] = comparison

    manifest_path = OUT / "reference_manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"wrote {manifest_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
