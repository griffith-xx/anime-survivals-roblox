# Claude 2026-12-08 (themes 2-6 redo, agent A): stronger surface patterns for Candy, Wood, Pixel, Frost, Lava.
# Our own art, made by code. Same format as make_patterns.py: white light + black shade on clear, seamless
# 128 px tiles, tint-free (the kit lays them over the block colour). Writes ONLY these five files:
#   stud_round (Candy: staggered glossy gumdrops)   pat_wood (Wood: planks, grain, knot, nails)
#   pat_pixel (Pixel: CRT scanlines + 8-bit plus-stars + pixel bevel steps)
#   pat_frost (Frost: big branched snowflakes + frost sparkle)   pat_lava (Lava: big rock cells, glowing cracks, embers)
# usage: python make_patterns_A.py <outdir> [<outdir2> ...]
# NOTE: stud_round is also written by make_textures.py (old plain round stud); run this script after it.
import sys, os
import numpy as np
from PIL import Image

outs = sys.argv[1:] or ["."]
for o in outs:
    os.makedirs(o, exist_ok=True)
N = 128
ss = 4
M = N * ss
y, x = np.mgrid[0:M, 0:M].astype(np.float32) / ss
Z = np.zeros_like(x)
rng = np.random.default_rng(21)


def save(white, black, name, crisp=False):
    white = np.clip(white, 0, 1)
    black = np.clip(black, 0, 1)
    a = np.clip(white + black, 0, 1)
    col = np.where(a > 0, white / np.maximum(a, 1e-6), 0)
    img = np.zeros(white.shape + (4,), np.float32)
    img[..., 0] = img[..., 1] = img[..., 2] = col * 255
    img[..., 3] = a * 255
    im = Image.fromarray(img.astype(np.uint8), "RGBA").resize((N, N), Image.BOX if crisp else Image.LANCZOS)
    for o in outs:
        im.save(os.path.join(o, name + ".png"))
    print(name)


def wrapd(px, py, cx, cy):  # wrapped offset to a point (seamless)
    dx = (px - cx + N / 2) % N - N / 2
    dy = (py - cy + N / 2) % N - N / 2
    return dx, dy


def line(d, w):  # soft line of width w from a distance field
    return np.clip(1 - np.abs(d) / w, 0, 1)


def disc(r, r0, soft=0.8):
    return np.clip((r0 - r) / soft + 0.5, 0, 1)


# ---------------------------------------------------------------- CANDY: staggered glossy gumdrops (polka layout)
w = Z.copy()
b = Z.copy()
for cx, cy in ((32, 32), (96, 32), (0, 96), (64, 96)):
    dx, dy = wrapd(x, y, cx, cy)
    r = np.hypot(dx, dy)
    R0 = 19.0
    body = disc(r, R0)
    # drop shadow below-right (outside the dot)
    sx, sy = wrapd(x, y, cx + 2.5, cy + 3.5)
    b += disc(np.hypot(sx, sy), R0) * (1 - body) * 0.45
    # dome: dark lower-right inside rim, light upper-left
    t = (dx + dy) / (R0 * 1.41)  # -1 upper-left .. 1 lower-right
    b += body * np.clip(r / R0 - 0.62, 0, 1) * 2.0 * np.clip(t + 0.2, 0, 1) * 0.55
    w += body * np.clip(-t, 0, 1) * 0.22
    # glossy jelly highlight: an oval up-left
    hx, hy = dx + 7, dy + 8
    w += disc(np.hypot(hx / 1.6, hy), 3.6, 1.2) * 0.85
    w += disc(np.hypot(dx - 6, dy - 7), 1.6, 0.8) * 0.5
    # thin outline ring
    b += line(r - R0, 0.9) * 0.35
save(w, b, "stud_round")

