"""Generate Anger's pixel-art tiles and parallax backdrop.

    python3 tools/generate_pixel_anger.py

Writes art/anger/pixel/ (same layout as Joy, see generate_pixel_joy.py):
    ground_top.png 16x8, ground_fill.png 16x16, plank.png 16x6,
    brittle.png 16x16, reinforced.png 16x16, vent.png 24x8,
    bg_sky.png, bg_far.png, bg_near.png, bg_embers.png (320x180)

Anger reads as: black basalt, cracks glowing from inside, red smoke, sparks.
Heat lives *inside* the rock (seams and lips glow), never on the surface.
"""
import math
import os
import random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "anger", "pixel")
C = {
    "black": (20, 11, 10), "rock0": (30, 18, 16), "rock1": (42, 28, 25), "rock2": (58, 38, 34),
    "rock3": (74, 48, 42), "rock4": (92, 59, 51),
    "ember0": (110, 42, 30), "ember1": (194, 80, 31), "ember2": (255, 106, 43),
    "ember3": (255, 138, 61), "ember4": (255, 178, 92), "hot": (255, 228, 170),
    "steel0": (42, 34, 32), "steel1": (70, 58, 55), "steel2": (107, 90, 85), "steel3": (140, 122, 116),
    "sky0": (22, 10, 12), "sky1": (34, 14, 16), "sky2": (58, 20, 18), "sky3": (98, 34, 22), "sky4": (140, 46, 26),
    "far": (46, 18, 18), "far_rim": (120, 40, 24), "near": (24, 12, 12), "near_rim": (90, 30, 20),
}
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def rgba(c, a=255):
    return c + (a,)


def dither(x, y, f):
    return f * 16 > BAYER[y % 4][x % 4]


def ground_fill():
    # Basalt bricks, staggered, with one glowing seam.
    im = Image.new("RGBA", (16, 16), rgba(C["rock1"]))
    d = ImageDraw.Draw(im)
    for y0, off in ((0, 0), (8, 8)):
        d.line([(0, y0), (15, y0)], fill=rgba(C["rock0"]))
        for x in (off % 16, (off + 8) % 16):
            d.line([(x, y0), (x, y0 + 7)], fill=rgba(C["rock0"]))
        d.line([(0, y0 + 1), (15, y0 + 1)], fill=rgba(C["rock2"]))
    for x, y in ((3, 4), (11, 12), (13, 3)):
        d.point((x, y), fill=rgba(C["rock2"]))
    for p in ((5, 10), (6, 11), (6, 12)):
        d.point(p, fill=rgba(C["ember0"]))
    d.point((6, 11), fill=rgba(C["ember1"]))
    return im


def ground_top():
    im = Image.new("RGBA", (16, 8), (0, 0, 0, 0))
    px = im.load()
    for x in range(16):
        if x in (3, 10, 11):
            px[x, 1] = rgba(C["rock3"])          # little rock teeth
        px[x, 2] = rgba(C["rock4"])
        px[x, 3] = rgba(C["ember3"] if x in (6, 7, 13) else C["rock3"])
        px[x, 4] = rgba(C["ember1"] if x in (5, 6, 7, 8, 13) else C["rock2"])
        px[x, 5] = rgba(C["ember0"] if x in (6, 7) else C["rock2"])
        px[x, 6] = rgba(C["rock1"] if dither(x, 6, 0.5) else C["rock2"])
        px[x, 7] = rgba(C["rock1"])
    return im


def plank():
    im = Image.new("RGBA", (16, 6), rgba(C["black"]))
    d = ImageDraw.Draw(im)
    d.line([(0, 1), (15, 1)], fill=rgba(C["ember2"]))       # hot top edge
    d.rectangle([0, 2, 15, 3], fill=rgba(C["rock3"]))
    d.line([(0, 4), (15, 4)], fill=rgba(C["rock1"]))
    for x in (4, 12):
        d.line([(x, 2), (x, 3)], fill=rgba(C["rock1"]))     # rivet seams
    d.point((8, 1), fill=rgba(C["ember4"]))
    return im


def brittle():
    im = Image.new("RGBA", (16, 16), rgba(C["black"]))
    d = ImageDraw.Draw(im)
    d.rectangle([1, 1, 14, 14], fill=rgba(C["rock2"]))
    d.line([(1, 1), (14, 1)], fill=rgba(C["rock4"]))
    d.line([(1, 14), (14, 14)], fill=rgba(C["rock1"]))
    crack = [(7, 1), (6, 3), (8, 5), (7, 7), (9, 8), (10, 10), (8, 12), (9, 14)]
    for i in range(len(crack) - 1):
        d.line([crack[i], crack[i + 1]], fill=rgba(C["ember1"]))
    for p in ((8, 5), (9, 8), (8, 12)):
        d.point(p, fill=rgba(C["ember4"]))
    d.line([(9, 8), (12, 7), (14, 8)], fill=rgba(C["ember0"]))
    return im


