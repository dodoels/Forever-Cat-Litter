"""Generates the addon's own textures into ForeverCatLitter/Media/Textures.

Run from the repository root:  python tools/make_textures.py
Needs Pillow. Output is 32-bit TGA with power-of-two sizes, which the WoW client loads directly.
The logo is derived from tools/source/kuron-cat.jpg (see NOTICE.md).
"""
import math
import os
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "ForeverCatLitter", "Media", "Textures")
os.makedirs(OUT, exist_ok=True)


def save(image, name):
    image.save(os.path.join(OUT, name + ".tga"))
    print("wrote", name + ".tga", image.size)


def bar(name, shade):
    """A status bar texture: white with a vertical brightness profile, tinted in game."""
    width, height = 256, 32
    image = Image.new("RGBA", (width, height))
    pixels = image.load()
    for y in range(height):
        value = max(0, min(255, int(round(shade(y / (height - 1)) * 255))))
        for x in range(width):
            pixels[x, y] = (value, value, value, 255)
    save(image, name)


bar("bar_smooth", lambda t: 1.0 - 0.22 * t)
bar("bar_gloss", lambda t: (1.0 if t < 0.45 else 0.78) - 0.10 * t)
bar("bar_glass", lambda t: 0.72 + 0.28 * math.exp(-((t - 0.22) ** 2) / 0.02) - 0.12 * t)
bar("bar_shade", lambda t: 0.62 + 0.38 * math.sin(math.pi * min(1.0, t * 1.15 + 0.05)))
bar("bar_lines", lambda t: 1.0 if int(t * 31) % 4 < 3 else 0.72)


def glow_box():
    """Soft glow frame for nine-slicing (24px margins): bright at the box edge, fading out."""
    size, margin = 64, 16
    image = Image.new("RGBA", (size, size))
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            dx = max(margin - x, 0, x - (size - 1 - margin))
            dy = max(margin - y, 0, y - (size - 1 - margin))
            outside = math.hypot(dx, dy)
            inside = min(x - margin, size - 1 - margin - x, y - margin, size - 1 - margin - y)
            if outside > 0:
                alpha = max(0.0, 1.0 - outside / margin) ** 1.8
            else:
                alpha = max(0.0, 1.0 - inside / 7.0) ** 2.2
            pixels[x, y] = (255, 255, 255, int(alpha * 255))
    save(image, "glow_box")


def spark():
    width, height = 32, 64
    image = Image.new("RGBA", (width, height))
    pixels = image.load()
    for y in range(height):
        for x in range(width):
            fx = (x - (width - 1) / 2) / (width / 2)
            fy = (y - (height - 1) / 2) / (height / 2)
            alpha = max(0.0, 1.0 - fx * fx) ** 3 * max(0.0, 1.0 - fy * fy) ** 0.8
            pixels[x, y] = (255, 255, 255, int(alpha * 255))
    save(image, "spark")


def shape(name, draw_fn):
    scale, size = 4, 64
    big = Image.new("L", (size * scale, size * scale), 0)
    draw_fn(ImageDraw.Draw(big), size * scale)
    alpha = big.resize((size, size), Image.LANCZOS)
    image = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    image.putalpha(alpha)
    save(image, name)


def diamond(draw, s):
    m = s * 0.06
    draw.polygon([(s / 2, m), (s - m, s / 2), (s / 2, s - m), (m, s / 2)], fill=255)


def paw(draw, s):
    def ellipse(cx, cy, rx, ry):
        draw.ellipse([(cx - rx) * s, (cy - ry) * s, (cx + rx) * s, (cy + ry) * s], fill=255)
    ellipse(0.50, 0.66, 0.25, 0.21)  # pad
    ellipse(0.35, 0.74, 0.14, 0.13)
    ellipse(0.65, 0.74, 0.14, 0.13)
    ellipse(0.17, 0.42, 0.095, 0.125)  # toes
    ellipse(0.38, 0.24, 0.10, 0.135)
    ellipse(0.62, 0.24, 0.10, 0.135)
    ellipse(0.83, 0.42, 0.095, 0.125)


def logo():
    """Addon icon: the cat photo cropped to the face, warmed a little, in a dark rounded frame
    with a thin druid-orange ring. A tribute to Kuron (see README)."""
    source = Image.open(os.path.join(ROOT, "tools", "source", "kuron-cat.jpg")).convert("RGB")
    w, h = source.size
    crop = source.crop((int(w * 0.07), int(h * 0.16), int(w * 0.93), int(h * 0.90)))
    side = min(crop.size)
    left = (crop.size[0] - side) // 2
    top = (crop.size[1] - side) // 2
    crop = crop.crop((left, top, left + side, top + side))
    crop = ImageEnhance.Color(crop).enhance(1.12)
    crop = ImageEnhance.Contrast(crop).enhance(1.08)
    for size in (64, 256):
        scale = 4
        big = size * scale
        face = crop.resize((big, big), Image.LANCZOS).filter(ImageFilter.UnsharpMask(radius=3, percent=60))
        # Vignette so the frame reads at small sizes.
        vignette = Image.new("L", (big, big), 0)
        vd = ImageDraw.Draw(vignette)
        vd.ellipse([-big * 0.15, -big * 0.15, big * 1.15, big * 1.15], fill=255)
        vignette = vignette.filter(ImageFilter.GaussianBlur(big * 0.08))
        dark = Image.new("RGB", (big, big), (18, 12, 8))
        face = Image.composite(face, dark, vignette)
        canvas = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        radius = int(big * 0.19)
        mask = Image.new("L", (big, big), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], radius=radius, fill=255)
        canvas.paste(face, (0, 0), mask)
        draw = ImageDraw.Draw(canvas)
        outer = max(2, int(big * 0.035))
        draw.rounded_rectangle([0, 0, big - 1, big - 1], radius=radius, outline=(12, 8, 6, 255), width=outer)
        ring = max(2, int(big * 0.018))
        draw.rounded_rectangle([outer, outer, big - 1 - outer, big - 1 - outer], radius=radius - outer,
                               outline=(255, 125, 10, 255), width=ring)
        image = canvas.resize((size, size), Image.LANCZOS)
        save(image, "logo" if size == 256 else "logo_64")
    canvas.resize((512, 512), Image.LANCZOS).save(os.path.join(ROOT, "docs", "logo.png"))


glow_box()
spark()
shape("shape_diamond", diamond)
shape("shape_paw", paw)
logo()
