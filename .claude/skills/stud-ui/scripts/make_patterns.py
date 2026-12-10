# Claude 2026-12-08: the tiled surface patterns for the style families (our own art, made by code).
# Same format as make_textures.py: white light + black shade on clear, seamless 128 px tiles, tint-free
# (the block colour shows through). usage: python make_patterns.py <outdir>
#   pat_wood  pat_pixel  pat_frost  pat_lava  pat_space  pat_ocean  pat_jungle  pat_royal  pat_spooky
import sys, os
import numpy as np
from PIL import Image

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
N = 128
ss = 4
M = N * ss
y, x = np.mgrid[0:M, 0:M].astype(np.float32) / ss
rng = np.random.default_rng(7)


def save(white, black, name):
    white = np.clip(white, 0, 1)
    black = np.clip(black, 0, 1)
    a = np.clip(white + black, 0, 1)
    col = np.where(a > 0, white / np.maximum(a, 1e-6), 0)
    img = np.zeros(white.shape + (4,), np.float32)
    img[..., 0] = img[..., 1] = img[..., 2] = col * 255
    img[..., 3] = a * 255
    Image.fromarray(img.astype(np.uint8), "RGBA").resize((N, N), Image.LANCZOS).save(os.path.join(out, name + ".png"))
    print(name)


def wrapd(px, py, cx, cy):  # wrapped offset to a point (seamless)
    dx = (px - cx + N / 2) % N - N / 2
    dy = (py - cy + N / 2) % N - N / 2
    return dx, dy


def line(d, w):  # soft line of width w from a distance field
    return np.clip(1 - np.abs(d) / w, 0, 1)


Z = np.zeros_like(x)

