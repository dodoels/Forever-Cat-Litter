"""Draws docs/mockup.png: what the HUD's geometry and colours give for each theme, in Cat Form.

A drawing from the same numbers the addon uses (theme colours, the Classic layout), not a
screenshot: spell icons are placeholders and the bar textures are flat. It exists so layout and
palette changes can be judged without the game.   python tools/mockup.py
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCALE = 2

THEMES = [
    ("Feral", dict(mana=(56, 122, 242), energy=(255, 194, 41), combo=(235, 31, 26), last=(255, 128, 20),
                   back=(15, 13, 13), border=(0, 0, 0), glow=(255, 217, 77))),
    ("Ellesmere", dict(mana=(51, 140, 242), energy=(250, 212, 64), combo=(12, 210, 159), last=(12, 210, 159),
                       back=(8, 11, 13), border=(0, 0, 0), glow=(12, 210, 159))),
    ("Blizzard", dict(mana=(0, 112, 222), energy=(255, 255, 0), combo=(255, 209, 0), last=(255, 77, 26),
                      back=(0, 0, 0), border=(64, 64, 64), glow=(102, 204, 255))),
    ("Midnight", dict(mana=(77, 115, 255), energy=(255, 219, 102), combo=(179, 115, 255), last=(255, 128, 230),
                      back=(10, 8, 26), border=(20, 18, 41), glow=(140, 191, 255))),
    ("Kitten", dict(mana=(115, 184, 255), energy=(255, 204, 115), combo=(115, 199, 255), last=(255, 140, 153),
                    back=(31, 20, 26), border=(41, 26, 36), glow=(255, 191, 217))),
    ("Mono", dict(mana=(128, 179, 255), energy=(242, 242, 242), combo=(242, 242, 242), last=(255, 204, 51),
                  back=(0, 0, 0), border=(0, 0, 0), glow=(255, 255, 255))),
]

ICONS = [(196, 92, 40), (120, 60, 160), (60, 130, 90), (170, 60, 60), (70, 110, 170), (150, 130, 60)]
HINTS = ["Rip", "Rake", "Bite", "SP", "Pool"]


def font(size):
    for name in ("arialbd.ttf", "arial.ttf"):
        try:
            return ImageFont.truetype(name, size * SCALE)
        except OSError:
            pass
    return ImageFont.load_default()


def box(draw, x, y, w, h, fill, border):
    draw.rectangle([x * SCALE, y * SCALE, (x + w) * SCALE - 1, (y + h) * SCALE - 1], fill=border)
    draw.rectangle([(x + 1) * SCALE, (y + 1) * SCALE, (x + w - 1) * SCALE - 1, (y + h - 1) * SCALE - 1], fill=fill)


def hud(draw, cx, top, theme):
    width, gap = 240, 2
    left = cx - width // 2
    y = top
    # Cooldowns, top row: 5 icons of 36.
    size, count = 36, 5
    x = cx - (count * size + (count - 1) * gap) // 2
    for i in range(count):
        box(draw, x + i * (size + gap), y, size, size, ICONS[i], theme["border"])
    y += size + gap
    # Hints: five slots of 30, the third lit.
    size, hgap = 30, 4
    x = cx - (5 * size + 4 * hgap) // 2
    for i, name in enumerate(HINTS):
        lit = i in (2,)
        colour = (200, 150, 60) if lit else (40, 40, 40)
        if lit:
            draw.rectangle([(x + i * (size + hgap) - 3) * SCALE, (y - 3) * SCALE,
                            (x + i * (size + hgap) + size + 3) * SCALE, (y + size + 3) * SCALE], outline=theme["glow"], width=2 * SCALE)
        box(draw, x + i * (size + hgap), y, size, size, colour, theme["border"])
        draw.text(((x + i * (size + hgap) + size / 2) * SCALE, (y + size / 2) * SCALE), name, font=font(8),
                  fill=(255, 255, 255) if lit else (120, 120, 120), anchor="mm")
    y += size + gap
    bar_top = y
    # Combo points: 3 of 5.
    seg = (width - 4 * gap) // 5
    for i in range(5):
        full = i < 3
        colour = (theme["last"] if i == 4 else theme["combo"]) if full else theme["back"]
        box(draw, left + i * (seg + gap), y, seg, 9, colour, theme["border"])
    y += 9 + gap
    # Main bar: energy 70.
    box(draw, left, y, width, 18, theme["back"], theme["border"])
    draw.rectangle([(left + 1) * SCALE, (y + 1) * SCALE, (left + 1 + int((width - 2) * 0.7)) * SCALE, (y + 17) * SCALE - 1], fill=theme["energy"])
    draw.text((cx * SCALE, (y + 9) * SCALE), "70", font=font(11), fill=(255, 255, 255), anchor="mm",
              stroke_width=SCALE, stroke_fill=(0, 0, 0))
    y += 18 + gap
    # Mana bar.
    box(draw, left, y, width, 6, theme["back"], theme["border"])
    draw.rectangle([(left + 1) * SCALE, (y + 1) * SCALE, (left + 1 + int((width - 2) * 0.78)) * SCALE, (y + 5) * SCALE - 1], fill=theme["mana"])
    y += 6
    bar_bottom = y
    # Shift badges to the right of the bar group.
    badge = bar_bottom - bar_top
    for i, (label, colour) in enumerate((("4", (90, 70, 40)), ("3", (40, 70, 110)))):
        bx = (left - gap - badge) if i == 0 else (left + width + gap)
        box(draw, bx, bar_top, badge, badge, colour, theme["border"])
        draw.text(((bx + badge / 2) * SCALE, (bar_top + badge / 2) * SCALE), label, font=font(14), fill=(255, 255, 255),
                  anchor="mm", stroke_width=SCALE, stroke_fill=(0, 0, 0))
    y += gap
    # Cooldowns, bottom row: 6 icons of 28.
    size, count = 28, 6
    x = cx - (count * size + (count - 1) * gap) // 2
    for i in range(count):
        box(draw, x + i * (size + gap), y, size, size, ICONS[(i + 2) % 6], theme["border"])


def main():
    cell_w, cell_h = 380, 210
    image = Image.new("RGB", (cell_w * 3 * SCALE, cell_h * 2 * SCALE), (38, 36, 40))
    draw = ImageDraw.Draw(image)
    for index, (name, theme) in enumerate(THEMES):
        col, row = index % 3, index // 3
        ox, oy = col * cell_w, row * cell_h
        draw.text(((ox + 14) * SCALE, (oy + 10) * SCALE), name, font=font(12), fill=(220, 220, 220))
        hud(draw, ox + cell_w // 2, oy + 40, theme)
    image.save(os.path.join(ROOT, "docs", "mockup.png"))
    print("wrote docs/mockup.png", image.size)


if __name__ == "__main__":
    main()
