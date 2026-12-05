"""Generates World 04 — Fear art (original SVG, made for Formless).
Run from the repo root: python3 tools/generate_fear_art.py

Palette: near-black violets, bruise purple, a single cold eye-white.
Everything in Fear is about being looked at, so eyes are the motif."""
import math, random, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent / "art"
random.seed(404)

INK = "#120D1C"; DEEP = "#1E1630"; BRUISE = "#2B2140"; VIOLET = "#43305E"
DUSK = "#6B4FA8"; LILAC = "#A992DE"; WHITE = "#E9E2FF"


def save(path, w, h, body, defs=""):
    p = ROOT / path
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
                 f'viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>\n')


def eye(cx, cy, r, look=(0, 0), lid=1.0, white=WHITE, iris=DUSK):
    """An almond eye. lid < 1 squints it."""
    ry = r * 0.62 * lid
    lx, ly = look
    return (f'<ellipse cx="{cx}" cy="{cy}" rx="{r}" ry="{ry:.2f}" fill="{white}"/>'
            f'<circle cx="{cx + lx:.2f}" cy="{cy + ly:.2f}" r="{min(r * 0.5, ry):.2f}" fill="{iris}"/>'
            f'<circle cx="{cx + lx:.2f}" cy="{cy + ly:.2f}" r="{min(r * 0.24, ry * 0.6):.2f}" fill="{INK}"/>')


# ---------------------------------------------------------------- tiles
top_defs = (f'<linearGradient id="t" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{LILAC}"/>'
            f'<stop offset="0.1" stop-color="{DUSK}"/><stop offset="0.3" stop-color="{VIOLET}"/>'
            f'<stop offset="0.6" stop-color="{BRUISE}"/></linearGradient>')
body = '<rect width="32" height="32" fill="url(#t)"/>'
for _ in range(6):
    x, y = random.uniform(2, 30), random.uniform(12, 30)
    body += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{random.uniform(0.8, 1.6):.1f}" fill="{INK}" opacity="0.6"/>'
save("fear/tile_ground_top.svg", 32, 32, body, top_defs)

body = f'<rect width="32" height="32" fill="{BRUISE}"/>'
for _ in range(9):
    x, y = random.uniform(0, 32), random.uniform(0, 32)
    body += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{random.uniform(0.8, 2.2):.1f}" fill="{DEEP}"/>'
body += f'<path d="M4,9 Q9,7 12,10" stroke="{VIOLET}" stroke-width="0.8" fill="none"/>'
save("fear/tile_ground_fill.svg", 32, 32, body)

save("fear/plank.svg", 32, 12,
     f'<rect width="32" height="12" rx="2" fill="{VIOLET}"/><rect width="32" height="3" fill="{LILAC}" opacity="0.7"/>'
     f'<path d="M0,9 L32,9" stroke="{INK}" stroke-width="0.8" opacity="0.6"/>')

# ---------------------------------------------------------------- backdrop
W, H = 1152, 648
sky_defs = (f'<linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#07050C"/>'
            f'<stop offset="0.7" stop-color="{DEEP}"/><stop offset="1" stop-color="{BRUISE}"/></linearGradient>')
save("fear/bg_sky.svg", W, H, f'<rect width="{W}" height="{H}" fill="url(#s)"/>', sky_defs)

# Far: huge, half-shut eyes in the dark, very faint.
body = ""
for _ in range(7):
    cx, cy, r = random.uniform(40, W - 40), random.uniform(80, 360), random.uniform(24, 60)
    body += f'<g opacity="{random.uniform(0.08, 0.18):.2f}">' + eye(cx, cy, r, lid=random.uniform(0.25, 0.7)) + '</g>'
save("fear/bg_far.svg", W, H, body)

# Near: thin black trunks/columns with knotted eyes in the bark.
body = ""
for i in range(9):
    x = i * 132 + random.uniform(-30, 30)
    w = random.uniform(14, 30)
    body += f'<path d="M{x:.0f},{H} L{x + w * 0.3:.0f},{random.uniform(120, 260):.0f} L{x + w * 0.7:.0f},{random.uniform(100, 240):.0f} L{x + w:.0f},{H} Z" fill="#0C0814"/>'
    body += eye(x + w / 2, random.uniform(320, 520), 4, lid=0.6)
save("fear/bg_near.svg", W, H, body)