# WOOD: two planks, grain, seams, nails
py = y % 64
grain = 0.5 + 0.5 * np.sin((x / N) * 2 * np.pi * 2 + np.sin(y / 9.0) * 1.6 + (y // 64) * 1.7)
grain_l = line((py % 11) - 5.5 + (grain - 0.5) * 3, 0.9) * 0.12
seam_dark = line(py - 0.5, 2.0) * 0.5 + line(py - 63.5, 1.5) * 0.3
seam_light = line(py - 3.0, 1.2) * 0.35
nails = Z.copy()
for cx, cy in ((10, 32), (118, 32), (64, 96)):
    dx, dy = wrapd(x, y, cx, cy)
    r = np.hypot(dx, dy)
    nails += np.clip(1 - r / 3.2, 0, 1) * 0.45
nl = Z.copy()
for cx, cy in ((10, 32), (118, 32), (64, 96)):
    dx, dy = wrapd(x, y, cx - 0.8, cy - 0.8)
    nl += np.clip(1 - np.hypot(dx, dy) / 1.4, 0, 1) * 0.6
save(seam_light + nl + grain * 0.03, seam_dark + grain_l + nails, "pat_wood")

# PIXEL: 4x4 bevelled pixel blocks, light top-left edge, dark bottom-right edge, checker shade
cx_ = x % 32
cy_ = y % 32
edge_l = ((cx_ < 3) | (cy_ < 3)) & ~((cx_ > 28) | (cy_ > 28))
edge_d = (cx_ > 28) | (cy_ > 28)
chk = (((x // 32) + (y // 32)) % 2).astype(np.float32)
save(edge_l * 0.4, edge_d * 0.35 + chk * 0.08, "pat_pixel")

# FROST: a six-arm snowflake, little sparkles, faint diagonal ice streaks
w = Z.copy()
b = Z.copy()
for cx, cy, s in ((40, 40, 1.0), (104, 100, 0.6)):
    dx, dy = wrapd(x, y, cx, cy)
    r = np.hypot(dx, dy)
    ang = np.arctan2(dy, dx)
    arm = np.abs(np.sin(3 * ang)) * r  # distance to the 6 arms
    w += line(arm, 1.4) * np.clip(1 - r / (24 * s), 0, 1) * 0.75
    w += np.clip(1 - r / (4 * s), 0, 1) * 0.6
for _ in range(10):
    dx, dy = wrapd(x, y, rng.uniform(0, N), rng.uniform(0, N))
    w += np.clip(1 - np.hypot(dx, dy) / 1.6, 0, 1) * 0.6
streak = line(((x + y) % 48) - 24, 2.5) * 0.08
save(w + streak, b, "pat_frost")

# LAVA: voronoi cracks (dark), a hot light line inside each crack
pts = rng.uniform(0, N, (9, 2))
d1 = np.full(x.shape, 1e9, np.float32)
d2 = np.full(x.shape, 1e9, np.float32)
for cx, cy in pts:
    dx, dy = wrapd(x, y, cx, cy)
    d = np.hypot(dx, dy)
    d2 = np.where(d < d1, d1, np.minimum(d2, d))
    d1 = np.minimum(d1, d)
crack = d2 - d1
save(line(crack - 2.6, 0.9) * 0.45, line(crack, 3.2) * 0.6 + np.clip(d1 / 60, 0, 1) * 0.12, "pat_lava")

# SPACE: stars of different sizes (light only), a few four-point sparkles
w = Z.copy()
for _ in range(26):
    dx, dy = wrapd(x, y, rng.uniform(0, N), rng.uniform(0, N))
    s = rng.uniform(0.6, 1.6)
    w += np.clip(1 - np.hypot(dx, dy) / s, 0, 1) * 0.8
for cx, cy in ((30, 90), (96, 30)):
    dx, dy = wrapd(x, y, cx, cy)
    star = np.clip(1.1 - (np.abs(dx) * np.abs(dy)) ** 0.5 / 1.6 - np.hypot(dx, dy) / 9, 0, 1)
    w += star * 0.9
save(w, Z, "pat_space")

# OCEAN: two rows of waves (light crest, dark trough) and bubbles
wy = (y % 64) - 32 - 5 * np.sin(x / N * 2 * np.pi * 2)
w = line(wy + 1.5, 1.6) * 0.45
b = line(wy - 2.0, 2.4) * 0.3
for cx, cy, r0 in ((24, 14, 4), (34, 22, 2.5), (92, 78, 3.5)):
    dx, dy = wrapd(x, y, cx, cy)
    r = np.hypot(dx, dy)
    w += line(r - r0, 0.8) * 0.5
save(w, b, "pat_ocean")

# JUNGLE: leaves with a midrib, light on the top side, dark outline
w = Z.copy()
b = Z.copy()
for cx, cy, a0 in ((36, 36, 0.6), (98, 96, -0.9), (100, 28, 2.4), (30, 100, -2.3)):
    dx, dy = wrapd(x, y, cx, cy)
    u = dx * np.cos(a0) + dy * np.sin(a0)
    v = -dx * np.sin(a0) + dy * np.cos(a0)
    e = (u / 20) ** 2 + (v / 9) ** 2  # leaf = ellipse
    inside = np.clip((1 - e) * 6, 0, 1)
    b += line(e - 1, 0.12) * 0.4
    w += inside * np.clip(-v / 9, 0, 1) * 0.25
    b += inside * line(v, 0.8) * 0.3 * (np.abs(u) < 18)
save(w, b, "pat_jungle")

# ROYAL: diamond lattice with gems at the crossings
d1 = ((x + y) % 32) - 16
d2 = ((x - y) % 32) - 16
w = line(d1 + 1.2, 0.9) * 0.3 + line(d2 + 1.2, 0.9) * 0.3
b = line(d1 - 1.2, 1.2) * 0.25 + line(d2 - 1.2, 1.2) * 0.25
gx = (x % 32) - 0
gy = (y % 32) - 0
for ox, oy in ((0, 0), (16, 16)):
    dx = ((x - ox + 16) % 32) - 16
    dy = ((y - oy + 16) % 32) - 16
    gem = np.clip(1 - (np.abs(dx) + np.abs(dy)) / 4.5, 0, 1)
    w += gem * 0.5
save(w, b, "pat_royal")

# SPOOKY: stitched seams and little dots
w = Z.copy()
b = Z.copy()
sy = (y % 64) - 32
b += line(sy, 1.0) * 0.3
st = ((x % 12) < 6) & (np.abs(sy) < 6)
b += st * line(((x % 12) - 3), 0.9) * 0.0
for k in range(0, N, 12):
    dx, dy = wrapd(x, y, k + 3, 32)
    b += line(dx - dy * 0.0, 0.9) * (np.abs(dy) < 5) * 0.45
for _ in range(8):
    dx, dy = wrapd(x, y, rng.uniform(0, N), rng.uniform(0, N))
    w += np.clip(1 - np.hypot(dx, dy) / 2.2, 0, 1) * 0.45
w += line(sy - 2.0, 0.9) * 0.15
save(w, b, "pat_spooky")
