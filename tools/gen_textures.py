"""Generate Vesperglass's tileable PBR texture sets.

Outputs (assets/textures/):
  saltstone_{albedo,normal,rough}.png      black saltstone ashlar, salt crust, worn edges
  saltstone_macro.png                      12.5 m grime and salt layer that breaks the repeat
  keep_mosaic_{albedo,normal,rough}.png    Fourfold Rose tesserae floor, hand-laid stones
  keep_compass_{albedo,normal,rough}.png   the Chart Hall's compass-rose medallion
  vault_enamel_{albedo,normal,rough,metal}.png  oxblood enamel panels in brass frames
  brass_{albedo,normal,rough}.png          hammered, patinated brass
  leather_{albedo,normal,rough}.png        worn glove leather: pebbled grain, creases, scuffs
  tide_normal.png                          choppy black-tide normal map
  cobweb.png                               a corner web on a triangle sheet (RGBA)
"""
from __future__ import annotations

import numpy as np

from art_common import (
    BRASS, GLASS, OXBLOOD, SHADOW, STONE, blur, hex_rgb, lerp_color,
    nearest_point_distance, normal_from_height, save_gray, save_rgb, save_rgba, smoothstep,
    spectral_noise, tesserae, voronoi_cells,
)


# --------------------------------------------------------------------------
# Saltstone
# --------------------------------------------------------------------------
# The tile covers 2.5 m of wall (uv scale 0.4). ATM-5: courses 0.3-0.5 m high,
# at least 24 blocks per tile, a mid-dark slate albedo with a narrow per-block
# spread (a wide spread reads as a checkerboard from across a room). The albedo
# is physically plausible slate (about 0.1 linear); the mood board's #253544 is
# how it looks by moonlight, not its albedo.
# A stone "cut": how one 2.5 m tile of a stone kit is laid (ATM-5, 8, 11). The
# walls are coursed ashlar; the floors are larger, flatter flags, worn hollow
# where feet go. Both bake an ID map, so the stone shader varies every block.
SALTSTONE = {
    "name": "saltstone", "seed": 11,
    "rows": 6, "course": (0.3, 0.5),        # metres, of the 2.5 m tile
    "blocks": (4, 5, 6),
    "dark": np.array([0.240, 0.255, 0.270]), "light": np.array([0.540, 0.560, 0.580]),
    "spread": (0.42, 0.08),                  # base + spread * U(0, 1); the shader varies the rest (ATM-9)
    "joint": (2.5, 6.5),                     # px: fine joints, ashlar not tile
    "proud": (0.75, 0.30),                   # base + spread * U(0, 1) of the face above the bed
    "dish": 0.0, "polish": 0.0, "crust": 0.30,
    "worn": (8.0, 22.0),                     # px: arris rounding, crisp + per-block extra
    "chip": 14.0, "joint_loss": 0.0,         # px of edge chipping; px of joint opening by noise
    "ao": 52.0,                              # px: how far the joint's shadow reaches onto the face
    "arris_polish": 0.14,                    # hands and weather polish a wall's edges
}
FLAGSTONE = {
    "name": "flagstone", "seed": 41,
    "rows": 4, "course": (0.45, 0.8),
    "blocks": (3, 4),
    "dark": np.array([0.200, 0.205, 0.212]), "light": np.array([0.470, 0.478, 0.488]),
    "spread": (0.40, 0.10),
    "joint": (4.0, 10.0),                    # wider, gritty floor joints
    "proud": (0.40, 0.12),                   # laid flat, worn level
    "dish": 0.22, "polish": 0.18, "crust": 0.12,
    "worn": (3.0, 7.0),                      # crisp, broken edges, not pillowed
    "chip": 26.0, "joint_loss": 7.0,         # broken corners; joints open where the mortar went
    "ao": 14.0,                              # laid flat: only a narrow lip of shadow
    "arris_polish": 0.03,                    # a floor's edges chip and gather grit instead
}
SALTSTONE_ROWS = SALTSTONE["rows"]


