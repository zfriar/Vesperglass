"""Compose the Vesperglass title key art (1920x1080).

Layers: baked moonlit sky (perspective crop of gen_sky's panorama) -> far
islands -> lit Keep on its promontory -> arched causeway -> mist -> water with
reflection and moon glitter -> foreground rocks -> vignette.  Original design.
Output: assets/sprites/vesperglass_title.png
"""
from __future__ import annotations

import base64
import io
import math
import random

import numpy as np
from PIL import Image
from playwright.sync_api import sync_playwright

from art_common import ROOT
from gen_sky import perspective_preview

W, H = 1920, 1080
HORIZON_Y = 742
MOON_X, MOON_Y = 1100.0, 215.0   # overwritten from the sky view in main()
GROUND_Y = 664


SKY_YAW, SKY_PITCH, SKY_FOV = -129.0, 14.0, 66.0


def sky_view() -> np.ndarray:
    sky = np.asarray(Image.open(ROOT / "assets/sky/vesperglass_sky.png").convert("RGB")).astype(np.float64) / 255.0
    return perspective_preview(sky, yaw_deg=SKY_YAW, pitch_deg=SKY_PITCH, fov_deg=SKY_FOV, size=(W, H))


def find_moon(view: np.ndarray) -> tuple[float, float]:
    mask = (view.mean(axis=2) > 0.84)
    ys, xs = np.nonzero(mask)
    if len(xs) == 0:
        return (-1.0, -1.0)
    return float(xs.mean()), float(ys.mean())


def sky_data_uri() -> str:
    view = sky_view()
    buf = io.BytesIO()
    Image.fromarray((np.clip(view, 0, 1) * 255 + 0.5).astype(np.uint8)).save(buf, "PNG")
    return "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode()


def arch_window(cx: float, y: float, w: float, h: float) -> str:
    hw = w / 2
    return (f"M{cx - hw:.1f} {y + h:.1f}V{y + h * 0.42:.1f}Q{cx - hw:.1f} {y + h * 0.13:.1f} {cx:.1f} {y:.1f}"
            f"Q{cx + hw:.1f} {y + h * 0.13:.1f} {cx + hw:.1f} {y + h * 0.42:.1f}V{y + h:.1f}Z")


