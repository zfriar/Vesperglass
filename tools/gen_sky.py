"""Bake Vesperglass's moonlit storm sky.

The panorama uses the mapping that main.gd's sky shader also uses:
    u = atan2(dir.x, -dir.z) / TAU + 0.5
    v = acos(dir.y) / PI            (0 = zenith, 0.5 = horizon, 1 = nadir)
and the moon sits at MOON_AZIMUTH_DEG / MOON_ELEVATION_DEG, which main.gd also
uses to aim the DirectionalLight3D, so the light, shadows and sky agree.

Output: assets/sky/vesperglass_sky.png  (+ a perspective preview in tools/preview/)
"""
from __future__ import annotations

import math
import sys

import numpy as np
from PIL import Image

from art_common import ROOT, blur, hex_rgb, lerp_color, save_rgb, smoothstep, spectral_noise

MOON_AZIMUTH_DEG = 130.0     # u = 0.5 + az/360 -> to the right of +X, toward +Z
MOON_ELEVATION_DEG = 34.0

ZENITH = hex_rgb("#070d16")
MID = hex_rgb("#122233")
HORIZON = hex_rgb("#26424f")      # fog colour in main.gd matches this family
WATER_FAR = hex_rgb("#0c1a24")


def direction_grid(width: int, height: int):
    u = (np.arange(width) + 0.5) / width
    v = (np.arange(height) + 0.5) / height
    az = (u - 0.5) * 2.0 * math.pi
    polar = v * math.pi
    az_g, polar_g = np.meshgrid(az, polar)
    x = np.sin(polar_g) * np.sin(az_g)
    y = np.cos(polar_g)
    z = -np.sin(polar_g) * np.cos(az_g)
    return np.dstack([x, y, z]), u, v


def moon_direction() -> np.ndarray:
    az = math.radians(MOON_AZIMUTH_DEG)
    el = math.radians(MOON_ELEVATION_DEG)
    return np.array([math.sin(az) * math.cos(el), math.sin(el), -math.cos(az) * math.cos(el)])


