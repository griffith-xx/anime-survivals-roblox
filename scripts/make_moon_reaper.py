"""Draws the Moon Reaper's two pictures, colour baked in (ui/vfx):

MoonMoon.png (256 x 256): one glowing crescent moon, white at the heart and blue at the rim, with a soft halo.
MoonSweep240_4x4.png (1024 x 1024, 4 x 4 cells of 256): the 240 degrees in front of the player (up is the facing, the
player at the cell's centre) as a broad purple brush stroke: a bright head sweeps from the right end to the left end,
leaving fine streaks that then fade.

    python scripts/make_moon_reaper.py ui/vfx
"""

from __future__ import annotations

import sys

import numpy as np
from PIL import Image

CELL, GRID = 256, 4
OUTER = 0.45  # outer radius of the sweep, share of the cell (Config.Weapons.MoonReaper.SweepFx.Radius)
THICK = 0.23  # its width in the middle, share of the cell
ARC = 240  # degrees (Config.Weapons.MoonReaper.Arc)
SWEEP_FRAMES = 6  # frames the head takes to cross; the rest hold and fade


def smooth(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def grid(size: int) -> tuple[np.ndarray, np.ndarray]:
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)
    return (xs + 0.5) / size - 0.5, 0.5 - (ys + 0.5) / size  # centre of the picture, y up


def mix(a: tuple, b: tuple, t: np.ndarray) -> np.ndarray:
    return np.array(a, np.float32) + (np.array(b, np.float32) - np.array(a, np.float32)) * t[..., None]


def picture(rgb: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    return np.dstack([rgb, np.clip(alpha, 0, 1) * 255]).astype(np.uint8)


def moon(size: int = 256) -> np.ndarray:
    dx, dy = grid(size)
    aa = 1.2 / size
    outer = 0.38 - np.hypot(dx, dy)  # distance inside the full disc
    bite = np.hypot(dx - 0.15, dy - 0.07) - 0.33  # distance outside the disc bitten out of it
    d = np.minimum(outer, bite)  # positive inside the crescent
    body = smooth(d, -aa, aa)
    halo = np.exp(-np.maximum(-d, 0) / 0.035) * 0.6 * smooth(0.5 - np.hypot(dx, dy), 0, 0.08)
    heart = smooth(d, 0.0, 0.07)
    rgb = mix((70, 150, 255), (150, 235, 255), body)
    rgb = rgb + (np.array((255, 255, 255)) - rgb) * heart[..., None]
    return picture(rgb, np.maximum(body, halo))


def sweep(k: int) -> np.ndarray:
    dx, dy = grid(CELL)
    r = np.hypot(dx, dy)
    start = -(ARC - 180) / 2  # degrees from the picture's right, anticlockwise
    u = ((np.degrees(np.arctan2(dy, dx)) - start) % 360) / ARC  # 0 at the right end of the sweep, 1 at the left end
    on = (u <= 1).astype(np.float32)
    taper = np.clip(np.sin(np.pi * np.clip(u, 0, 1)), 0, 1) ** 0.6
    inner = OUTER - THICK * taper
    across = np.clip((r - inner) / np.maximum(OUTER - inner, 1e-4), 0, 1)  # 0 at the inner edge, 1 at the rim
    body = smooth(OUTER - r, -0.01, 0.01) * smooth(r - inner, -0.04, 0.03) * on * smooth(taper, 0.0, 0.25)
    # Brush streaks: rings of uneven strength, each broken along its length.
    streak = 0.66 + 0.26 * np.sin(r * 200 + u * 4) + 0.2 * np.sin(r * 89 + u * 9) + 0.14 * np.sin(r * 340 - u * 17)
    streak = np.clip(streak, 0.2, 1)
    rim = smooth(across, 0.82, 0.97)
    halo = np.exp(-np.maximum(r - OUTER, 0) / 0.02) * smooth(r - inner, 0, 0.04) * on * taper * 0.35
    alpha = np.maximum(body * np.maximum(streak * (0.75 + 0.35 * across), rim), halo)
    rgb = mix((85, 30, 205), (180, 120, 255), across * streak)
    rgb = rgb + (np.array((235, 225, 255)) - rgb) * (rim * streak)[..., None]
    if k < SWEEP_FRAMES:
        head = 1 - (1 - (k + 1) / SWEEP_FRAMES) ** 2  # eases out
        behind = head - u
        alpha = alpha * np.clip(1 - behind / 0.9, 0.55, 1) * smooth(behind, 0, 0.06)
    else:
        alpha = alpha * (1 - (k - SWEEP_FRAMES + 1) / (GRID * GRID - SWEEP_FRAMES + 1)) ** 1.3
    return picture(rgb, alpha)


def main(folder: str) -> None:
    Image.fromarray(moon(), "RGBA").save(f"{folder}/MoonMoon.png")
    sheet = np.zeros((CELL * GRID, CELL * GRID, 4), np.uint8)
    for k in range(GRID * GRID):
        row, col = divmod(k, GRID)
        sheet[row * CELL : (row + 1) * CELL, col * CELL : (col + 1) * CELL] = sweep(k)
    Image.fromarray(sheet, "RGBA").save(f"{folder}/MoonSweep240_4x4.png")
    print("wrote", folder)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "ui/vfx")
