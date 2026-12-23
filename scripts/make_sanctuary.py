"""Draws the Sanctuary's three pictures, colour baked in (ui/vfx):

SanctuaryRing.png (1024 x 1024): the outer circle, two double rings with a band of made-up script between them, eight
diamonds, and a faint gold floor inside.
SanctuaryLotus.png (1024 x 1024): the inner seal, a lotus of eight petals inside two turned squares.
SanctuaryTalisman.png (256 x 512): one paper talisman with a red border and made-up script.

    python scripts/make_sanctuary.py ui/vfx
"""

from __future__ import annotations

import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

S = 1024
C = S / 2
CORE, GOLD, DEEP = (255, 250, 220), (255, 200, 55), (225, 105, 0)
RAND = random.Random(7)  # the same script every run


def at(angle: float, radius: float) -> tuple[float, float]:
    return C + math.cos(angle) * radius, C + math.sin(angle) * radius


def circle(d: ImageDraw.ImageDraw, radius: float, width: int) -> None:
    d.ellipse((C - radius, C - radius, C + radius, C + radius), outline=255, width=width)


def glyph(size: int, width: int) -> Image.Image:
    """A made-up character: a few straight strokes on a 3 x 4 grid. It says nothing in any script."""
    cell = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(cell)
    point = lambda: (size * (0.15 + 0.35 * RAND.randrange(3)), size * (0.1 + 0.265 * RAND.randrange(4)))
    for _ in range(RAND.randrange(4, 6)):
        a = point()
        b = point()
        b = (b[0], a[1]) if RAND.random() < 0.5 else (a[0], b[1])  # level or upright
        if a == b:
            b = (a[0] + size * 0.35, a[1])
        d.line((a, b), fill=255, width=width)
    return cell


def colour(lines: Image.Image, floor: Image.Image | None = None) -> Image.Image:
    """The line mask as gold light: a pale heart on each line, a deep orange halo round it that reads on a light floor."""
    halo = lines.filter(ImageFilter.GaussianBlur(lines.width / 110)).point(lambda a: min(255, int(a * 2.2)))
    body = lines.filter(ImageFilter.GaussianBlur(lines.width / 700))
    heart = lines.filter(ImageFilter.MinFilter(3))
    out = Image.new("RGB", lines.size, DEEP)
    out.paste(Image.new("RGB", lines.size, GOLD), mask=body)
    out.paste(Image.new("RGB", lines.size, CORE), mask=heart)
    alpha = ImageChops.lighter(body, halo.point(lambda a: int(a * 0.75)))
    if floor is not None:
        alpha = ImageChops.lighter(alpha, floor)
    out.putalpha(alpha)
    return out


def ring() -> Image.Image:
    lines = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(lines)
    for radius, width in ((478, 14), (452, 5), (366, 5), (340, 11)):
        circle(d, radius, width)
    for k in range(32):
        a = k * math.tau / 32
        mark = glyph(56, 6).rotate(-math.degrees(a) - 90, resample=Image.BICUBIC, expand=True)
        x, y = at(a, 409)
        lines.paste(255, (int(x - mark.width / 2), int(y - mark.height / 2)), mark)
    for k in range(8):
        a = k * math.tau / 8
        d.polygon([at(a, 508), at(a + 0.045, 478), at(a, 440), at(a - 0.045, 478)], fill=255)
    # A faint floor of light, stronger towards the rim.
    floor = Image.new("L", (S, S), 0)
    f = ImageDraw.Draw(floor)
    for i in range(48):
        radius = 478 * (1 - i / 48)
        f.ellipse((C - radius, C - radius, C + radius, C + radius), fill=int(18 + 60 * (radius / 478) ** 4))
    return colour(lines, floor)


def lotus() -> Image.Image:
    lines = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(lines)
    for turn in (0, math.pi / 4):
        square = [at(turn + k * math.pi / 2, 470) for k in range(4)]
        d.line(square + [square[0]], fill=255, width=7, joint="curve")

    def petal(a: float, inner: float, outer: float, half: float, width: int) -> None:
        side = []
        for i in range(21):
            t = i / 20
            side.append((inner + (outer - inner) * t, half * math.sin(math.pi * t) ** 0.8 * (1 - 0.35 * t)))
        shape = [at(a + s, r) for r, s in side] + [at(a - s, r) for r, s in reversed(side)]
        d.line(shape + [shape[0]], fill=255, width=width, joint="curve")

    for k in range(8):
        petal(k * math.tau / 8, 110, 385, 0.36, 10)
        petal(k * math.tau / 8 + math.tau / 16, 110, 290, 0.3, 7)
    circle(d, 110, 10)
    circle(d, 78, 5)
    return colour(lines)


def talisman() -> Image.Image:
    w, h = 256, 512
    paper = [(48, 24), (208, 24), (208, 456), (176, 488), (128, 462), (80, 488), (48, 456)]
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon(paper, fill=255)
    halo = mask.filter(ImageFilter.GaussianBlur(16)).point(lambda a: int(a * 0.9))
    out = Image.new("RGB", (w, h), (255, 185, 40))
    out.paste((255, 236, 150), mask=mask)
    d = ImageDraw.Draw(out)
    d.line(paper + [paper[0]], fill=(190, 40, 35), width=12, joint="curve")
    d.ellipse((98, 60, 158, 120), outline=(190, 40, 35), width=9)
    for i in range(4):
        mark = glyph(92, 10)
        out.paste((120, 20, 25), (82, 140 + i * 76), mark)
    out.putalpha(ImageChops.lighter(mask, halo))
    return out


def main(folder: str) -> None:
    ring().save(f"{folder}/SanctuaryRing.png")
    lotus().save(f"{folder}/SanctuaryLotus.png")
    talisman().save(f"{folder}/SanctuaryTalisman.png")
    print("wrote", folder)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "ui/vfx")
