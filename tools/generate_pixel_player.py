"""Generate the player's pixel-art sprite sheets, one per form.

    python3 tools/generate_pixel_player.py

Writes art/player/pixel/player_form_<N>.png for N = 0..5:
    0 blob, 1 + legs (Joy), 2 + arms (Anger), 3 + head (Sadness),
    4 + eyes (Fear), 5 warrior (sword + scarf; drawn, not used in-game yet)

Each sheet is a grid: one ROW per animation, one COLUMN per frame.
Every frame is FRAME_W x FRAME_H art pixels. player/pixel_body.gd reads the
same layout (keep ANIMS below and ANIMS there in sync).

How a frame is drawn (the "procedural pixel art" trick):
  1. Build a pose: where the body, head, hands and feet are this frame.
  2. Paint the pose as two 1-bit masks: BACK limbs and FRONT body.
  3. Shade each mask: light rim on the top-left, shadow rim on the
     bottom-right, base colour between, dark outline around the outside.
     Back limbs use a darker ramp, so they read as further away.
  4. Add details on top: heart, eye glints, scarf, sword.
One small palette for everything is what makes it look cohesive.
"""
import math
import os
from PIL import Image, ImageDraw

FRAME_W, FRAME_H = 48, 56
# Player origin (collision centre) inside a frame. The collider has r = 20
# world px = 10 art px, so the ground is 10 art px below the origin.
OX, OY = 24, 44
GROUND = OY + 10 - 1   # last row of pixels that touches the floor

# name, frame count  (row order = sheet row order)
ANIMS = [("idle", 4), ("run", 6), ("jump", 2), ("fall", 2), ("land", 2), ("attack", 3), ("charge", 1)]

P = {
    "outline": (34, 22, 62, 255),
    "dark": (88, 70, 150, 255), "shadow": (120, 98, 186, 255), "base": (176, 160, 232, 255),
    "light": (222, 214, 252, 255), "spec": (255, 255, 255, 255),
    "b_shadow": (84, 66, 140, 255), "b_base": (128, 108, 192, 255), "b_light": (158, 140, 214, 255),
    "heart": (255, 196, 224, 255), "heart_glow": (236, 190, 246, 255),
    "scarf": (198, 34, 64, 255), "scarf_dk": (122, 16, 46, 255),
    "blade": (236, 244, 255, 255), "blade_dk": (150, 170, 210, 255), "guard": (90, 70, 120, 255),
}


# ---------------------------------------------------------------- drawing
def limb(d, pts, w):
    pts = [(round(x), round(y)) for x, y in pts]
    d.line(pts, fill=255, width=w, joint="curve")
    r = w / 2.0
    for x, y in (pts[0], pts[-1]):
        d.ellipse([x - r + 0.5, y - r + 0.5, x + r - 0.5, y + r - 0.5], fill=255)


def ellipse(d, cx, cy, rx, ry):
    d.ellipse([round(cx - rx), round(cy - ry), round(cx + rx) - 1, round(cy + ry) - 1], fill=255)