class Scene:
    def __init__(self, seed: int = 3) -> None:
        self.r = random.Random(seed)
        self.sil: list[str] = []        # silhouette shapes (castle body)
        self.lights: list[str] = []     # glowing windows
        self.rim: list[str] = []        # moon-side rim copies
        self.banners: list[str] = []

    # --- primitives ---------------------------------------------------------
    def shape(self, d: str) -> None:
        self.sil.append(f'<path d="{d}"/>')
        self.rim.append(f'<path d="{d}"/>')

    def tower(self, cx: float, base: float, w: float, h: float, spire: float,
              windows: int = 3, glass: str | None = None) -> None:
        top = base - h
        hw = w / 2
        self.shape(f"M{cx - hw} {base}V{top}H{cx + hw}V{base}Z")
        # stepped crown + spire
        self.shape(f"M{cx - hw - 5} {top}H{cx + hw + 5}V{top - 10}H{cx - hw - 5}Z")
        self.shape(f"M{cx - hw - 3} {top - 10}L{cx} {top - 10 - spire}L{cx + hw + 3} {top - 10}Z")
        # corner pinnacles
        for sx in (-1, 1):
            px = cx + sx * (hw + 4)
            self.shape(f"M{px - 5} {top - 10}L{px} {top - 46}L{px + 5} {top - 10}Z")
        # lit lancets
        ww = max(9.0, w * 0.17)
        for i in range(windows):
            wy = top + 44 + i * (h - 80) / max(windows, 1)
            if wy + ww * 3 < base - 20:
                self.window(cx, wy, ww, ww * 2.6, glass if glass and i == 0 else None)

    def window(self, cx: float, y: float, w: float, h: float, glass: str | None = None) -> None:
        colour = glass or self.r.choice(["amber", "amber", "amber", "warm"])
        fill = {"amber": "url(#wAmber)", "warm": "url(#wWarm)", "teal": "url(#wTeal)", "red": "url(#wRed)"}[colour]
        self.lights.append(f'<path d="{arch_window(cx, y, w, h)}" fill="{fill}"/>')

    def wall(self, x0: float, x1: float, base: float, h: float, teeth: bool = True) -> None:
        self.shape(f"M{x0} {base}V{base - h}H{x1}V{base}Z")
        if teeth:
            x = x0
            while x < x1 - 8:
                self.shape(f"M{x} {base - h}V{base - h - 11}H{x + 9}V{base - h}Z")
                x += 18

    def buttress_arches(self, x0: float, x1: float, base: float, h: float, count: int) -> None:
        span = (x1 - x0) / count
        for i in range(count):
            a = x0 + i * span
            b = a + span
            m = (a + b) / 2
            pier = 16
            self.shape(f"M{a} {base}V{base - h}H{a + pier}V{base}Z")
            # pointed arch cut-out is implicit: we draw the spandrel above the opening
            top = base - h
            self.shape(f"M{a + pier} {top}Q{m - span * 0.1} {top + h * 0.15} {m} {top + h * 0.34}"
                       f"Q{m + span * 0.1} {top + h * 0.15} {b} {top}V{top - 22}H{a + pier}Z")
        self.shape(f"M{x1} {base}V{base - h}H{x1 + 16}V{base}Z")

    def banner(self, cx: float, y: float, w: float, h: float) -> None:
        self.banners.append(
            f'<path d="M{cx - w / 2} {y}H{cx + w / 2}V{y + h}L{cx} {y + h - w * 0.45}L{cx - w / 2} {y + h}Z" fill="url(#bannerG)"/>'
            f'<path d="M{cx} {y + h * 0.28}l{w * 0.16} {w * 0.22}l{-w * 0.16} {w * 0.22}l{-w * 0.16} {-w * 0.22}z" fill="#3aa6a8" opacity="0.85"/>')

    def rose(self, cx: float, cy: float, r: float) -> None:
        petals = ""
        for ang, col in [(0, "#2fb0b0"), (90, "#d0506c"), (180, "#e9b25a"), (270, "#2fb0b0")]:
            petals += (f'<g transform="translate({cx} {cy}) rotate({ang})"><path d="M0 {-r * 0.22}'
                       f'C{r * 0.5} {-r * 0.42} {r * 0.5} {-r * 0.92} 0 {-r * 0.94}'
                       f'C{-r * 0.5} {-r * 0.92} {-r * 0.5} {-r * 0.42} 0 {-r * 0.22}Z" fill="{col}"/></g>')
        self.lights.append(
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#0c1721"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#roseGlow)" opacity="0.9"/>{petals}'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#0a1118" stroke-width="4"/>'
            f'<path d="M{cx} {cy - r * 0.2}l{r * 0.2} {r * 0.2}l{-r * 0.2} {r * 0.2}l{-r * 0.2} {-r * 0.2}z" fill="#090f15"/>')


