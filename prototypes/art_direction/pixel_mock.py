"""Style B mock-up: hand-placed-style pixel art, blob -> shinobi warrior.

Draws at the game's "art resolution" (320x180) and scales up 6x with
nearest-neighbour, the way a pixel-art game renders. Run:
    python3 pixel_mock.py OUT_DIR
"""
import sys
from PIL import Image, ImageDraw, ImageFont

W, H = 320, 180
GROUND = 132
# One small palette for everything = instant cohesion.
P = {
    "sky0": (24, 18, 48), "sky1": (38, 27, 70), "sky2": (58, 40, 92), "sky3": (86, 56, 112),
    "hill_far": (52, 38, 86), "hill_near": (36, 27, 62),
    "ground": (44, 30, 58), "ground_dk": (30, 21, 42), "grass": (96, 74, 140), "grass_lt": (140, 112, 186),
    "star": (200, 190, 240),
    "outline": (34, 22, 62), "shadow": (120, 98, 186), "base": (176, 160, 232), "light": (222, 214, 252),
    "spec": (255, 255, 255), "heart": (255, 196, 224), "heart_glow": (236, 190, 246),
    "scarf": (198, 34, 64), "scarf_dk": (122, 16, 46),
    "blade": (236, 244, 255), "blade_dk": (150, 170, 210), "guard": (90, 70, 120),
}
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def background(img):
    px = img.load()
    bands = [P["sky0"], P["sky1"], P["sky2"], P["sky3"]]
    for y in range(GROUND):
        t = y / GROUND * (len(bands) - 1)
        i = min(int(t), len(bands) - 2)
        f = t - i
        for x in range(W):
            # ordered dithering: blend two colours with a fixed pattern, no new colours
            px[x, y] = bands[i + 1] if f * 16 > BAYER[y % 4][x % 4] else bands[i]
    import random
    random.seed(4)
    for _ in range(40):
        x, y = random.randrange(W), random.randrange(70)
        px[x, y] = P["star"]
    d = ImageDraw.Draw(img)
    import math
    for x in range(W):
        h1 = int(98 + 10 * math.sin(x * 0.03) + 5 * math.sin(x * 0.081 + 1))
        d.line([(x, h1), (x, GROUND)], fill=P["hill_far"])
        h2 = int(114 + 7 * math.sin(x * 0.05 + 2) + 3 * math.sin(x * 0.13))
        d.line([(x, h2), (x, GROUND)], fill=P["hill_near"])
    d.rectangle([0, GROUND, W, H], fill=P["ground"])
    for x in range(W):
        d.point((x, GROUND), fill=P["grass_lt"] if x % 7 else P["grass"])
        if (x * 37) % 11 < 3:
            d.point((x, GROUND - 1), fill=P["grass"])
        d.point((x, GROUND + 1), fill=P["grass"])
    for y in range(GROUND + 4, H, 6):
        for x in range((y * 3) % 11, W, 11):
            d.point((x, y), fill=P["ground_dk"])