def shade(mask, img, ramp, outline):
    m = mask.load()
    px = img.load()
    w, h = mask.size
    inside = lambda x, y: 0 <= x < w and 0 <= y < h and m[x, y] > 0
    for y in range(h):
        for x in range(w):
            if inside(x, y):
                if not inside(x + 1, y + 1) or not inside(x + 2, y + 2):
                    c = ramp[0]
                elif not inside(x - 1, y - 2) or not inside(x - 2, y - 1):
                    c = ramp[2]
                else:
                    c = ramp[1]
                px[x, y] = c
            elif outline and any(inside(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[x, y] = P["outline"]


# ---------------------------------------------------------------- poses
def pose(form, anim, k, n):
    """Return a dict describing this frame. All coordinates in art px,
    facing right. t runs 0..1 over the animation."""
    t = k / n
    ph = t * math.tau
    p = {"body": (OX, OY - 1, 11, 10), "legs": [], "arms": [], "head": None,
         "eyes": form >= 4, "scarf": form >= 5, "sword": None, "lean": 0}

    if form == 0:
        cx, cy, rx, ry = OX, OY, 11, 10
        if anim == "idle":
            ry -= (k % 2); rx += (k % 2)
        elif anim == "run":       # a rolling hop
            s = math.sin(ph)
            ry = 10 + round(s * 1.5); rx = 11 - round(s * 1.5)
            cx += 1
        elif anim == "jump":
            rx, ry = 10, 11 + k
        elif anim == "fall":
            rx, ry = 10 + k, 11 - k
        elif anim == "land":
            rx, ry = 14 - k, 7 + k
        elif anim == "attack":
            rx, ry = [12, 15, 12][k], [9, 7, 9][k]; cx += [1, 4, 2][k]
        elif anim == "charge":
            rx, ry = 14, 7
        cy = GROUND + 1 - ry            # always sit on the floor (air poses too)
        if anim in ("jump", "fall"):
            cy -= 1
        p["body"] = (cx, cy, rx, ry)
        return p

    # ---- forms with legs ----------------------------------------------
    tall = form >= 3
    warrior = form >= 5
    hip_y = OY + (1 if tall else -1)
    body_cy = OY - 8 if not tall else OY - 6
    brx, bry = (9, 8) if not tall else (6, 8)
    if warrior:
        brx, bry = 5, 7
    bob = 0
    feet = [(-3, 0), (3, 0)]      # (dx from centre, lift above ground) back, front
    hands = None
    lean = 0
    tuck = 0
    if warrior:
        feet = [(-6, 0), (6, 0)]
    if anim == "idle":
        bob = [0, 0, 1, 1][k]
    elif anim == "run":
        for i, side in enumerate((0, math.pi)):
            a = ph + side
            feet[i] = (round(5 * math.cos(a)) + (1 if warrior else 0), max(0, round(3 * math.sin(a))))
        bob = 0 if k % 3 == 0 else -1
        lean = 2 if warrior else 1
    elif anim == "jump":
        feet = [(-2, 4), (3, 3)]; bob = -1 - k; tuck = 1
    elif anim == "fall":
        feet = [(-4, 1 + k), (3, 2 - k)]; bob = -1
    elif anim == "land":
        feet = [(-5, 0), (5, 0)] if not warrior else [(-8, 0), (8, 0)]
        bob = 3 - k
    elif anim == "attack":
        lean = [0, 3, 2][k]
        feet = [(-4, 0), (5, 0)] if not warrior else [(-8, 0), (8, 0)]
        bob = [1, 0, 1][k]
    elif anim == "charge":
        feet = [(-5, 0), (5, 0)] if not warrior else [(-8, 0), (8, 0)]
        bob = 3
    if warrior and anim != "run":
        bob += 1                  # lower, ready stance

    bcx = OX + lean
    bcy = body_cy + bob
    p["lean"] = lean
    p["body"] = (bcx, bcy, brx, bry + (1 if anim == "jump" else 0) - (1 if anim == "land" and k == 0 else 0))
    hip_y = bcy + bry - 2
    for i, (dx, lift) in enumerate(feet):
        hx = OX + (-2 if i == 0 else 2) + lean // 2
        fx = OX + dx
        fy = GROUND - 1 - lift
        kx = (hx + fx) / 2 + 1.5          # knees bend forward a little
        ky = (hip_y + fy) / 2 - (1 if tuck else 0)
        p["legs"].append([(hx, hip_y), (kx, ky), (fx, fy), (fx + 2, fy)])

    if form >= 2:
        sh_y = bcy - bry + 3
        sx = [bcx - brx + 1, bcx + brx - 1]
        sway = [0, 0, 1, 1][k] if anim == "idle" else 0
        if anim == "run":
            sw = math.sin(ph)
            hands = [(sx[0] - round(3 * sw), sh_y + 7), (sx[1] + round(3 * sw), sh_y + 7)]
        elif anim in ("jump", "fall"):
            hands = [(sx[0] - 3, sh_y - 3 + k), (sx[1] + 3, sh_y - 3 + k)]
        elif anim == "attack":
            hands = [[(sx[0] - 4, sh_y + 4), (sx[1] - 3, sh_y + 1)][0],
                     [(sx[1] - 1, sh_y - 5), (sx[1] + 9, sh_y), (sx[1] + 6, sh_y + 6)][k]]
        elif anim == "charge":
            hands = [(sx[0] - 3, sh_y + 5), (sx[1] + 3, sh_y + 5)]
        else:
            hands = [(sx[0] - 1, sh_y + 8 + sway), (sx[1] + 1, sh_y + 8 + sway)]
        if warrior and anim in ("idle", "land", "charge"):
            hands = [(sx[0] - 3, sh_y + 6), (sx[1] + 6, sh_y + 3 + (bob % 2))]
        for i in range(2):
            s = (sx[i], sh_y)
            h = hands[i]
            e = ((s[0] + h[0]) / 2 + (-1 if i == 0 else 1), (s[1] + h[1]) / 2 + 1)
            p["arms"].append([s, e, h])
        if warrior:
            hx, hy = hands[1]
            ang = {"idle": -40, "run": 200, "jump": -70, "fall": -60, "land": -25,
                   "attack": [-120, -5, 35][k] if anim == "attack" else 0, "charge": 190}[anim]
            if anim == "run":
                ang = 195          # sword held back while sprinting
            p["sword"] = (hx, hy, ang)

    if tall:
        hcx = bcx + 1 + (1 if warrior else 0)
        hcy = bcy - bry - 5
        p["head"] = (hcx, hcy, 5 if warrior else 6)
    return p


def render(form, anim, k, n):
    p = pose(form, anim, k, n)
    back = Image.new("L", (FRAME_W, FRAME_H), 0)
    front = Image.new("L", (FRAME_W, FRAME_H), 0)
    db, df = ImageDraw.Draw(back), ImageDraw.Draw(front)
    cx, cy, rx, ry = p["body"]
    ellipse(df, cx, cy, rx, ry)
    if form == 0:
        df.ellipse([cx + rx - 3, GROUND - 3, cx + rx + 1, GROUND + 1], fill=255) if anim == "idle" else None
    leg_w = 3 if form < 5 else 3
    for i, leg in enumerate(p["legs"]):
        limb(db if i == 0 else df, leg, leg_w)
    for i, arm in enumerate(p["arms"]):
        limb(db if i == 0 else df, arm, 3 if form < 5 else 2)
    if p["head"]:
        hx, hy, hr = p["head"]
        ellipse(df, hx, hy, hr, hr)
        limb(df, [(cx, cy - ry + 1), (hx, hy + hr - 1)], 3)

    img = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if p["scarf"]:
        hx, hy, hr = p["head"]
        nx, ny = hx - 1, hy + hr
        wave = k * 1.3
        stream = 9 if anim == "run" else 6
        pts = [(nx, ny)]
        for i in range(1, 5):
            pts.append((nx - i * (stream * 0.55 + 1), ny - 1 + round(math.sin(wave + i * 1.4) * 1.5) + (0 if anim == "run" else i * 0.6)))
        d.line([(x, y + 1) for x, y in pts], fill=P["scarf_dk"], width=2)
        d.line(pts, fill=P["scarf"], width=2)
    # back limbs: darker ramp, outlined
    bimg = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
    shade(back, bimg, (P["b_shadow"], P["b_base"], P["b_light"]), True)
    img.alpha_composite(bimg)
    fimg = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
    shade(front, fimg, (P["shadow"], P["base"], P["light"]), True)
    img.alpha_composite(fimg)
    d = ImageDraw.Draw(img)

    # heart: the dream's core, visible in every form
    hcx, hcy = (cx, cy) if form == 0 else (cx, cy - 1)
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        d.point((hcx + dx, hcy + dy), fill=P["heart_glow"])
    d.point((hcx, hcy), fill=P["spec"])
    # specular glint
    if p["head"]:
        hx, hy, hr = p["head"]
        d.point((hx - hr + 2, hy - hr + 2), fill=P["spec"])
    else:
        d.point((cx - rx // 2, cy - ry // 2 - 1), fill=P["spec"])
        d.point((cx - rx // 2 + 1, cy - ry // 2 - 1), fill=P["spec"])
    if p["eyes"]:
        hx, hy, hr = p["head"]
        if form >= 5:   # narrow slits
            d.line([(hx + 1, hy), (hx + 2, hy)], fill=P["spec"])
            d.point((hx + 4, hy), fill=P["spec"])
        else:
            d.line([(hx, hy - 1), (hx, hy)], fill=P["spec"])
            d.line([(hx + 3, hy - 1), (hx + 3, hy)], fill=P["spec"])
    if p["sword"]:
        sx, sy, ang = p["sword"]
        a = math.radians(ang)
        L = 15
        tip = (sx + math.cos(a) * L, sy + math.sin(a) * L)
        base = (sx + math.cos(a) * 2, sy + math.sin(a) * 2)
        pommel = (sx - math.cos(a) * 2, sy - math.sin(a) * 2)
        d.line([pommel, base], fill=P["guard"], width=1)
        perp = (-math.sin(a) * 2, math.cos(a) * 2)
        d.line([(base[0] - perp[0], base[1] - perp[1]), (base[0] + perp[0], base[1] + perp[1])], fill=P["guard"], width=1)
        d.line([base, tip], fill=P["blade_dk"], width=2)
        d.line([base, tip], fill=P["blade"], width=1)
        if anim == "attack" and k == 1:     # a smear frame sells the speed
            for r in (L - 1, L + 1):
                for deg in range(-60, 0, 6):
                    b = math.radians(deg)
                    d.point((sx + math.cos(b) * r, sy + math.sin(b) * r), fill=(236, 244, 255, 150))
    return img


def main():
    out = os.path.join(os.path.dirname(__file__), "..", "art", "player", "pixel")
    os.makedirs(out, exist_ok=True)
    cols = max(n for _, n in ANIMS)
    for form in range(6):
        sheet = Image.new("RGBA", (FRAME_W * cols, FRAME_H * len(ANIMS)), (0, 0, 0, 0))
        for row, (anim, n) in enumerate(ANIMS):
            for k in range(n):
                sheet.alpha_composite(render(form, anim, k, n), (k * FRAME_W, row * FRAME_H))
        sheet.save(os.path.join(out, f"player_form_{form}.png"))
    # The echo (Linger) and the Mirror: a pale ghost of the blob, 24x24,
    # centred on the blob's middle.
    ghost = {P["outline"]: (96, 116, 156, 255), P["shadow"]: (168, 188, 222, 255),
             P["base"]: (208, 222, 244, 255), P["light"]: (238, 246, 255, 255)}
    echo = render(0, "idle", 0, 4).crop((OX - 12, OY - 12, OX + 12, OY + 12))
    px = echo.load()
    for y in range(echo.height):
        for x in range(echo.width):
            if px[x, y] in ghost:
                px[x, y] = ghost[px[x, y]]
    echo.save(os.path.join(out, "echo.png"))
    print("wrote", out)


if __name__ == "__main__":
    main()
