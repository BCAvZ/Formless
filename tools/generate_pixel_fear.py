"""Generate Fear's pixel-art tiles and parallax backdrop.

    python3 tools/generate_pixel_fear.py

Writes art/fear/pixel/: ground_top.png 16x8, ground_fill.png 16x16,
plank.png 16x6, bg_sky.png, bg_far.png, bg_near.png, bg_motes.png (320x180).

Fear reads as: near-black violet, cold, being watched. Eyes open in the dark
far away, thin black spires crowd closer, and the only light is a pale lilac
rim on the edge of the ground you stand on.
"""
import math
import os
import random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "fear", "pixel")
C = {
    "ink": (12, 8, 20), "stone0": (22, 16, 34), "stone1": (31, 23, 48), "stone2": (39, 30, 60),
    "stone3": (62, 49, 94), "rim": (168, 146, 222), "pale": (233, 226, 255),
    "wood0": (26, 19, 36), "wood1": (40, 30, 56), "wood2": (58, 45, 80), "wood3": (96, 80, 130),
    "sky0": (9, 6, 15), "sky1": (16, 11, 26), "sky2": (24, 17, 38), "sky3": (34, 25, 54),
    "iris": (107, 79, 168), "white": (233, 226, 255), "pupil": (18, 13, 28),
    "white_far": (84, 70, 120), "iris_far": (50, 38, 82),
    "spire": (12, 8, 20), "spire_rim": (52, 40, 80), "spire_far": (28, 21, 44), "mote": (190, 172, 240),
}
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def rgba(c, a=255):
    return c + (a,)


def dither(x, y, f):
    return f * 16 > BAYER[y % 4][x % 4]


def ground_fill():
    im = Image.new("RGBA", (16, 16), rgba(C["stone1"]))
    d = ImageDraw.Draw(im)
    # cracked slate slabs
    for (x0, y0, x1, y1) in [(0, 0, 9, 5), (10, 0, 15, 7), (0, 6, 5, 15), (6, 8, 15, 15)]:
        d.rectangle([x0 + 1, y0 + 1, x1 - 1, y1 - 1], fill=rgba(C["stone2"]))
        d.line([(x0 + 1, y0 + 1), (x1 - 1, y0 + 1)], fill=rgba(C["stone3"]))
    d.line([(8, 10), (10, 13)], fill=rgba(C["stone0"]))
    return im


def ground_top():
    im = Image.new("RGBA", (16, 8), (0, 0, 0, 0))
    px = im.load()
    for x in range(16):
        px[x, 2] = rgba(C["rim"] if x % 6 else C["pale"])     # cold rim light
        px[x, 3] = rgba(C["stone3"])
        px[x, 4] = rgba(C["stone2"])
        px[x, 5] = rgba(C["stone2"] if dither(x, 5, 0.6) else C["stone1"])
        px[x, 6] = rgba(C["stone1"])
        px[x, 7] = rgba(C["stone1"])
    # a hairline crack running down from the edge
    px[11, 3] = rgba(C["stone0"]); px[11, 4] = rgba(C["stone0"]); px[12, 5] = rgba(C["stone0"])
    return im


def plank():
    im = Image.new("RGBA", (16, 6), rgba(C["ink"]))
    d = ImageDraw.Draw(im)
    d.line([(0, 1), (15, 1)], fill=rgba(C["wood3"]))
    d.rectangle([0, 2, 15, 3], fill=rgba(C["wood2"]))
    d.line([(0, 4), (15, 4)], fill=rgba(C["wood0"]))
    d.line([(7, 2), (7, 3)], fill=rgba(C["wood1"]))
    d.point((3, 1), fill=rgba(C["rim"]))
    return im


def bg_sky():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H))
    px = im.load()
    stops = [C["sky0"], C["sky1"], C["sky2"], C["sky3"]]
    for y in range(H):
        t = (y / H) * (len(stops) - 1)
        i = min(int(t), len(stops) - 2)
        f = t - i
        for x in range(W):
            haze = 0.15 * math.sin(2 * math.pi * x / W * 2 + y * 0.05)
            px[x, y] = rgba(stops[i + 1] if dither(x, y, min(max(f + haze, 0), 1)) else stops[i])
    return im


def eye(px, cx, cy, w, open_f=1.0, dim=False):
    """An almond eye w px wide: pale white, violet iris, dark pupil.
    dim=True uses the far palette so distant eyes sit back in the dark."""
    white, iris, pupil = (C["white_far"], C["iris_far"], C["sky0"]) if dim else (C["white"], C["iris"], C["pupil"])
    h = max(1, int(w * 0.32 * open_f))
    for x in range(-w // 2, w // 2 + 1):
        half = int(round(h * math.sqrt(max(0.0, 1 - (2 * x / w) ** 2))))
        for y in range(-half, half + 1):
            xx, yy = cx + x, cy + y
            if 0 <= xx < 320 and 0 <= yy < 180:
                r = math.hypot(x, y)
                c = pupil if r <= max(0.5, h * 0.5) else iris if r <= h + 0.5 else white
                px[xx, yy] = rgba(c)


def bg_far():
    """Eyes, opened in the dark at different sizes, half-lidded, watching."""
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    random.seed(4)
    spots = []
    while len(spots) < 14:
        x, y = random.randint(8, W - 8), random.randint(12, 110)
        if all(abs(x - a) > 26 or abs(y - b) > 18 for a, b in spots):
            spots.append((x, y))
    for (x, y) in spots:
        eye(px, x, y, random.choice((5, 7, 9, 11, 15)), random.choice((0.4, 0.6, 1.0)), dim=True)
    # far spires along the bottom, so the eyes sit in a "forest"
    d = ImageDraw.Draw(im)
    for x0 in range(0, W, 9):
        h = random.randint(30, 70)
        d.polygon([(x0, H), (x0 + 3, H - h), (x0 + 6, H)], fill=rgba(C["spire_far"]))
    return im


def bg_near():
    """Close black spires; a few carry a small eye that catches the rim light."""
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    random.seed(8)
    x = 4
    while x < W:
        w = random.randint(4, 8)
        top = random.randint(30, 90)
        lean = random.choice((-2, -1, 0, 1, 2))
        d.polygon([(x, H), (x + w // 2 + lean, top), (x + w, H)], fill=rgba(C["spire"]))
        d.line([(x, H), (x + w // 2 + lean, top)], fill=rgba(C["spire_rim"]))   # rim on the lit (left) side
        if random.random() < 0.3:
            eye(im.load(), x + w // 2, random.randint(top + 30, 150), 5, 0.6)
        x += w + random.randint(18, 40)
    d.rectangle([0, 168, W, H], fill=rgba(C["spire"]))
    return im


def bg_motes():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    random.seed(13)
    for _ in range(45):
        x, y = random.randrange(W), random.randrange(H)
        px[x, y] = rgba(C["mote"], random.choice((120, 180, 230)))
        if random.random() < 0.25 and x + 1 < W:
            px[x + 1, y] = rgba(C["mote"], 90)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    ground_top().save(f"{OUT}/ground_top.png")
    ground_fill().save(f"{OUT}/ground_fill.png")
    plank().save(f"{OUT}/plank.png")
    bg_sky().save(f"{OUT}/bg_sky.png")
    bg_far().save(f"{OUT}/bg_far.png")
    bg_near().save(f"{OUT}/bg_near.png")
    bg_motes().save(f"{OUT}/bg_motes.png")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
