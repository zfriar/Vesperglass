#!/usr/bin/env python3
"""Image statistics for a capture set (specs/003-look.md LOOK-2..4, 011 ATM-1..4).

Usage: python3 tools/shot_stats.py shots/current [--strict]
Prints per-shot exposure numbers, the stained-glass colour check for every
region in regions.json, and the atmosphere bands for the interior set. With
--strict, exits non-zero if a LOOK target is missed. The ATM bands are printed
as MISS until spec 011 marks them verified; --atm-strict makes them fail too.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

BLOWN_LIMIT = 0.01      # LOOK-2: share of pixels with all channels >= 250
CRUSHED_LIMIT = 0.20    # LOOK-3: share of pixels with luma < 4
GLASS_MIN_HUES = 4      # LOOK-4: hue bins holding >= 5% of saturated glass pixels
ROOT = Path(__file__).resolve().parent.parent
GLASS_CLIP_LIMIT = 0.02
NO_CRUSH_CHECK = {"title"}

# spec 011: the interiors held to the mood board's value structure. The bands
# come from its "Story & atmosphere" panels, slightly widened.
ATMOSPHERE_SHOTS = {"gallery_start", "hub_hall", "hub_loft", "hub_vault", "hub_balcony",
                    "candles", "orrery_chamber"}
UNLIT_BY_CANDLES = {"hub_loft"}
ATM_MAX_SATURATION = 0.55    # ATM-1, median S of mid-tones
ATM_MAX_BLUE_BIAS = 28.0     # ATM-2, median B - R of mid-tones
ATM_MIN_RANGE = 50.0         # ATM-3, p90 - p10 luma
ATM_MAX_P10 = 12.0           # ATM-3
ATM_MIN_WARM = 0.01          # ATM-4, share of warm highlights
# ATM-9, on the probe wall (tests/fixtures/material_probe.gd): 10 x 5 tiles of
# 2.5 m. The bond repeats by design, so only block faces are compared.
PROBE_SHOT = "probe_"            # probe_wall, probe_wall_x, probe_floor
FACE_THRESHOLD = 0.9          # block surface; below it, joints and arrises
REPEAT_MAX = 0.80            # no neighbouring pair of tiles alike beyond this (shader off: 1.00)
REPEAT_P90 = 0.75            # (shader off: 0.99)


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


def world_area(rgb: np.ndarray) -> np.ndarray:
    """The world in a hub shot: without the HUD panel (left 36%) or the hands (bottom third)."""
    h, w, _ = rgb.shape
    return rgb[: int(h * 0.66), int(w * 0.36):]


def atmosphere(rgb: np.ndarray) -> dict:
    """Value structure of an image, comparable with the mood board (spec 011)."""
    luma = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    hsv = np.asarray(Image.fromarray(rgb.astype(np.uint8)).convert("HSV"), dtype=np.float32) / 255.0
    hue, sat, val = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    mid = (luma > 10) & (luma < 120)
    if not mid.any():
        mid = np.ones_like(luma, dtype=bool)
    warm = ((hue < 0.14) | (hue > 0.95)) & (sat > 0.35) & (val > 0.45)
    return {
        "sat": float(np.median(sat[mid])),
        "blue_bias": float(np.median(rgb[..., 2][mid]) - np.median(rgb[..., 0][mid])),
        "p10": float(np.percentile(luma, 10)),
        "p90": float(np.percentile(luma, 90)),
        "warm": float(warm.mean()),
    }


def atmosphere_failures(name: str, a: dict) -> list[str]:
    found = []
    if a["sat"] > ATM_MAX_SATURATION:
        found.append(f"ATM-1 {name}: mid-tone saturation {a['sat']:.2f} > {ATM_MAX_SATURATION}")
    if a["blue_bias"] > ATM_MAX_BLUE_BIAS:
        found.append(f"ATM-2 {name}: blue minus red {a['blue_bias']:.0f} > {ATM_MAX_BLUE_BIAS:.0f}")
    if a["p90"] - a["p10"] < ATM_MIN_RANGE or a["p10"] > ATM_MAX_P10:
        found.append(f"ATM-3 {name}: p10 {a['p10']:.0f}, p90 {a['p90']:.0f} (want range >= {ATM_MIN_RANGE:.0f}, p10 <= {ATM_MAX_P10:.0f})")
    if name not in UNLIT_BY_CANDLES and a["warm"] < ATM_MIN_WARM:
        found.append(f"ATM-4 {name}: warm highlights {a['warm']*100:.1f}% < {ATM_MIN_WARM*100:.0f}%")
    return found


def gaussian(image: np.ndarray, sigma: float) -> np.ndarray:
    """Separable Gaussian blur of a 2D float image (edges clamped)."""
    radius = max(1, int(round(sigma * 3)))
    x = np.arange(-radius, radius + 1, dtype=np.float32)
    kernel = np.exp(-0.5 * (x / sigma) ** 2)
    kernel /= kernel.sum()
    padded = np.pad(image, radius, mode="edge")
    rows = sum(kernel[i] * padded[:, i:i + image.shape[1]] for i in range(len(kernel)))
    return sum(kernel[i] * rows[i:i + image.shape[0]] for i in range(len(kernel)))


def face_mask(tile_px: int, mirrored: bool = False) -> np.ndarray:
    """Where the saltstone tile is block surface, at `tile_px` per tile.

    From the ID map's face channel: cracks (inside faces) stay in; the bond,
    which repeats by design, is left out: joints and the arris band around
    each block (face < FACE_THRESHOLD, about 30% of the tile). `mirrored`: the x-facing probe sees the tile flipped.
    """
    ids = Image.open(ROOT / "assets" / "textures" / "saltstone_ids.png").convert("RGB")
    face = np.asarray(ids.resize((tile_px, tile_px), Image.BILINEAR), dtype=np.float32)[..., 2] / 255.0
    surface = face > FACE_THRESHOLD
    return surface[:, ::-1] if mirrored else surface


def tile_repeat(rgb: np.ndarray, across: int = 10, down: int = 5, mask: np.ndarray | None = None) -> dict:
    """How alike neighbouring tiles' block faces are on a probe (spec 011 ATM-9).

    Tiles are counted from the bottom-left (a tile corner). Each tile is
    high-passed first (minus a blur of 1/32 of a tile), so a per-block tone
    offset cannot hide detail that repeats pixel for pixel: the cracks, crust
    and speckle the eye finds. The bond repeats by design and is masked out:
    by `mask` (block faces) or, without one, the brighter 60% of the mean tile.
    """
    luma = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    height, width = luma.shape
    t = width // across
    detail = luma - gaussian(luma, t / 32.0)
    tiles = np.array([[detail[height - (r + 1) * t:height - r * t, k * t:(k + 1) * t]
                       for k in range(across)] for r in range(down)])
    if mask is None:
        mean = np.array([[luma[height - (r + 1) * t:height - r * t, k * t:(k + 1) * t]
                          for k in range(across)] for r in range(down)]).mean(axis=(0, 1))
        mask = mean > np.percentile(mean, 40)

    def corr(a, b):
        a, b = a[mask], b[mask]
        if a.std() < 1e-6 or b.std() < 1e-6:
            return 1.0          # flat tiles are as alike as tiles get
        return float(np.corrcoef(a, b)[0, 1])

    pairs = [corr(tiles[r, k], tiles[r, k + 1]) for r in range(down) for k in range(across - 1)]
    pairs += [corr(tiles[r, k], tiles[r + 1, k]) for r in range(down - 1) for k in range(across)]
    pairs = np.array(pairs)
    return {"mean": float(pairs.mean()), "p90": float(np.percentile(pairs, 90)), "max": float(pairs.max())}


def main() -> int:
    folder = Path(next((a for a in sys.argv[1:] if not a.startswith("--")), "shots/current"))
    strict = "--strict" in sys.argv
    atm_strict = "--atm-strict" in sys.argv
    misses = []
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
        if path.stem.split("@")[0].startswith(PROBE_SHOT):
            r = tile_repeat(rgb, mask=face_mask(rgb.shape[1] // 10, mirrored=path.stem.startswith("probe_wall_x")))
            print(f"  repeat faces mean={r['mean']:.2f} p90={r['p90']:.2f} max={r['max']:.2f}")
            if r["max"] > REPEAT_MAX or r["p90"] > REPEAT_P90:
                failures.append(f"ATM-9 {path.name}: neighbouring tiles alike, p90 {r['p90']:.2f} "
                                f"max {r['max']:.2f} (want <= {REPEAT_P90}, {REPEAT_MAX})")
        if path.stem in ATMOSPHERE_SHOTS:
            a = atmosphere(world_area(rgb))
            print(f"  atmosphere sat={a['sat']:.2f} blue-red={a['blue_bias']:.0f} p10={a['p10']:.0f} "
                  f"p90={a['p90']:.0f} warm={a['warm']*100:.1f}%")
            misses += atmosphere_failures(path.stem, a)
        for name, rect in regions.get(path.name, {}).items():
            x, y, w, h = (int(v) for v in rect)
            g = glass(rgb[y:y + h, x:x + w])
            print(f"  glass {name:26} hues={g['hues']} jewel={g['jewel_share']*100:5.1f}% "
                  f"sat={g['mean_sat']:.2f} clipped={g['clipped']*100:.2f}%")
            if g["hues"] < GLASS_MIN_HUES or g["clipped"] >= GLASS_CLIP_LIMIT:
                failures.append(f"LOOK-4 {path.name}/{name}: hues={g['hues']} clipped={g['clipped']*100:.2f}%")
    for miss in misses:
        print("MISS", miss)
    for failure in failures:
        print("FAIL", failure)
    if atm_strict:
        failures += misses
    return 1 if (strict or atm_strict) and failures else 0


if __name__ == "__main__":
    sys.exit(main())
