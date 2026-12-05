"""Generate the local angle audit JSON under artifacts/benchmarks."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

import ceph_landmarks as cl
from ceph_landmarks import angles as ac


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("images", nargs="+", type=Path)
    parser.add_argument("--config", type=Path, default=Path("config.yaml"))
    parser.add_argument("--out", type=Path, default=Path("artifacts/benchmarks/angle_audit.json"))
    parser.add_argument("--models", nargs="+", default=["md29b", "cepha29", "cepha29_fp32", "md29"])
    args = parser.parse_args()

    cfg = cl._load_angle_config(args.config)
    out = {
        "schema_version": "1.0",
        "note": "Local angle audit. Geometry and omissions are the focus.",
        "models": {},
    }
    for model_id in args.models:
        rows = []
        for image in args.images:
            points = cl.detect_landmarks(image, model=model_id)
            result = ac.compute_cephalometric_angles(
                points,
                landmark_index=cfg["landmark_index"],
                missing_landmark_notes=cfg["missing_landmark_notes"],
                geometry_validation=cfg["geometry_validation"],
                valid_ranges=cfg["valid_ranges"],
            )
            rows.append(
                {
                    "image": image.name,
                    "angles": result["angles"],
                    "quality": result["quality"],
                    "warnings": result["warnings"],
                }
            )
        out["models"][model_id] = rows

    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(out, indent=2), encoding="utf-8")
    print(f"wrote {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