def build_castle(s: Scene) -> None:
    r = s.r
    base = HORIZON_Y - 8

    # Central keep -------------------------------------------------------
    cx = 1330
    s.wall(1130, 1580, base - 70, 230)
    s.shape(f"M{cx - 150} {base - 70}V{base - 470}L{cx} {base - 800}L{cx + 150} {base - 470}V{base - 70}Z")  # gabled facade
    s.tower(cx, base - 70, 70, 560, 150, windows=0)                   # central spire cluster
    s.tower(cx - 175, base - 70, 82, 470, 190, windows=4, glass="red")
    s.tower(cx + 175, base - 70, 82, 500, 210, windows=4, glass="teal")
    s.tower(cx - 300, base - 70, 64, 330, 120, windows=3)
    s.tower(cx + 305, base - 70, 66, 360, 130, windows=3)
    s.tower(1760, base - 60, 90, 560, 230, windows=5)                  # cropped right tower (like the board)
    s.tower(1880, base - 60, 84, 430, 150, windows=4)
    s.rose(cx, base - 360, 58)
    # facade lancets
    for dx, y in [(-90, 300), (90, 300), (-60, 190), (60, 190), (0, 130)]:
        s.window(cx + dx, base - 70 - y - 150, 18, 56)
    # grand doorway + stair glow
    s.lights.append(f'<path d="{arch_window(cx, base - 170, 62, 110)}" fill="url(#wAmber)"/>')
    # lit lancets along the long wall
    for x in range(1155, 1560, 34):
        if abs(x - cx) > 60:
            s.window(x, base - 70 - 190, 12, 36, None)

    # Banners on the facade and towers
    for dx in (-118, 118):
        s.banner(cx + dx, base - 70 - 360, 34, 150)
    for x, y in [(cx - 175, base - 70 - 260), (cx + 175, base - 70 - 250), (1760, base - 60 - 330)]:
        s.banner(x, y, 28, 120)

    # Left gallery with arches (extends toward the foreground like the board's causeway)
    s.wall(690, 1130, base - 70, 120)
    s.buttress_arches(690, 1130, base, 160, 7)
    for x in range(715, 1120, 58):
        s.window(x, base - 70 - 100, 12, 34)
    s.tower(790, base - 70, 70, 330, 150, windows=3)
    s.tower(1005, base - 70, 66, 300, 130, windows=3)
    s.tower(1085, base - 70, 54, 250, 100, windows=2)

    # Lower causeway (arches into the water)
    s.shape(f"M560 {base + 6}H1180V{base - 24}H560Z")
    for i in range(10):
        ax = 575 + i * 62
        s.shape(f"M{ax} {base + 6}V{base - 24}H{ax + 14}V{base + 6}Z")


def far_islands(r: random.Random) -> str:
    out = []
    for x0, w, h in [(30, 380, 80), (320, 260, 140), (1650, 330, 110), (-60, 260, 120)]:
        pts = [f"{x0},{HORIZON_Y + 2}"]
        n = 14
        for i in range(n + 1):
            x = x0 + w * i / n
            hh = h * (0.35 + 0.65 * math.sin(math.pi * i / n)) * r.uniform(0.7, 1.05)
            pts.append(f"{x:.0f},{HORIZON_Y - hh:.0f}")
            if i % 4 == 2:
                pts.append(f"{x + 5:.0f},{HORIZON_Y - hh - r.uniform(30, 70):.0f}")
                pts.append(f"{x + 11:.0f},{HORIZON_Y - hh:.0f}")
        pts.append(f"{x0 + w},{HORIZON_Y + 2}")
        out.append(f'<polygon points="{" ".join(pts)}"/>')
    return "".join(out)


def rocks(r: random.Random, x0: float, x1: float, top_y: float, bottom: float, jag: float,
          ramp: float = 0.0) -> str:
    pts = [f"{x0},{bottom}"]
    x = x0
    y = top_y + ramp
    while x < x1:
        y = float(np.clip(y + r.uniform(-jag, jag) - ramp * 0.07, top_y - 30, top_y + 40 + ramp))
        pts.append(f"{x:.0f},{y:.0f}")
        x += r.uniform(14, 38)
    pts.append(f"{x1},{bottom}")
    return f'<polygon points="{" ".join(pts)}"/>'


