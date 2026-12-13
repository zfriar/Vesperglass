"""Render the Keep's stained-glass window and Seam Banner to transparent PNGs.

Outputs:
  assets/sprites/stained_window.png   1024x1208 (matches the 3.9 x 4.6 m wall quad)
  assets/sprites/stained_window_<w>.png  the same window as a narrower lancet,
      for each width in LANCET_WIDTHS (1208 high): the Keep's windows pick the
      nearest shape, so no window stretches the glass (spec 003 LOOK-7)
  assets/sprites/seam_banner.png      512x1024  (matches the 1:2 banner quad)

Both are authored as SVG (original designs built on the Fourfold Rose) and
rasterised with Playwright/Chromium so lead cames, glass variation and
the alpha silhouette come out crisp.
"""
from __future__ import annotations

import math
import random

from playwright.sync_api import sync_playwright

from art_common import ROOT

GLASS = {
    "teal":  ("#2f9aa0", "#79e6dc"),
    "ox":    ("#9c2c47", "#e96a86"),
    "amber": ("#c98a2e", "#ffdc8e"),
    "blue":  ("#21487f", "#5a98e0"),
    "pale":  ("#8fb8b2", "#e4fbf2"),
}
LEAD = "#0d1115"


def grad_defs() -> str:
    out = []
    for name, (edge, centre) in GLASS.items():
        out.append(
            f'<radialGradient id="g_{name}" cx="50%" cy="46%" r="70%">'
            f'<stop offset="0" stop-color="{centre}"/>'
            f'<stop offset="1" stop-color="{edge}"/></radialGradient>'
        )
    return "".join(out)


def pane(path: str, colour: str) -> str:
    return (f'<path d="{path}" fill="url(#g_{colour})" stroke="{LEAD}" stroke-width="9" '
            f'stroke-linejoin="round" filter="url(#glassgrain)"/>')


def diamond_path(cx: float, cy: float, rx: float, ry: float) -> str:
    return f"M{cx} {cy - ry}L{cx + rx} {cy}L{cx} {cy + ry}L{cx - rx} {cy}Z"


def rose(cx: float, cy: float, r: float) -> str:
    """Fourfold Rose: four petals around an empty dark centre."""
    parts = []
    specs = [(0, "teal"), (90, "ox"), (180, "amber"), (270, "teal")]
    for angle, colour in specs:
        rad = math.radians(angle)
        px, py = cx + math.sin(rad) * r * 0.62, cy - math.cos(rad) * r * 0.62
        petal = (f"M0 {-r * 0.30}C{r * 0.42} {-r * 0.52} {r * 0.42} {-r * 0.98} 0 {-r}"
                 f"C{-r * 0.42} {-r * 0.98} {-r * 0.42} {-r * 0.52} 0 {-r * 0.30}Z")
        parts.append(f'<g transform="translate({cx} {cy}) rotate({angle})">{pane(petal, colour)}</g>')
    parts.append(f'<path d="{diamond_path(cx, cy, r * 0.27, r * 0.27)}" fill="#0b1a24" stroke="{LEAD}" stroke-width="8"/>')
    parts.append(f'<circle cx="{cx}" cy="{cy}" r="{r * 1.08}" fill="none" stroke="{LEAD}" stroke-width="10"/>')
    return "".join(parts)


# The lancets' widths in pixels at 1208 high: aspects 0.26, 0.38, 0.56, 0.76
# (the full window, 1024, is 0.85). Each window quad takes the nearest one.
LANCET_WIDTHS = (314, 459, 676, 918)


def _arch(left: float, right: float, top: float, radius: float, bottom: float) -> tuple[str, float]:
    """A pointed arch from `left` to `right` with its apex at `top`: the path
    and the height where the arcs spring from the jambs."""
    half = (right - left) / 2
    spring = top + math.sqrt(radius * radius - (radius - half) ** 2)
    mid = (left + right) / 2
    path = (f"M{left:g} {bottom:g}L{left:g} {spring:g}A{radius:g} {radius:g} 0 0 1 {mid:g} {top:g}"
            f"A{radius:g} {radius:g} 0 0 1 {right:g} {spring:g}L{right:g} {bottom:g}Z")
    return path, spring


