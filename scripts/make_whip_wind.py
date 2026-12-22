"""Draws the Whip's wind flipbook: ui/vfx/WhipWind90_4x4.png (1024 x 1024, 4 x 4 cells of 256).

A light gust across the 90 degree wedge in front of the player (the cell's up is the facing, the player at its
centre): a few thin, wavy wind streaks at different distances run from the right side to the left one after the
other, each a short tapered wisp that travels and thins out, over a faint band of air, with a few specks blown
along. White on transparent, so Color tints it (the roblox-vfx skill's `soft` look). Replaces the solid crescent
of make_whip_swing.py (owner, 2026-12-22: "a light wind"); Dragon Slash still uses that one.

    python scripts/make_whip_wind.py ui/vfx/WhipWind90_4x4.png
"""

from __future__ import annotations

import sys

import numpy as np
from PIL import Image

CELL, GRID = 256, 4
FRAMES = GRID * GRID
OUTER = 0.46  # farthest streak, share of the cell (Config.Weapons.Whip.Fx.Swing.Radius = 2 * OUTER)
SPAN = (np.radians(30), np.radians(150))  # where a wisp runs, a little past the 45-135 degree hit wedge
# Each streak: distance (share of OUTER), width, start frame, frames to cross, length (share of SPAN), wobble, brightness
STREAKS = [
    (1.00, 0.014, 0, 9, 0.45, 0.012, 0.85),
    (0.84, 0.011, 1, 9, 0.38, 0.016, 0.70),
    (0.68, 0.009, 3, 9, 0.32, 0.012, 0.55),
    (0.92, 0.007, 5, 9, 0.30, 0.010, 0.40),
]
SPECKS = 7


def smooth(x, lo, hi):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


ys, xs = np.mgrid[0:CELL, 0:CELL].astype(np.float32)
DX, DY = (xs + 0.5) / CELL - 0.5, 0.5 - (ys + 0.5) / CELL  # centre of the cell, y up
R = np.hypot(DX, DY)
# u runs 0 at the right end of the span to 1 at its left end
U = (np.arctan2(DY, DX) - SPAN[0]) / (SPAN[1] - SPAN[0])
INSIDE = smooth(U, -0.04, 0.04) * smooth(1 - U, -0.04, 0.04) * (DY > 0)  # only over the span, nothing behind


def streak(k, dist, width, start, cross, length, wobble, bright):
    t = (k - start) / cross  # 0 when the head enters, 1 when the tail leaves
    if t <= 0 or t >= 1.25:
        return 0
    head = t * (1 + length)  # the head runs from 0 past 1 so the tail leaves too
    tail = head - length
    along = (U - tail) / length  # 0 at the tail, 1 at the head
    shape = smooth(along, 0, 0.6) * smooth(1 - along, 0, 0.08)  # long soft tail, short head
    radius = OUTER * dist + wobble * np.sin(U * 9 + dist * 7)
    thin = width * (0.35 + 0.65 * np.clip(along, 0, 1))  # thicker toward the head
    core = smooth(thin - np.abs(R - radius), 0, thin)
    fade = 1 - smooth(t, 0.7, 1.25)  # thins out as it leaves
    return core * shape * fade * bright


def air(k):
    # a faint wide band of moving air under the streaks, brightest just behind the first wisp
    t = k / 12
    if t >= 1:
        return 0
    band = smooth(0.06 - np.abs(R - OUTER * 0.84), 0, 0.06)
    reach = smooth(t * 1.4 - U, -0.05, 0.25)
    return band * reach * (1 - t) * 0.16


def specks(k):
    rng = np.random.default_rng(7)
    out = np.zeros_like(R)
    for _ in range(SPECKS):
        dist = OUTER * rng.uniform(0.6, 1.05)
        start = rng.uniform(0, 5)
        t = (k - start) / 10
        if t <= 0 or t >= 1:
            continue
        ang = SPAN[0] + (SPAN[1] - SPAN[0]) * (t * 1.1)
        r = dist + 0.03 * t  # blown slightly outward
        cx, cy = r * np.cos(ang), r * np.sin(ang)
        size = 0.006 * (1 - t) + 0.002
        out = np.maximum(out, smooth(size - np.hypot(DX - cx, DY - cy), 0, size) * (1 - t) * 0.7)
    return out


def frame(k):
    a = air(k) + specks(k)
    for s in STREAKS:
        a = a + streak(k, *s)
    return np.clip(a * INSIDE, 0, 1)


def main(out: str) -> None:
    sheet = np.zeros((CELL * GRID, CELL * GRID, 4), np.uint8)
    sheet[..., :3] = 255
    for k in range(FRAMES):
        r, c = divmod(k, GRID)
        sheet[r * CELL : (r + 1) * CELL, c * CELL : (c + 1) * CELL, 3] = (frame(k) * 255).astype(np.uint8)
    Image.fromarray(sheet, "RGBA").save(out)
    print("wrote", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "ui/vfx/WhipWind90_4x4.png")