def glitter(r: random.Random) -> str:
    lines = []
    y = HORIZON_Y + 8
    while y < H - 10:
        t = (y - HORIZON_Y) / (H - HORIZON_Y)
        half = 10 + 150 * t
        for _ in range(3):
            w = r.uniform(18, 70) * (0.5 + t)
            x = MOON_X + r.uniform(-half, half)
            lines.append(f'<rect x="{x - w / 2:.0f}" y="{y + r.uniform(-2, 2):.0f}" width="{w:.0f}" height="{1.4 + 2.2 * t:.1f}" '
                         f'rx="1" fill="#bcd6e6" opacity="{r.uniform(0.15, 0.5) * (1 - 0.5 * t):.2f}"/>')
        y += 6 + 16 * t
    return "".join(lines)


def build_svg() -> str:
    s = Scene()
    build_castle(s)
    r = random.Random(11)
    sky = sky_data_uri()
    silhouette = "".join(s.sil)
    rim = "".join(s.rim)
    lights = "".join(s.lights)
    banners = "".join(s.banners)
    islands = far_islands(r)
    rocks_left = rocks(r, -20, 560, HORIZON_Y - 8, HORIZON_Y + 70, 12)
    rocks_prom = rocks(r, 640, 1960, GROUND_Y + 6, HORIZON_Y + 44, 11)
    fg_right = rocks(r, 1250, 1960, H - 120, H + 10, 24, ramp=150)
    fg_left = rocks(r, -20, 380, H - 110, H + 10, 22, ramp=130)
    water_glit = glitter(r)

    castle_tf = f"translate(1210 {GROUND_Y}) scale(0.80) translate(-1330 {-(GROUND_Y)})"
    castle_group = f"""
      <g transform="{castle_tf}">
      <g fill="#1d3a4d" transform="translate(3 0)">{rim}</g>
      <g fill="#0b1520">{silhouette}</g>
      <g filter="url(#glow)">{lights}</g>
      <g>{banners}</g></g>
    """

    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" xmlns:xlink="http://www.w3.org/1999/xlink">
  <defs>
    <linearGradient id="wAmber" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe3a0"/><stop offset="1" stop-color="#e58f3c"/></linearGradient>
    <linearGradient id="wWarm" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffc872"/><stop offset="1" stop-color="#c8651f"/></linearGradient>
    <linearGradient id="wTeal" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8bf0e6"/><stop offset="1" stop-color="#2a9aa0"/></linearGradient>
    <linearGradient id="wRed" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff8aa2"/><stop offset="1" stop-color="#b52f4d"/></linearGradient>
    <linearGradient id="bannerG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#9a2a45"/><stop offset="1" stop-color="#5b1324"/></linearGradient>
    <radialGradient id="roseGlow"><stop offset="0" stop-color="#ffe9b0" stop-opacity="0.65"/><stop offset="1" stop-color="#2a5a6a" stop-opacity="0.1"/></radialGradient>
    <linearGradient id="sea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#16303f"/><stop offset="0.35" stop-color="#0d1d29"/><stop offset="1" stop-color="#04090e"/></linearGradient>
    <linearGradient id="fadeRefl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0.75"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>
    <mask id="reflMask"><rect x="0" y="{HORIZON_Y}" width="{W}" height="{H - HORIZON_Y}" fill="url(#fadeRefl)"/></mask>
    <linearGradient id="mist" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7fa5b3" stop-opacity="0"/><stop offset="0.55" stop-color="#7fa5b3" stop-opacity="0.38"/><stop offset="1" stop-color="#7fa5b3" stop-opacity="0"/></linearGradient>
    <radialGradient id="vig" cx="55%" cy="46%" r="75%"><stop offset="0.55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#02050a" stop-opacity="0.82"/></radialGradient>
    <radialGradient id="moonGlow"><stop offset="0" stop-color="#cfe4f2" stop-opacity="0.35"/><stop offset="1" stop-color="#cfe4f2" stop-opacity="0"/></radialGradient>
    <filter id="glow" x="-20%" y="-20%" width="140%" height="140%">
      <feGaussianBlur stdDeviation="7" result="b1"/><feGaussianBlur in="SourceGraphic" stdDeviation="2.2" result="b2"/>
      <feMerge><feMergeNode in="b1"/><feMergeNode in="b1"/><feMergeNode in="b2"/><feMergeNode in="SourceGraphic"/></feMerge>
    </filter>
    <filter id="blur4"><feGaussianBlur stdDeviation="4"/></filter>
    <filter id="blur30"><feGaussianBlur stdDeviation="34"/></filter>
    <filter id="haze"><feGaussianBlur stdDeviation="2"/></filter>
    <filter id="ripple" x="0" y="0" width="100%" height="100%">
      <feTurbulence type="fractalNoise" baseFrequency="0.004 0.09" numOctaves="2" seed="5" result="t"/>
      <feDisplacementMap in="SourceGraphic" in2="t" scale="26" xChannelSelector="R" yChannelSelector="G"/>
      <feGaussianBlur stdDeviation="2.6 1.2"/>
    </filter>
  </defs>

  <image href="{sky}" x="0" y="0" width="{W}" height="{H}"/>
  <circle cx="{MOON_X}" cy="{MOON_Y}" r="360" fill="url(#moonGlow)"/>

  <!-- far islands -->
  <g fill="#14262f" opacity="0.9" filter="url(#haze)">{islands}</g>
  <rect x="0" y="{HORIZON_Y - 36}" width="{W}" height="60" fill="url(#mist)" opacity="0.6"/>

  <!-- sea -->
  <rect x="0" y="{HORIZON_Y}" width="{W}" height="{H - HORIZON_Y}" fill="url(#sea)"/>
  <g mask="url(#reflMask)" opacity="0.65">
    <g transform="matrix(1 0 0 -1 0 {HORIZON_Y * 2 - 12})" filter="url(#ripple)">
      <g transform="{castle_tf}"><g fill="#0b1520">{silhouette}</g><g filter="url(#glow)">{lights}</g></g>
    </g>
  </g>
  {water_glit}

  <!-- the Keep and its promontory -->
  <g fill="#050b12">{rocks_prom}{rocks_left}</g>
  {castle_group}
  <g fill="#050b12">{rocks(random.Random(2), 560, 1960, GROUND_Y + 38, HORIZON_Y + 44, 8)}</g>

  <!-- mist banks -->
  <g filter="url(#blur30)">
    <ellipse cx="1000" cy="{HORIZON_Y - 10}" rx="620" ry="42" fill="#8fb2bf" opacity="0.30"/>
    <ellipse cx="1600" cy="{HORIZON_Y + 10}" rx="520" ry="34" fill="#8fb2bf" opacity="0.26"/>
    <ellipse cx="1320" cy="{HORIZON_Y - 260}" rx="420" ry="46" fill="#5d8090" opacity="0.18"/>
    <ellipse cx="300" cy="{HORIZON_Y + 30}" rx="420" ry="28" fill="#8fb2bf" opacity="0.2"/>
  </g>

  <!-- foreground -->
  <g fill="#03070b">{fg_left}{fg_right}</g>
  <g fill="#14262f" transform="translate(2 -1)" opacity="0.55">{fg_right}</g>
  <rect width="{W}" height="{H}" fill="url(#vig)"/>
</svg>"""


def main() -> None:
    global MOON_X, MOON_Y
    mx, my = find_moon(sky_view())
    print("moon at", mx, my)
    if mx > 0:
        MOON_X, MOON_Y = mx, my
    svg = build_svg()
    out = ROOT / "assets/sprites/vesperglass_title.png"
    with sync_playwright() as p:
        browser = p.chromium.launch()
        page = browser.new_page(viewport={"width": W, "height": H})
        page.set_content(f"<html><body style='margin:0;background:#000'>{svg}</body></html>")
        page.wait_for_timeout(400)
        page.screenshot(path=str(out), clip={"x": 0, "y": 0, "width": W, "height": H})
        browser.close()
    print("wrote", out, f"{out.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
