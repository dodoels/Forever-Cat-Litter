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


def shape_distance(kind, size):
    """Distance in from the outside edge of a square, circle or rounded square filling a
    size x size texture, as a function of the pixel centre (negative outside the shape)."""
    half = size / 2.0
    radius = size * 0.22  # corner radius of the rounded square

    def square(x, y):
        return min(x + 0.5, y + 0.5, size - 0.5 - x, size - 0.5 - y)

    def circle(x, y):
        return half - math.hypot(x + 0.5 - half, y + 0.5 - half)

    def rounded(x, y):
        px, py = abs(x + 0.5 - half), abs(y + 0.5 - half)
        qx, qy = px - (half - radius), py - (half - radius)
        outside = math.hypot(max(qx, 0.0), max(qy, 0.0)) + min(max(qx, qy), 0.0)
        return radius - outside

    return {"square": square, "circle": circle, "rounded": rounded}[kind]


def hint_ring(kind="square", name="hint_ring"):
    """A bright outline with a soft glow, hollow in the middle: the hint border drawn around a
    cooldown icon (stretched over the icon plus a margin). One per icon shape."""
    size = 64
    image = Image.new("RGBA", (size, size))
    pixels = image.load()
    edge, core = 9.0, 3.0  # the icon's edge sits about `edge` px in from the texture's edge
    inner = size - 2 * edge
    dist_fn = shape_distance(kind, inner)
    for y in range(size):
        for x in range(size):
            # distance from the icon's outline: positive inside the icon, negative outside
            d = dist_fn(x - edge, y - edge)
            dist = abs(d)
            if dist <= core / 2:
                alpha = 1.0
            else:
                reach = 8.0 if d < 0 else 5.0  # glow spreads further outward than inward
                alpha = max(0.0, 1.0 - (dist - core / 2) / reach) ** 2 * 0.75
            pixels[x, y] = (255, 255, 255, int(alpha * 255))
    save(image, name)


def icon_mask(kind, name):
    """White shape with an anti-aliased edge: masks a cooldown icon to a circle or rounded square,
    and doubles as the icon's border plate and the cooldown swipe texture."""
    size, scale = 128, 4
    dist_fn = shape_distance(kind, size * scale)
    big = Image.new("L", (size * scale, size * scale), 0)
    px = big.load()
    for y in range(size * scale):
        for x in range(size * scale):
            d = dist_fn(x, y)
            px[x, y] = 255 if d >= 0 else 0
    alpha = big.resize((size, size), Image.LANCZOS)
    image = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    image.putalpha(alpha)
    save(image, name)


def icon_overlay(name, fn):
    """A square overlay laid over a cooldown icon (masked to its shape in game)."""
    size = 64
    image = Image.new("RGBA", (size, size))
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            u, v = (x + 0.5) / size, (y + 0.5) / size
            colour, alpha = fn(u, v)
            pixels[x, y] = (colour, colour, colour, max(0, min(255, int(alpha * 255))))
    save(image, name)


def icon_cross():
    """A bold X with a dark outline, drawn over Rip and Rake when the target takes no bleeds.
    White strokes, tinted in game; the outline stays dark."""
    size, scale = 64, 4
    S = size * scale
    outline = Image.new("L", (S, S), 0)
    stroke = Image.new("L", (S, S), 0)
    m = S * 0.2
    for image, width in ((outline, S * 0.2), (stroke, S * 0.12)):
        draw = ImageDraw.Draw(image)
        draw.line([(m, m), (S - m, S - m)], fill=255, width=int(width))
        draw.line([(S - m, m), (m, S - m)], fill=255, width=int(width))
    outline = outline.filter(ImageFilter.GaussianBlur(scale)).resize((size, size), Image.LANCZOS)
    stroke = stroke.resize((size, size), Image.LANCZOS)
    image = Image.new("RGBA", (size, size))
    po, ps, px = outline.load(), stroke.load(), image.load()
    for y in range(size):
        for x in range(size):
            a, c = po[x, y] / 255.0, ps[x, y] / 255.0
            value = int(255 * c)
            alpha = max(a * 0.85, c)
            px[x, y] = (value, value, value, int(alpha * 255))
    save(image, "icon_cross")


def glow_dot():
    """A soft round glow, bright in the middle: the head of the GCD line."""
    size = 32
    image = Image.new("RGBA", (size, size))
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - size / 2, y + 0.5 - size / 2) / (size / 2)
            alpha = max(0.0, 1.0 - d) ** 1.8
            pixels[x, y] = (255, 255, 255, int(alpha * 255))
    save(image, "glow_dot")


