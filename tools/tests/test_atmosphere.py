"""Spec 011 (ATM-1..12): the atmosphere measures, the stone kits and the glove leather."""
import functools
from pathlib import Path

import numpy as np
import pytest
from hypothesis import given, settings, strategies as st
from hypothesis.extra.numpy import arrays
from PIL import Image

import gen_textures
import shot_stats

ROOT = Path(__file__).resolve().parents[2]
PX_PER_M = 100


def flat(r, g, b, size=32):
    return np.full((size, size, 3), (r, g, b), dtype=np.float32)


def test_neutral_grey_is_unsaturated_and_unbiased():
    a = shot_stats.atmosphere(flat(60, 60, 60))
    assert a["sat"] == 0.0 and a["blue_bias"] == 0.0


def test_powder_blue_fails_saturation_and_bias():
    a = shot_stats.atmosphere(flat(40, 70, 110))
    misses = " ".join(shot_stats.atmosphere_failures("hub_hall", a))
    assert "ATM-1" in misses and "ATM-2" in misses


def test_flat_light_fails_contrast_and_dark_warm_pools_pass():
    flat_grey = shot_stats.atmosphere(flat(40, 42, 44))
    assert any(m.startswith("ATM-3") for m in shot_stats.atmosphere_failures("hub_hall", flat_grey))
    img = flat(6, 6, 7, size=40)
    img[:4] = (230, 150, 70)                        # a warm pool: 10% of the frame
    img[4:12] = (90, 92, 95)
    a = shot_stats.atmosphere(img)
    assert a["warm"] >= 0.09
    assert not [m for m in shot_stats.atmosphere_failures("hub_hall", a) if m.startswith(("ATM-3", "ATM-4"))]


def test_unlit_shots_are_not_held_to_warm_pools():
    a = shot_stats.atmosphere(flat(5, 5, 5))
    assert not [m for m in shot_stats.atmosphere_failures("hub_loft", a) if m.startswith("ATM-4")]
    assert [m for m in shot_stats.atmosphere_failures("hub_hall", a) if m.startswith("ATM-4")]


@settings(max_examples=60)
@given(arrays(np.float32, (16, 16, 3), elements=st.integers(0, 255).map(float)))
def test_atmosphere_measures_are_bounded(rgb):
    a = shot_stats.atmosphere(rgb)
    assert 0.0 <= a["sat"] <= 1.0 and 0.0 <= a["warm"] <= 1.0
    assert -255.0 <= a["blue_bias"] <= 255.0 and a["p10"] <= a["p90"]


@settings(max_examples=40)
@given(st.integers(0, 255), st.integers(0, 255), st.integers(0, 255))
def test_swapping_red_and_blue_negates_the_bias(r, g, b):
    a = shot_stats.atmosphere(flat(r, g, b))
    b_ = shot_stats.atmosphere(flat(b, g, r))
    assert a["blue_bias"] == -b_["blue_bias"]


def test_world_area_drops_the_hud_and_hands():
    rgb = np.zeros((720, 1280, 3), dtype=np.float32)
    assert shot_stats.world_area(rgb).shape == (475, 820, 3)


# --- ATM-5: the stone ---------------------------------------------------------

def _load(name, mode):
    return np.asarray(Image.open(ROOT / "assets" / "textures" / name).convert(mode), dtype=np.float32) / 255.0


def _wall(stone, macro, metres=(10, 5)):
    """A wall as the game projects it: the tile every 2.5 m, the macro layer
    every 12.5 m (uv scales 0.4 and 0.08), mixed by the macro's alpha."""
    w, h = metres[0] * PX_PER_M, metres[1] * PX_PER_M
    ys, xs = np.mgrid[0:h, 0:w]

    def sample(img, period):
        n = img.shape[0]
        return img[((ys / PX_PER_M) / period * n).astype(int) % n, ((xs / PX_PER_M) / period * n).astype(int) % n]

    rock = sample(stone, 1.0 / 0.4)
    if macro is None:
        return rock
    m = sample(macro, 1.0 / 0.08)
    return rock * (1.0 - m[..., 3:4]) + m[..., :3] * m[..., 3:4]


