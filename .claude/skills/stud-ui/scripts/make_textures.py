# Claude 2026-12-08: makes the kit's own textures (no one else's art). python make_textures.py <outdir>
#   stud_round.png  stud_square.png  (white light + black shade on clear, 128 px, tiles seamlessly; tint-free)
#   rays.png        (dark sunburst behind floating shop icons, 256 px)
import sys, os, numpy as np
from PIL import Image
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
N = 128; ss = 4; M = N * ss
y, x = np.mgrid[0:M, 0:M].astype(np.float32) / ss
c = N / 2

def save(white, black, name, size=N):
    a = np.clip(white + black, 0, 1)
    col = np.where(a > 0, white / np.maximum(a, 1e-6), 0)
    img = np.zeros(white.shape + (4,), np.float32)
    img[..., 0] = img[..., 1] = img[..., 2] = col * 255
    img[..., 3] = a * 255
    Image.fromarray(img.astype(np.uint8), "RGBA").resize((size, size), Image.LANCZOS).save(os.path.join(out, name))

def sdbox(px, py, half, r):  # signed distance to a rounded square
    qx = np.abs(px) - half + r; qy = np.abs(py) - half + r
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r

for shape in ("round", "square"):
    if shape == "round":
        d = np.hypot(x - c, y - c) - 34; ds = np.hypot(x - c - 4, y - c - 5) - 34
    else:
        d = sdbox(x - c, y - c, 38, 9); ds = sdbox(x - c - 4, y - c - 5, 38, 9)
    body = np.clip(-d / 1.2, 0, 1)
    ring = np.clip(1 - np.abs(d + 4) / 4, 0, 1) * body
    gx = np.gradient(d, axis=1); gy = np.gradient(d, axis=0)
    n = np.hypot(gx, gy) + 1e-6
    lit = np.clip(-(gx + gy) / n / 1.414, 0, 1)   # edge facing top-left
    dark = np.clip((gx + gy) / n / 1.414, 0, 1)
    sh = np.clip(-ds / 2, 0, 1) * 0.28 * (1 - body)
    save(body * 0.08 + ring * lit * 0.55, sh + ring * dark * 0.35, "stud_%s.png" % shape)

# rays: 14 soft dark wedges fading out from the centre
R = 256 * ss; yy, xx = np.mgrid[0:R, 0:R].astype(np.float32) / ss
cx = 128; dx = xx - cx; dy = yy - cx
ang = np.arctan2(dy, dx); rad = np.hypot(dx, dy) / 128
wedge = np.clip((np.cos(ang * 14) - 0.35) * 3, 0, 1)
fade = np.clip(1 - rad, 0, 1) ** 1.3 * np.clip(rad * 4, 0, 1)
save(np.zeros_like(wedge), wedge * fade * 0.75, "rays.png", 256)
# light rays: the same burst in white (behind a won prize / a claimed reward)
save(wedge * fade * 0.9, np.zeros_like(wedge), "rays_light.png", 256)

# effect sprites (white, tint them with ImageColor3), 128 px
S2 = 128 * ss; yy, xx = np.mgrid[0:S2, 0:S2].astype(np.float32) / ss
dx = xx - 64; dy = yy - 64; rr = np.hypot(dx, dy)
zero = np.zeros_like(rr)
# sparkle: a 4-point star with a soft glow
star = np.clip(1.15 - (np.abs(dx) * np.abs(dy)) ** 0.5 / 10 - rr / 58, 0, 1) ** 0.9
glow = np.clip(1 - rr / 34, 0, 1) ** 2 * 0.6
save(np.clip(star + glow, 0, 1), zero, "sparkle.png", 128)
# glow: a soft round light
save(np.clip(1 - rr / 62, 0, 1) ** 2, zero, "glow.png", 128)
# ring: a thin circle (shock ring on claim / buy)
save(np.clip(1 - np.abs(rr - 54) / 5, 0, 1), zero, "ring.png", 128)

# wheel slices: one white sector of 360/n degrees pointing up, a light rim band, dark edge lines
W = 512 * ss; yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / ss
dx = xx - 256; dy = 256 - yy; rr = np.hypot(dx, dy) / 256
ang = np.degrees(np.arctan2(dx, dy))  # 0 = up, clockwise positive
for n in (6, 8):
    half = 180.0 / n
    inside = np.clip((half - np.abs(ang)) * 256 * rr * np.pi / 180 / 1.2, 0, 1) * np.clip((0.985 - rr) * 256 / 1.2, 0, 1)
    edge = np.clip(1 - (half - np.abs(ang)) * 256 * rr * np.pi / 180 / 3.0, 0, 1) * inside  # dark line on both sides
    shade = 0.82 + 0.18 * rr  # a bit lighter to the rim
    white = inside * shade * (1 - edge)
    black = inside * edge * 0.65
    save(white, black, "wedge_%d.png" % n, 512)

