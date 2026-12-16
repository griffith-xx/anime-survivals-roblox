"""Draws the Whip's swing flipbook: ui/vfx/WhipSwing180_4x4.png (1024 x 1024, 4 x 4 cells of 256).

Each cell shows the half circle in front of the player (the top half of the cell, the player at the cell's centre).
A bright head sweeps across it from the right end to the left end in the first frames and leaves a fading trail,
then the whole arc fades. The arc is a crescent: thick in the middle, a point at each end, with a soft glow and a
thin second line inside it. White on transparent, so Color can tint it (the roblox-vfx skill's `glow` look).

    python scripts/make_whip_swing.py ui/vfx/WhipSwing180_4x4.png
"""

from __future__ import annotations

import sys

import numpy as np
from PIL import Image

CELL, GRID = 256, 4
OUTER = 0.45  # outer radius of the arc, as a share of the cell (Config.Weapons.Whip.Fx.Swing.Radius)
THICK = 0.11  # thickness of the crescent in the middle, share of the cell (2026-12-16: 0.17 sat too close to the player)
SWEEP_FRAMES = 9  # frames the head takes to cross; the rest hold and fade
TRAIL = 0.55  # share of the half circle the bright trail covers behind the head


def smooth(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def frame(k: int) -> np.ndarray:
    ys, xs = np.mgrid[0:CELL, 0:CELL].astype(np.float32)
    dx, dy = (xs + 0.5) / CELL - 0.5, 0.5 - (ys + 0.5) / CELL  # centre of the cell, y up
    r = np.hypot(dx, dy)
    # u runs 0 at the right end of the half circle to 1 at the left end, through the top
    u = np.arctan2(dy, dx) / np.pi
    upper = (dy >= 0).astype(np.float32)
    taper = np.sin(np.pi * np.clip(u, 0, 1)) ** 0.7
    inner = OUTER - THICK * taper
    aa = 1.2 / CELL
    body = smooth(OUTER - r, -aa, aa) * smooth(r - inner, -aa, aa) * upper
    line_r = OUTER - THICK * 1.25 * taper  # a thin second line inside the crescent
    line = smooth(0.012 - np.abs(r - line_r), -aa, aa) * upper * 0.8
    halo = np.exp(-np.maximum(r - OUTER, 0) / 0.035) * smooth(r - inner, -0.05, 0) * upper * 0.45
    arc = np.clip(body + line + halo, 0, 1)
    if k < SWEEP_FRAMES:
        head = 1 - (1 - (k + 1) / SWEEP_FRAMES) ** 2  # eases out
        behind = head - u  # how far behind the head this part is
        reveal = np.clip(1 - behind / TRAIL, 0.3, 1) * smooth(behind, 0, 0.05)  # bright just behind a soft head, fading back
        return arc * reveal
    fade = 1 - (k - SWEEP_FRAMES + 1) / (GRID * GRID - SWEEP_FRAMES + 1)
    return arc * 0.35 * max(fade, 0)


def main(out: str) -> None:
    sheet = np.zeros((CELL * GRID, CELL * GRID, 4), np.uint8)
    sheet[..., :3] = 255
    for k in range(GRID * GRID):
        r, c = divmod(k, GRID)
        sheet[r * CELL : (r + 1) * CELL, c * CELL : (c + 1) * CELL, 3] = (frame(k) * 255).astype(np.uint8)
    Image.fromarray(sheet, "RGBA").save(out)
    print("wrote", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "ui/vfx/WhipSwing180_4x4.png")