def _adjacent_tile_correlations(wall):
    """Correlations between neighbouring 2.5 m tiles, across and down."""
    luma = wall @ np.array([0.2126, 0.7152, 0.0722])
    tile = int(2.5 * PX_PER_M)
    across = [np.corrcoef(luma[:, k * tile:(k + 1) * tile].ravel(),
                          luma[:, (k + 1) * tile:(k + 2) * tile].ravel())[0, 1]
              for k in range(luma.shape[1] // tile - 1)]
    down = [np.corrcoef(luma[k * tile:(k + 1) * tile].ravel(),
                        luma[(k + 1) * tile:(k + 2) * tile].ravel())[0, 1]
            for k in range(luma.shape[0] // tile - 1)]
    return np.array(across + down)


def test_the_macro_layer_breaks_the_repeat():
    stone = _load("saltstone_albedo.png", "RGB")
    macro = _load("saltstone_macro.png", "RGBA")
    # Two macro periods wide and one high, so every phase of the macro is seen.
    wall = (25, 12.5)
    assert _adjacent_tile_correlations(_wall(stone, None, wall)).min() > 0.99   # the bare tile repeats exactly
    # The macro is large-scale weathering now; the stone shader breaks the
    # repeat block by block (ATM-9, measured in the engine on the probe wall).
    assert _adjacent_tile_correlations(_wall(stone, macro, wall)).mean() <= 0.93


def test_courses_and_blocks_are_ashlar_sized():
    maps = gen_textures.saltstone_maps(256)
    assert maps["blocks"] >= 24


def test_the_stone_is_mid_dark_slate_not_powder_blue():
    stone = _load("saltstone_albedo.png", "RGB").reshape(-1, 3).mean(axis=0)
    assert 0.22 <= stone.mean() <= 0.40   # sRGB; about 0.05-0.13 linear, like slate
    assert stone[2] - stone[0] <= 0.05


# --- ATM-8: blocks stand proud of the mortar, each on its own plane -----------

def test_blocks_stand_proud_of_a_recessed_mortar_bed():
    maps = gen_textures.saltstone_maps(512)
    h, edge = maps["height"], maps["edge"]
    faces, joints = edge > 15, edge < 1.5
    assert np.median(h[faces]) - np.median(h[joints]) >= 0.6
    assert np.median(h[joints]) <= -0.1          # the bed is raked back, below the wall plane


def test_each_block_sits_on_its_own_plane():
    maps = gen_textures.saltstone_maps(512)
    h, faces, ids = maps["height"], maps["edge"] > 15, maps["block_id"]
    blocks = np.unique(ids[faces])
    medians = [np.median(h[(ids == i) & faces]) for i in blocks]
    # A block's face height follows its own random proudness, not just noise.
    assert np.corrcoef(medians, maps["proud"][blocks])[0, 1] >= 0.5


def test_courses_vary_in_height():
    courses = gen_textures.saltstone_maps(512)["course_heights"]
    assert courses.max() / courses.min() >= 1.15
    metres = courses / 512 * 2.5
    assert metres.min() >= 0.3 and metres.max() <= 0.5


# --- ATM-11: flagstone floors, cut from the same family ---------------------

def test_flagstones_are_larger_courses_than_the_walls():
    maps = gen_textures.saltstone_maps(512, 41, gen_textures.FLAGSTONE)
    metres = maps["course_heights"] / 512 * 2.5
    assert metres.min() >= 0.45 and metres.max() <= 0.8
    assert maps["blocks"] < gen_textures.saltstone_maps(512)["blocks"]


def test_flagstones_lie_flatter_than_the_wall_blocks():
    """A floor is laid level: its flags sit lower over their joints than wall blocks do."""
    def rise(maps):
        h, edge = maps["height"], maps["edge"]
        return np.median(h[edge > 15]) - np.median(h[edge < 1.5])
    flags = gen_textures.saltstone_maps(512, 41, gen_textures.FLAGSTONE)
    assert rise(flags) <= rise(gen_textures.saltstone_maps(512)) - 0.2
    assert rise(flags) >= 0.2                     # still proud of the joints, not a flat print


def test_flagstones_are_worn_hollow_and_polished_where_feet_go():
    maps = gen_textures.saltstone_maps(512, 41, gen_textures.FLAGSTONE)
    h, rough, edge, ids = maps["height"], maps["rough"], maps["edge"], maps["block_id"]
    v, u = np.mgrid[0:512, 0:512]
    hollow, rim = [], []
    for i in np.unique(ids):
        flag = (ids == i) & (edge > 12)
        if flag.sum() < 400:
            continue
        cy, cx = np.median(v[flag]), np.median(u[flag])
        d = np.hypot(v - cy, u - cx)
        near = flag & (d < np.percentile(d[flag], 25))
        far = flag & (d > np.percentile(d[flag], 75))
        hollow.append(np.median(h[near]) - np.median(h[far]))
        rim.append(np.median(rough[near]) - np.median(rough[far]))
    assert np.median(hollow) < -0.03              # the middle is lower than the edges
    assert np.median(rim) < -0.03                 # and smoother


STONE_KITS = pytest.mark.parametrize("cut", [gen_textures.SALTSTONE, gen_textures.FLAGSTONE])


def _shipped_ids(cut):
    from PIL import Image
    path = ROOT / "assets" / "textures" / f"{cut['name']}_ids.png"
    return np.asarray(Image.open(path).convert("RGB"), dtype=np.float64) / 255.0


@STONE_KITS
def test_the_shader_fades_joints_to_each_kits_true_joint_share(cut):
    """Far away the shader replaces the aliasing joint mask by its mean (ATM-11)."""
    import re
    source = (ROOT / "levels" / "stone_material.gd").read_text()
    share = float(re.search(rf'"{cut["name"]}_ids.png": {{"joint_share": ([0-9.]+)', source).group(1))
    assert abs(share - (1.0 - _shipped_ids(cut)[..., 2]).mean()) < 0.005


@STONE_KITS
def test_every_stone_kit_ships_its_own_current_block_ids(cut):
    """The committed ID map is the one its generator bakes now, not a stale or borrowed one."""
    shipped = _shipped_ids(cut)
    baked = gen_textures.saltstone_maps(1024, cut["seed"], cut)["ids"]
    assert shipped.shape[:2] == baked.shape[:2]
    assert np.abs(shipped - baked).mean() < 0.01


def test_the_mosaic_ships_its_current_ids_and_true_joint_share():
    """HANDOFF 8b: the stone shader loses and varies tesserae by the mosaic's
    own ID map, so the map must be the one the generator lays now, and the
    kit's joint share its true mean."""
    import re
    from PIL import Image
    path = ROOT / "assets" / "textures" / "keep_mosaic_ids.png"
    shipped = np.asarray(Image.open(path).convert("RGB"), dtype=np.float64) / 255.0
    baked = gen_textures.lay_tesserae(gen_textures.rose_pattern, 1024, 32, 23, True, 3.2)[3]
    assert shipped.shape[:2] == baked.shape[:2]
    # The centres match exactly; the face channel differs only along the strips.
    assert np.abs(shipped[..., :2] - baked[..., :2]).mean() < 0.01
    source = (ROOT / "levels" / "stone_material.gd").read_text()
    share = float(re.search(r'"keep_mosaic_ids.png": \{"joint_share": ([0-9.]+)', source).group(1))
    assert abs(share - (1.0 - shipped[..., 2]).mean()) < 0.005


# --- ATM-9: the probe wall's repeat measure ----------------------------------

def _probe(tile_maker, seed=0):
    """A 1280 x 640 'probe' of 10 x 5 tiles, 128 px each, from `tile_maker(r, k)`."""
    rows = [np.hstack([tile_maker(r, k) for k in range(10)]) for r in reversed(range(5))]
    luma = np.vstack(rows)
    return np.dstack([luma, luma, luma]).astype(np.float32)


def _bond():
    """A tile with dark joints: what every copy shares."""
    tile = np.full((128, 128), 120.0)
    tile[::32, :] = 20.0
    tile[:, ::40] = 20.0
    return tile


def test_identical_tiles_fail_the_repeat_measure():
    rng = np.random.default_rng(1)
    face = rng.normal(0, 25, (128, 128))
    r = shot_stats.tile_repeat(_probe(lambda r, k: _bond() + face))
    assert r["max"] > 0.99 and r["max"] > shot_stats.REPEAT_MAX


def test_a_shared_bond_with_varied_faces_passes():
    rng = np.random.default_rng(2)
    r = shot_stats.tile_repeat(_probe(lambda r, k: _bond() + rng.normal(0, 25, (128, 128))))
    assert r["max"] <= shot_stats.REPEAT_MAX and r["p90"] <= shot_stats.REPEAT_P90


@given(st.integers(0, 2**31 - 1), st.floats(0.0, 0.6))
@settings(max_examples=40, deadline=None)
def test_the_measure_rises_with_the_shared_face(seed, shared):
    """More of the face shared between copies never makes tiles look less alike."""
    rng = np.random.default_rng(seed)
    common = rng.normal(0, 25, (128, 128))
    noise = [rng.normal(0, 25, (128, 128)) for _ in range(50)]

    def wall(mix):
        return shot_stats.tile_repeat(_probe(lambda r, k: _bond() + mix * common + (1 - mix) * noise[r * 10 + k]))
    assert wall(shared + 0.3)["mean"] >= wall(shared)["mean"] - 1e-6


def test_the_face_detail_is_tone_neutral_on_average():
    """The shader reads face alpha 0.5 as no change; an off-centre mean darkens every block."""
    tone = gen_textures.saltstone_face_map(256)[..., 3]
    assert abs(tone.mean() - 0.5) <= 0.01


def test_a_tone_offset_cannot_hide_repeating_detail():
    """The review's attack: identical detail, a different flat tone per tile, must fail."""
    rng = np.random.default_rng(3)
    detail = rng.normal(0, 25, (128, 128))
    r = shot_stats.tile_repeat(_probe(lambda r, k: _bond() + detail + rng.uniform(-40, 40)))
    assert r["max"] > shot_stats.REPEAT_MAX


def test_the_face_mask_keeps_faces_and_drops_joints():
    mask = shot_stats.face_mask(128)
    assert 0.55 <= mask.mean() <= 0.90          # most of a tile is block surface
    assert (shot_stats.face_mask(128, mirrored=True) == mask[:, ::-1]).all()


# --- ATM-9: the face normal turns with the face (review of PR #8, item 1) ----

def _turn(v, quarter):
    """The shader's turn(): quarter turns of a 2D vector (shaders/stone.gdshader)."""
    x, y = v[..., 0], v[..., 1]
    return [np.stack([x, y], -1), np.stack([-y, x], -1), np.stack([-x, -y], -1), np.stack([y, -x], -1)][quarter]


@given(st.integers(0, 2**31 - 1), st.integers(0, 3))
@settings(max_examples=12, deadline=None)
def test_turning_the_uv_turns_the_encoded_normal_the_same_way(seed, quarter):
    """The shader samples the face at uv' = turn(p, q). The surface it shows is
    S(p) = H(turn(p, q)), and its true normal is the face map's normal at uv'
    turned by the same q (the OpenGL frame is mirrored, so it is not the inverse)."""
    n = 64
    height = gen_textures.spectral_noise(n, n, 1.5, seed % 10_000)
    v, u = np.mgrid[0:n, 0:n]
    p = np.stack([u, v], -1)
    turned = _turn(p, quarter) % n                       # uv' for every pixel of the surface
    surface = height[turned[..., 1], turned[..., 0]]     # S(p) = H(uv')
    truth = gen_textures.normal_from_height(surface, 8.0)[..., :2] * 2 - 1
    face = gen_textures.normal_from_height(height, 8.0)[..., :2] * 2 - 1
    shown = _turn(face[turned[..., 1], turned[..., 0]], quarter)
    assert np.allclose(shown, truth, atol=1e-5)


def test_the_shader_turns_the_face_normal_forward():
    source = (Path(__file__).resolve().parents[2] / "shaders" / "stone.gdshader").read_text()
    assert "vec2 fn = turn(f.rg * 2.0 - 1.0, quarter);" in source


# --- ATM-12: worn glove leather -----------------------------------------------

def test_the_gloves_are_dark_oiled_brown_leather():
    albedo = _load("leather_albedo.png", "RGB").reshape(-1, 3).mean(axis=0)
    assert 0.12 <= albedo.mean() <= 0.32        # sRGB; dark dyed hide
    assert albedo[0] > albedo[1] > albedo[2]    # brown, not grey or green


# The shipped size, baked once for every test (a plain call, not a decorator:
# the leak scanner reads "at-name.name" as an email address).
_leather = functools.cache(lambda: gen_textures.leather_maps())


def test_creases_are_dark_and_matt_and_the_grain_has_a_sheen():
    # Darker and rougher creases are built in, so this guards the mix: that a
    # retune keeps them visible (thin, and clearly apart from the grain).
    albedo, _height, rough, crease = _leather()
    folds = crease > 0.5
    assert 0.005 < folds.mean() < 0.08          # thin flex lines, not a crackle glaze
    assert albedo[folds].mean() < albedo[~folds].mean() * 0.85
    assert rough[folds].mean() > rough[~folds].mean() + 0.1
    assert rough[~folds].mean() < 0.75          # satin, not chalk


def test_the_shipped_leather_is_the_current_bake():
    albedo, height, rough, _crease = _leather()
    assert np.abs(_load("leather_albedo.png", "RGB") - np.clip(albedo, 0.0, 1.0)).max() <= 1.5 / 255.0
    assert np.abs(_load("leather_rough.png", "L") - rough).max() <= 1.5 / 255.0
    normal = gen_textures.normal_from_height(height, 4.5)
    assert np.abs(_load("leather_normal.png", "RGB") - normal).max() <= 1.5 / 255.0


def test_the_fast_grain_matches_the_reference_voronoi():
    reference, _gap = gen_textures.voronoi_cells(64, 90, 5)
    assert np.allclose(gen_textures.nearest_point_distance(64, 90, 5), reference, atol=1e-9)


def test_the_chart_hall_floor_is_subdued():
    """ADR 0041: the mosaic and compass sit third in the hierarchy. Their stones
    are laid less saturated and darker than the design, and the shipped tile is
    the subdued one (fails if the constants go back to 1, or the tile is stale: the old
    tile measures 0.120 mean chroma, the subdued one 0.076)."""
    assert gen_textures.MOSAIC_SATURATION < 1.0 and gen_textures.MOSAIC_VALUE < 1.0
    full = gen_textures.lay_tesserae(gen_textures.rose_pattern, 256, 32, 23, True, 3.2)[0]
    calm = gen_textures.lay_tesserae(gen_textures.rose_pattern, 256, 32, 23, True, 3.2,
                                     saturation=gen_textures.MOSAIC_SATURATION,
                                     value=gen_textures.MOSAIC_VALUE)[0]
    chroma = lambda a: float(np.mean(a.max(axis=2) - a.min(axis=2)))
    assert chroma(calm) < chroma(full) * 0.8
    assert float(calm.mean()) < float(full.mean()) * 0.9
    shipped = np.asarray(Image.open(ROOT / "assets" / "textures" / "keep_mosaic_albedo.png").convert("RGB")) / 255.0
    assert chroma(shipped) < 0.1, f"the shipped mosaic is not the subdued one (chroma {chroma(shipped):.3f})"
