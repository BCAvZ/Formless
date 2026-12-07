"""Generate Joy's pixel-art tiles and parallax backdrop.

    python3 tools/generate_pixel_joy.py

Writes art/joy/pixel/:
    ground_top.png   16x8   grass tufts + sunlit lip (drawn 2 px above the surface)
    ground_fill.png  16x16  warm earth with pebbles (tiles both ways)
    plank.png        16x6   jump-through plank (tiles left-to-right)
    block.png        16x16  breakable block
    bg_sky.png       320x180  sky, sun and clouds (static)
    bg_far.png       320x180  far hills with dream-trees      (tiles sideways)
    bg_near.png      320x180  near hills, bigger trees          (tiles sideways)
    bg_sparkle.png   320x180  drifting confetti sparkles        (tiles sideways)

Backdrop art is 320x180 because one art pixel on the backdrop is the same size
on screen as one art pixel in the world (the world camera shows 320x180 art
pixels). Everything uses the Joy palette below and ordered dithering
(a fixed checker-like pattern) instead of smooth gradients.
"""
import math
import os
import random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "joy", "pixel")
C = {
    "white": (255, 249, 230), "lip": (255, 243, 209), "lip2": (255, 228, 154),
    "gold": (242, 184, 75), "ground": (232, 162, 51), "dot_dk": (208, 137, 30),
    "dot_lt": (245, 194, 94), "deep": (184, 112, 28), "outline": (110, 56, 18),
    "sky0": (255, 239, 196), "sky1": (255, 221, 160), "sky2": (255, 199, 122),
    "sun": (255, 252, 236), "sun2": (255, 241, 200),
    "cloud": (255, 250, 238), "cloud_sh": (255, 226, 178),
    "far": (249, 210, 138), "far_dk": (240, 190, 112), "far_tree": (244, 196, 110),
    "near": (239, 180, 92), "near_lt": (250, 206, 120), "near_dk": (214, 146, 58), "trunk": (190, 120, 46),
    "coral": (242, 116, 91), "teal": (111, 199, 192), "pink": (247, 161, 184),
}
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def rgba(c, a=255):
    return c + (a,)


def dither(x, y, f):
    """True if a pixel at (x, y) should take the second colour for blend f (0..1)."""
    return f * 16 > BAYER[y % 4][x % 4]


def ground_fill():
    im = Image.new("RGBA", (16, 16), rgba(C["ground"]))
    px = im.load()
    random.seed(1)
    for x, y in [(2, 3), (9, 1), (13, 9), (5, 11), (10, 14)]:
        px[x, y] = rgba(C["dot_dk"]); px[(x + 1) % 16, y] = rgba(C["dot_dk"])
        px[x, (y - 1) % 16] = rgba(C["dot_lt"])
    for x, y in [(7, 6), (1, 8), (14, 4)]:
        px[x, y] = rgba(C["dot_lt"])
    return im


def ground_top():
    im = Image.new("RGBA", (16, 8), (0, 0, 0, 0))
    px = im.load()
    tufts = [4, 5, 12]    # a few soft tufts; too many reads as a saw blade
    for x in range(16):
        if x in tufts:
            px[x, 1] = rgba(C["lip"])
        px[x, 2] = rgba(C["white"])
        px[x, 3] = rgba(C["lip"])
        px[x, 4] = rgba(C["lip2"])
        px[x, 5] = rgba(C["gold"])
        px[x, 6] = rgba(C["dot_lt"] if dither(x, 6, 0.5) else C["ground"])
        px[x, 7] = rgba(C["ground"] if dither(x, 7, 0.75) else C["dot_lt"])
    return im


def plank():
    im = Image.new("RGBA", (16, 6), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 15, 5], fill=rgba(C["outline"]))
    d.line([(0, 1), (15, 1)], fill=rgba(C["lip"]))
    d.rectangle([0, 2, 15, 3], fill=rgba(C["gold"]))
    d.line([(0, 4), (15, 4)], fill=rgba(C["deep"]))
    d.point((7, 2), fill=rgba(C["deep"])); d.point((7, 3), fill=rgba(C["deep"]))   # seam
    d.point((3, 2), fill=rgba(C["lip2"])); d.point((11, 2), fill=rgba(C["lip2"]))
    return im


def block():
    im = Image.new("RGBA", (16, 16), rgba(C["outline"]))
    d = ImageDraw.Draw(im)
    d.rectangle([1, 1, 14, 14], fill=rgba(C["gold"]))
    d.line([(1, 1), (14, 1)], fill=rgba(C["lip"])); d.line([(1, 1), (1, 14)], fill=rgba(C["lip2"]))
    d.line([(1, 14), (14, 14)], fill=rgba(C["deep"])); d.line([(14, 2), (14, 14)], fill=rgba(C["deep"]))
    for p in [(6, 4), (7, 5), (7, 6), (8, 7), (8, 8), (7, 9), (9, 8), (10, 9), (5, 9), (4, 10)]:
        d.point(p, fill=rgba(C["deep"]))
    d.point((4, 4), fill=rgba(C["white"]))
    return im


