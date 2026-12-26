"""Regenerates the Nadi logo files in docs/assets.

The mark is a set of streamlines parting around a disc. The curves are the stream function of
ideal flow past a cylinder, psi = y * (1 - R^2 / r^2), sampled at evenly spaced levels.

Run from the repository root: python3 scripts/logo.py
"""

import math
import pathlib

INK, PAPER = "#111418", "#F6F4EF"
SIZE = 512
CENTER = SIZE / 2
SAMPLE_STEP = 2
FONT = "'Avenir Next', 'Helvetica Neue', Helvetica, Arial, sans-serif"

FINE = {"levels": [18 + 25 * k for k in range(8)], "stroke": 5, "stone": 46, "field": 206}
BOLD = {"levels": [30 + 46 * k for k in range(4)], "stroke": 14, "stone": 52, "field": 176}


def streamline(level: float, stone: float, field: float) -> str:
    points = []
    x = -field
    while x <= field:
        low, high = math.sqrt(max(stone**2 - x**2, 0.0)), 2 * field
        for _ in range(50):
            mid = (low + high) / 2
            if mid * (1 - stone**2 / (x**2 + mid**2)) < abs(level):
                low = mid
            else:
                high = mid
        y = math.copysign(low, level)
        if x**2 + y**2 <= field**2:
            points.append(f"{CENTER + x:.1f} {CENTER - y:.1f}")
        x += SAMPLE_STEP
    return "M" + " L".join(points)


def mark(levels, stroke, stone, field, colour: str) -> str:
    lines = "\n".join(
        f'<path d="{streamline(sign * level, stone, field)}"/>'
        for level in levels
        for sign in (1, -1)
    )
    return (
        f'<g fill="none" stroke="{colour}" stroke-width="{stroke}" stroke-linecap="round" '
        f'stroke-linejoin="round">\n{lines}\n</g>\n'
        f'<circle cx="{CENTER}" cy="{CENTER}" r="{stone - stroke}" fill="{colour}"/>'
    )


def square(body: str, background: str | None, corner: int) -> str:
    plate = f'<rect width="{SIZE}" height="{SIZE}" rx="{corner}" fill="{background}"/>\n' if background else ""
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {SIZE} {SIZE}" role="img" '
        f'aria-label="Nadi mark: a stream parting around a stone">\n{plate}{body}\n</svg>\n'
    )


def banner() -> str:
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1280 400" role="img" aria-label="Nadi. Liquid fitness tracking.">
<rect width="1280" height="400" rx="24" fill="{PAPER}"/>
<g transform="translate(110 44) scale(0.61)">
{mark(colour=INK, **FINE)}
</g>
<text x="500" y="226" fill="{INK}" font-family="{FONT}" font-size="118" font-weight="500" letter-spacing="14">nadi</text>
<text x="506" y="282" fill="{INK}" fill-opacity="0.62" font-family="{FONT}" font-size="25" letter-spacing="5">LIQUID FITNESS TRACKING</text>
</svg>
"""


assets = pathlib.Path("docs/assets")
assets.mkdir(parents=True, exist_ok=True)
(assets / "mark.svg").write_text(square(mark(colour=PAPER, **BOLD), INK, corner=112))
(assets / "mark-fine.svg").write_text(square(mark(colour=INK, **FINE), None, corner=0))
(assets / "app-icon.svg").write_text(square(mark(colour=PAPER, **BOLD), INK, corner=0))
(assets / "banner.svg").write_text(banner())
