"""Generate Sadness's pixel-art tiles and parallax backdrop.

    python3 tools/generate_pixel_sadness.py

Writes art/sadness/pixel/: ground_top.png 16x8, ground_fill.png 16x16,
plank.png 16x6, bg_sky.png, bg_far.png, bg_near.png, bg_rain.png (320x180).

Sadness reads as: grey-blue, wet, heavy. Rain that never stops, a drowned
town far away, light only where water catches it (the wet lip of a ledge).
"""
import math
import os
import random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "sadness", "pixel")
C = {
    "ink": (18, 23, 31), "stone0": (30, 38, 49), "stone1": (38, 48, 61), "stone2": (52, 64, 80),
    "stone3": (68, 84, 104), "wet": (127, 155, 184), "shine": (201, 217, 234),
    "wood0": (47, 42, 37), "wood1": (70, 62, 54), "wood2": (92, 82, 72), "wood3": (140, 130, 118),
    "sky0": (43, 54, 71), "sky1": (62, 76, 96), "sky2": (78, 95, 117), "sky3": (104, 121, 142), "sky4": (130, 146, 166),
    "far": (58, 71, 90), "far_lt": (74, 88, 108), "near": (34, 42, 54), "near_lt": (46, 56, 70),
    "window": (180, 170, 130), "rain": (170, 190, 214),
}
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def rgba(c, a=255):
    return c + (a,)


def dither(x, y, f):
    return f * 16 > BAYER[y % 4][x % 4]


def ground_fill():
    im = Image.new("RGBA", (16, 16), rgba(C["stone1"]))
    d = ImageDraw.Draw(im)
    # rounded wet cobbles
    for (x0, y0, x1, y1) in [(0, 0, 7, 6), (8, 1, 15, 7), (2, 8, 9, 15), (10, 9, 15, 15)]:
        d.rectangle([x0 + 1, y0 + 1, x1 - 1, y1 - 1], fill=rgba(C["stone2"]))
        d.line([(x0 + 1, y0 + 1), (x1 - 2, y0 + 1)], fill=rgba(C["stone3"]))
    d.point((3, 2), fill=rgba(C["wet"])); d.point((11, 10), fill=rgba(C["wet"]))
    return im


def ground_top():
    im = Image.new("RGBA", (16, 8), (0, 0, 0, 0))
    px = im.load()
    for x in range(16):
        px[x, 2] = rgba(C["shine"] if x % 5 else C["wet"])      # water on the lip
        px[x, 3] = rgba(C["wet"])
        px[x, 4] = rgba(C["stone3"])
        px[x, 5] = rgba(C["stone2"])
        px[x, 6] = rgba(C["stone1"] if dither(x, 6, 0.5) else C["stone2"])
        px[x, 7] = rgba(C["stone1"])
    px[6, 5] = rgba(C["wet"]); px[6, 6] = rgba(C["wet"])      # a drip
    return im


def plank():
    im = Image.new("RGBA", (16, 6), rgba(C["ink"]))
    d = ImageDraw.Draw(im)
    d.line([(0, 1), (15, 1)], fill=rgba(C["wood3"]))
    d.rectangle([0, 2, 15, 3], fill=rgba(C["wood2"]))
    d.line([(0, 4), (15, 4)], fill=rgba(C["wood0"]))
    d.line([(5, 2), (5, 3)], fill=rgba(C["wood1"])); d.line([(11, 2), (11, 3)], fill=rgba(C["wood1"]))
    d.point((2, 1), fill=rgba(C["shine"]))
    return im


def bg_sky():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H))
    px = im.load()
    stops = [C["sky0"], C["sky1"], C["sky2"], C["sky3"], C["sky4"]]
    for y in range(H):
        t = (y / H) * (len(stops) - 1)
        i = min(int(t), len(stops) - 2)
        f = t - i
        for x in range(W):
            cloud = 0.18 * math.sin(2 * math.pi * x / W * 3 + y * 0.09) * math.sin(y * 0.05)
            px[x, y] = rgba(stops[i + 1] if dither(x, y, min(max(f + cloud, 0), 1)) else stops[i])
    return im


def bg_far():
    """A drowned town on the horizon: roofs, a bell tower, a few lit windows."""
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    random.seed(3)
    water = 132
    x = 0
    while x < W:
        w = random.randint(10, 22)
        h = random.randint(10, 26)
        d.rectangle([x, water - h, x + w - 1, H], fill=rgba(C["far"]))
        d.polygon([(x - 1, water - h), (x + w // 2, water - h - w // 2), (x + w, water - h)], fill=rgba(C["far"]))
        if random.random() < 0.35:
            d.point((x + w // 2, water - h + 4), fill=rgba(C["window"]))
        x += w + random.randint(2, 10)
    d.rectangle([200, water - 52, 207, H], fill=rgba(C["far"]))              # bell tower
    d.polygon([(198, water - 52), (203, water - 62), (209, water - 52)], fill=rgba(C["far"]))
    d.rectangle([0, water, W, H], fill=rgba(C["far_lt"]))                  # flooded water
    px = im.load()
    for x in range(W):
        for y in range(water, H):
            if dither(x, y, 0.25) and (x + y // 2) % 7 == 0:
                px[x, y] = rgba(C["sky3"])
    return im


def bg_near():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    random.seed(6)
    tops = [int(160 - 6 * math.sin(2 * math.pi * x / W * 2) - 3 * math.sin(2 * math.pi * x / W * 5 + 1)) for x in range(W)]
    for x in range(W):
        d.line([(x, tops[x]), (x, H)], fill=rgba(C["near"]))
    for _ in range(60):   # reeds
        x = random.randrange(W)
        h = random.randint(6, 16)
        d.line([(x, tops[x]), (x + random.choice((-1, 0, 1)), tops[x] - h)], fill=rgba(C["near_lt"] if random.random() < 0.3 else C["near"]))
    for x0 in (40, 250):  # leaning posts
        d.line([(x0, tops[x0]), (x0 + 3, tops[x0] - 40)], fill=rgba(C["near"]), width=3)
    return im


def bg_rain():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    random.seed(11)
    for _ in range(140):
        x, y = random.randrange(W), random.randrange(H)
        length = random.randint(3, 6)
        for i in range(length):
            xx, yy = (x - i // 3) % W, y + i
            if yy < H:
                px[xx, yy] = rgba(C["rain"], 150 if i else 220)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    ground_top().save(f"{OUT}/ground_top.png")
    ground_fill().save(f"{OUT}/ground_fill.png")
    plank().save(f"{OUT}/plank.png")
    bg_sky().save(f"{OUT}/bg_sky.png")
    bg_far().save(f"{OUT}/bg_far.png")
    bg_near().save(f"{OUT}/bg_near.png")
    bg_rain().save(f"{OUT}/bg_rain.png")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