def make_stars(width: int, height: int, count: int, seed: int) -> np.ndarray:
    """Splat stars on the sphere with equirect-aware elliptical kernels."""
    rng = np.random.default_rng(seed)
    field = np.zeros((height, width))
    # uniform on sphere
    zs = rng.uniform(-1.0, 1.0, count)
    azs = rng.uniform(-math.pi, math.pi, count)
    polar = np.arccos(zs)
    us = (azs / (2.0 * math.pi) + 0.5) * width
    vs = polar / math.pi * height
    mags = rng.power(0.35, count)            # many faint, a few bright
    mags = 0.18 + 0.82 * mags ** 2.2
    for u0, v0, polar0, m in zip(us, vs, polar, mags):
        sin_p = max(math.sin(polar0), 0.08)
        sig_v = 0.55 + 0.5 * m
        sig_u = sig_v / sin_p
        ru = int(min(width // 2, math.ceil(sig_u * 3.0)))
        rv = int(math.ceil(sig_v * 3.0))
        iu = int(round(u0))
        iv = int(round(v0))
        for dv in range(-rv, rv + 1):
            vy = iv + dv
            if vy < 0 or vy >= height:
                continue
            for du in range(-ru, ru + 1):
                ux = (iu + du) % width
                w = math.exp(-0.5 * (((u0 - (iu + du)) / sig_u) ** 2 + ((v0 - vy) / sig_v) ** 2))
                field[vy, ux] += m * w
    return np.clip(field, 0.0, 1.0)


def bake(width: int = 4096, height: int = 2048, seed: int = 5) -> np.ndarray:
    dirs, u, v = direction_grid(width, height)
    y = dirs[..., 1]
    moon = moon_direction()
    cos_ang = np.clip(dirs @ moon, -1.0, 1.0)
    ang = np.degrees(np.arccos(cos_ang))

    # --- base gradient ------------------------------------------------------
    elev = np.clip(y, -1.0, 1.0)
    up_t = np.clip(elev, 0.0, 1.0)
    base = lerp_color(HORIZON, MID, smoothstep(0.0, 0.35, up_t))
    base = lerp_color(base, ZENITH, smoothstep(0.25, 0.95, up_t))
    # Slightly lifted, moon-side sky
    base = base + np.array([0.020, 0.040, 0.060]) * np.exp(-ang / 38.0)[..., None]

    # --- clouds -------------------------------------------------------------
    stretch = (2.6, 1.0)
    big = spectral_noise(width, height, 2.6, seed, stretch=stretch)
    mid = spectral_noise(width, height, 2.0, seed + 1, stretch=stretch)
    fine = spectral_noise(width, height, 1.5, seed + 2, stretch=stretch)
    def zscore(a):
        return (a - a.mean()) / a.std()

    raw = zscore(0.55 * zscore(big) + 0.30 * zscore(mid) + 0.15 * zscore(fine))
    # More cover near the horizon (lower threshold), broken up high
    low_sky = 1.0 - smoothstep(0.0, 0.8, up_t)
    cover_z = -0.40 - 0.55 * low_sky
    density = smoothstep(cover_z - 0.55, cover_z + 0.95, raw)
    density *= smoothstep(-0.10, 0.06, elev)             # clouds thin away to the sea
    density *= 1.0 - 0.60 * smoothstep(0.80, 1.0, up_t)  # clearer zenith
    # A broken clearing around the moon, so its halo and the cloud edges glow
    ang_pre = np.degrees(np.arccos(cos_ang))
    density *= 1.0 - 0.90 * np.exp(-(ang_pre / 9.0) ** 2)

    # Side-lighting: sample density shifted toward the moon (in uv space)
    moon_u = 0.5 + MOON_AZIMUTH_DEG / 360.0
    moon_v = (90.0 - MOON_ELEVATION_DEG) / 180.0
    du = (moon_u - u[None, :] + 0.5) % 1.0 - 0.5
    dv = moon_v - v[:, None]
    norm = np.sqrt(du * du * 4.0 + dv * dv) + 1e-6      # u spans 360 deg, v spans 180
    shift_px = 13.0
    sx = (du / norm * 2.0 * shift_px).astype(np.float64)
    sy = (dv / norm * shift_px).astype(np.float64)
    iy = np.clip((np.arange(height)[:, None] + sy).astype(np.int32), 0, height - 1)
    ix = ((np.arange(width)[None, :] + sx).astype(np.int32)) % width
    shifted = density[iy, ix]
    rim = np.clip((density - shifted) * 5.0, 0.0, 1.0)
    rim = blur(rim, 1.2)

    moon_prox = np.exp(-ang / 30.0) * 0.85 + np.exp(-ang / 9.0) * 0.5
    cloud_dark = np.array([0.060, 0.085, 0.115])
    cloud_lit = np.array([0.46, 0.60, 0.72])
    cloud_col = np.broadcast_to(cloud_dark, base.shape).copy()
    # body lighting scales with moon proximity, plus crisp rim light on the moon-facing edges
    cloud_col = cloud_col * (0.55 + 0.95 * fine)[..., None]
    cloud_col = cloud_col + np.array([0.12, 0.16, 0.20]) * (moon_prox * (0.5 + 0.8 * fine))[..., None]
    cloud_col = lerp_color(cloud_col, cloud_lit, np.clip(rim * (0.20 + 1.1 * moon_prox), 0.0, 1.0))
    # Subtle dusk undertone on the underside near the horizon
    cloud_col = cloud_col + np.array([0.030, 0.022, 0.018]) * (1.0 - smoothstep(0.0, 0.25, up_t))[..., None]

    col = lerp_color(base, cloud_col, density * 0.93)

    # --- stars (hidden by clouds, fade near the horizon) --------------------
    stars = make_stars(width, height, 5200, seed + 10)
    star_vis = (1.0 - density) ** 2 * smoothstep(0.02, 0.30, up_t)
    star_col = np.array([0.80, 0.86, 0.95])
    col = col + star_col * (stars * star_vis * 0.85)[..., None]

    # --- moon + halo --------------------------------------------------------
    moon_radius = 2.0
    disc = 1.0 - smoothstep(moon_radius - 0.12, moon_radius + 0.10, ang)
    crater = spectral_noise(width, height, 2.2, seed + 20)
    moon_col = np.array([0.98, 0.97, 0.90]) * (0.90 + 0.14 * crater)[..., None]
    halo = (0.50 * np.exp(-np.maximum(ang - moon_radius, 0.0) / 3.2)
            + 0.22 * np.exp(-ang / 16.0)
            + 0.07 * np.exp(-ang / 55.0))
    halo_col = np.array([0.52, 0.66, 0.80])
    # clouds diffuse the halo, clear sky shows less of it
    halo_gain = 0.55 + 0.9 * density
    col = col + halo_col * (halo * halo_gain * 0.50)[..., None]
    col = lerp_color(col, moon_col, disc * 1.0)

    # --- below the horizon: far water, matched to the fog ------------------
    below = smoothstep(0.0, 0.12, -elev)
    water = lerp_color(HORIZON * 0.78, WATER_FAR, smoothstep(0.0, 0.55, -elev))
    # moon glitter path on the water far-field
    glitter = np.exp(-(np.abs(du) * 360.0) / 7.0) * smoothstep(0.0, 0.25, -elev) * (1.0 - smoothstep(0.0, 0.5, -elev))
    water = water + np.array([0.10, 0.14, 0.17]) * glitter[..., None] * 0.5
    col = lerp_color(col, water, below)

    # --- finish: soft grade + dither ---------------------------------------
    rng = np.random.default_rng(seed + 99)
    col = col + (rng.random(col.shape) - 0.5) / 255.0 * 1.2
    return np.clip(col, 0.0, 1.0)


def perspective_preview(sky: np.ndarray, yaw_deg: float, pitch_deg: float,
                        fov_deg: float = 78.0, size=(1280, 720)) -> np.ndarray:
    h, w, _ = sky.shape
    width, height = size
    aspect = width / height
    tan_v = math.tan(math.radians(fov_deg) / 2.0)
    xs = (np.arange(width) + 0.5) / width * 2.0 - 1.0
    ys = 1.0 - (np.arange(height) + 0.5) / height * 2.0
    px, py = np.meshgrid(xs * tan_v * aspect, ys * tan_v)
    d = np.dstack([px, py, -np.ones_like(px)])         # camera looks down -Z
    d /= np.linalg.norm(d, axis=2, keepdims=True)
    pitch = math.radians(pitch_deg)
    yaw = math.radians(yaw_deg)
    # pitch about X, then yaw about Y (Godot: yaw rotates the look direction)
    cp, sp = math.cos(pitch), math.sin(pitch)
    d = np.dstack([d[..., 0], d[..., 1] * cp - d[..., 2] * sp, d[..., 1] * sp + d[..., 2] * cp])
    cy, sy = math.cos(yaw), math.sin(yaw)
    d = np.dstack([d[..., 0] * cy + d[..., 2] * sy, d[..., 1], -d[..., 0] * sy + d[..., 2] * cy])
    az = np.arctan2(d[..., 0], -d[..., 2])
    polar = np.arccos(np.clip(d[..., 1], -1.0, 1.0))
    uu = ((az / (2.0 * math.pi) + 0.5) * w).astype(np.int32) % w
    vv = np.clip((polar / math.pi * h).astype(np.int32), 0, h - 1)
    return sky[vv, uu]


def main() -> None:
    sky = bake()
    path = save_rgb(sky, "assets", "sky", "vesperglass_sky.png")
    print("wrote", path, f"{path.stat().st_size / 1e6:.1f} MB")
    preview_dir = ROOT / "tools" / "preview"
    preview_dir.mkdir(exist_ok=True)
    # Camera starts at yaw -PI/2 in game (looking +X); preview a few headings.
    views = {
        "sky_forward_up": perspective_preview(sky, yaw_deg=-90.0, pitch_deg=22.0),
        "sky_toward_moon": perspective_preview(sky, yaw_deg=-90.0 - 40.0, pitch_deg=26.0),
        "sky_horizon": perspective_preview(sky, yaw_deg=-90.0, pitch_deg=4.0),
    }
    for name, arr in views.items():
        Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8)).save(preview_dir / f"{name}.png")
    print("previews written to", preview_dir)


if __name__ == "__main__":
    main()
