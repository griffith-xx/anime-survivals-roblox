"""Draws ui/vfx/VipAuraWisp_4x4.png: a looping soft puff of the VIP aura (white, the emitter tints it)."""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

SIZE = 256
rng = np.random.default_rng(3)


def noise(sigma):
    n = gaussian_filter(rng.standard_normal((SIZE, SIZE)), sigma, mode="wrap")
    return n / n.std()


y, x = (np.mgrid[0:SIZE, 0:SIZE] + 0.5) / SIZE * 2 - 1
radius = np.hypot(x, y)
# two noise fields per octave: turning between them by a full circle makes frame 16 meet frame 0
octaves = [(noise(s), noise(s), weight, turns) for s, weight, turns in ((22, 1.0, 1), (11, 0.6, 1), (5, 0.3, 2))]

frames = []
for i in range(16):
    cloud = sum(
        w * (a * np.cos(t := 2 * np.pi * turns * i / 16) + b * np.sin(t)) for a, b, w, turns in octaves
    ) / 1.2
    body = np.clip((0.66 + 0.13 * cloud - radius) / 0.2, 0, 1)  # ragged edge, never past the padding
    shade = np.clip(0.75 + 0.3 * cloud, 0.35, 1)
    alpha = np.clip(body * shade, 0, 1) * np.clip((0.9 - radius) / 0.1, 0, 1)
    frames.append(gaussian_filter(alpha, 1.5))

sheet = np.full((SIZE * 4, SIZE * 4, 4), 255, np.uint8)
for i, alpha in enumerate(frames):
    row, col = divmod(i, 4)
    sheet[row * SIZE : (row + 1) * SIZE, col * SIZE : (col + 1) * SIZE, 3] = (alpha * 255).round()

# the loop has no jump, and no frame touches its cell's edge
step = [np.abs(frames[i] - frames[(i + 1) % 16]).mean() for i in range(16)]
assert step[15] < 1.5 * np.mean(step[:15]), "the last frame does not meet the first"
assert max(f[0].max() + f[-1].max() + f[:, 0].max() + f[:, -1].max() for f in frames) == 0, "a frame is cut"

out = Path(__file__).resolve().parent.parent / "ui" / "vfx" / "VipAuraWisp_4x4.png"
Image.fromarray(sheet, "RGBA").save(out)
print(out)