def saltstone_maps(n: int = 1024, seed: int = 11, cut: dict = SALTSTONE) -> dict:
    """Albedo, height and roughness of one stone tile, and its block layout."""
    rng = np.random.default_rng(seed)
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float64)

    # Hand-cut look: warp the block lattice with low-frequency noise
    warp_x = (spectral_noise(n, n, 2.4, seed + 20) - 0.5) * 26.0
    warp_y = (spectral_noise(n, n, 2.4, seed + 21) - 0.5) * 20.0
    xw = (xs + warp_x) % n
    yw = (ys + warp_y) % n

    # Courses of varying height (ATM-8): real ashlar is cut to the bed it came from.
    rows = cut["rows"]
    low, high = cut["course"]
    while True:   # ATM-5: every course within the cut's bounds, of the 2.5 m tile
        shares = rng.dirichlet([14.0] * rows)
        if shares.min() * 2.5 >= low and shares.max() * 2.5 <= high:
            break
    row_edges = np.concatenate([[0.0], np.cumsum(shares)]) * n
    row_edges[-1] = n
    row_idx = np.clip(np.searchsorted(row_edges, yw, side="right") - 1, 0, rows - 1)
    row_top = row_edges[row_idx]
    row_hpx = row_edges[row_idx + 1] - row_top
    row_h = n / rows
    block_id = np.zeros((n, n), dtype=np.int32)
    dist_x = np.zeros((n, n))
    dist_y = np.minimum(yw - row_top, row_top + row_hpx - yw)
    local_u = np.zeros((n, n))                       # -0.5..0.5 across each block
    local_v = (yw - row_top) / row_hpx - 0.5         # -0.5..0.5 down each course
    # ATM-9: each pixel also records its block's centre (0..1 of the tile), so
    # the stone shader can tell every block apart, in every copy of the tile.
    centre_u = np.zeros((n, n))
    centre_v = (row_top + row_hpx * 0.5) / n
    block_params = []
    next_id = 0
    for r in range(rows):
        count = int(rng.choice(cut["blocks"]))
        while True:   # no block wider than 0.45 of the tile (the shader needs < 0.5)
            widths = rng.dirichlet([7.0] * count) * n
            if widths.max() <= 0.45 * n:
                break
        edges = np.concatenate([[0.0], np.cumsum(widths)])
        edges[-1] = n
        offset = rng.random() * n
        mask = row_idx == r
        row_xs = (xw - offset) % n
        idx = np.clip(np.searchsorted(edges, row_xs, side="right") - 1, 0, count - 1)
        start = edges[idx]
        end = edges[idx + 1]
        dist_x = np.where(mask, np.minimum(row_xs - start, end - row_xs), dist_x)
        local_u = np.where(mask, (row_xs - start) / np.maximum(end - start, 1.0) - 0.5, local_u)
        centre_u = np.where(mask, (((start + end) * 0.5 + offset) / n) % 1.0, centre_u)
        block_id = np.where(mask, idx + next_id, block_id)
        for _ in range(count):
            block_params.append((
                rng.uniform(0.0, 1.0),          # brightness
                rng.uniform(-1.0, 1.0),         # warm/cool bias
                rng.uniform(0.0, 1.0),          # crust bias
                rng.uniform(0.0, 1.0),          # roughness of the dressed face
                rng.uniform(0.0, 1.0),          # how proud of the wall it sits
                rng.uniform(-1.0, 1.0),         # tilt across
                rng.uniform(-1.0, 1.0),         # tilt down
            ))
        next_id += count

    params = np.array(block_params)
    bright = params[block_id, 0]
    warm = params[block_id, 1]
    crust_bias = params[block_id, 2]
    face = params[block_id, 3]
    proud = params[block_id, 4]
    tilt = params[block_id, 5] * local_u + params[block_id, 6] * local_v
    edge = np.minimum(dist_x, dist_y)

    chip = spectral_noise(n, n, 1.6, seed + 8)
    edge = edge + (chip - 0.5) * cut["chip"]          # chipped, uneven arrises

    grain = spectral_noise(n, n, 0.7, seed + 1)
    mottle = spectral_noise(n, n, 2.6, seed + 2)
    fine = spectral_noise(n, n, 1.3, seed + 3)
    mid = spectral_noise(n, n, 1.9, seed + 9)
    crust_noise = spectral_noise(n, n, 2.0, seed + 4, stretch=(1.0, 0.35))
    stain_noise = spectral_noise(n, n, 2.8, seed + 5)
    rng2 = np.random.default_rng(seed + 12)
    speckle = rng2.random((n, n))
    speckle = blur(speckle, 0.7)
    speckle = (speckle - speckle.mean()) / speckle.std()

    base = lerp_color(cut["dark"], cut["light"], cut["spread"][0] + cut["spread"][1] * bright)
    # ATM-9: the tile bakes the bond, not the surface. Anything baked here
    # repeats every 2.5 m pixel for pixel, so grain, speckle, pits and cracks
    # live in saltstone_face.png, which the shader lays per block at its own
    # offset and turn. Only a faint, broad mottle stays.
    detail = 0.90 + 0.10 * mottle
    base = base * detail[..., None]

    warm_tint = np.array([0.62, 0.46, 0.38])
    # Stains follow the noise, not the block: a stained block is a landmark the
    # eye uses to find the 2.5 m repeat (ATM-5).
    warm_mask = smoothstep(0.62, 0.92, stain_noise) * 0.05
    base = lerp_color(base, warm_tint, warm_mask)

    # Salt crust: pale mineral bloom, heaviest toward the foot of each course
    foot = 1.0 - np.clip((dist_y / row_hpx) * 2.0, 0.0, 1.0)
    crust = smoothstep(0.56 - 0.10 * crust_bias, 0.80, crust_noise) * (0.30 + 0.70 * foot)
    crust *= smoothstep(3.0, 26.0, edge)
    crust_grain = np.clip(0.55 + 0.55 * speckle, 0.0, 1.0)     # crystalline, not smooth
    crust_color = np.array([0.66, 0.69, 0.68])     # salt: pale, barely cool
    base = lerp_color(base, crust_color, np.clip(crust * crust_grain * cut["crust"], 0.0, 1.0))

    # Pits and cracks live in the face map (ATM-9), not in the tile.

    # Mortar lost in places: the joint opens and deepens along its length.
    loss = smoothstep(0.55, 0.85, spectral_noise(n, n, 2.2, seed + 14)) * cut["joint_loss"]
    joint = 1.0 - smoothstep(cut["joint"][0], cut["joint"][1] + loss, edge)
    ao = 0.50 + 0.50 * smoothstep(0.0, cut["ao"], edge) ** 0.55
    base *= ao[..., None]
    mortar = np.array([0.085, 0.090, 0.095])
    mortar_tex = lerp_color(mortar * 0.7, mortar * 1.6, fine)
    base = lerp_color(base, mortar_tex, joint)
    wear = smoothstep(8.0, 13.0, edge) * (1.0 - smoothstep(13.0, 26.0, edge))
    base = base * (1.0 + 0.30 * wear * (0.4 + fine))[..., None]

    # ATM-8: each block stands proud of a recessed mortar bed, on its own plane.
    # A rounded, chipped arris rises from the joint; then a random proud height
    # and a slight tilt per block, so neighbours never share one flat plane.
    # Arris wear varies per block (crisp 8 px to worn 30 px), chipped by noise.
    worn = cut["worn"][0] + cut["worn"][1] * params[block_id, 2]
    face_mask = smoothstep(1.5, worn, edge + (chip - 0.5) * 8.0) ** 0.7
    height = face_mask * (cut["proud"][0] + cut["proud"][1] * proud + 0.04 * tilt)   # the shader tilts each copy
    # Flags are worn hollow in the middle by feet, and polished there.
    bowl = np.clip(1.0 - (2.0 * local_u) ** 2, 0.0, 1.0) * np.clip(1.0 - (2.0 * local_v) ** 2, 0.0, 1.0)
    height -= cut["dish"] * bowl * face_mask
    height += 0.10 * (mottle - 0.5) + 0.04 * (mid - 0.5)    # broad undulation only
    height *= 1.0 - 0.65 * joint
    height -= 0.18 * joint * (0.7 + 0.6 * fine + 0.06 * loss)  # the mortar bed, raked and gritty

    rough = 0.82 + 0.16 * (grain - 0.5) + 0.10 * (face - 0.5)
    rough = np.where(crust > 0.2, 0.96, rough)
    rough = np.where(wear > 0.3, rough - cut["arris_polish"], rough)
    rough = rough - cut["polish"] * bowl
    rough = np.where(joint > 0.5, 1.0, rough)

    return {"albedo": base, "height": height, "rough": rough, "rows": rows,
            "row_height": row_h, "course_heights": np.diff(row_edges), "blocks": next_id,
            "block_id": block_id, "edge": edge, "proud": params[:, 4],
            "ids": np.dstack([centre_u, centre_v, face_mask])}


