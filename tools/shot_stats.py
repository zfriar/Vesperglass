#!/usr/bin/env python3
"""Image statistics for a capture set (specs/003-look.md, LOOK-2..LOOK-4).

Usage: python3 tools/shot_stats.py shots/current [--strict]
Prints per-shot exposure numbers and the stained-glass colour check for every
region in regions.json. With --strict, exits non-zero if a target is missed.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

BLOWN_LIMIT = 0.01      # LOOK-2: share of pixels with all channels >= 250
CRUSHED_LIMIT = 0.20    # LOOK-3: share of pixels with luma < 4
GLASS_MIN_HUES = 4      # LOOK-4: hue bins holding >= 5% of saturated glass pixels
GLASS_CLIP_LIMIT = 0.02
NO_CRUSH_CHECK = {"title"}


def load(path: Path) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGB"), dtype=np.float32)


def exposure(rgb: np.ndarray) -> dict:
    luma = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    return {
        "mean": float(luma.mean()),
        "p99": float(np.percentile(luma, 99)),
        "blown": float((rgb.min(axis=2) >= 250).mean()),
        "crushed": float((luma < 4).mean()),
    }


def glass(rgb: np.ndarray) -> dict:
    hsv = np.asarray(Image.fromarray(rgb.astype(np.uint8)).convert("HSV"), dtype=np.float32) / 255.0
    hue, sat, val = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    jewel = (sat > 0.35) & (val > 0.2)
    bins = np.histogram(hue[jewel], bins=12, range=(0.0, 1.0))[0]
    shares = bins / max(int(jewel.sum()), 1)
    return {
        "jewel_share": float(jewel.mean()),
        "hues": int((shares >= 0.05).sum()),
        "mean_sat": float(sat[val > 0.2].mean()) if (val > 0.2).any() else 0.0,
        "clipped": float((rgb.max(axis=2) >= 250).mean()),
    }


def main() -> int:
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "shots/current")
    strict = "--strict" in sys.argv
    regions = json.loads((folder / "regions.json").read_text()) if (folder / "regions.json").exists() else {}
    failures = []
    print(f"{'shot':34} {'mean':>6} {'p99':>6} {'blown%':>7} {'crush%':>7}")
    for path in sorted(folder.glob("*.png")):
        rgb = load(path)
        e = exposure(rgb)
        print(f"{path.name:34} {e['mean']:6.1f} {e['p99']:6.1f} {e['blown']*100:7.2f} {e['crushed']*100:7.2f}")
        if e["blown"] >= BLOWN_LIMIT:
            failures.append(f"LOOK-2 {path.name}: {e['blown']*100:.2f}% blown")
        if path.stem.split("@")[0] not in NO_CRUSH_CHECK and e["crushed"] >= CRUSHED_LIMIT:
            failures.append(f"LOOK-3 {path.name}: {e['crushed']*100:.2f}% crushed")
        for name, rect in regions.get(path.name, {}).items():
            x, y, w, h = (int(v) for v in rect)
            g = glass(rgb[y:y + h, x:x + w])
            print(f"  glass {name:26} hues={g['hues']} jewel={g['jewel_share']*100:5.1f}% "
                  f"sat={g['mean_sat']:.2f} clipped={g['clipped']*100:.2f}%")
            if g["hues"] < GLASS_MIN_HUES or g["clipped"] >= GLASS_CLIP_LIMIT:
                failures.append(f"LOOK-4 {path.name}/{name}: hues={g['hues']} clipped={g['clipped']*100:.2f}%")
    for failure in failures:
        print("FAIL", failure)
    return 1 if strict and failures else 0


if __name__ == "__main__":
    sys.exit(main())
