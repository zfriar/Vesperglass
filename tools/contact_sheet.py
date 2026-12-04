#!/usr/bin/env python3
"""Before/after contact sheet for a look change (specs/003-look.md, LOOK-6).

Usage: python3 tools/contact_sheet.py [--moodboard] [--labels=LEFT,RIGHT]
       BEFORE_DIR AFTER_DIR OUT.jpg "Title" shot [shot ...]
Each row shows one shot: before on the left, after on the right. --moodboard
puts the mood board's interior panels on top, as the target (spec 011 ATM-7).
--labels replaces "before" and "after" in each thumbnail's caption, for an A/B
such as --labels=Compatibility,Forward+. It splits at the first comma only.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

THUMB = (640, 360)
LABEL_H = 26
PAD = 8
MOODBOARD = Path(__file__).resolve().parent.parent / "assets" / "moodboard.png"
# The "Story & atmosphere" panels of the mood board (x0, y0, x1, y1).
MOODBOARD_PANELS = [(18, 705, 288, 828), (290, 705, 555, 828), (18, 830, 205, 940),
                    (207, 830, 378, 940), (382, 830, 555, 940)]


def moodboard_strip(width: int) -> Image.Image:
    """The mood board's interior panels side by side, scaled to `width`."""
    board = Image.open(MOODBOARD).convert("RGB")
    panels = [board.crop(box) for box in MOODBOARD_PANELS]
    height = 180
    scaled = [p.resize((max(1, round(p.width * height / p.height)), height), Image.LANCZOS) for p in panels]
    strip = Image.new("RGB", (sum(p.width for p in scaled) + PAD * (len(scaled) - 1), height), (17, 28, 41))
    x = 0
    for panel in scaled:
        strip.paste(panel, (x, 0))
        x += panel.width + PAD
    return strip.resize((width, round(height * width / strip.width)), Image.LANCZOS)


def font(size: int):
    for name in ("DejaVuSans.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def main() -> int:
    args = [a for a in sys.argv[1:] if a != "--moodboard" and not a.startswith("--labels")]
    with_board = "--moodboard" in sys.argv
    labels = ("before", "after")
    for a in sys.argv[1:]:
        if a.startswith("--labels"):
            left, _, right = a.removeprefix("--labels=").partition(",")
            if not a.startswith("--labels=") or not left or not right:
                print("--labels needs two names: --labels=LEFT,RIGHT")
                return 2
            labels = (left, right)
    if len(args) < 5:
        print(__doc__)
        return 2
    before, after, out, title = Path(args[0]), Path(args[1]), Path(args[2]), args[3]
    shots = args[4:]
    width = PAD * 3 + THUMB[0] * 2
    strip = moodboard_strip(width - PAD * 2) if with_board else None
    top = 44 + ((LABEL_H + strip.height + PAD) if strip else 0)
    height = top + len(shots) * (LABEL_H + THUMB[1] + PAD)
    sheet = Image.new("RGB", (width, height), (17, 28, 41))
    draw = ImageDraw.Draw(sheet)
    draw.text((PAD, 10), title, fill=(217, 201, 159), font=font(22))
    if strip:
        draw.text((PAD, 48), "target: mood board, Story & atmosphere", fill=(189, 155, 104), font=font(15))
        sheet.paste(strip, (PAD, 44 + LABEL_H))
    y = top
    for shot in shots:
        for column, (folder, tag) in enumerate(zip((before, after), labels)):
            x = PAD + column * (THUMB[0] + PAD)
            draw.text((x, y + 4), f"{shot}  -  {tag}", fill=(189, 155, 104), font=font(15))
            path = folder / f"{shot}.png"
            if path.exists():
                sheet.paste(Image.open(path).convert("RGB").resize(THUMB, Image.LANCZOS), (x, y + LABEL_H))
            else:
                draw.text((x + 10, y + LABEL_H + 10), "missing", fill=(164, 77, 98), font=font(15))
        y += LABEL_H + THUMB[1] + PAD
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out, quality=85)
    print("wrote", out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