def make_stone(cut: dict, n: int = 1024) -> None:
    maps = saltstone_maps(n, cut["seed"], cut)
    name = cut["name"]
    save_rgb(maps["albedo"], "assets", "textures", f"{name}_albedo.png")
    save_rgb(normal_from_height(maps["height"], 20.0), "assets", "textures", f"{name}_normal.png")
    save_gray(maps["rough"], "assets", "textures", f"{name}_rough.png")
    save_rgb(maps["ids"], "assets", "textures", f"{name}_ids.png")


def make_saltstone(n: int = 1024) -> None:
    make_stone(SALTSTONE, n)


def make_flagstone(n: int = 1024) -> None:
    make_stone(FLAGSTONE, n)


# ATM-9: a tileable close-up of a dressed stone face, about 0.8 m across. The
# stone shader samples it per block at a random offset and quarter turn, so no
# two blocks share a face. rgb is a tangent-space normal, alpha the face's tone.
def saltstone_face_map(n: int = 512, seed: int = 31) -> np.ndarray:
    broad = spectral_noise(n, n, 2.2, seed)
    tooling = spectral_noise(n, n, 1.4, seed + 1, stretch=(1.0, 0.55))   # claw-tool marks
    fine = spectral_noise(n, n, 0.8, seed + 2)
    rng = np.random.default_rng(seed + 3)
    grit = blur(rng.random((n, n)), 0.8)
    grit = (grit - grit.mean()) / grit.std()
    pits = smoothstep(1.8, 2.9, -grit)
    crack_noise = spectral_noise(n, n, 2.0, seed + 4)
    cracks = (1.0 - smoothstep(0.0, 0.006, np.abs(crack_noise - 0.5))) * smoothstep(0.35, 0.65, broad)
    salt = smoothstep(1.6, 2.6, grit)                                    # crystalline specks
    height = (0.55 * broad + 0.30 * tooling + 0.25 * fine + 0.05 * grit
              - 0.45 * pits - 0.40 * cracks)
    tone = (0.9 * (broad - 0.5) + 0.35 * (fine - 0.5) + 0.12 * grit
            - 0.30 * pits - 0.45 * cracks + 0.25 * salt)
    tone = 0.5 + tone - tone.mean()          # centred: the shader reads 0.5 as no change
    return np.dstack([normal_from_height(height, 9.0), np.clip(tone, 0.0, 1.0)])


def make_saltstone_face() -> None:
    save_rgba(saltstone_face_map(), "assets", "textures", "saltstone_face.png")


# The macro layer covers 12.5 m (uv2 scale 0.08), five stone tiles, and is
# mixed over them by its alpha: soot and damp darken, salt bloom lightens, in
# vertical runs as water would leave them. It breaks the 2.5 m repeat (ATM-5).
# Damp and soot darken the stone without blackening it: in world space it lands
# wherever it lands, and near-black grime crushed whole walls (LOOK-3).
MACRO_GRIME = np.array([0.150, 0.155, 0.160])
MACRO_SALT = np.array([0.560, 0.585, 0.580])


def saltstone_macro_map(n: int = 512, seed: int = 97) -> np.ndarray:
    """RGBA: rgb is grime or salt, alpha how strongly it covers the stone."""
    broad = spectral_noise(n, n, 1.9, seed)                               # 1-5 m patches
    streaks = spectral_noise(n, n, 1.7, seed + 1, stretch=(0.15, 1.0))    # vertical runs
    patches = spectral_noise(n, n, 2.2, seed + 2)
    # Thresholds by percentile, so coverage is fixed whatever the noise's range:
    # grime over about half the wall at varying strength, salt over about 15%.
    dirt = 0.5 * broad + 0.5 * streaks
    grime = smoothstep(np.percentile(dirt, 25), np.percentile(dirt, 85), dirt)
    bloom = 0.6 * patches + 0.4 * (1.0 - streaks)
    salt = smoothstep(np.percentile(bloom, 85), np.percentile(bloom, 99), bloom) * (1.0 - grime)
    colour = lerp_color(MACRO_GRIME, MACRO_SALT, np.clip(salt / np.maximum(salt + grime, 1e-6), 0, 1))
    alpha = np.clip(0.40 * grime + 0.40 * salt, 0.0, 0.50)
    return np.dstack([colour, alpha])


def make_saltstone_macro(n: int = 512, seed: int = 97) -> None:
    save_rgba(saltstone_macro_map(n, seed), "assets", "textures", "saltstone_macro.png")


