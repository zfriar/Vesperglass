#!/usr/bin/env python3
"""Before/after contact sheet for a look change (specs/003-look.md, LOOK-6).

Usage: python3 tools/contact_sheet.py BEFORE_DIR AFTER_DIR OUT.jpg "Title" shot [shot ...]
Each row shows one shot: before on the left, after on the right.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

THUMB = (640, 360)
LABEL_H = 26
PAD = 8


def font(size: int):
    for name in ("DejaVuSans.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def main() -> int:
    if len(sys.argv) < 6:
        print(__doc__)
        return 2
    before, after, out, title = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3]), sys.argv[4]
    shots = sys.argv[5:]
    width = PAD * 3 + THUMB[0] * 2
    height = 44 + len(shots) * (LABEL_H + THUMB[1] + PAD)
    sheet = Image.new("RGB", (width, height), (17, 28, 41))
    draw = ImageDraw.Draw(sheet)
    draw.text((PAD, 10), title, fill=(217, 201, 159), font=font(22))
    y = 44
    for shot in shots:
        for column, (folder, tag) in enumerate(((before, "before"), (after, "after"))):
            x = PAD + column * (THUMB[0] + PAD)
            draw.text((x, y + 4), f"{shot}  ({tag})", fill=(189, 155, 104), font=font(15))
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
