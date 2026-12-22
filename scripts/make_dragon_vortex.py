"""Draws Dragon Slash's vortex flipbooks: ui/vfx/DragonVortex_4x4.png (the body) and ui/vfx/DragonVortexCore_4x4.png
(its thin bright core), 1024 x 1024 each, 4 x 4 cells of 256, the player at each cell's centre.

The whole circle round the player: a small swirl at the centre winds up, wind arms curl out from it in a spiral to the
edge, a big tapered slash runs once round the whole circle with a bright head, then a thin shock ring opens at the edge,
specks are blown out and everything thins away. The body sheet is drawn wide and soft, the core sheet only the middle
line of each stroke; the game draws the body purple and the core pale lilac on top (two tones, the anime look). White
on transparent, so Color tints them (the roblox-vfx skill's `glow` look). Owner, 2026-12-22: "beautiful and grand".

    python scripts/make_dragon_vortex.py ui/vfx
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

CELL, GRID = 256, 4
FRAMES = GRID * GRID
OUTER = 0.46  # the edge of the circle that hits, share of the cell (Config.Weapons.DragonSlash.Fx Radius)
ARMS = 6  # spiral wind arms
TWIST = 2.4  # radians an arm turns from the centre to the edge
CORE = 0.35  # the core sheet draws this share of each stroke's width

ys, xs = np.mgrid[0:CELL, 0:CELL].astype(np.float32)
DX, DY = (xs + 0.5) / CELL - 0.5, 0.5 - (ys + 0.5) / CELL  # centre of the cell, y up
R = np.hypot(DX, DY)
THETA = np.arctan2(DY, DX)
TAU = 2 * np.pi


def smooth(x, lo, hi):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def line(dist, width):
    """1 on a stroke's middle line, falling to 0 at `width` from it."""
    return smooth(width - np.abs(dist), 0, width)


def phase(k, start, end):
    return (k - start) / (end - start)


def swirl(k, w):
    # frames 0-5: a tight bright swirl at the centre that winds up and fades as the arms leave it
    t = phase(k, 0, 6)
    if not 0 <= t < 1:
        return 0
    spin = THETA - 9 * R / 0.1 - t * 4
    arms = 0.5 + 0.5 * np.cos(3 * spin)
    disk = smooth(0.09 * (0.6 + t) - R, 0, 0.04)
    return disk * smooth(arms, 1 - 0.5 * w, 1) * np.sin(np.pi * min(t * 1.3, 1)) * 0.9


def arms(k, w):
    # frames 1-12: spiral arms curl out from the centre to the edge, turning as they go
    t = phase(k, 1, 12)
    if not 0 < t < 1:
        return 0
    ease = 1 - (1 - t) ** 2
    head = 0.06 + (OUTER * 1.02 - 0.06) * ease  # how far out the arms' heads have reached
    length = 0.22
    along = (R - (head - length)) / length  # 0 at an arm's tail, 1 at its head
    shape = smooth(along, 0, 0.5) * smooth(1 - along, 0, 0.12)
    out = np.zeros_like(R)
    for i in range(ARMS):
        centre = i * TAU / ARMS + t * 1.6 + TWIST * R / OUTER  # the arm's angle at this radius
        d = (THETA - centre + np.pi) % TAU - np.pi
        width = (0.006 + 0.016 * np.clip(along, 0, 1)) * w
        out = np.maximum(out, line(d * np.maximum(R, 0.02), width))
    return out * shape * (1 - smooth(t, 0.65, 1)) * 0.85