def periodic(x, w, waves):
    """Smooth hill height that repeats every w pixels (so the layer tiles)."""
    return sum(a * math.sin(2 * math.pi * (k * x / w) + p) for a, k, p in waves)


def bg_sky():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H))
    px = im.load()
    stops = [C["sky0"], C["sky1"], C["sky2"]]
    for y in range(H):
        t = min(y / (H * 0.85), 1.0) * (len(stops) - 1)
        i = min(int(t), len(stops) - 2)
        f = t - i
        for x in range(W):
            px[x, y] = rgba(stops[i + 1] if dither(x, y, f) else stops[i])
    d = ImageDraw.Draw(im)
    sx, sy = 238, 40
    for r, col, f in [(30, C["sky0"], 0.5), (22, C["sun2"], 0.5), (14, C["sun2"], 1.0), (11, C["sun"], 1.0)]:
        for y in range(sy - r, sy + r + 1):
            for x in range(sx - r, sx + r + 1):
                if (x - sx) ** 2 + (y - sy) ** 2 <= r * r and (f >= 1.0 or dither(x, y, f)):
                    px[x, y] = rgba(col)
    for cx, cy, n in [(50, 34, 4), (128, 22, 3), (190, 70, 4), (290, 88, 3), (90, 84, 2)]:
        for i in range(n):
            ox = cx + i * 9 - n * 4
            oy = cy + (0 if i % 2 else 3)
            r = 8 if i % 2 else 6
            d.ellipse([ox - r, oy - r + 3, ox + r, oy + r + 3], fill=rgba(C["cloud_sh"]))
        for i in range(n):
            ox = cx + i * 9 - n * 4
            oy = cy + (0 if i % 2 else 3)
            r = 8 if i % 2 else 6
            d.ellipse([ox - r, oy - r, ox + r, oy + r], fill=rgba(C["cloud"]))
    return im


def hills(W, H, base, waves, col, col_dk, tree_col, trunk, tree_every, tree_r, seed, lit=None):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    tops = [int(base - periodic(x, W, waves)) for x in range(W)]
    random.seed(seed)
    # trees first (behind the hill crest)
    d = ImageDraw.Draw(im)
    x = 4
    while x < W - 4:
        x += tree_every + random.randint(-6, 6)
        tx = x % W
        top = tops[tx]
        h = random.randint(tree_r + 6, tree_r + 14)
        r = tree_r + random.randint(-1, 2)
        for dx in (0, -W, W):   # draw wrapped copies so the layer tiles
            d.line([(tx + dx, top), (tx + dx, top - h)], fill=rgba(trunk))
            d.ellipse([tx + dx - r, top - h - r, tx + dx + r, top - h + r], fill=rgba(tree_col))
            if lit:
                d.ellipse([tx + dx - r + 2, top - h - r + 1, tx + dx + r - 3, top - h + r - 3], fill=rgba(lit))
                d.ellipse([tx + dx - r + 3, top - h - r + 3, tx + dx + r - 2, top - h + r - 1], fill=rgba(tree_col))
    for x in range(W):
        for y in range(tops[x], H):
            depth = (y - tops[x]) / 30.0
            px[x, y] = rgba(col_dk if dither(x, y, min(depth, 1.0) * 0.6) else col)
        if lit:
            px[x, tops[x]] = rgba(lit)
    return im


def bg_sparkle():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    random.seed(9)
    for _ in range(26):
        x, y = random.randrange(W), random.randrange(H - 40)
        c = rgba(random.choice([C["coral"], C["teal"], C["pink"], C["white"]]))
        px[x, y] = c
        if random.random() < 0.5:
            px[(x + 1) % W, y] = c
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    ground_top().save(f"{OUT}/ground_top.png")
    ground_fill().save(f"{OUT}/ground_fill.png")
    plank().save(f"{OUT}/plank.png")
    block().save(f"{OUT}/block.png")
    bg_sky().save(f"{OUT}/bg_sky.png")
    hills(320, 180, 132, [(10, 1, 0.3), (5, 3, 1.1), (2, 7, 2.0)],
          C["far"], C["far_dk"], C["far_tree"], C["far_dk"], 34, 5, 3).save(f"{OUT}/bg_far.png")
    hills(320, 180, 152, [(8, 1, 2.2), (4, 2, 0.4), (2, 5, 1.3)],
          C["near"], C["near_dk"], C["near_dk"], C["trunk"], 52, 8, 7, lit=C["near_lt"]).save(f"{OUT}/bg_near.png")
    bg_sparkle().save(f"{OUT}/bg_sparkle.png")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
