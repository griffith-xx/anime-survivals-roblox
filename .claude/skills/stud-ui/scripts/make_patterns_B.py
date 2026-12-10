# Claude 2026-12-08 (themes 7-10): stronger surface patterns for Space, Ocean, Royal, Spooky (our own art, made by code).
# Same format as make_patterns.py: white light + black shade on clear, seamless 128 px tiles, tint-free
# (the block colour shows through). Writes ONLY: pat_space  pat_ocean  pat_royal  pat_spooky
# usage: python make_patterns_B.py <outdir> [<outdir2> ...]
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
rng = np.random.default_rng(11)


def save(white, black, name):
    white = np.clip(white, 0, 1)
    black = np.clip(black, 0, 1)
    a = np.clip(white + black, 0, 1)
    col = np.where(a > 0, white / np.maximum(a, 1e-6), 0)
    img = np.zeros(white.shape + (4,), np.float32)
    img[..., 0] = img[..., 1] = img[..., 2] = col * 255
    img[..., 3] = a * 255
    im = Image.fromarray(img.astype(np.uint8), "RGBA").resize((N, N), Image.LANCZOS)
    for o in outs:
        im.save(os.path.join(o, name + ".png"))
    print(name)


def wrapd(px, py, cx, cy):  # wrapped offset to a point (seamless)
    dx = (px - cx + N / 2) % N - N / 2
    dy = (py - cy + N / 2) % N - N / 2
    return dx, dy


def line(d, w):  # soft line of width w from a distance field
    return np.clip(1 - np.abs(d) / w, 0, 1)


def segd(ax, ay, bx, by, ox=0.0, oy=0.0):  # wrapped distance to segment a-b (segments < N/2 long)
    dx, dy = wrapd(x - ox, y - oy, ax, ay)
    ex, ey = bx - ax, by - ay
    L2 = ex * ex + ey * ey
    t = np.clip((dx * ex + dy * ey) / L2, 0, 1)
    return np.hypot(dx - t * ex, dy - t * ey)


# SPACE: circuit-board traces with pads (embossed: light line, dark drop shadow), stars + two sparkles
traces = [
    [(8, 16), (40, 16), (56, 32), (90, 32)],
    [(100, 6), (100, 40), (120, 60)],
    [(14, 52), (14, 86), (32, 104), (64, 104)],
    [(70, 62), (104, 62), (104, 96)],
    [(46, 66), (46, 86)],
    [(78, 122), (110, 122), (122, 110)],
]
lw = Z.copy()
ld = Z.copy()
for pl in traces:
    for (ax, ay), (bx, by) in zip(pl, pl[1:]):
        lw = np.maximum(lw, line(segd(ax, ay, bx, by), 1.5))
        ld = np.maximum(ld, line(segd(ax, ay, bx, by, 1.6, 1.6), 1.7))
pads_w = Z.copy()
pads_d = Z.copy()
for pl in traces:
    for cx, cy in (pl[0], pl[-1]):
        dx, dy = wrapd(x, y, cx, cy)
        r = np.hypot(dx, dy)
        pads_w = np.maximum(pads_w, line(r - 3.6, 1.4))
        pads_d = np.maximum(pads_d, np.clip(1 - r / 2.0, 0, 1))
        dx2, dy2 = wrapd(x, y, cx + 1.6, cy + 1.6)
        pads_d = np.maximum(pads_d, line(np.hypot(dx2, dy2) - 3.6, 1.6) * 0.7)
w = lw * 0.5 + pads_w * 0.6
b = np.clip(ld * 0.4 + pads_d * 0.55 - lw, 0, 1)
for _ in range(16):
    dx, dy = wrapd(x, y, rng.uniform(0, N), rng.uniform(0, N))
    w += np.clip(1 - np.hypot(dx, dy) / rng.uniform(0.7, 1.4), 0, 1) * 0.7
for cx, cy, s in ((32, 76, 1.0), (84, 92, 0.7), (64, 8, 0.6)):
    dx, dy = wrapd(x, y, cx, cy)
    star = np.clip(1.1 - (np.abs(dx) * np.abs(dy)) ** 0.5 / (1.4 * s) - np.hypot(dx, dy) / (10 * s), 0, 1)
    w += star * 0.95
save(w, b, "pat_space")

# OCEAN: scalloped wave rows (light crest, dark trough under it), round bubbles with a glint
w = Z.copy()
b = Z.copy()
for row in range(4):
    y0 = row * 32 + 24
    off = 16 if row % 2 else 0
    u = ((x - off) % 32) - 16
    crest = y0 - np.sqrt(np.clip(16 ** 2 - u ** 2, 0, None)) * 0.55  # arcs bulging up, cusps between
    dy = (y - crest + N / 2) % N - N / 2
    w += line(dy + 0.5, 1.5) * 0.55
    b += line(dy - 3.0, 2.6) * 0.38 * (dy > 0)
    b += line(dy - 3.0, 2.6) * 0.38 * (dy <= 0) * 0.5