def shade(u, v):
    # dark towards the edges, clear in the middle: depth without a heavy frame
    d = max(abs(u - 0.5), abs(v - 0.5)) * 2
    r = math.hypot(u - 0.5, v - 0.5) * 2 / math.sqrt(2)
    t = max(0.0, (max(d, r) - 0.55) / 0.45)
    return 0, t ** 1.6 * 0.75


def gloss(u, v):
    # a soft highlight over the top part, fading out before the middle
    t = max(0.0, 1.0 - v / 0.5)
    return 255, t ** 1.8 * 0.32


def omen_side():
    """Clearcasting side art: a glowing arc, convex to the left (the right one is mirrored in
    game), brightest in the middle and fading to points at both ends, with a few sparks."""
    width, height = 64, 128
    scale = 2
    big = Image.new("L", (width * scale, height * scale), 0)
    pixels = big.load()
    W, H = width * scale, height * scale
    for y in range(H):
        t = (y - (H - 1) / 2) / (H / 2)  # -1 .. 1 along the arc
        taper = max(0.0, 1.0 - t * t)
        centre = W * 0.30 + W * 0.42 * (t * t)  # the arc bows to the left in the middle
        thick = 1.5 + W * 0.075 * taper
        for x in range(W):
            dist = abs(x - centre)
            core = max(0.0, 1.0 - dist / thick)
            halo = max(0.0, 1.0 - dist / (thick * 4.5)) ** 2 * 0.55
            value = min(1.0, core ** 0.7 + halo) * (taper ** 0.6)
            pixels[x, y] = int(value * 255)
    draw = ImageDraw.Draw(big)
    for cx, cy, r in ((0.62, 0.22, 3.0), (0.74, 0.47, 2.2), (0.58, 0.71, 2.8), (0.80, 0.83, 1.8), (0.70, 0.10, 1.6)):
        draw.ellipse([cx * W - r * scale, cy * H - r * scale, cx * W + r * scale, cy * H + r * scale], fill=230)
    big = big.filter(ImageFilter.GaussianBlur(1.2 * scale))
    alpha = big.resize((width, height), Image.LANCZOS)
    image = Image.new("RGBA", (width, height), (255, 255, 255, 0))
    image.putalpha(alpha)
    save(image, "omen_side")


def options_bg():
    """Backdrop of the options window's content area: tools/source/options-bg.jpg (art by
    Alexandr Karpov, see NOTICE.md), blurred and darkened so the settings read on top of it.
    The content area is 690x499; the crop has that shape and is stored as 1024x512, which the
    client stretches back, so nothing looks squashed."""
    path = os.path.join(ROOT, "tools", "source", "options-bg.jpg")
    if not os.path.exists(path):
        return
    source = Image.open(path).convert("RGB")
    w, h = source.size
    ch = int(w * 499 / 690)
    top = max(0, min(h - ch, int(h * 0.47) - ch // 2))
    crop = source.crop((0, top, w, top + ch)).resize((1024, 742), Image.LANCZOS)
    crop = crop.filter(ImageFilter.GaussianBlur(9))
    crop = ImageEnhance.Color(crop).enhance(0.85)
    crop = ImageEnhance.Brightness(crop).enhance(0.32)
    # Darker towards the edges, so the page's first lines and the scrollbar stay plain.
    big = 1024
    vignette = Image.new("L", (big, 742), 0)
    ImageDraw.Draw(vignette).ellipse([-big * 0.1, -742 * 0.15, big * 1.1, 742 * 1.15], fill=255)
    vignette = vignette.filter(ImageFilter.GaussianBlur(120))
    dark = Image.new("RGB", crop.size, (18, 15, 12))
    crop = Image.composite(crop, dark, vignette)
    save(crop.resize((1024, 512), Image.LANCZOS).convert("RGBA"), "options_bg")


glow_box()
hint_ring()
hint_ring("circle", "hint_ring_circle")
hint_ring("rounded", "hint_ring_rounded")
icon_mask("circle", "icon_mask_circle")
icon_mask("rounded", "icon_mask_rounded")
icon_overlay("icon_shade", shade)
icon_overlay("icon_gloss", gloss)
icon_cross()
glow_dot()
omen_side()
spark()
shape("shape_diamond", diamond)
shape("shape_paw", paw)
logo()
options_bg()