# Motes: drifting pale specks (the backdrop's fastest layer).
body = ""
for _ in range(60):
    body += f'<circle cx="{random.uniform(0, W):.0f}" cy="{random.uniform(0, H):.0f}" r="{random.uniform(0.6, 1.8):.1f}" fill="{WHITE}" opacity="{random.uniform(0.1, 0.4):.2f}"/>'
save("fear/bg_motes.svg", W, H, body)

# ---------------------------------------------------------------- creatures
# Lurker: a floating lidded eye with a ragged shadow fringe.
fr = ""
for i in range(14):
    a = math.pi * 2 * i / 14
    r = 22 + (5 if i % 2 else 0)
    fr += f'{32 + math.cos(a) * r:.1f},{32 + math.sin(a) * r:.1f} '
save("enemies/lurker.svg", 64, 64,
     f'<polygon points="{fr}" fill="{INK}"/><circle cx="32" cy="32" r="18" fill="{BRUISE}"/>' + eye(32, 32, 14, lid=0.85))

# Watcher: very tall, very thin, a single eye where a face should be.
save("enemies/watcher.svg", 48, 192,
     f'<path d="M24,6 Q36,16 32,60 L36,186 L12,186 L16,60 Q12,16 24,6 Z" fill="{DEEP}"/>'
     f'<path d="M16,60 L6,140 M32,60 L42,140" stroke="{DEEP}" stroke-width="4" stroke-linecap="round"/>' + eye(24, 30, 8, lid=0.9))

# Tantrum: Anger hiding in Fear — a small red child-shape, fists up, curled.
save("enemies/tantrum.svg", 64, 64,
     '<ellipse cx="32" cy="38" rx="20" ry="18" fill="#C8432B"/>'
     '<ellipse cx="32" cy="34" rx="14" ry="11" fill="#E8643E"/>'
     '<circle cx="12" cy="28" r="6" fill="#C8432B"/><circle cx="52" cy="28" r="6" fill="#C8432B"/>'
     '<path d="M24,32 L29,35 M40,32 L35,35" stroke="#3A120A" stroke-width="2.4" stroke-linecap="round"/>'
     '<path d="M26,44 Q32,40 38,44" stroke="#3A120A" stroke-width="2.4" fill="none" stroke-linecap="round"/>'
     '<circle cx="24" cy="38" r="1.6" fill="#9FD1FF" opacity="0.9"/>')

# The Unspoken: a vast shape with many eyes and no mouth.
body = (f'<path d="M20,400 Q10,160 120,70 Q200,10 280,70 Q390,160 380,400 Z" fill="{INK}"/>'
        f'<path d="M60,400 Q50,200 140,120 Q200,70 260,120 Q350,200 340,400 Z" fill="{DEEP}"/>')
for (cx, cy, r) in [(200, 150, 22), (150, 190, 12), (250, 190, 12), (120, 250, 8), (280, 250, 8),
                    (175, 230, 7), (225, 230, 7), (200, 290, 9), (100, 320, 6), (300, 320, 6)]:
    body += eye(cx, cy, r, lid=0.8)
# Where a mouth would be: nothing at all. That's the point.
save("enemies/unspoken.svg", 400, 400, body)
save("enemies/unspoken_hand.svg", 160, 64,
     f'<path d="M0,40 Q40,20 100,24 L150,8 L140,24 L158,26 L140,34 L156,44 L136,42 L146,58 L100,44 Q40,56 0,52 Z" fill="{INK}"/>' +
     eye(70, 36, 6, lid=0.7))
save("enemies/witness_eye.svg", 96, 96,
     f'<circle cx="48" cy="48" r="44" fill="{INK}"/>' + eye(48, 48, 36, lid=1.0, iris="#B04A6E"))

# The dreamer (ending): a figure asleep, curled, a soft light over them.
save("fear/dreamer.svg", 160, 80,
     '<ellipse cx="80" cy="70" rx="76" ry="8" fill="#2B2140" opacity="0.6"/>'
     '<path d="M18,64 Q22,40 60,40 Q100,36 124,48 Q144,56 142,64 Z" fill="#D9CCF7"/>'
     '<circle cx="132" cy="44" r="13" fill="#FBF8FF"/>'
     '<path d="M126,46 Q130,48 134,46" stroke="#43305E" stroke-width="1.4" fill="none"/>')
print("fear art ok")
