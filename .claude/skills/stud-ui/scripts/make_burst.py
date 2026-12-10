"""Light-ray burst behind a prize (Claude 2026-12-08, from the clip: every reward sits on a pale sunburst, so the
icon pops on any colour). White rays + a round glow, transparent edge. usage: python make_burst.py <out.png> [--rays 12]"""
import argparse, math
from PIL import Image, ImageDraw, ImageFilter

def burst(out: str, size: int = 512, rays: int = 12) -> None:
    c = size / 2
    rays_l = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(rays_l)
    for k in range(rays):
        a0 = (k / rays) * 2 * math.pi
        a1 = a0 + math.pi / rays
        d.polygon([(c, c), (c + math.cos(a0) * size, c + math.sin(a0) * size), (c + math.cos(a1) * size, c + math.sin(a1) * size)], fill=120)
    glow = Image.new("L", (size, size), 0)
    g = ImageDraw.Draw(glow)
    for r in range(int(c), 0, -2):  # round glow, strong in the middle
        t = 1 - r / c
        g.ellipse((c - r, c - r, c + r, c + r), fill=int(255 * min(1, t * 1.6) ** 1.2))
    alpha = Image.new("L", (size, size), 0)
    px_r, px_g, px_a = rays_l.load(), glow.load(), alpha.load()
    for y in range(size):
        for x in range(size):
            r = math.hypot(x - c, y - c) / c
            fall = max(0.0, 1 - r) ** 0.8
            v = px_r[x, y] * fall + px_g[x, y] * 0.85
            px_a[x, y] = int(min(255, v))
    alpha = alpha.filter(ImageFilter.GaussianBlur(size * 0.006))
    im = Image.new("RGBA", (size, size), (255, 255, 240, 0))
    im.putalpha(alpha)
    im.save(out)

if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("out"); ap.add_argument("--rays", type=int, default=12)
    a = ap.parse_args(); burst(a.out, rays=a.rays); print(a.out)
