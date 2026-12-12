"""Shared helpers for Vesperglass's procedural art pipeline.

Everything here is original, deterministic (seeded) and tileable where it
matters, so the generated PBR sets repeat cleanly under Godot's triplanar
mapping.  Requires: numpy, scipy, pillow.
"""
from __future__ import annotations

import os
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent

# Palette from ART_DIRECTION.md (sRGB 0-1)
def hex_rgb(value: str) -> np.ndarray:
    value = value.lstrip("#")
    return np.array([int(value[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float64) / 255.0


SHADOW = hex_rgb("#111c29")
STONE = hex_rgb("#253544")
BRASS = hex_rgb("#bd9b68")
GLASS = hex_rgb("#317b82")
OXBLOOD = hex_rgb("#a44d62")
LANTERN = hex_rgb("#d9c99f")


def out_path(*parts: str) -> Path:
    path = ROOT.joinpath(*parts)
    path.parent.mkdir(parents=True, exist_ok=True)
    return path


def save_rgb(array: np.ndarray, *parts: str) -> Path:
    path = out_path(*parts)
    data = np.clip(array, 0.0, 1.0)
    Image.fromarray((data * 255.0 + 0.5).astype(np.uint8), "RGB").save(path, optimize=True)
    return path


def save_rgba(array: np.ndarray, *parts: str) -> Path:
    path = out_path(*parts)
    data = np.clip(array, 0.0, 1.0)
    Image.fromarray((data * 255.0 + 0.5).astype(np.uint8), "RGBA").save(path, optimize=True)
    return path


def save_gray(array: np.ndarray, *parts: str) -> Path:
    """Save a single channel as an RGB grayscale PNG (Godot reads the red channel)."""
    data = np.clip(array, 0.0, 1.0)
    return save_rgb(np.dstack([data, data, data]), *parts)


# --------------------------------------------------------------------------
# Noise
# --------------------------------------------------------------------------
def spectral_noise(width: int, height: int, beta: float, seed: int,
                   stretch: tuple[float, float] = (1.0, 1.0)) -> np.ndarray:
    """Perfectly tileable 1/f^beta noise, normalised to 0..1.

    `stretch` scales the frequency axes (x, y). A value < 1 on one axis lets
    more of that axis's high frequencies through, so features grow *shorter*
    along it and long along the other: (0.15, 1.0) gives vertical streaks.
    """
    rng = np.random.default_rng(seed)
    fy = np.fft.fftfreq(height)[:, None] * stretch[1]
    fx = np.fft.fftfreq(width)[None, :] * stretch[0]
    radius2 = fx * fx + fy * fy
    radius2[0, 0] = 1.0
    amplitude = radius2 ** (-beta / 2.0)
    amplitude[0, 0] = 0.0
    phase = np.exp(2j * np.pi * rng.random((height, width)))
    field = np.fft.ifft2(amplitude * phase).real
    field -= field.min()
    field /= max(field.max(), 1e-9)
    return field


def smoothstep(edge0, edge1, x):
    t = np.clip((x - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def blur(field: np.ndarray, sigma: float) -> np.ndarray:
    return ndimage.gaussian_filter(field, sigma=sigma, mode="wrap")


def normal_from_height(height: np.ndarray, strength: float) -> np.ndarray:
    """OpenGL-style (Y+ up) tangent-space normal map from a tileable height field."""
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5
    nx = -dx * strength
    ny = dy * strength  # image rows grow downward; OpenGL green is +up
    nz = np.ones_like(nx)
    length = np.sqrt(nx * nx + ny * ny + nz * nz)
    normal = np.dstack([nx / length, ny / length, nz / length])
    return normal * 0.5 + 0.5


def voronoi_cells(size: int, count: int, seed: int) -> tuple[np.ndarray, np.ndarray]:
    """Tileable Voronoi: returns (distance to nearest point, distance gap F2-F1)."""
    rng = np.random.default_rng(seed)
    points = rng.random((count, 2)) * size
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float64)
    best = np.full((size, size), 1e9)
    second = np.full((size, size), 1e9)
    for px, py in points:
        dx = np.abs(xs - px)
        dy = np.abs(ys - py)
        dx = np.minimum(dx, size - dx)
        dy = np.minimum(dy, size - dy)
        dist = np.sqrt(dx * dx + dy * dy)
        second = np.where(dist < best, best, np.minimum(second, dist))
        best = np.minimum(best, dist)
    return best, second - best


def nearest_point_distance(size: int, count: int, seed: int) -> np.ndarray:
    """Tileable Voronoi F1 (distance to the nearest point) by a periodic k-d
    tree: one query, not one pass per point, for dense grains."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(seed)
    points = rng.random((count, 2)) * size
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float64)
    pixels = np.column_stack([xs.ravel(), ys.ravel()])
    tree = cKDTree(np.mod(points, size), boxsize=size)
    distance, _ = tree.query(pixels)
    return distance.reshape(size, size)


def tesserae(size: int, cell: int, seed: int, jitter: float = 0.3,
             periodic: bool = True) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Hand-laid tesserae: one stone per grid cell, its centre moved up to
    `jitter` of a cell, and each pixel given to the nearest centre. Returns
    (centres as (count, 2) x/y pixels, the owner index of each pixel, and the
    gap F2-F1 to the second-nearest centre, which is small along the grout).
    With `periodic`, the stones wrap at the edges, so the tile repeats."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(seed)
    cells = size // cell
    gy, gx = np.mgrid[0:cells, 0:cells].astype(np.float64)
    centres = np.column_stack([
        ((gx + 0.5 + jitter * (rng.random(gx.shape) * 2.0 - 1.0)) * cell).ravel(),
        ((gy + 0.5 + jitter * (rng.random(gy.shape) * 2.0 - 1.0)) * cell).ravel(),
    ])
    if periodic:
        centres = np.mod(centres, size)
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float64)
    pixels = np.column_stack([xs.ravel(), ys.ravel()])
    tree = cKDTree(centres, boxsize=size if periodic else None)
    distance, index = tree.query(pixels, k=2)
    owner = index[:, 0].reshape(size, size)
    gap = (distance[:, 1] - distance[:, 0]).reshape(size, size)
    return centres, owner, gap


def lerp_color(a: np.ndarray, b: np.ndarray, t: np.ndarray) -> np.ndarray:
    t = np.asarray(t)[..., None]
    return a * (1.0 - t) + b * t