# --------------------------------------------------------------------------
# Keep mosaic (Fourfold Rose tesserae)
# --------------------------------------------------------------------------
def rose_pattern(px: np.ndarray, py: np.ndarray, checker: np.ndarray, n: int) -> tuple[np.ndarray, np.ndarray]:
    """The Fourfold Rose tile's design at points (px, py), in pixels from the
    tile's centre: (colour, kind), kind 0 stone, 1 glass, 2 brass."""
    def petal(u, v, length=330.0, start=64.0, half_width=98.0):
        """Leaf pointing along +v (up in tile space)."""
        t = (v - start) / length
        inside = (t > 0.0) & (t < 1.0)
        width = half_width * np.sin(np.pi * np.clip(t, 0.0, 1.0)) ** 0.85
        return inside & (np.abs(u) < width), np.clip(t, 0.0, 1.0)

    # ATM-1: slate, not sky blue; colour is kept for the rose's glass and brass
    slate_a = np.array([0.250, 0.275, 0.300])
    slate_b = np.array([0.305, 0.330, 0.355])
    colour = lerp_color(slate_a, slate_b, checker)
    kind = np.zeros(px.shape, dtype=np.int32)

    diamond = np.abs(px) + np.abs(py)
    in_frame = diamond < 478
    colour[in_frame] = np.array([0.180, 0.300, 0.320]) * (0.85 + 0.3 * checker[in_frame, None])
    kind[in_frame] = 1
    # Two stones wide (art item 2): a band narrower than a stone breaks up.
    band_ox = (diamond > 414) & (diamond < 478)
    colour[band_ox] = np.array([0.40, 0.145, 0.205])

    palette = {
        "teal": (np.array([0.105, 0.30, 0.33]), np.array([0.34, 0.66, 0.67])),
        "ox": (np.array([0.40, 0.135, 0.20]), np.array([0.73, 0.38, 0.48])),
        "amber": (np.array([0.50, 0.37, 0.19]), np.array([0.86, 0.72, 0.42])),
    }
    for (u, v), name in (((px, py), "teal"), ((py, -px), "ox"), ((-px, -py), "amber"), ((-py, px), "teal")):
        mask, t = petal(u, v)
        mask &= in_frame
        dark, light = palette[name]
        c = lerp_color(dark, light, np.clip(t * 1.1, 0.0, 1.0))
        c = np.where((np.abs(u) < 12)[..., None], c * 1.18, c)
        colour[mask] = c[mask]
        kind[mask] = 1

    # Empty fourth-axis centre: black glass with a brass rim
    colour[diamond < 56] = np.array([0.025, 0.04, 0.055])
    rim = (diamond >= 56) & (diamond < 76)
    colour[rim] = np.array([0.64, 0.50, 0.28])
    kind[rim] = 2

    # Corner stars (wrapped coordinates so the tile repeats cleanly)
    corner_u = np.minimum(np.abs(px + n / 2.0), np.abs(px - n / 2.0))
    corner_v = np.minimum(np.abs(py + n / 2.0), np.abs(py - n / 2.0))
    astroid = corner_u ** (2.0 / 3.0) + corner_v ** (2.0 / 3.0)
    star = astroid < 170.0 ** (2.0 / 3.0)
    star_core = astroid < 78.0 ** (2.0 / 3.0)
    colour[star] = np.array([0.105, 0.29, 0.32])
    colour[star_core] = np.array([0.72, 0.58, 0.32])
    kind[star] = 1
    kind[star_core] = 2
    return colour, kind


def compass_pattern(px: np.ndarray, py: np.ndarray, checker: np.ndarray, n: int) -> tuple[np.ndarray, np.ndarray]:
    """The Chart Hall's medallion (art item 2): a compass rose round the
    Fourfold Rose. Eight points, the cardinal four long and the diagonals
    short, each split light and dark along its spine; a brass ring with an
    oxblood band of tick marks; slate in the corners, in a brass frame."""
    r = np.hypot(px, py) / (n / 2.0)
    angle = np.arctan2(px, -py)  # 0 at north (up), clockwise
    slate_a = np.array([0.250, 0.275, 0.300])
    slate_b = np.array([0.305, 0.330, 0.355])
    colour = lerp_color(slate_a, slate_b, checker)
    kind = np.zeros(px.shape, dtype=np.int32)

    disc = r < 0.86
    # The table's plinth leaves this floor in shadow: a dark ground and pale
    # points keep the rose legible in low light.
    colour[disc] = np.array([0.105, 0.175, 0.195]) * (0.85 + 0.3 * checker[disc, None])
    kind[disc] = 1
    # Tick band: oxblood, with a brass tick every 11.25 degrees (32 points).
    band = (r >= 0.86) & (r < 0.95)
    colour[band] = np.array([0.40, 0.145, 0.205])
    kind[band] = 1
    tick = band & (np.abs(((angle / (np.pi / 16.0)) + 0.5) % 1.0 - 0.5) < 0.16)
    colour[tick] = np.array([0.66, 0.52, 0.30])
    kind[tick] = 2

    # The points: a kite from the centre to `reach`, widest (`half`) at
    # `peak`. The table's plinth hides the inner half of the disc, so each
    # point is widest just outside it.
    light_amber, dark_amber = np.array([0.96, 0.84, 0.56]), np.array([0.70, 0.52, 0.27])
    light_teal, dark_teal = np.array([0.52, 0.82, 0.80]), np.array([0.24, 0.50, 0.52])
    for k in range(8):
        cardinal = k % 2 == 0
        reach, peak, half = (0.84, 0.52, 0.13) if cardinal else (0.72, 0.5, 0.085)
        a = k * np.pi / 4.0
        along = (px * np.sin(a) - py * np.cos(a)) / (n / 2.0)
        across = (px * np.cos(a) + py * np.sin(a)) / (n / 2.0)
        width = np.where(along < peak, half * along / peak, half * (reach - along) / (reach - peak))
        inside = (along > 0.0) & (along < reach) & (np.abs(across) < np.maximum(width, 0.0))
        light, dark = (light_amber, dark_amber) if cardinal else (light_teal, dark_teal)
        c = np.where((across > 0.0)[..., None], light, dark)
        mask = inside if cardinal else inside & ~(kind == 3)
        colour[mask] = c[mask]
        kind[mask] = 3 if cardinal else 1
    kind[kind == 3] = 1

    # The heart: the Rose's empty fourth axis, black glass in a brass rim.
    colour[r < 0.075] = np.array([0.025, 0.04, 0.055])
    rim = (r >= 0.075) & (r < 0.11)
    colour[rim] = np.array([0.64, 0.50, 0.28])
    kind[rim] = 2

    # Corners and a brass frame round the square panel.
    edge = np.maximum(np.abs(px), np.abs(py)) / (n / 2.0)
    frame = edge > 0.97
    colour[frame] = np.array([0.62, 0.48, 0.27])
    kind[frame] = 2
    return colour, kind