# wheel overlay (on top of the slices): a dark edge inside the rim + a glossy light over the upper half
dx = (xx - 256) / 256; dy = (yy - 256) / 256; rr = np.hypot(dx, dy)
inside = np.clip((1 - rr) * 256 / 1.5, 0, 1)
dark = np.clip((rr - 0.7) / 0.3, 0, 1) ** 1.7 * 0.5 * inside
e = np.hypot(dx / 0.82, (dy + 0.4) / 0.5)
gloss = np.clip(1 - e, 0, 1) ** 0.7 * 0.3 * inside
save(gloss, dark, "wheel_overlay.png", 512)

# pointer: a fat map-pin arrow pointing down, white body (tint it) with a darker bottom, black outline, a ring hole
from PIL import ImageDraw
P = 1024
def pin(grow):
    im = Image.new("L", (P, P), 0); d = ImageDraw.Draw(im)
    r = 250 + grow
    d.ellipse((512 - r, 360 - r, 512 + r, 360 + r), fill=255)
    d.polygon([(512 - 215 - grow, 470), (512 + 215 + grow, 470), (512, 980 + grow)], fill=255)
    return np.array(im).astype(np.float32) / 255
outer = pin(40); body = pin(0)
yy2 = np.mgrid[0:P, 0:P][0].astype(np.float32) / P
shadev = 1.0 - 0.3 * np.clip((yy2 - 0.15) / 0.8, 0, 1)
hole = np.hypot(*(np.mgrid[0:P, 0:P].astype(np.float32) - np.array([360, 512])[:, None, None]))
ringb = np.clip(1 - np.abs(hole - 95) / 22, 0, 1)   # dark ring around the centre
inner = np.clip(1 - hole / 78, 0, 1) > 0
rgb = np.where(body > 0.5, shadev * 255, 0)
rgb = np.where(inner, 255, rgb) * (1 - ringb)
a = np.clip(outer, 0, 1) * 255
img = np.dstack([rgb, rgb, rgb, a]).astype(np.uint8)
Image.fromarray(img, "RGBA").resize((256, 256), Image.LANCZOS).save(os.path.join(out, "pointer.png"))

# spinner_arrow (Claude 2026-12-08, the dial spinner): a chunky arrow pointing UP, its tail at the image bottom centre
# (put the image's bottom-centre on the dial centre). White top face (tint it), a darker 3D side under it, black outline.
def arrow(grow, dy=0):
    im = Image.new("L", (P, P), 0); d = ImageDraw.Draw(im)
    head = [(512, 40 - grow + dy), (512 + 250 + grow, 430 + grow * 0.6 + dy), (512 - 250 - grow, 430 + grow * 0.6 + dy)]
    d.polygon(head, fill=255)
    w = 105 + grow
    d.rounded_rectangle((512 - w, 380 + dy, 512 + w, 1000 + grow + dy), radius=60 + grow, fill=255)
    return np.array(im).astype(np.float32) / 255
SIDE = 44
face = arrow(0); side = np.maximum(arrow(0, SIDE), face); outl = np.maximum(arrow(34), arrow(34, SIDE))
xx3 = np.mgrid[0:P, 0:P][1].astype(np.float32) / P
yy3 = np.mgrid[0:P, 0:P][0].astype(np.float32) / P
facev = 1.0 - 0.18 * np.clip((yy3 - 0.05) / 0.9, 0, 1)
gloss = np.clip(1 - np.abs(xx3 - 0.43) / 0.05, 0, 1) * (yy3 > 0.2) * (yy3 < 0.9) * 0.0
rgb = np.where(side > 0.5, 0.52 * 255, 0)
rgb = np.where(face > 0.5, facev * 255, rgb)
# a light bevel line just inside the face's left edge
edge = np.clip(face - arrow(-26), 0, 1) * (xx3 < 0.5)
rgb = np.clip(rgb + edge * 0, 0, 255)
a = np.clip(outl, 0, 1) * 255
img = np.dstack([rgb, rgb, rgb, a]).astype(np.uint8)
Image.fromarray(img, "RGBA").resize((256, 256), Image.LANCZOS).save(os.path.join(out, "spinner_arrow.png"))
print("ok", out)
