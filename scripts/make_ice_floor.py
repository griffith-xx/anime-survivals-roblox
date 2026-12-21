"""Draws ui/vfx/IceFloor.png: a round sheet of ice with a jagged edge, flat facets and white cracks (Frost Nova).

    python scripts/make_ice_floor.py
"""

import numpy as np
from PIL import Image

SIZE = 1024
rng = np.random.default_rng(7)

y, x = (np.mgrid[0:SIZE, 0:SIZE] - SIZE / 2 + 0.5) / (SIZE / 2)
r = np.hypot(x, y)
angle = np.arctan2(y, x)

# The edge: spikes of random length round the circle.
spikes = 46
tips = rng.uniform(0.80, 0.98, spikes)
tips[1::2] = rng.uniform(0.76, 0.84, spikes // 2)  # every other one is a notch
edge = np.interp(angle, np.linspace(-np.pi, np.pi, spikes + 1), np.append(tips, tips[0]))
inside = np.clip((edge - r) * SIZE / 4, 0, 1)

# The facets: Voronoi cells, each its own shade; the borders between them are the cracks.
points = rng.uniform(-1, 1, (90, 2))
nearest = np.full((SIZE, SIZE), np.inf)
second = np.full((SIZE, SIZE), np.inf)
cell = np.zeros((SIZE, SIZE), int)
for i, (px, py) in enumerate(points):
    d = np.hypot(x - px, y - py)
    closer = d < nearest
    second = np.where(closer, nearest, np.minimum(second, d))
    cell = np.where(closer, i, cell)
    nearest = np.where(closer, d, nearest)
crack = np.clip(1 - (second - nearest) * SIZE / 10, 0, 1)
shade = rng.uniform(0, 1, len(points))[cell]

deep = np.array([70, 150, 235])
pale = np.array([170, 225, 255])
colour = deep + (pale - deep) * (0.25 + 0.6 * shade + 0.15 * np.clip(r, 0, 1))[..., None]
rim = np.clip(1 - (edge - r) / 0.07, 0, 1)
white = np.maximum(crack * 0.85, rim)[..., None]
colour = colour + (np.array([245, 253, 255]) - colour) * white
alpha = inside * np.clip(0.55 + 0.25 * np.clip(r / edge, 0, 1) ** 2 + 0.45 * white[..., 0], 0, 1)

pixels = np.dstack([colour, alpha * 255]).clip(0, 255).astype(np.uint8)
Image.fromarray(pixels, "RGBA").save("ui/vfx/IceFloor.png")