def reinforced():
    im = Image.new("RGBA", (16, 16), rgba(C["black"]))
    d = ImageDraw.Draw(im)
    d.rectangle([1, 1, 14, 14], fill=rgba(C["steel1"]))
    d.line([(1, 1), (14, 1)], fill=rgba(C["steel3"])); d.line([(1, 1), (1, 14)], fill=rgba(C["steel2"]))
    d.line([(1, 14), (14, 14)], fill=rgba(C["steel0"])); d.line([(14, 1), (14, 14)], fill=rgba(C["steel0"]))
    d.line([(1, 7), (14, 7)], fill=rgba(C["steel0"])); d.line([(1, 8), (14, 8)], fill=rgba(C["steel2"]))
    for p in ((3, 3), (12, 3), (3, 12), (12, 12)):
        d.point(p, fill=rgba(C["steel3"]))
    d.point((7, 4), fill=rgba(C["ember1"]))     # a little heat behind the plate
    return im


def vent():
    im = Image.new("RGBA", (24, 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(2, 7), (5, 1), (18, 1), (21, 7)], fill=rgba(C["black"]))
    d.polygon([(3, 7), (6, 2), (17, 2), (20, 7)], fill=rgba(C["rock2"]))
    d.line([(8, 2), (15, 2)], fill=rgba(C["ember2"]))
    d.line([(9, 1), (14, 1)], fill=rgba(C["ember4"]))
    d.line([(6, 4), (17, 4)], fill=rgba(C["rock3"]))
    return im


def periodic(x, w, waves):
    return sum(a * math.sin(2 * math.pi * (k * x / w) + p) for a, k, p in waves)


def bg_sky():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H))
    px = im.load()
    stops = [C["sky0"], C["sky1"], C["sky2"], C["sky3"], C["sky4"]]
    for y in range(H):
        t = (y / H) ** 1.4 * (len(stops) - 1)
        i = min(int(t), len(stops) - 2)
        f = t - i
        for x in range(W):
            # slow smoke bands drifting through the gradient
            band = 0.12 * math.sin(2 * math.pi * (x / W * 2) + y * 0.15)
            ff = min(max(f + band, 0.0), 1.0)
            px[x, y] = rgba(stops[i + 1] if dither(x, y, ff) else stops[i])
    return im


def ridge(W, H, base, waves, jag, col, rim, seed, glow_seams=False):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    random.seed(seed)
    jag_vals = [random.randint(0, jag) for _ in range(W // 4 + 1)]
    tops = []
    for x in range(W):
        j = jag_vals[(x // 4) % len(jag_vals)] if jag else 0
        tops.append(int(base - periodic(x, W, waves) - j))
    for x in range(W):
        for y in range(max(tops[x], 0), H):
            px[x, y] = rgba(col)
        if 0 <= tops[x] < H:
            px[x, tops[x]] = rgba(rim)
            if tops[x] + 1 < H and dither(x, tops[x] + 1, 0.5):
                px[x, tops[x] + 1] = rgba(rim)
    if glow_seams:
        d = ImageDraw.Draw(im)
        for _ in range(5):
            x = random.randrange(W)
            y = tops[x] + random.randint(6, 20)
            pts = [(x, y)]
            for _ in range(5):
                x += random.randint(-2, 2); y += random.randint(2, 4)
                pts.append((x, y))
            d.line(pts, fill=rgba(C["ember0"]))
    return im


def bg_embers():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    random.seed(5)
    for _ in range(40):
        x, y = random.randrange(W), random.randrange(H)
        px[x, y] = rgba(random.choice([C["ember2"], C["ember3"], C["ember4"], C["hot"]]))
        if random.random() < 0.3 and y > 0:
            px[x, y - 1] = rgba(C["ember1"])
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    ground_top().save(f"{OUT}/ground_top.png")
    ground_fill().save(f"{OUT}/ground_fill.png")
    plank().save(f"{OUT}/plank.png")
    brittle().save(f"{OUT}/brittle.png")
    reinforced().save(f"{OUT}/reinforced.png")
    vent().save(f"{OUT}/vent.png")
    bg_sky().save(f"{OUT}/bg_sky.png")
    ridge(320, 180, 118, [(14, 1, 0.5), (8, 2, 1.7), (3, 5, 0.2)], 3, C["far"], C["far_rim"], 2).save(f"{OUT}/bg_far.png")
    ridge(320, 180, 150, [(10, 1, 2.0), (6, 3, 0.9)], 6, C["near"], C["near_rim"], 8, glow_seams=True).save(f"{OUT}/bg_near.png")
    bg_embers().save(f"{OUT}/bg_embers.png")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