def stained_window_svg(W: int = 1024) -> str:
    """The window at width W (1208 high). At 1024 it is the original window,
    pixel for pixel; narrower, the arch, the oculus and its ring scale with
    the width, and the lattice keeps its pane size, so a lancet has fewer panes."""
    rnd = random.Random(7)
    H = 1208
    if W == 1024:
        arch = "M40 1168L40 700A617 617 0 0 1 512 100A617 617 0 0 1 984 700L984 1168Z"
        inner = "M80 1128L80 700A577 577 0 0 1 512 141.5A577 577 0 0 1 944 700L944 1128Z"
        inner_top, oculus = 141.5, 206.0
    else:
        # The same arch proportions: radius 0.654 of the span, apex at 100.
        radius = 0.654 * (W - 80)
        arch, spring = _arch(40, W - 40, 100, radius, 1168)
        inner_radius = radius - 40
        inner_half = (W - 160) / 2
        inner_top = spring - math.sqrt(inner_radius ** 2 - (inner_radius - inner_half) ** 2)
        inner = (f"M80 1128L80 {spring:g}A{inner_radius:g} {inner_radius:g} 0 0 1 {W / 2:g} {inner_top:g}"
                 f"A{inner_radius:g} {inner_radius:g} 0 0 1 {W - 80:g} {spring:g}L{W - 80:g} 1128Z")
        oculus = min(206.0, (W - 160) / 2 - 10)  # inside the inner jambs
    cx = W / 2
    cy = inner_top + oculus + 24.5
    k = oculus / 206.0
    weights = ["teal", "teal", "ox", "ox", "amber", "blue", "blue", "pale"]
    body = []

    # Diamond lattice across the whole arch (clipped to the inset arch)
    step_x, step_y = 100, 120
    row = 0
    y = 130.0
    while y < 1170:
        x = 30 + (step_x / 2 if row % 2 else 0)
        while x < W - 24:
            colour = rnd.choice(weights)
            body.append(pane(diamond_path(x, y, step_x / 2, step_y / 2), colour))
            x += step_x
        y += step_y / 2
        row += 1

    # Rose oculus: deep blue glass ring, lead surround, luminous backing
    body.append(f'<circle cx="{cx:g}" cy="{cy:g}" r="{206 * k:g}" fill="{LEAD}"/>')
    body.append(f'<circle cx="{cx:g}" cy="{cy:g}" r="{190 * k:g}" fill="url(#g_blue)" stroke="#0d1115" stroke-width="10"/>')
    body.append(f'<circle cx="{cx:g}" cy="{cy:g}" r="{168 * k:g}" fill="url(#g_pale)" opacity="0.55"/>')
    body.append(rose(cx, cy, 164 * k))
    for ang in range(0, 360, 45):
        rad = math.radians(ang)
        bx, by = cx + math.sin(rad) * 190 * k, cy - math.cos(rad) * 190 * k
        body.append(f'<circle cx="{bx:.1f}" cy="{by:.1f}" r="{13 * k:g}" fill="url(#g_amber)" stroke="{LEAD}" stroke-width="6"/>')

    defs = f"""
    <defs>
      {grad_defs()}
      <filter id="glassgrain" x="0" y="0" width="100%" height="100%">
        <feTurbulence type="fractalNoise" baseFrequency="0.035 0.05" numOctaves="3" seed="4" result="n"/>
        <feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 0.9 -0.1" result="a"/>
        <feComposite in="SourceGraphic" in2="a" operator="arithmetic" k1="0.35" k2="0.92" k3="0" k4="0"/>
      </filter>
      <linearGradient id="brass" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0" stop-color="#d9b97b"/><stop offset="0.5" stop-color="#9a7845"/><stop offset="1" stop-color="#5f4727"/>
      </linearGradient>
      <clipPath id="innerclip"><path d="{inner}"/></clipPath>
    </defs>"""
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
    {defs}
    <path d="{arch}" fill="{LEAD}"/>
    <g clip-path="url(#innerclip)">{''.join(body)}</g>
    <path d="{inner}" fill="none" stroke="{LEAD}" stroke-width="18"/>
    <path d="{arch}" fill="none" stroke="url(#brass)" stroke-width="30"/>
    <path d="{arch}" fill="none" stroke="#f0d9a2" stroke-width="3" opacity="0.55" transform="translate(-6 0)"/>
    <path d="M40 1168H{W - 40}" stroke="url(#brass)" stroke-width="34"/>
    </svg>"""


def banner_svg() -> str:
    W, H = 512, 1024
    cloth = "M64 118L448 118L448 880L256 984L64 880Z"
    border = "M80 134L432 134L432 868L256 962L80 868Z"
    fringe = "".join(
        f'<line x1="{x}" y1="{y0}" x2="{x}" y2="{y0 + 26}" stroke="#c9a566" stroke-width="3"/>'
        for x, y0 in [(64 + i * 16 + 8, 880 + (i * 16 + 8) * 96 / 192) for i in range(12)]
        + [(256 + i * 16 + 8, 984 - (i * 16 + 8) * 104 / 192) for i in range(12)]
    )
    petals = []
    for angle, colour in [(0, "#2f9aa0"), (90, "#c24d68"), (180, "#d9aa55"), (270, "#2f9aa0")]:
        petals.append(
            f'<g transform="translate(256 470) rotate({angle})"><path d="M0 -26C34 -44 34 -92 0 -112'
            f'C-34 -92 -34 -44 0 -26Z" fill="{colour}" stroke="#0e1114" stroke-width="5"/></g>')
    folds = "".join(
        f'<rect x="{64 + i * 48}" y="118" width="24" height="880" fill="#000" opacity="{0.10 + 0.06 * (i % 2)}"/>'
        for i in range(8)
    )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
    <defs>
      <linearGradient id="cloth" x1="0" y1="0" x2="1" y2="0">
        <stop offset="0" stop-color="#5a1424"/><stop offset="0.5" stop-color="#8e2a42"/><stop offset="1" stop-color="#4e1120"/>
      </linearGradient>
      <linearGradient id="brassrod" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#e3c78d"/><stop offset="0.5" stop-color="#a07d48"/><stop offset="1" stop-color="#5d4527"/>
      </linearGradient>
      <filter id="weave" x="0" y="0" width="100%" height="100%">
        <feTurbulence type="fractalNoise" baseFrequency="0.9 0.35" numOctaves="2" seed="9" result="n"/>
        <feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 0.5 0.55" result="a"/>
        <feComposite in="SourceGraphic" in2="a" operator="arithmetic" k1="0.55" k2="0.62" k3="0" k4="0"/>
      </filter>
      <clipPath id="cl"><path d="{cloth}"/></clipPath>
    </defs>
    <path d="{cloth}" fill="url(#cloth)" filter="url(#weave)"/>
    <g clip-path="url(#cl)">{folds}</g>
    <path d="{border}" fill="none" stroke="#c9a566" stroke-width="7"/>
    <path d="{cloth}" fill="none" stroke="#7c5c2d" stroke-width="5"/>
    <rect x="66" y="120" width="380" height="44" fill="#000" opacity="0.28"/>
    {fringe}
    <circle cx="256" cy="470" r="150" fill="#0f1c26" opacity="0.55"/>
    <circle cx="256" cy="470" r="150" fill="none" stroke="#c9a566" stroke-width="5"/>
    {''.join(petals)}
    <path d="M256 444L282 470L256 496L230 470Z" fill="#0b1a24" stroke="#c9a566" stroke-width="4"/>
    <path d="M256 770l16 22l-16 22l-16 -22z" fill="#c9a566"/>
    <rect x="34" y="92" width="444" height="30" rx="15" fill="url(#brassrod)"/>
    <circle cx="30" cy="107" r="22" fill="url(#brassrod)"/><circle cx="482" cy="107" r="22" fill="url(#brassrod)"/>
    <rect x="248" y="40" width="16" height="60" fill="url(#brassrod)"/>
    </svg>"""


def render(svg: str, width: int, height: int, out_rel: str) -> None:
    html = f"<html><body style='margin:0;background:transparent'>{svg}</body></html>"
    with sync_playwright() as p:
        browser = p.chromium.launch()
        page = browser.new_page(viewport={"width": width, "height": height})
        page.set_content(html)
        out = ROOT / out_rel
        out.parent.mkdir(parents=True, exist_ok=True)
        page.screenshot(path=str(out), omit_background=True,
                        clip={"x": 0, "y": 0, "width": width, "height": height})
        browser.close()
    print("wrote", out)


def main() -> None:
    render(stained_window_svg(), 1024, 1208, "assets/sprites/stained_window.png")
    for width in LANCET_WIDTHS:
        render(stained_window_svg(width), width, 1208, f"assets/sprites/stained_window_{width}.png")
    render(banner_svg(), 512, 1024, "assets/sprites/seam_banner.png")


if __name__ == "__main__":
    main()
