"""LOOK-6 contact sheets: the --labels option names the two columns."""
import sys

from PIL import Image

import contact_sheet


def _run(monkeypatch, *args):
    monkeypatch.setattr(sys, "argv", ["contact_sheet.py", *args])
    return contact_sheet.main()


def test_labels_need_two_names(monkeypatch, tmp_path):
    for bad in ("--labels=Only", "--labels", "--labels=,Right"):
        assert _run(monkeypatch, bad, str(tmp_path), str(tmp_path), str(tmp_path / "o.jpg"),
                    "T", "shot") == 2
    assert not (tmp_path / "o.jpg").exists()


def test_labels_change_the_captions(monkeypatch, tmp_path):
    for folder, value in (("a", 40), ("b", 200)):
        (tmp_path / folder).mkdir()
        Image.new("RGB", (64, 36), (value,) * 3).save(tmp_path / folder / "shot.png")
    sheets = {}
    for name, extra in (("default", []), ("labelled", ["--labels=Compatibility,Forward+, fog"])):
        out = tmp_path / f"{name}.jpg"
        assert _run(monkeypatch, *extra, str(tmp_path / "a"), str(tmp_path / "b"), str(out),
                    "T", "shot") == 0
        sheets[name] = Image.open(out).convert("L")
    # Same thumbnails and size; only the caption row differs.
    assert sheets["default"].size == sheets["labelled"].size
    caption = (0, 44, sheets["default"].width, 44 + contact_sheet.LABEL_H)
    assert sheets["default"].crop(caption).tobytes() != sheets["labelled"].crop(caption).tobytes()