for cx, cy, r0 in ((20, 8, 4.5), (30, 16, 2.6), (86, 72, 4.0), (96, 62, 2.2), (60, 110, 3.2)):
    dx, dy = wrapd(x, y, cx, cy)
    r = np.hypot(dx, dy)
    w += line(r - r0, 0.9) * 0.6
    dx2, dy2 = wrapd(x, y, cx - r0 * 0.4, cy - r0 * 0.4)
    w += np.clip(1 - np.hypot(dx2, dy2) / (r0 * 0.3), 0, 1) * 0.7
save(w, b, "pat_ocean")

# ROYAL: embossed diamond lattice (64 px cells), a gem on every crossing, a small fleur in every cell
w = Z.copy()
b = Z.copy()
d1 = ((x + y) % 64) - 32
d2 = ((x - y) % 64) - 32
for d in (d1, d2):
    w += line(d + 1.6, 1.1) * 0.42
    b += line(d - 1.6, 1.5) * 0.4
for ox, oy in ((0, 0), (32, 32), (0, 64), (64, 0), (64, 64), (32, 96), (96, 32), (96, 96)):
    dx, dy = wrapd(x, y, ox, oy)
    dm = np.abs(dx) + np.abs(dy)
    gem = np.clip(1 - dm / 6.0, 0, 1)
    w += (gem > 0) * np.clip(-(dx + dy) / 6 + 0.35, 0, 1) * 0.8  # lit upper-left facet
    b += (gem > 0) * np.clip((dx + dy) / 6 + 0.1, 0, 1) * 0.5
    b += line(dm - 6.5, 0.9) * 0.45
def crown(cx, cy):  # small three-point crown with a ball on every point
    u, v = wrapd(x, y, cx, cy)
    v = v + 1.0
    top = -6 + 5 * (1 - np.abs(((u + 6) % 6) - 3) / 3)
    m = (np.abs(u) < 6.2) & (v > top) & (v < 4.5)
    for tx in (-6, 0, 6):
        m |= np.hypot(u - tx, v + 7.2) < 1.5
    return m.astype(np.float32)


for cx, cy in ((32, 0), (0, 32), (32, 64), (64, 32), (96, 64), (64, 96), (96, 0), (0, 96)):  # cell centres
    cr = crown(cx, cy)
    sh = crown(cx + 1.3, cy + 1.3)
    u, v = wrapd(x, y, cx, cy)
    band = cr * ((v + 1.0) > 1.6)  # the band under the points, a touch darker
    w += cr * 0.62 - band * 0.2
    b += sh * (1 - cr) * 0.45 + band * 0.1
save(w, b, "pat_royal")

# SPOOKY: a cobweb on the tile corner (seamless, so a full web shows), two bats, tiny stars
w = Z.copy()
b = Z.copy()
dx, dy = wrapd(x, y, 0, 0)
r = np.hypot(dx, dy)
ang = np.arctan2(dy, dx)
k = 10
sector = (ang % (2 * np.pi / k)) - np.pi / k
spoke = np.abs(np.sin(ang * k / 2)) * r  # distance to the spokes (approx)
web = line(spoke, 0.9) * (r < 60)
for rk in (12, 23, 35, 48, 60):
    sag = rk * np.cos(np.pi / k) / np.cos(sector) - (1.0 + rk * 0.05) * (1 - (sector / (np.pi / k)) ** 2)  # chords dip inward
    web += line(r - sag, 0.85) * (r < 64)
w += np.clip(web, 0, 1) * 0.62
b += np.clip(line(spoke, 2.2) * (r < 60) - web, 0, 1) * 0.12


def bat(cx, cy, s):
    dx, dy = wrapd(x, y, cx, cy)
    u = dx / s
    v = dy / s
    au = np.abs(u)
    body = (u / 3.2) ** 2 + ((v - 1) / 5.0) ** 2 < 1
    head = np.hypot(u, v + 4.5) < 2.8
    ears = (au > 0.6) & (au < 2.6) & (v < -5.5) & (v > -9.2 + au * 0.0) & (v > -6.2 - (2.6 - au) * 1.6)
    vt = -1.5 - 0.42 * au
    vb = 4.5 - 0.22 * au - 2.6 * np.abs(np.sin(np.pi * au / 6.0))
    wing = (au < 19) & (au > 2) & (v > vt) & (v < vb)
    return (body | head | ears | wing).astype(np.float32)


b1 = bat(76, 70, 1.15)
b2 = bat(104, 26, 0.7)
bats = np.clip(b1 + b2, 0, 1)
w = w * (1 - bats)
b += bats * 0.62
for cx, cy in ((76 - 1.1, 70 - 5.3), (76 + 1.1, 70 - 5.3)):  # glowing eyes on the big bat
    ex, ey = wrapd(x, y, cx, cy)
    w += np.clip(1 - np.hypot(ex, ey) / 0.9, 0, 1) * 0.9
for _ in range(9):
    sx, sy = rng.uniform(0, N), rng.uniform(0, N)
    ex, ey = wrapd(x, y, sx, sy)
    w += np.clip(1 - np.hypot(ex, ey) / 1.2, 0, 1) * 0.55 * (1 - bats)
save(w, b, "pat_spooky")