def shade(mask, img, ox, oy, extra=None):
    """Turn a 1-bit body mask into shaded pixel art: outline, light rim
    (top-left), shadow rim (bottom-right), base in between."""
    m = mask.load()
    w, h = mask.size
    px = img.load()
    inside = lambda x, y: 0 <= x < w and 0 <= y < h and m[x, y] > 0
    for y in range(h):
        for x in range(w):
            X, Y = ox + x, oy + y
            if not (0 <= X < W and 0 <= Y < H):
                continue
            if inside(x, y):
                c = P["base"]
                if not inside(x + 2, y + 2) or not inside(x + 1, y + 1):
                    c = P["shadow"]
                elif not inside(x - 1, y - 2) or not inside(x - 2, y - 1):
                    c = P["light"]
                px[X, Y] = c
            elif any(inside(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[X, Y] = P["outline"]


def limb(d, pts, w):
    d.line(pts, fill=255, width=w, joint="curve")
    for x, y in (pts[0], pts[-1]):
        r = w / 2
        d.ellipse([x - r, y - r, x + r - 1, y + r - 1], fill=255)


def body(form):
    """Return (mask, decorations) for one form on a 64x64 sprite; ground at y=60."""
    mask = Image.new("L", (64, 64), 0)
    d = ImageDraw.Draw(mask)
    deco = []  # (kind, data) drawn on top after shading
    if form == 0:
        d.ellipse([21, 42, 43, 60], fill=255)
        d.ellipse([39, 54, 44, 59], fill=255)          # a little drip
        deco += [("heart", (31, 50)), ("spec", (26, 46))]
    elif form == 1:
        d.ellipse([23, 33, 41, 51], fill=255)
        limb(d, [(28, 49), (27, 55), (26, 59)], 4)
        limb(d, [(36, 49), (37, 55), (38, 59)], 4)
        deco += [("heart", (32, 41)), ("spec", (27, 37))]
    elif form == 2:
        d.ellipse([23, 32, 41, 50], fill=255)
        limb(d, [(28, 48), (27, 55), (26, 59)], 4)
        limb(d, [(36, 48), (37, 55), (38, 59)], 4)
        limb(d, [(24, 38), (20, 44), (20, 49)], 3)
        limb(d, [(40, 38), (44, 44), (44, 49)], 3)
        deco += [("heart", (32, 40)), ("spec", (27, 36))]
    elif form in (3, 4):
        d.ellipse([25, 31, 39, 49], fill=255)
        d.ellipse([26, 17, 38, 29], fill=255)
        limb(d, [(32, 28), (32, 32)], 4)
        limb(d, [(29, 47), (28, 54), (27, 59)], 4)
        limb(d, [(35, 47), (36, 54), (37, 59)], 4)
        limb(d, [(26, 35), (22, 41), (21, 47)], 3)
        limb(d, [(38, 35), (42, 41), (43, 47)], 3)
        deco += [("heart", (32, 39)), ("spec", (29, 20))]
        if form == 4:
            deco += [("eye", (30, 23)), ("eye", (34, 23))]
    else:  # the warrior: crouched, slimmer, facing right
        d.ellipse([27, 32, 37, 47], fill=255)
        d.ellipse([28, 21, 38, 31], fill=255)
        limb(d, [(32, 30), (32, 33)], 3)
        limb(d, [(29, 45), (25, 52), (22, 59)], 4)
        limb(d, [(35, 45), (40, 51), (41, 59)], 4)
        limb(d, [(28, 36), (24, 41), (21, 44)], 3)
        limb(d, [(36, 36), (41, 39), (45, 38)], 3)
        deco += [("scarf", [(31, 32), (26, 30), (21, 32), (16, 29), (11, 31)]),
                 ("sword", ((45, 38), (60, 22))),
                 ("heart", (32, 39)), ("spec", (30, 23)),
                 ("slit", (32, 25)), ("slit", (35, 25))]
    return mask, deco


def draw_sprite(img, form, ox, oy):
    mask, deco = body(form)
    d = ImageDraw.Draw(img)
    for kind, data in deco:  # scarf goes behind the body
        if kind == "scarf":
            pts = [(ox + x, oy + y) for x, y in data]
            d.line([(x, y + 1) for x, y in pts], fill=P["scarf_dk"], width=3)
            d.line(pts, fill=P["scarf"], width=2)
    shade(mask, img, ox, oy)
    for kind, data in deco:
        if kind == "heart":
            x, y = ox + data[0], oy + data[1]
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (1, -1), (-1, 1)):
                d.point((x + dx, y + dy), fill=P["heart_glow"])
            d.point((x, y), fill=P["spec"])
        elif kind == "spec":
            d.point((ox + data[0], oy + data[1]), fill=P["spec"])
            d.point((ox + data[0] + 1, oy + data[1]), fill=P["spec"])
        elif kind == "eye":
            d.line([(ox + data[0], oy + data[1]), (ox + data[0], oy + data[1] + 1)], fill=P["spec"])
        elif kind == "slit":
            d.line([(ox + data[0], oy + data[1]), (ox + data[0] + 1, oy + data[1])], fill=P["spec"])
        elif kind == "sword":
            (x0, y0), (x1, y1) = data
            d.line([(ox + x0, oy + y0), (ox + x1, oy + y1)], fill=P["blade_dk"], width=2)
            d.line([(ox + x0 + 1, oy + y0 - 1), (ox + x1, oy + y1)], fill=P["blade"], width=1)
            d.line([(ox + x0 - 1, oy + y0 - 3), (ox + x0 + 3, oy + y0 + 1)], fill=P["guard"], width=1)


def main(out):
    img = Image.new("RGB", (W, H))
    background(img)
    xs = [10, 60, 110, 160, 210, 255]
    for i, x in enumerate(xs):
        draw_sprite(img, i, x, GROUND - 60)
    big = img.resize((W * 6, H * 6), Image.NEAREST)
    d = ImageDraw.Draw(big)
    try:
        font = ImageFont.load_default(size=26)
    except TypeError:
        font = ImageFont.load_default()
    labels = ["Formless", "+ Legs (Joy)", "+ Arms (Anger)", "+ Head (Sadness)", "+ Eyes (Fear)", "Warrior (ending)"]
    for x, t in zip(xs, labels):
        cx = (x + 32) * 6
        tw = d.textlength(t, font=font)
        d.text((cx - tw / 2, (GROUND + 12) * 6), t, fill=(200, 190, 240), font=font)
    big.save(f"{out}/B_lineup.png")
    # Hero shot: the warrior, 12x.
    hero = Image.new("RGB", (W, H))
    background(hero)
    draw_sprite(hero, 5, 128, GROUND - 60)
    hero.crop((80, 45, 240, 135)).resize((1920, 1080), Image.NEAREST).save(f"{out}/B_warrior.png")


if __name__ == "__main__":
    main(sys.argv[1])
