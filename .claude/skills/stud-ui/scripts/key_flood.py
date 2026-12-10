"""Cut icons off a flat #FF00FF background without eating purple inside the icon.
Background = magenta-like pixels CONNECTED to the image border (flood fill), so violet
liquid / orbs inside the object stay. Small islands (bits of neighbour cells) are dropped.
Edges are unmixed from magenta. Usage: python key_flood.py <in_dir> <out_dir> [size]"""
import sys, os, glob
from collections import deque
import numpy as np
from PIL import Image, ImageFilter

def is_bg(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    return (r > 150) & (b > 150) & (g < 130) & (np.abs(r - b) < 90)

def flood(mask):
    h, w = mask.shape
    seen = np.zeros_like(mask)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if mask[y, x] and not seen[y, x]:
                seen[y, x] = True; q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if mask[y, x] and not seen[y, x]:
                seen[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True; q.append((ny, nx))
    return seen

def keep_big(fg):
    h, w = fg.shape
    lab = np.zeros((h, w), int); sizes = [0]; n = 0
    for sy in range(h):
        for sx in range(w):
            if fg[sy, sx] and not lab[sy, sx]:
                n += 1; c = 0; q = deque([(sy, sx)]); lab[sy, sx] = n
                while q:
                    y, x = q.popleft(); c += 1
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = y + dy, x + dx
                        if 0 <= ny < h and 0 <= nx < w and fg[ny, nx] and not lab[ny, nx]:
                            lab[ny, nx] = n; q.append((ny, nx))
                sizes.append(c)
    if n == 0:
        return fg
    big = max(sizes)
    keep = [i for i, s in enumerate(sizes) if i and s >= big * 0.04]
    return np.isin(lab, keep)

def main():
    src, dst = sys.argv[1], sys.argv[2]
    size = int(sys.argv[3]) if len(sys.argv) > 3 else 256
    os.makedirs(dst, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(src, "*.png"))):
        im = Image.open(f).convert("RGB")
        a = np.array(im)
        r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
        strict = (r > 215) & (b > 215) & (g < 70) & (np.abs(r - b) < 40)  # closed holes (key ring, handles)
        # glassy purple icons have magenta-like highlights inside: list them in NOHOLE so only the outside is cut
        nohole = os.environ.get("NOHOLE", "orb,potion").split(",")
        if os.path.splitext(os.path.basename(f))[0] in nohole:
            strict = np.zeros_like(strict)
        bg = flood(is_bg(a)) | strict
        fg = keep_big(~bg)
        alpha = Image.fromarray((fg * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
        al = np.array(alpha).astype(float) / 255
        # unmix magenta from soft edge pixels: C = a*F + (1-a)*M  ->  F = (C - (1-a)M)/a
        M = np.array([255, 0, 255], float)
        C = a.astype(float)
        edge = (al > 0.02) & (al < 0.98)
        F = C.copy()
        F[edge] = (C[edge] - (1 - al[edge, None]) * M) / al[edge, None]
        F = np.clip(F, 0, 255)
        # despill: any leftover pinkish fringe near the edge loses its magenta cast
        near = np.array(Image.fromarray((fg * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(7))) < 128
        pink = near & (F[..., 0] > F[..., 1] + 60) & (F[..., 2] > F[..., 1] + 60) & (np.abs(F[..., 0] - F[..., 2]) < 70)
        m = np.minimum(F[..., 0], F[..., 2])
        F[pink, 0] = np.minimum(F[pink, 0], F[pink, 1] + (m[pink] - F[pink, 1]) * 0.3)
        F[pink, 2] = np.minimum(F[pink, 2], F[pink, 1] + (m[pink] - F[pink, 1]) * 0.3)
        out = np.dstack([F.astype(np.uint8), (al * 255).astype(np.uint8)])
        img = Image.fromarray(out, "RGBA")
        bb = img.getbbox()
        if bb:
            img = img.crop(bb)
        w, h = img.size
        s = int(max(w, h) * 1.06)
        sq = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        sq.paste(img, ((s - w) // 2, (s - h) // 2))
        sq = sq.resize((size, size), Image.LANCZOS)
        sq.save(os.path.join(dst, os.path.basename(f)))
        print("cut", os.path.basename(f))

if __name__ == "__main__":
    main()
