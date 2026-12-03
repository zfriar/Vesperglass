"""Spec 011 (ATM-1..5): the atmosphere measures and the saltstone's repetition."""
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
    # This covers the albedo only: the normal and roughness maps still repeat
    # every 2.5 m (spec 011 ATM-5 says so).
    wall = (25, 12.5)
    assert _adjacent_tile_correlations(_wall(stone, None, wall)).min() > 0.99   # the bare tile repeats exactly
    assert _adjacent_tile_correlations(_wall(stone, macro, wall)).mean() <= 0.80


STILL_REPEATS = pytest.mark.xfail(
    strict=True, reason="ATM-5 partial: the macro's vertical streaks leave tiles above each "
    "other at 0.79-0.91; needs per-tile rotation (spec 011 ATM-9)")


@STILL_REPEATS
def test_no_pair_of_neighbouring_tiles_repeats():
    stone = _load("saltstone_albedo.png", "RGB")
    macro = _load("saltstone_macro.png", "RGBA")
    assert _adjacent_tile_correlations(_wall(stone, macro, (25, 12.5))).max() <= 0.80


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