def slash(k, w, start=2, at=0.95, size=1.0, bright_max=1.0):
    # frames 2-15: a big tapered slash runs once round the whole circle, head first, then the full ring thins away
    t = phase(k, start, start + 8)
    if t <= 0:
        return 0
    # how far round the head has run: once round, easing out, then on more slowly while it fades
    sweep = TAU * (1 - (1 - t) ** 2) if t < 1 else TAU + (t - 1) * np.pi * 1.2
    swept = (THETA % TAU) <= sweep  # nothing ahead of the head on its first lap
    behind = np.where(swept, (sweep - (THETA % TAU)) % TAU, TAU)  # angle behind the head
    trail = 1.4 * np.pi
    head = 1 - smooth(t, 1, 1.7)  # the bright head and trail fade after the first lap
    bright = np.clip(1 - behind / trail, 0, 1) * smooth(behind, 0, 0.12) * head  # a soft tip, no hard cut
    # the part already swept stays faintly drawn; on the first lap its start fades in, so there is no seam where it began
    rest = 0.35 * swept * (smooth(THETA % TAU, 0, 0.8) if t < 1 else 1)
    level = np.maximum(bright, rest)
    thick = (0.014 + 0.045 * np.clip(1 - behind / trail, 0, 1) ** 1.5) * w * size  # thick at the head, thin down the tail
    radius = OUTER * at - 0.004 * np.sin(THETA * 3)  # a slight wave, so it reads as wind, not a blade
    stroke = line(R - radius + thick * 0.4, thick + 0.004 * w)  # the thick side grows inward, the outer edge stays round
    fade = 1 - smooth(phase(k, start + 7, start + 14), 0, 1)
    return stroke * level * fade * bright_max


def air(k):
    # frames 2-12: a faint disc of moving air under everything, strongest toward the edge (body sheet only)
    t = phase(k, 2, 12)
    if not 0 < t < 1:
        return 0
    reach = 0.06 + (OUTER - 0.06) * (1 - (1 - min(t * 2, 1)) ** 2)  # opens out with the arms
    return smooth(R, 0.05, OUTER) * smooth(reach - R, 0, 0.03) * np.sin(np.pi * t) * 0.18


def shock(k, w):
    # frames 8-15: a thin ring opens just past the edge and fades
    t = phase(k, 8, 15)
    if not 0 <= t < 1:
        return 0
    radius = OUTER * (0.92 + 0.12 * (1 - (1 - t) ** 2))
    return line(R - radius, 0.008 * w * (1 - 0.5 * t)) * (1 - t) * 0.8


def specks(k, w):
    # bits blown out from the slash's line, from frame 5
    rng = np.random.default_rng(11)
    out = np.zeros_like(R)
    for _ in range(18):
        ang = rng.uniform(0, TAU)
        start = rng.uniform(4, 8)
        t = (k - start) / 8
        if not 0 < t < 1:
            continue
        r = OUTER * (0.75 + 0.3 * t) * rng.uniform(0.9, 1.05)
        a = ang + 0.4 * t
        size = (0.008 * (1 - t) + 0.003) * w
        out = np.maximum(out, line(np.hypot(DX - r * np.cos(a), DY - r * np.sin(a)), size) * (1 - t))
    return out


def frame(k, w):
    a = np.maximum.reduce([np.zeros_like(R) + swirl(k, w), np.zeros_like(R) + arms(k, w)])
    a = np.maximum(a, slash(k, w))
    a = np.maximum(a, slash(k, w, start=3, at=0.78, size=0.6, bright_max=0.7))  # a second, smaller slash inside
    if w == 1.0:
        a = np.maximum(a, air(k))
    a = np.maximum(a, shock(k, w))
    a = np.maximum(a, specks(k, w))
    return np.clip(a, 0, 1)


def sheet(w):
    out = np.zeros((CELL * GRID, CELL * GRID, 4), np.uint8)
    out[..., :3] = 255
    for k in range(FRAMES):
        r, c = divmod(k, GRID)
        out[r * CELL : (r + 1) * CELL, c * CELL : (c + 1) * CELL, 3] = (frame(k, w) * 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def main(folder: str) -> None:
    for name, w in (("DragonVortex_4x4.png", 1.0), ("DragonVortexCore_4x4.png", CORE)):
        path = Path(folder) / name
        sheet(w).save(path)
        print("wrote", path)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "ui/vfx")