def lay_tesserae(pattern, n: int, cell: int, seed: int, periodic: bool, grout_px: float,
                 inlay_px: float = 0.0, inlay=None, lost: float = 0.0,
                 saturation: float = 1.0, value: float = 1.0):
    """Lays a design in hand-cut tesserae (art item 2): one colour per stone,
    sampled at its centre; grout of uneven width along the gaps between
    stones; a glassy sheen on glass. `inlay(xs, ys)` gives each pixel's
    distance to the brass strips set over the stones, which stay continuous.
    About `lost` of the stones are gone (more where the floor is most worn),
    showing the mortar bed; a few more are tilted. Returns (albedo, height,
    rough, ids): ids is the stone shader's block ID map (each pixel's stone
    centre in tile units, and 1 on a stone's face, 0 in a joint or a strip)."""
    rng = np.random.default_rng(seed)
    centres, owner, gap = tesserae(n, cell, seed, periodic=periodic)
    cells = n // cell
    index = np.arange(len(centres))
    checker = ((index % cells + index // cells) % 2).astype(np.float64)
    colour, kind = pattern(centres[:, 0] - n / 2.0, centres[:, 1] - n / 2.0, checker, n)
    # ADR 0041: a floor is decoration, third in what the eye finds: each stone
    # toward its own grey, and darker, so landmarks and interactables lead.
    grey = (colour @ np.array([0.299, 0.587, 0.114]))[:, None]
    colour = (grey + (colour - grey) * saturation) * value
    jitter = 0.86 + 0.28 * rng.random(len(centres))
    tint = 1.0 + 0.05 * rng.standard_normal((len(centres), 3))
    colour = np.clip(colour * jitter[:, None] * tint, 0.0, 1.0)

    # Decay, held back (decrepit, not ruined): stones lost where wear is worst,
    # and some tilted in their bed.
    wear = spectral_noise(n, n, 2.4, seed + 1)
    cx = np.clip(centres[:, 0].astype(int), 0, n - 1)
    cy = np.clip(centres[:, 1].astype(int), 0, n - 1)
    worn = wear[cy, cx]
    gone = rng.random(len(centres)) < lost * 2.0 * smoothstep(0.35, 0.85, worn)
    colour[gone] = np.array([0.055, 0.060, 0.065])
    kind[gone] = 0
    tilt = (rng.random(len(centres)) < lost * 3.0) & ~gone
    lean = rng.standard_normal((len(centres), 2))

    albedo = colour[owner]
    kind_full = kind[owner]
    # Uneven grout: each stone's joint is its own width.
    joint = grout_px * (0.7 + 0.8 * rng.random(len(centres)))[owner]
    grout = gap < joint
    albedo = np.where(grout[..., None], np.array([0.080, 0.100, 0.125]), albedo)
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float64)
    dx = xs - centres[owner, 0]
    dy = ys - centres[owner, 1]
    if periodic:
        dx = (dx + n / 2.0) % n - n / 2.0
        dy = (dy + n / 2.0) % n - n / 2.0
    # Glassy highlight on each glass tessera, toward one corner of the stone.
    sheen = 1.0 + 0.10 * (1.0 - smoothstep(0.0, cell * 0.55, np.hypot(dx + cell * 0.18, dy + cell * 0.18)))
    albedo = albedo * np.where(kind_full[..., None] == 1, sheen[..., None], 1.0)

    dirt = spectral_noise(n, n, 1.2, seed + 2)
    albedo = albedo * (0.82 + 0.3 * wear)[..., None] * (0.94 + 0.10 * dirt)[..., None]
    albedo = np.where(grout[..., None], albedo * 0.7, albedo)

    height = smoothstep(0.0, joint + cell * 0.18, gap) * 0.55
    height += np.where(tilt[owner], 0.18 * (lean[owner, 0] * dx + lean[owner, 1] * dy) / cell, 0.0)
    height += 0.05 * rng.random(len(centres))[owner]
    height += 0.12 * (wear - 0.5)
    height = np.where(grout, 0.0, height)
    rough = np.where(kind_full == 1, 0.30, np.where(kind_full == 2, 0.42, 0.56))
    rough = rough + 0.14 * (dirt - 0.5) + 0.10 * (wear - 0.5)
    rough = np.where(grout, 0.95, rough)
    hole = gone[owner]
    height = np.where(hole, 0.02, height)
    rough = np.where(hole, 0.97, rough)
    albedo = np.where(hole[..., None], albedo * 0.8, albedo)
    if inlay is not None:
        strip = inlay(xs, ys) < inlay_px
        albedo = np.where(strip[..., None], np.array([0.66, 0.52, 0.30]) * (0.82 + 0.3 * wear)[..., None], albedo)
        height = np.where(strip, 0.78, height)
        rough = np.where(strip, 0.36, rough)
    else:
        strip = np.zeros((n, n), dtype=bool)
    face = np.where(grout | strip, 0.0, smoothstep(joint, joint + 2.0, gap))
    ids = np.dstack([centres[owner, 0] / n, centres[owner, 1] / n, face])
    return albedo, height, rough, ids


# ADR 0041: the Chart Hall floor sits third in the hierarchy (below the warden,
# the doors and the map table): its stones are less saturated and darker.
MOSAIC_SATURATION = 0.7
MOSAIC_VALUE = 0.8


def make_mosaic(n: int = 1024, seed: int = 23) -> None:
    # Art item 2: tesserae twice the old size (32 px, about 8 cm at the 2.5 m
    # tile) and hand-laid, so the floor reads as stone, not a pixel grid. No
    # lost stones here: baked into a tile, they repeat every 2.5 m (HANDOFF 8b
    # moves the decay into a shader). The compass is laid once, so it keeps its own.
    def strips(xs, ys):
        diamond = np.abs(xs - n / 2.0) + np.abs(ys - n / 2.0)
        return np.minimum(np.abs(diamond - 484.0), np.abs(diamond - 408.0))
    albedo, height, rough, ids = lay_tesserae(rose_pattern, n, 32, seed, True, 3.2, 3.5, strips,
                                              saturation=MOSAIC_SATURATION, value=MOSAIC_VALUE)
    save_rgb(albedo, "assets", "textures", "keep_mosaic_albedo.png")
    save_rgb(normal_from_height(height, 9.0), "assets", "textures", "keep_mosaic_normal.png")
    save_gray(rough, "assets", "textures", "keep_mosaic_rough.png")
    # HANDOFF 8b: the stone shader varies, tilts and loses stones per copy of the tile.
    save_rgb(ids, "assets", "textures", "keep_mosaic_ids.png")


def make_compass(n: int = 2048, seed: int = 41) -> None:
    # The Chart Hall's medallion, laid once across 6 m of floor: 26 px stones
    # (about 8 cm), the same size as the tile's.
    def strips(xs, ys):
        r = np.hypot(xs - n / 2.0, ys - n / 2.0) / (n / 2.0)
        return np.minimum(np.abs(r - 0.855), np.abs(r - 0.96)) * (n / 2.0)
    albedo, height, rough, _ = lay_tesserae(compass_pattern, n, 26, seed, False, 2.8, 5.0, strips, lost=0.01,
                                            saturation=MOSAIC_SATURATION, value=MOSAIC_VALUE)
    save_rgb(albedo, "assets", "textures", "keep_compass_albedo.png")
    save_rgb(normal_from_height(height, 9.0), "assets", "textures", "keep_compass_normal.png")
    save_gray(rough, "assets", "textures", "keep_compass_rough.png")


# --------------------------------------------------------------------------
# Vault enamel
# --------------------------------------------------------------------------
def make_vault_enamel(n: int = 1024, seed: int = 37) -> None:
    rng = np.random.default_rng(seed)
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float64)
    half = n // 2
    lx = (xs % half) - half / 2.0
    ly = (ys % half) - half / 2.0
    box = np.maximum(np.abs(lx), np.abs(ly))          # distance in a panel (Chebyshev)
    frame_outer = half / 2.0
    frame_w = 30.0
    frame = box > frame_outer - frame_w
    inner_bevel = (box > frame_outer - frame_w - 10.0) & ~frame
    panel = ~frame

    mottle = spectral_noise(n, n, 2.8, seed + 1)
    swirl = spectral_noise(n, n, 2.0, seed + 2, stretch=(0.6, 1.4))
    fine = spectral_noise(n, n, 1.2, seed + 3)
    cells, gap = voronoi_cells(n, 90, seed + 4)
    craquelure = 1.0 - smoothstep(0.0, 1.8, gap)

    enamel_dark = np.array([0.42, 0.14, 0.21])
    enamel_light = np.array([0.72, 0.28, 0.39])
    enamel = lerp_color(enamel_dark, enamel_light, 0.25 + 0.5 * mottle + 0.25 * (swirl - 0.5))
    enamel *= (0.92 + 0.16 * fine)[..., None]
    enamel *= (1.0 - 0.38 * craquelure * 0.9)[..., None]
    # Panel centre is brighter (light pooling in the enamel)
    pool = 1.0 - smoothstep(0.0, frame_outer, box)
    enamel *= (0.86 + 0.28 * pool)[..., None]
    enamel *= np.where(inner_bevel, 0.55, 1.0)[..., None]

    brass_dark = np.array([0.42, 0.33, 0.19])
    brass_light = np.array([0.74, 0.60, 0.36])
    scratch = spectral_noise(n, n, 1.3, seed + 5, stretch=(0.25, 1.6))
    brass = lerp_color(brass_dark, brass_light, 0.25 + 0.6 * scratch)
    brass *= (0.85 + 0.3 * fine)[..., None]

    albedo = np.where(frame[..., None], brass, enamel)

    # Fourfold diamond inlay + centre rivet in each panel
    diamond = np.abs(np.abs(lx) + np.abs(ly) - 130.0)
    inlay = (diamond < 3.0) & panel
    rivet_c = np.sqrt(lx * lx + ly * ly) < 11.0
    petal_cross = ((np.abs(lx) < 2.2) | (np.abs(ly) < 2.2)) & (np.abs(lx) + np.abs(ly) < 130.0) & panel
    brass_mask = frame | inlay | rivet_c | petal_cross
    albedo = np.where((inlay | rivet_c | petal_cross)[..., None], brass_light * 0.95, albedo)

    # Corner rivets on the frame
    corner_rivet = (np.abs(np.abs(lx) - (frame_outer - frame_w / 2.0)) < 9.0) & \
                   (np.abs(np.abs(ly) - (frame_outer - frame_w / 2.0)) < 9.0)
    albedo = np.where(corner_rivet[..., None], brass_dark * 0.8, albedo)
    brass_mask = brass_mask | corner_rivet

    height = np.where(frame, 0.85, 0.35 + 0.15 * pool)
    height = np.where(inner_bevel, 0.2, height)
    height += 0.10 * (fine - 0.5) + 0.03 * (mottle - 0.5)
    height -= 0.25 * craquelure * panel
    height = np.where(inlay | petal_cross, 0.52, height)
    height = np.where(rivet_c | corner_rivet, 1.0, height)

    rough = np.where(brass_mask, 0.42 + 0.2 * (scratch - 0.5), 0.26 + 0.16 * (fine - 0.5) + 0.12 * craquelure)
    metal = np.where(brass_mask, 1.0, 0.0)

    save_rgb(albedo, "assets", "textures", "vault_enamel_albedo.png")
    save_rgb(normal_from_height(blur(height, 0.8), 8.0), "assets", "textures", "vault_enamel_normal.png")
    save_gray(rough, "assets", "textures", "vault_enamel_rough.png")
    save_gray(metal, "assets", "textures", "vault_enamel_metal.png")


