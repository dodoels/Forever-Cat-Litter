"""Draws docs/mockup.png: what the HUD's geometry and colours give for each theme, in Cat Form,
and docs/mockup-layout.png: every block of the HUD with its name, the planned ones dashed.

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
    # A rotation hint: a glowing border on the icon it is about (here the fourth).
    hx = x + 3 * (size + gap)
    draw.rectangle([(hx - 3) * SCALE, (y - 3) * SCALE, (hx + size + 3) * SCALE, (y + size + 3) * SCALE],
                   outline=(255, 209, 64), width=2 * SCALE)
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
    for mark, colour in ((0.55, (90, 180, 255)), (0.75, (255, 255, 255))):  # energy bar marks
        mx = left + 1 + int((width - 2) * mark)
        draw.rectangle([mx * SCALE, (y + 1) * SCALE, (mx + 1) * SCALE, (y + 17) * SCALE - 1], fill=colour)
    draw.text((cx * SCALE, (y + 9) * SCALE), "70", font=font(11), fill=(255, 255, 255), anchor="mm",
              stroke_width=SCALE, stroke_fill=(0, 0, 0))
    y += 18 + gap
    # Mana bar, with the five-second rule's shade over its right part.
    box(draw, left, y, width, 6, theme["back"], theme["border"])
    draw.rectangle([(left + 1) * SCALE, (y + 1) * SCALE, (left + 1 + int((width - 2) * 0.78)) * SCALE, (y + 5) * SCALE - 1], fill=theme["mana"])
    shade = Image.new("RGBA", (int((width - 2) * 0.4) * SCALE, 4 * SCALE), (0, 0, 0, 128))
    draw._image.paste(shade, ((left + 1 + int((width - 2) * 0.6)) * SCALE, (y + 1) * SCALE), shade)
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


def dashed(draw, x, y, w, h, colour):
    """A dashed outline: a block that is designed but not built yet."""
    step, dash = 6, 3
    for start in range(0, w, step):
        end = min(start + dash, w)
        for yy in (y, y + h - 1):
            draw.rectangle([(x + start) * SCALE, yy * SCALE, (x + end) * SCALE - 1, (yy + 1) * SCALE - 1], fill=colour)
    for start in range(0, h, step):
        end = min(start + dash, h)
        for xx in (x, x + w - 1):
            draw.rectangle([xx * SCALE, (y + start) * SCALE, (xx + 1) * SCALE - 1, (y + end) * SCALE - 1], fill=colour)


def layout():
    """docs/mockup-layout.png: the blocks top to bottom, labelled. Dashed = planned."""
    theme = THEMES[0][1]
    width, gap = 240, 2
    image = Image.new("RGB", (640 * SCALE, 256 * SCALE), (38, 36, 40))
    draw = ImageDraw.Draw(image)
    cx, y = 210, 28
    left = cx - width // 2
    plan = (120, 200, 255)
    labels = []

    def label(text, at, planned=False):
        labels.append((text, at, planned))

    # Tracked buffs (planned): one line of small icons, above everything.
    size, count = 26, 4
    x = cx - (count * size + (count - 1) * gap) // 2
    for i in range(count):
        box(draw, x + i * (size + gap), y, size, size, ICONS[(i + 3) % 6], theme["border"])
        draw.text(((x + i * (size + gap) + size - 3) * SCALE, (y + size - 3) * SCALE), str((12, 3, 8, 21)[i]),
                  font=font(8), fill=(255, 255, 255), anchor="rb", stroke_width=SCALE, stroke_fill=(0, 0, 0))
    dashed(draw, left - 4, y - 4, width + 8, size + 8, plan)
    label("Tracked buffs (planned, off by default)", y + size // 2, True)
    y += size + 8 + gap
    # Cooldowns, top.
    size, count = 36, 5
    x = cx - (count * size + (count - 1) * gap) // 2
    for i in range(count):
        box(draw, x + i * (size + gap), y, size, size, ICONS[i], theme["border"])
    label("Cooldowns, top row", y + size // 2)
    y += size + gap
    bar_top = y
    seg = (width - 4 * gap) // 5
    for i in range(5):
        colour = (theme["last"] if i == 4 else theme["combo"]) if i < 3 else theme["back"]
        box(draw, left + i * (seg + gap), y, seg, 9, colour, theme["border"])
    label("Combo points", y + 4)
    y += 9 + gap
    box(draw, left, y, width, 18, theme["back"], theme["border"])
    draw.rectangle([(left + 1) * SCALE, (y + 1) * SCALE, (left + 1 + int((width - 2) * 0.7)) * SCALE, (y + 17) * SCALE - 1], fill=theme["energy"])
    draw.text((cx * SCALE, (y + 9) * SCALE), "70", font=font(11), fill=(255, 255, 255), anchor="mm", stroke_width=SCALE, stroke_fill=(0, 0, 0))
    label("Main bar (the anchor)", y + 9)
    y += 18 + gap
    box(draw, left, y, width, 6, theme["back"], theme["border"])
    draw.rectangle([(left + 1) * SCALE, (y + 1) * SCALE, (left + 1 + int((width - 2) * 0.78)) * SCALE, (y + 5) * SCALE - 1], fill=theme["mana"])
    shade = Image.new("RGBA", (int((width - 2) * 0.4) * SCALE, 4 * SCALE), (0, 0, 0, 128))
    image.paste(shade, ((left + 1 + int((width - 2) * 0.6)) * SCALE, (y + 1) * SCALE), shade)
    label("Second row: mana, shaded by the five-second rule", y + 3)
    y += 6
    bar_bottom = y
    badge = bar_bottom - bar_top
    for i, (text, colour) in enumerate((("4", (90, 70, 40)), ("3", (40, 70, 110)))):
        bx = (left - gap - badge) if i == 0 else (left + width + gap)
        box(draw, bx, bar_top, badge, badge, colour, theme["border"])
        draw.text(((bx + badge / 2) * SCALE, (bar_top + badge / 2) * SCALE), text, font=font(14), fill=(255, 255, 255),
                  anchor="mm", stroke_width=SCALE, stroke_fill=(0, 0, 0))
    y += gap
    size, count = 28, 6
    x = cx - (count * size + (count - 1) * gap) // 2
    for i in range(count):
        box(draw, x + i * (size + gap), y, size, size, ICONS[(i + 2) % 6], theme["border"])
    label("Cooldowns, bottom row", y + size // 2)
    y += size + gap + 2
    # Cast bar: hangs under the HUD while casting.
    box(draw, left, y, width, 10, theme["back"], theme["border"])
    draw.rectangle([(left + 1) * SCALE, (y + 1) * SCALE, (left + 1 + int((width - 2) * 0.45)) * SCALE, (y + 9) * SCALE - 1], fill=(230, 180, 60))
    label("Cast bar (only while casting)", y + 5)
    y += 10 + gap + 6
    # Tracked bars (planned): timer bars hanging under everything, growing down.
    top = y
    for i, (name, fill, colour, time) in enumerate((("Nature's Grace", 0.72, (220, 150, 40), "11"), ("Barkskin", 0.4, (90, 170, 90), "6"),
                                                    ("Tiger's Fury", 0.2, (220, 90, 50), "1.4"))):
        box(draw, left, y, 14, 14, ICONS[(i + 1) % 6], theme["border"])
        box(draw, left + 14 + gap, y, width - 14 - gap, 14, theme["back"], theme["border"])
        draw.rectangle([(left + 17) * SCALE, (y + 1) * SCALE, (left + 17 + int((width - 18) * fill)) * SCALE, (y + 13) * SCALE - 1], fill=colour)
        draw.text(((left + 21) * SCALE, (y + 7) * SCALE), name, font=font(8), fill=(255, 255, 255), anchor="lm", stroke_width=SCALE, stroke_fill=(0, 0, 0))
        draw.text(((left + width - 4) * SCALE, (y + 7) * SCALE), time, font=font(8), fill=(255, 255, 255), anchor="rm", stroke_width=SCALE, stroke_fill=(0, 0, 0))
        y += 14 + gap
    dashed(draw, left - 4, top - 4, width + 8, y - top + 6, plan)
    label("Tracked bars (planned, off by default)", (top + y) // 2, True)

    lx = left + width + 44
    for text, at, planned in labels:
        colour = plan if planned else (220, 220, 220)
        draw.line([(left + width + (30 if not planned else 6)) * SCALE, at * SCALE, (lx - 4) * SCALE, at * SCALE], fill=(110, 110, 110), width=SCALE)
        draw.text((lx * SCALE, at * SCALE), text, font=font(10), fill=colour, anchor="lm")
    draw.text((14 * SCALE, 8 * SCALE), "Blocks, top to bottom (Cat Form). Shapeshift badges sit left and right of the bars.",
              font=font(10), fill=(170, 170, 170))
    image.save(os.path.join(ROOT, "docs", "mockup-layout.png"))
    print("wrote docs/mockup-layout.png", image.size)


def main():
    layout()
    cell_w, cell_h = 380, 180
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
