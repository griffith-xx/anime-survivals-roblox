"""Make "sticker" copies of icons: a thick white outline that follows the icon's shape, a thin dark ink line round
that, and a soft drop shadow, so a prize reads on ANY slice colour (Claude 2026-12-08, owner: prizes on the wheel
"ไม่เด่น"). Round white badges were rejected ("ล้นไปหมด"); this outline hugs the shape instead.

usage: python make_stickers.py <icon.png or folder> <out_dir> [--size 256] [--white 0.045] [--ink 0.018] [--color 1.3] [--contrast 1.12]
Each <name>.png -> <out_dir>/<name>_sticker.png (same square size; the icon is shrunk a little to make room).
"""
import argparse
import glob
import os

from PIL import Image, ImageEnhance, ImageFilter


def dilate(alpha: Image.Image, px: int) -> Image.Image:
    a = alpha
    while px > 0:  # MaxFilter in small steps (fast, rounder than one big square)
        step = min(px, 2)
        a = a.filter(ImageFilter.MaxFilter(step * 2 + 1))
        px -= step
    return a


def pop(im: Image.Image, color: float, contrast: float) -> Image.Image:
    """More saturated, more contrast (owner: the prizes looked "จืดๆ" on the wheel). Alpha is kept."""
    a = im.split()[3]
    rgb = ImageEnhance.Color(im.convert("RGB")).enhance(color)
    rgb = ImageEnhance.Contrast(rgb).enhance(contrast)
    rgb = ImageEnhance.Sharpness(rgb).enhance(1.4)
    out = rgb.convert("RGBA")
    out.putalpha(a)
    return out


def sticker(path: str, out_dir: str, size: int, white: float, ink: float, color: float = 1.3, contrast: float = 1.12) -> str:
    src = pop(Image.open(path).convert("RGBA"), color, contrast)
    pad_w, pad_i = int(size * white), max(2, int(size * ink))
    inner = size - 2 * (pad_w + pad_i + 4)
    icon = src.resize((inner, inner), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    off = (size - inner) // 2
    placed = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    placed.paste(icon, (off, off), icon)
    a = placed.split()[3].point(lambda v: 255 if v > 60 else 0)
    wa = dilate(a, pad_w).filter(ImageFilter.GaussianBlur(0.8))
    ia = dilate(wa.point(lambda v: 255 if v > 100 else 0), pad_i).filter(ImageFilter.GaussianBlur(0.8))
    # shadow: the ink shape, blurred, a little down
    sh = ia.filter(ImageFilter.GaussianBlur(size * 0.012)).point(lambda v: int(v * 0.45))
    shadow = Image.new("RGBA", (size, size), (20, 10, 40, 0))
    shadow.putalpha(sh)
    canvas.alpha_composite(shadow, (0, int(size * 0.02)))
    ink_l = Image.new("RGBA", (size, size), (26, 16, 48, 0))
    ink_l.putalpha(ia)
    canvas.alpha_composite(ink_l)
    white_l = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    white_l.putalpha(wa)
    canvas.alpha_composite(white_l)
    canvas.alpha_composite(placed)
    name = os.path.splitext(os.path.basename(path))[0]
    out = os.path.join(out_dir, name + "_sticker.png")
    canvas.save(out)
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("out")
    ap.add_argument("--size", type=int, default=256)
    ap.add_argument("--white", type=float, default=0.045)
    ap.add_argument("--ink", type=float, default=0.018)
    ap.add_argument("--color", type=float, default=1.3)
    ap.add_argument("--contrast", type=float, default=1.12)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    files = sorted(glob.glob(os.path.join(a.src, "*.png"))) if os.path.isdir(a.src) else [a.src]
    for f in files:
        if f.endswith("_sticker.png") or os.path.basename(f).startswith("_"):
            continue
        print(sticker(f, a.out, a.size, a.white, a.ink, a.color, a.contrast))


if __name__ == "__main__":
    main()