# --------------------------------------------------------------------------
# Brass
# --------------------------------------------------------------------------
def make_brass(n: int = 512, seed: int = 53) -> None:
    f1, _gap = voronoi_cells(n, 520, seed)
    dimples = 1.0 - smoothstep(0.0, 15.0, f1)
    scratch = spectral_noise(n, n, 1.1, seed + 1, stretch=(0.18, 1.4))
    scratch2 = spectral_noise(n, n, 1.1, seed + 2, stretch=(1.4, 0.18))
    mottle = spectral_noise(n, n, 2.5, seed + 3)
    patina_noise = spectral_noise(n, n, 2.1, seed + 4)
    fine = spectral_noise(n, n, 1.0, seed + 5)

    height = 0.40 * dimples + 0.22 * (scratch - 0.5) + 0.16 * (scratch2 - 0.5) + 0.12 * (fine - 0.5)
    crevice = 1.0 - np.clip(dimples * 1.3, 0.0, 1.0)

    bright = 0.60 + 0.26 * mottle + 0.05 * (dimples - 0.5) + 0.07 * (scratch - 0.5) + 0.06 * (fine - 0.5)
    base = np.dstack([bright * 1.00, bright * 0.93, bright * 0.80])
    patina_mask = smoothstep(0.64, 0.86, patina_noise) * (0.55 + 0.45 * crevice)
    patina = np.array([0.20, 0.27, 0.23])
    albedo = lerp_color(base, patina, patina_mask * 0.45)

    rough = 0.44 + 0.14 * (mottle - 0.5) + 0.12 * (scratch - 0.5)
    rough = np.where(patina_mask > 0.3, 0.78, rough)
    rough = np.where(crevice > 0.8, rough + 0.10, rough)

    save_rgb(albedo, "assets", "textures", "brass_albedo.png")
    save_rgb(normal_from_height(height, 4.5), "assets", "textures", "brass_normal.png")
    save_gray(rough, "assets", "textures", "brass_rough.png")


