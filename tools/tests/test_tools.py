"""Unit and property tests for the Python tools (specs/008-quality.md, QA-1/QA-3).

Run: make tools-test   (pytest + Hypothesis, derandomized so runs are reproducible)
"""
import numpy as np
from hypothesis import given, settings, strategies as st
from hypothesis.extra.numpy import arrays

import art_common
import shot_stats
import write_imports

pixels = arrays(np.float32, st.tuples(st.integers(1, 24), st.integers(1, 24), st.just(3)),
                elements=st.integers(0, 255).map(float))


@given(pixels)
def test_exposure_fractions_are_bounded_and_disjoint(rgb):
    e = shot_stats.exposure(rgb)
    assert 0.0 <= e["mean"] <= 255.0
    assert 0.0 <= e["blown"] <= 1.0 and 0.0 <= e["crushed"] <= 1.0
    # A pixel with every channel >= 250 has luma >= 250, so it cannot also be crushed.
    assert e["blown"] + e["crushed"] <= 1.0 + 1e-9


@given(pixels)
def test_glass_hue_count_is_bounded(rgb):
    g = shot_stats.glass(rgb)
    assert 0 <= g["hues"] <= 12
    assert 0.0 <= g["jewel_share"] <= 1.0 and 0.0 <= g["clipped"] <= 1.0
    if g["jewel_share"] == 0.0:
        assert g["hues"] == 0


@given(st.tuples(st.integers(0, 255), st.integers(0, 255), st.integers(0, 255)))
def test_a_single_colour_is_never_jewel_glass(colour):
    rgb = np.tile(np.array(colour, dtype=np.float32), (16, 16, 1))
    assert shot_stats.glass(rgb)["hues"] <= 1


def test_six_jewel_panes_count_as_distinct_hues():
    panes = [(200, 40, 60), (40, 160, 170), (220, 170, 50), (50, 80, 200), (150, 60, 170), (60, 170, 80)]
    rgb = np.concatenate([np.tile(np.array(c, dtype=np.float32), (8, 8, 1)) for c in panes], axis=1)
    assert shot_stats.glass(rgb)["hues"] >= 4


@given(st.text(min_size=1, max_size=60))
def test_import_uids_are_canonical_and_stable(rel):
    uid = write_imports.make_uid(rel)
    digits = uid.removeprefix("uid://")
    assert uid.startswith("uid://") and digits
    assert set(digits) <= set(write_imports.ALPHABET)
    assert len(digits) == 1 or not digits.startswith("a")  # 'a' is the zero digit
    assert write_imports.make_uid(rel) == uid


settings.register_profile("ci", derandomize=True, max_examples=300)
settings.load_profile("ci")


@settings(max_examples=12, deadline=None)
@given(st.integers(min_value=0, max_value=10_000), st.sampled_from([16, 24, 32]))
def test_tesserae_cover_the_tile_one_stone_per_cell(seed, cell):
    """Art item 2: every pixel belongs to a stone, every stone holds pixels,
    and the gap to the next stone is never negative."""
    size = 128
    centres, owner, gap = art_common.tesserae(size, cell, seed)
    assert centres.shape == ((size // cell) ** 2, 2)
    assert owner.shape == (size, size)
    assert len(np.unique(owner)) == len(centres)
    assert (gap >= 0.0).all()


def test_tesserae_tile_seamlessly():
    """A periodic tile: the stone at the right edge is the stone at the left."""
    size = 128
    _, owner, _ = art_common.tesserae(size, 32, 7)
    seam = (owner[:, -1] == owner[:, 0]).mean()
    assert seam > 0.5
    # A non-periodic tile does not wrap.
    _, flat, _ = art_common.tesserae(size, 32, 7, periodic=False)
    assert (flat[:, -1] == flat[:, 0]).mean() < 0.1