# ---------------------------------------------------------------- WOOD: 4 planks (32 px), staggered end joints,
# flowing grain, one knot, nail heads near each joint
w = Z.copy()
b = Z.copy()
plank = (y // 32).astype(np.int32)
py = y % 32
off = np.array([0, 70, 30, 100], np.float32)[plank]
px = (x + off) % N
# knot centres per tile (warp grain around them)
kx, ky = 44.0, 80.0
kdx, kdy = wrapd(x, y, kx, ky)
kr = np.hypot(kdx * 0.55, kdy)
warp = 5.0 * np.exp(-(kr / 9.0) ** 2) * np.sign(kdy + 1e-3)
gy = py + warp + 1.8 * np.sin(px / N * 2 * np.pi * 2 + plank * 1.3) + 1.0 * np.sin(px / N * 2 * np.pi * 5 + plank)
grain = line((gy % 5.5) - 2.75, 0.55) * 0.20
b += grain * (py > 2) * (py < 30)
w += line(((gy + 2.0) % 5.5) - 2.75, 0.5) * 0.08 * (py > 2) * (py < 30)
# knot: dark rings + light core
b += line(kr - 4.0, 1.0) * 0.45 + line(kr - 7.0, 0.9) * 0.25
w += disc(kr, 2.4) * 0.25
# seams between planks: dark gap + light top edge of the next plank
b += line(py - 0.5, 1.3) * 0.7 + line(py - 31.6, 1.0) * 0.35
w += line(py - 2.4, 0.9) * 0.45
# end joints (vertical) staggered per plank
jx = (px % 128) - 0.0
b += line(jx - 0.5, 1.2) * 0.6 * (py > 1)
w += line(jx - 2.4, 0.8) * 0.35 * (py > 1)
# nails both sides of each joint
for j in range(4):
    for sx in (5.5, -5.5):
        cxn = (128 - off[j] + sx) % N
        cyn = j * 32 + 16
        dx, dy = wrapd(x, y, cxn, cyn)
        r = np.hypot(dx, dy)
        b += disc(r, 2.4) * 0.55
        w += disc(np.hypot(dx + 0.8, dy + 0.8), 1.0) * 0.7
save(w, b, "pat_wood")

# ---------------------------------------------------------------- PIXEL: CRT scanlines, stepped pixel bevel on
# 64 px blocks, 8-bit plus-stars (crisp, grid-aligned)
w = Z.copy()
b = Z.copy()
xi = np.floor(x)
yi = np.floor(y)
b += ((yi % 4) >= 3) * 0.16  # scanline every 4 px
bx = xi % 64
by = yi % 64
# light top / left 4 px step, dark bottom / right 4 px step (pixel-art bevel)
lt = ((by < 4) & (bx < 60)) | ((bx < 4) & (by < 60))
dk = (by >= 60) | (bx >= 60)
w += lt * 0.30
b += dk * 0.32
# inner corner notch pixels (stepped look)
w += ((bx >= 4) & (bx < 8) & (by >= 4) & (by < 8)) * 0.3
b += ((bx >= 56) & (bx < 60) & (by >= 56) & (by < 60)) * 0.28


def plus(cx, cy, s, k):
    ax = np.abs(xi - cx)
    ay = np.abs(yi - cy)
    m = ((ax < s) & (ay < s * 3)) | ((ay < s) & (ax < s * 3))
    return m * k


w += plus(24, 24, 2, 0.75) + plus(88, 88, 2, 0.75) + plus(92, 28, 1, 0.55) + plus(30, 94, 1, 0.55)
for cx, cy in ((48, 12), (12, 52), (110, 60), (70, 110), (58, 72)):
    w += ((xi >= cx) & (xi < cx + 2) & (yi >= cy) & (yi < cy + 2)) * 0.6
save(w, b, "pat_pixel", crisp=True)

# ---------------------------------------------------------------- FROST: branched snowflakes (3 sizes), sparkles,
# soft frost shade so the flakes read on light ice too
w = Z.copy()
b = Z.copy()


def flake(cx, cy, R, k):
    dx, dy = wrapd(x, y, cx, cy)
    r = np.hypot(dx, dy)
    ang = np.arctan2(dy, dx) + 0.26
    fl = np.zeros_like(x)
    for i in range(6):
        a = ang - i * np.pi / 3
        u = r * np.cos(a)  # along arm
        v = r * np.sin(a)  # across arm
        on = (u > 0) & (u < R)
        fl = np.maximum(fl, line(v, 1.25) * on)
        for t, L in ((0.45, 0.32), (0.72, 0.22)):  # side branches at 60 deg
            p0 = u - R * t
            for sgn in (1, -1):
                bu = p0 * 0.5 + sgn * v * 0.866
                bv = -p0 * 0.866 * sgn + v * 0.5
                bon = (bu > 0) & (bu < R * L) & (u > R * t - 1)
                fl = np.maximum(fl, line(bv, 1.05) * bon)
    fl = np.maximum(fl, disc(r, R * 0.16))
    return fl * k, (dx, dy)


for cx, cy, R, k in ((38, 40, 22, 0.85), (100, 100, 14, 0.75), (104, 26, 8, 0.6), (24, 104, 9, 0.6)):
    fl, (dx, dy) = flake(cx, cy, R, k)
    w += fl
    fs, _ = flake(cx + 1.2, cy + 1.6, R, 0.35)  # thin shadow under each flake
    b += fs * (fl < 0.1)
for cx, cy in ((70, 60), (62, 8), (8, 70), (118, 76), (80, 120), (56, 96)):
    dx, dy = wrapd(x, y, cx, cy)
    sp = np.clip(1.0 - (np.abs(dx) * np.abs(dy)) ** 0.5 / 1.1 - np.hypot(dx, dy) / 5.5, 0, 1)
    w += sp * 0.8
save(w, b, "pat_frost")

# ---------------------------------------------------------------- LAVA: big cooled-rock cells, a dark crack with a
# bright glowing core line, darker cell rims, a few embers
pts = rng.uniform(0, N, (6, 2))
d1 = np.full(x.shape, 1e9, np.float32)
d2 = np.full(x.shape, 1e9, np.float32)
for cx, cy in pts:
    dx, dy = wrapd(x, y, cx, cy)
    d = np.hypot(dx, dy)
    d2 = np.where(d < d1, d1, np.minimum(d2, d))
    d1 = np.minimum(d1, d)
crack = d2 - d1
w = line(crack, 1.1) * 0.75  # glowing core of the crack
b = line(crack - 2.4, 1.4) * 0.6  # dark rock lip either side
b += np.clip(1 - crack / 14.0, 0, 1) * 0.18  # cell rim shade
w += np.clip((crack - 10) / 30.0, 0, 1) * np.clip(1 - d1 / 26.0, 0, 1) * 0.10  # soft dome light in cell middles
for _ in range(7):
    dx, dy = wrapd(x, y, rng.uniform(0, N), rng.uniform(0, N))
    w += disc(np.hypot(dx, dy), rng.uniform(0.9, 1.7)) * 0.7
save(w, b, "pat_lava")