# --------------------------------------------------------------------------
# Leather
# --------------------------------------------------------------------------
# Alis's gloves (ATM-12): one tile covers 17 cm of glove (uv scale 6). A
# fine pebbled grain about 1 mm across, flex creases across the grain, and scuffs
# where the dye has worn to the paler hide beneath. Oiled and dark: a
# dielectric with a satin sheen on the grain tops, matt in the creases.
def leather_maps(n: int = 512, seed: int = 61):
    """The glove leather's (albedo, height, roughness, crease) at n x n."""
    f1 = nearest_point_distance(n, 22000, seed)
    grain = smoothstep(0.0, 2.2, f1)                     # 0 in a pore, 1 on a pebble
    creases = spectral_noise(n, n, 1.5, seed + 1, stretch=(1.8, 0.3))
    mottle = spectral_noise(n, n, 1.9, seed + 3)
    # Flex creases are thin lines where the noise crosses its median (in
    # standard deviations, so the width does not depend on the noise's range),
    # deepest where the glove flexes most.
    across = np.abs(creases - np.median(creases)) / max(float(creases.std()), 1e-9)
    crease = (1.0 - smoothstep(0.0, 0.14, across)) * smoothstep(0.1, 0.5, mottle)
    wear = spectral_noise(n, n, 1.5, seed + 2)
    scuff = smoothstep(0.7, 0.86, wear)                  # small scuffs, not continents
    fine = spectral_noise(n, n, 1.0, seed + 4)

    height = 0.22 * grain - 0.55 * crease + 0.08 * (fine - 0.5)
    dye = np.array(hex_rgb("#3a271b"))
    hide = np.array(hex_rgb("#7a5a40"))
    tone = 0.86 + 0.22 * (mottle - 0.5) + 0.1 * (grain - 0.5)
    albedo = lerp_color(np.clip(dye[None, None, :] * tone[..., None], 0.0, 1.0), hide,
                        np.clip(scuff * (0.35 + 0.4 * grain) * 0.75, 0.0, 1.0))
    albedo = albedo * (1.0 - 0.35 * crease[..., None])

    rough = np.clip(0.52 + 0.16 * (1.0 - grain) + 0.18 * crease + 0.14 * scuff + 0.06 * (mottle - 0.5), 0.0, 1.0)
    return albedo, height, rough, crease


def make_leather(n: int = 512, seed: int = 61) -> None:
    albedo, height, rough, _crease = leather_maps(n, seed)
    save_rgb(albedo, "assets", "textures", "leather_albedo.png")
    save_rgb(normal_from_height(height, 4.5), "assets", "textures", "leather_normal.png")
    save_gray(rough, "assets", "textures", "leather_rough.png")


# --------------------------------------------------------------------------
# Tide
# --------------------------------------------------------------------------
# --------------------------------------------------------------------------
# Cobweb (HANDOFF 8b: decrepit, not ruined)
# --------------------------------------------------------------------------
# One web for a sheet strung across a top corner. The sheet is a triangle:
# uv (0, 0) and (1, 0) are its anchors on the two walls under the ceiling,
# (0.5, 1) is its anchor down the corner's seam. Radial threads from a hub
# high in the sheet, a spiral that sags between them, broken threads, and
# dust caught where threads cross. Drawn at 4x and reduced, for clean
# anti-aliased threads.
COBWEB_A, COBWEB_B, COBWEB_D = np.array([0.0, 0.0]), np.array([1.0, 0.0]), np.array([0.5, 1.0])


def _in_sheet(p: np.ndarray) -> np.ndarray:
    """Pulls uv points inside the triangle: v in [0, 1], |u - 0.5| <= (1 - v) / 2."""
    v = np.clip(p[..., 1], 0.0, 1.0)
    half = (1.0 - v) * 0.5
    u = np.clip(p[..., 0], 0.5 - half, 0.5 + half)
    return np.stack([u, v], axis=-1)


def cobweb_threads(seed: int = 5) -> list[tuple[np.ndarray, float]]:
    """An old, abandoned web's strands as (polyline in uv, strength): slack
    frame lines, a remnant of radials, many tangled strands crowded toward the
    corner (the top edge), and threads that sag and hang loose."""
    rng = np.random.default_rng(seed)
    t = np.linspace(0.0, 1.0, 24)[:, None]

    def slack(p, q, sag, toward=np.array([0.0, 1.0])):
        mid = (p + q) * 0.5 + toward * sag
        return _in_sheet((1 - t) ** 2 * p + 2 * (1 - t) * t * mid + t ** 2 * q)

    strands = []
    for p, q in ((COBWEB_A, COBWEB_B), (COBWEB_B, COBWEB_D), (COBWEB_D, COBWEB_A)):
        strands.append((slack(p, q, 0.03 + 0.03 * rng.random()), 0.35))
    hub = np.array([0.5, 0.25]) + 0.05 * rng.standard_normal(2)
    for _ in range(6):   # what is left of the radials
        end = _in_sheet(np.array([rng.random(), rng.random() ** 0.7]))
        strands.append((slack(hub, end, 0.04 * rng.standard_normal()), 0.45))
    for _ in range(140):  # the tangle, densest near the corner
        p = _in_sheet(np.array([rng.random(), rng.random() ** 1.4]))
        q = _in_sheet(p + np.array([rng.standard_normal() * 0.16, rng.standard_normal() * 0.1]))
        strands.append((slack(p, q, 0.03 + 0.04 * rng.random()), 0.15 + 0.35 * rng.random() ** 2))
    for _ in range(7):    # loose threads hanging from the ceiling line
        x = 0.1 + 0.8 * rng.random()
        top = np.array([x, 0.0])
        strands.append((_in_sheet(top + t * np.array([0.03 * rng.standard_normal(), 0.15 + 0.3 * rng.random()])), 0.4))
    return strands


def make_cobweb(n: int = 256, seed: int = 5) -> None:
    # 256 px with strands over a pixel wide: a web is seen small, and thinner
    # strands average away to nothing in the smaller mipmaps.
    from PIL import Image, ImageDraw
    big = n * 4
    canvas = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(canvas)
    for line, strength in cobweb_threads(seed):
        draw.line([tuple(pt) for pt in line * (big - 1)], fill=int(255 * strength), width=6)
    threads = np.asarray(canvas.resize((n, n), Image.LANCZOS), dtype=np.float64) / 255.0
    ys, xs = np.mgrid[0:n, 0:n] / (n - 1.0)
    # A ragged border: the distance in from the triangle's nearest edge, with
    # noise, so the sheet's outline never shows the mesh's straight edges.
    side = ((1.0 - ys) * 0.5 - np.abs(xs - 0.5)) * 0.894   # to the two slanted edges
    edge = np.minimum(side, ys + 0.02)                        # and to the ceiling line
    rag = 0.06 * spectral_noise(n, n, 1.7, seed + 6)
    inside = smoothstep(0.0, 0.05, edge - rag)
    # The film: dust-laden gauze, thick in the corner, thin toward the seam,
    # torn through in places.
    gauze = spectral_noise(n, n, 1.8, seed + 2)  # noise scales with n: the same look at any size
    tears = spectral_noise(n, n, 2.4, seed + 4)
    film = 0.30 * (1.0 - ys) ** 1.0 * smoothstep(0.25, 0.75, gauze) * (1.0 - smoothstep(0.55, 0.7, tears))
    dust = blur(threads, 5.0) * (0.4 + spectral_noise(n, n, 1.6, seed + 3))
    alpha = np.clip(threads * 2.2 + film * 1.4 + 0.3 * smoothstep(0.2, 0.5, dust), 0.0, 0.92) * inside
    grey = 0.74 + 0.08 * spectral_noise(n, n, 1.4, seed + 5) - 0.14 * smoothstep(0.15, 0.5, dust + film)
    save_rgba(np.dstack([grey * 0.98, grey * 0.96, grey * 0.91, alpha]), "assets", "textures", "cobweb.png")


def make_tide(n: int = 512, seed: int = 71) -> None:
    swell = spectral_noise(n, n, 2.3, seed, stretch=(1.0, 2.2))
    chop = spectral_noise(n, n, 1.9, seed + 1, stretch=(2.0, 1.0))
    detail = spectral_noise(n, n, 1.4, seed + 2)
    height = 0.55 * swell + 0.30 * chop + 0.15 * detail
    save_rgb(normal_from_height(height, 34.0), "assets", "textures", "tide_normal.png")


def main() -> None:
    for fn in (make_saltstone, make_flagstone, make_saltstone_macro, make_saltstone_face, make_mosaic, make_compass, make_vault_enamel, make_brass, make_leather, make_tide, make_cobweb):
        print("generating", fn.__name__)
        fn()


if __name__ == "__main__":
    main()
