"""Original SVG art for Formless (drawn in code). 1 world unit = 1 px.
Canvas centre = node origin for every player/enemy layer."""
import math, random, os
import pathlib
ROOT = str(pathlib.Path(__file__).resolve().parent.parent / "art") + "/"

def save(path, w, h, body, defs=""):
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
           f'<defs>{defs}</defs>{body}</svg>\n')
    os.makedirs(os.path.dirname(ROOT + path), exist_ok=True)
    open(ROOT + path, "w").write(svg)

def blob_path(cx, cy, r, wob, n=14, seed=3, squash=1.0):
    """Organic closed shape as smooth cubic Béziers through jittered points."""
    rnd = random.Random(seed)
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n - math.pi / 2
        rr = r * (1 + rnd.uniform(-wob, wob))
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a) * squash))
    d = f"M{(pts[0][0]+pts[1][0])/2:.2f},{(pts[0][1]+pts[1][1])/2:.2f} "
    for i in range(n):
        p1 = pts[(i + 1) % n]; p2 = pts[(i + 2) % n]
        mid = ((p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2)
        d += f"Q{p1[0]:.2f},{p1[1]:.2f} {mid[0]:.2f},{mid[1]:.2f} "
    return d + "Z"

# ---------------------------------------------------------------- Blob (all worlds)
PEARL = dict(core="#FBF8FF", mid="#D9CCF7", deep="#A992DE", rim="#8570C4")
defs = f'''
<radialGradient id="b" cx="0.4" cy="0.35" r="0.7">
  <stop offset="0" stop-color="{PEARL['core']}"/><stop offset="0.45" stop-color="{PEARL['mid']}"/>
  <stop offset="0.85" stop-color="{PEARL['deep']}"/><stop offset="1" stop-color="{PEARL['rim']}"/></radialGradient>
<radialGradient id="glow" cx="0.5" cy="0.5" r="0.5">
  <stop offset="0" stop-color="#FFFFFF" stop-opacity="0.9"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>
<linearGradient id="belly" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0.55" stop-color="#8570C4" stop-opacity="0"/><stop offset="1" stop-color="#6A55AE" stop-opacity="0.35"/></linearGradient>'''
body = (f'<path d="{blob_path(32, 32, 21.5, 0.035)}" fill="url(#b)"/>'
        f'<path d="{blob_path(32, 32, 21.5, 0.035)}" fill="url(#belly)"/>'
        f'<ellipse cx="25" cy="22" rx="8" ry="5" fill="url(#glow)" transform="rotate(-25 25 22)"/>'
        f'<circle cx="21.5" cy="19.5" r="1.8" fill="#FFFFFF" opacity="0.95"/>'
        f'<path d="M14,38 Q20,47 32,49" stroke="#FFFFFF" stroke-opacity="0.25" stroke-width="1.5" fill="none" stroke-linecap="round"/>')
save("player/blob_body.svg", 64, 64, body, defs)

# Legs — wobbly, slightly too long, a little mismatched. Feet at collider bottom (y=52).
leg_defs = '''<linearGradient id="l" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#C3B2EE"/><stop offset="1" stop-color="#8570C4"/></linearGradient>'''
legs = ('<path d="M24,36 C23,42 25,46 22,51" stroke="url(#l)" stroke-width="4.2" fill="none" stroke-linecap="round"/>'
        '<path d="M39,37 C41,42 38,47 41,52" stroke="url(#l)" stroke-width="3.6" fill="none" stroke-linecap="round"/>'
        '<ellipse cx="19.5" cy="52.3" rx="4.6" ry="2.2" fill="#8570C4"/>'
        '<ellipse cx="43.5" cy="53" rx="4" ry="2" fill="#8570C4"/>'
        '<ellipse cx="18.6" cy="51.6" rx="1.6" ry="0.8" fill="#D9CCF7"/>')
save("player/blob_legs.svg", 64, 64, legs, leg_defs)

# ---------------------------------------------------------------- Joy tiles
JOY = dict(lip="#FFE49A", lip2="#FFF3D1", gold="#F2B84B", ground="#E8A233",
           dot_d="#D0891E", dot_l="#F5C25E", deep="#B8701C",
           coral="#F2745B", teal="#6FC7C0", pink="#F7A1B8")

def dots(seed, w, h, n, colors, rmin, rmax, y0=0):
    rnd = random.Random(seed); out = ""
    for _ in range(n):
        x, y = rnd.uniform(0, w), rnd.uniform(y0, h); r = rnd.uniform(rmin, rmax)
        c = rnd.choice(colors)
        for dx in (-w, 0, w):  # wrap horizontally so the tile is seamless
            for dy in (-h, 0, h) if y0 == 0 else (0,):
                out += f'<circle cx="{x+dx:.1f}" cy="{y+dy:.1f}" r="{r:.1f}" fill="{c}"/>'
    return out

fill = f'<rect width="32" height="32" fill="{JOY["ground"]}"/>' + dots(7, 32, 32, 7, [JOY["dot_d"], JOY["dot_d"], JOY["dot_l"]], 1.0, 2.0)
save("joy/tile_ground_fill.svg", 32, 32, fill)

top_defs = f'''<linearGradient id="t" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="{JOY["lip2"]}"/><stop offset="0.18" stop-color="{JOY["lip"]}"/>
  <stop offset="0.3" stop-color="{JOY["gold"]}"/><stop offset="0.45" stop-color="{JOY["ground"]}"/></linearGradient>'''
scallop = "M0,6 " + " ".join(f"Q{x+4},{9.5} {x+8},6" for x in range(0, 32, 8)) + " L32,0 L0,0 Z"
top = (f'<rect width="32" height="32" fill="url(#t)"/>'
       + dots(11, 32, 32, 5, [JOY["dot_d"], JOY["dot_l"]], 1.0, 1.8, y0=14)
       + f'<path d="{scallop}" fill="{JOY["lip"]}"/>'
       + f'<rect y="0" width="32" height="1.5" fill="{JOY["lip2"]}"/>')
save("joy/tile_ground_top.svg", 32, 32, top, top_defs)

# Jump-through plank (tiles horizontally): sunlit lip, gold body, soft underside.
plank_defs = f'''<linearGradient id="p" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="{JOY["lip2"]}"/><stop offset="0.25" stop-color="{JOY["lip"]}"/>
  <stop offset="0.45" stop-color="{JOY["gold"]}"/><stop offset="1" stop-color="{JOY["deep"]}"/></linearGradient>'''
plank = (f'<rect width="32" height="12" fill="url(#p)"/>'
         f'<circle cx="8" cy="7.5" r="1" fill="{JOY["dot_l"]}"/><circle cx="24" cy="8.5" r="0.9" fill="{JOY["dot_d"]}"/>')
save("joy/plank.svg", 32, 12, plank, plank_defs)

# ---------------------------------------------------------------- Joy backdrops (1152×648, seamless in x)
W, H = 1152, 648
sky_defs = '''<linearGradient id="s" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#FFEFC4"/><stop offset="0.6" stop-color="#FFDDA0"/><stop offset="1" stop-color="#FFC77A"/></linearGradient>
<radialGradient id="sun" cx="0.5" cy="0.5" r="0.5">
  <stop offset="0" stop-color="#FFFBEA" stop-opacity="1"/><stop offset="0.25" stop-color="#FFF3D1" stop-opacity="0.8"/>
  <stop offset="1" stop-color="#FFE49A" stop-opacity="0"/></radialGradient>'''
clouds = ""
rnd = random.Random(5)
for i in range(6):
    cx, cy = rnd.uniform(60, W - 60), rnd.uniform(60, 260); s = rnd.uniform(0.7, 1.4)
    for dx, dy, r in [(-34, 6, 22), (-10, -6, 30), (18, 0, 26), (40, 8, 18)]:
        clouds += f'<circle cx="{cx+dx*s:.0f}" cy="{cy+dy*s:.0f}" r="{r*s:.0f}" fill="#FFF8E6" opacity="0.55"/>'
sky = f'<rect width="{W}" height="{H}" fill="url(#s)"/><circle cx="860" cy="150" r="190" fill="url(#sun)"/>' + clouds
save("joy/bg_sky.svg", W, H, sky, sky_defs)

def hills(seed, base, amp, n, color, extra=""):
    rnd = random.Random(seed)
    # sum of sines with integer frequencies → seamless at x=0 and x=W
    comps = [(rnd.randint(1, 4), rnd.uniform(0, 6.28), rnd.uniform(0.3, 1.0)) for _ in range(n)]
    pts = []
    for x in range(0, W + 1, 8):
        y = base - sum(a * amp * math.sin(2 * math.pi * f * x / W + ph) for f, ph, a in comps) / n
        pts.append((x, y))
    d = f"M0,{H} " + " ".join(f"L{x},{y:.1f}" for x, y in pts) + f" L{W},{H} Z"
    return f'<path d="{d}" fill="{color}"/>' + extra, pts

far, _ = hills(21, 500, 90, 3, "#F9D28A")
save("joy/bg_hills_far.svg", W, H, far)

near_path, pts = hills(33, 570, 70, 3, "#EFB45C")
trees = ""
rnd = random.Random(9)
for i in range(9):
    x = rnd.uniform(20, W - 20)
    y = min(p[1] for p in pts if abs(p[0] - x) < 8)
    r = rnd.uniform(14, 24)
    trees += (f'<rect x="{x-2:.0f}" y="{y-r:.0f}" width="4" height="{r+6:.0f}" fill="#D99A3E"/>'
              f'<circle cx="{x:.0f}" cy="{y-r-r*0.7:.0f}" r="{r:.0f}" fill="#F2B84B"/>'
              f'<circle cx="{x-r*0.3:.0f}" cy="{y-r-r:.0f}" r="{r*0.35:.0f}" fill="#FFE49A" opacity="0.8"/>')
save("joy/bg_hills_near.svg", W, H, near_path + trees)

conf = ""
rnd = random.Random(13)
for i in range(46):
    x, y = rnd.uniform(0, W), rnd.uniform(20, 520)
    c = rnd.choice([JOY["coral"], JOY["teal"], JOY["pink"], "#FFE49A"])
    a = rnd.uniform(0, 180); w = rnd.uniform(4, 8)
    conf += f'<rect x="{x:.0f}" y="{y:.0f}" width="{w:.1f}" height="{w*0.45:.1f}" rx="1" fill="{c}" opacity="0.7" transform="rotate({a:.0f} {x:.0f} {y:.0f})"/>'
save("joy/bg_confetti.svg", W, H, conf)

# ---------------------------------------------------------------- Breakable amber-glass block (32×32)
blk_defs = '''<linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="#FFE49A"/><stop offset="0.5" stop-color="#F5B02E"/><stop offset="1" stop-color="#C77A1A"/></linearGradient>'''
blk = ('<rect x="1" y="1" width="30" height="30" rx="4" fill="url(#g)"/>'
       '<path d="M1,12 L12,1 L20,1 L1,20 Z" fill="#FFF3D1" opacity="0.55"/>'
       '<path d="M31,22 L22,31" stroke="#FFF3D1" stroke-width="1.5" opacity="0.6"/>'
       '<path d="M9,24 L15,17 L20,19 L26,11" stroke="#9E5E12" stroke-width="1" fill="none" opacity="0.55"/>'
       '<rect x="1" y="1" width="30" height="30" rx="4" fill="none" stroke="#B8701C" stroke-width="1.2" opacity="0.6"/>')
save("joy/breakable_block.svg", 32, 32, blk, blk_defs)

# ---------------------------------------------------------------- The Hugger — a sad teddy (64×64, origin = centre)
bear_defs = '''<radialGradient id="fur" cx="0.45" cy="0.35" r="0.75">
  <stop offset="0" stop-color="#F6D0C6"/><stop offset="0.7" stop-color="#E3A99C"/><stop offset="1" stop-color="#C98577"/></radialGradient>'''
F = "url(#fur)"
bear = (
    # small legs
    f'<ellipse cx="25" cy="52" rx="6" ry="4.5" fill="#C98577"/><ellipse cx="40" cy="52" rx="6" ry="4.5" fill="#C98577"/>'
    # body
    f'<ellipse cx="32" cy="42" rx="14" ry="11" fill="{F}"/><ellipse cx="32" cy="45" rx="7.5" ry="6" fill="#F9E2DA"/>'
    # oversized hands reaching forward (to +x)
    f'<path d="M40,38 Q50,34 55,36" stroke="#D99A8D" stroke-width="5" fill="none" stroke-linecap="round"/>'
    f'<circle cx="56" cy="36" r="6" fill="{F}"/>'
    f'<path d="M24,39 Q16,37 12,41" stroke="#D99A8D" stroke-width="5" fill="none" stroke-linecap="round"/>'
    f'<circle cx="11" cy="42" r="5.5" fill="{F}"/>'
    # big head, small ears
    f'<circle cx="21" cy="12" r="5" fill="#E3A99C"/><circle cx="21" cy="12" r="2.4" fill="#C98577"/>'
    f'<circle cx="41" cy="12" r="5" fill="#E3A99C"/><circle cx="41" cy="12" r="2.4" fill="#C98577"/>'
    f'<circle cx="31" cy="23" r="13" fill="{F}"/>'
    f'<ellipse cx="32" cy="28" rx="5.5" ry="4" fill="#F9E2DA"/><ellipse cx="32" cy="26.5" rx="2" ry="1.4" fill="#5A3A36"/>'
    # dark eye dots, a little downturned — sad
    f'<circle cx="26" cy="21" r="1.9" fill="#3B2523"/><circle cx="37" cy="21" r="1.9" fill="#3B2523"/>'
    f'<path d="M23,18.6 L28,16.9" stroke="#8E5A52" stroke-width="1" stroke-linecap="round"/>'
    f'<path d="M40,18.6 L35,16.9" stroke="#8E5A52" stroke-width="1" stroke-linecap="round"/>'
    f'<path d="M30,31 Q32,29.8 34,31" stroke="#5A3A36" stroke-width="0.9" fill="none" stroke-linecap="round"/>')
save("enemies/hugger.svg", 64, 64, bear, bear_defs)

# ---------------------------------------------------------------- The Reveler's body (128×112, origin = centre)
rev_defs = '''<radialGradient id="r" cx="0.4" cy="0.32" r="0.75">
  <stop offset="0" stop-color="#FFF6D8"/><stop offset="0.35" stop-color="#FFD268"/>
  <stop offset="0.8" stop-color="#F5A623"/><stop offset="1" stop-color="#D9821A"/></radialGradient>
<radialGradient id="halo" cx="0.5" cy="0.5" r="0.5">
  <stop offset="0.6" stop-color="#FFE49A" stop-opacity="0.45"/><stop offset="1" stop-color="#FFE49A" stop-opacity="0"/></radialGradient>'''
rev = (f'<ellipse cx="64" cy="54" rx="64" ry="56" fill="url(#halo)"/>'
       f'<path d="{blob_path(64, 52, 52, 0.03, n=16, seed=8, squash=0.82)}" fill="url(#r)"/>'
       '<ellipse cx="44" cy="30" rx="15" ry="8" fill="#FFFBEA" opacity="0.7" transform="rotate(-20 44 30)"/>'
       '<ellipse cx="40" cy="58" rx="6" ry="3.5" fill="#F7A1B8" opacity="0.55"/>'
       '<ellipse cx="88" cy="58" rx="6" ry="3.5" fill="#F7A1B8" opacity="0.55"/>')
save("enemies/reveler_body.svg", 128, 112, rev, rev_defs)

# ---------------------------------------------------------------- HUD pip (blob icon) + title blob reuse
pip = (f'<path d="{blob_path(12, 12, 9.5, 0.04, n=10)}" fill="#FBF8FF"/>'
       f'<path d="{blob_path(12, 12, 9.5, 0.04, n=10)}" fill="none" stroke="#8570C4" stroke-width="1.6"/>'
       '<circle cx="9" cy="8.5" r="1.6" fill="#FFFFFF"/>')
save("ui/pip.svg", 24, 24, pip)
print("art ok")

# ---------------------------------------------------------------- The Specter (Fear in Joy)
# Tall, thin, faceless-but-for-eyes. Deep violet, edges dissolving into nothing.
spec_defs = '''<linearGradient id="sb" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#2A2140"/><stop offset="0.7" stop-color="#3B2F63"/>
  <stop offset="1" stop-color="#534AB7" stop-opacity="0"/></linearGradient>
<radialGradient id="sh" cx="0.5" cy="0.45" r="0.6">
  <stop offset="0" stop-color="#3B2F63"/><stop offset="1" stop-color="#1C1630"/></radialGradient>'''
# body: 80×140, origin at the neck (40, 10)
robe = ("M40,6 C58,8 62,30 60,60 C58,88 66,112 72,138 "
        "L60,132 L52,140 L44,130 L36,140 L28,131 L18,139 L8,138 "
        "C14,112 22,88 20,60 C18,30 22,8 40,6 Z")
spec_body = (f'<path d="{robe}" fill="url(#sb)"/>'
             '<path d="M40,14 C50,20 52,40 50,64" stroke="#6B5FC7" stroke-opacity="0.35" stroke-width="2" fill="none"/>')
save("enemies/specter_body.svg", 80, 140, spec_body, spec_defs)
# head: 48×56, origin at the neck (24, 50)
spec_head = ('<path d="M24,2 C40,2 46,18 44,32 C42,46 32,52 24,52 C16,52 6,46 4,32 C2,18 8,2 24,2 Z" fill="url(#sh)"/>'
             '<ellipse cx="16" cy="27" rx="3.2" ry="5" fill="#E9E4FF" opacity="0.9" transform="rotate(12 16 27)"/>'
             '<ellipse cx="32" cy="27" rx="3.2" ry="5" fill="#E9E4FF" opacity="0.9" transform="rotate(-12 32 27)"/>')
save("enemies/specter_head.svg", 48, 56, spec_head, spec_defs)
# claw: 70×30, origin at the wrist (4, 15); three long curved talons pointing +x
talons = "".join(
    f'<path d="M4,{15+o*0.3} C30,{12+o} 52,{8+o*1.4} 68,{4+o*1.9}" stroke="#2A2140" stroke-width="{4-i}" fill="none" stroke-linecap="round"/>'
    for i, o in enumerate([-6, 0, 6]))
save("enemies/specter_claw.svg", 70, 30, talons + '<circle cx="5" cy="15" r="5" fill="#2A2140"/>')
print("specter art ok")

# ---------------------------------------------------------------- Arms layer (96×64, origin = centre (48,32))
# Oversized, mismatched hands; the right one grips a bent piece of rebar
# pulled out of the cooling Furnace. Junky, not heroic.
arm_defs = '''<linearGradient id="a" x1="0" y1="0" x2="1" y2="0">
  <stop offset="0" stop-color="#C3B2EE"/><stop offset="1" stop-color="#8570C4"/></linearGradient>'''
arms = ('<path d="M31,32 C24,34 20,38 15,43" stroke="#A992DE" stroke-width="4.2" fill="none" stroke-linecap="round"/>'
        '<path d="M65,31 C72,32 76,36 80,40" stroke="#A992DE" stroke-width="3.6" fill="none" stroke-linecap="round"/>'
        '<circle cx="13" cy="45" r="6.6" fill="url(#a)"/><circle cx="10.5" cy="42.5" r="1.6" fill="#FBF8FF"/>'
        '<path d="M86,22 L78,50" stroke="#5B4A3C" stroke-width="3.2" stroke-linecap="round"/>'
        '<path d="M86,22 L90,17" stroke="#5B4A3C" stroke-width="3.2" stroke-linecap="round"/>'
        '<circle cx="82" cy="41" r="5.4" fill="url(#a)"/><circle cx="80" cy="39" r="1.3" fill="#FBF8FF"/>')
save("player/blob_arms.svg", 96, 64, arms, arm_defs)
print("arms ok")

# ================================================================ ANGER
ANG = dict(basalt="#3A2622", basalt2="#4A302A", ash="#5C3B33", crack="#FF6A2B", glow="#FFB25C",
           ember="#FF8A3D", deep="#1E1210", rust="#8C3B24", iron="#6B5A55")

# Ember (32×32): a scrap of living flame with two white-hot eyes.
emb_defs = '''<radialGradient id="e" cx="0.5" cy="0.65" r="0.6">
  <stop offset="0" stop-color="#FFE2A6"/><stop offset="0.45" stop-color="#FF8A3D"/><stop offset="1" stop-color="#C2361C"/></radialGradient>'''
emb = ('<path d="M16,4 C19,9 25,10 25,18 C25,25 21,29 16,29 C11,29 7,25 7,18 C7,13 11,12 12,8 C13,11 15,11 16,4 Z" fill="url(#e)"/>'
       '<ellipse cx="13" cy="19" rx="1.6" ry="2.2" fill="#FFFBEA"/><ellipse cx="19" cy="19" rx="1.6" ry="2.2" fill="#FFFBEA"/>')
save("enemies/ember.svg", 32, 32, emb, emb_defs)

# Brittle rock (32×32): basalt shot through with glowing cracks — Slam breaks it.
brit_defs = f'''<linearGradient id="br" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="{ANG["ash"]}"/><stop offset="1" stop-color="{ANG["basalt"]}"/></linearGradient>'''
brit = ('<path d="M2,4 L14,1 L30,3 L31,18 L29,31 L12,30 L1,28 L3,16 Z" fill="url(#br)"/>'
        f'<path d="M5,9 L13,15 L10,22 L18,27 M13,15 L22,12 L28,17 M22,12 L20,5" stroke="{ANG["crack"]}" stroke-width="1.6" fill="none" stroke-linecap="round"/>'
        f'<path d="M13,15 L22,12" stroke="{ANG["glow"]}" stroke-width="0.8" fill="none"/>'
        '<path d="M2,4 L14,1 L30,3" stroke="#7A5248" stroke-width="1.2" fill="none"/>')
save("anger/brittle_block.svg", 32, 32, brit, brit_defs)

# Reinforced rock (32×32): iron-banded — only a charged Strike gets through.
rein = ('<rect x="1" y="1" width="30" height="30" rx="2" fill="#3A2622"/>'
        '<rect x="1" y="7" width="30" height="5" fill="#6B5A55"/><rect x="1" y="21" width="30" height="5" fill="#6B5A55"/>'
        '<circle cx="5" cy="9.5" r="1.3" fill="#2A1C19"/><circle cx="27" cy="9.5" r="1.3" fill="#2A1C19"/>'
        '<circle cx="5" cy="23.5" r="1.3" fill="#2A1C19"/><circle cx="27" cy="23.5" r="1.3" fill="#2A1C19"/>'
        '<path d="M12,14 L16,18 L14,20" stroke="#FF6A2B" stroke-width="1" fill="none" opacity="0.7"/>')
save("anger/reinforced_block.svg", 32, 32, rein)
print("anger blocks ok")

# ---------------------------------------------------------------- Anger tiles
fill = (f'<rect width="32" height="32" fill="{ANG["basalt"]}"/>'
        + dots(17, 32, 32, 6, [ANG["deep"], ANG["basalt2"], ANG["ash"]], 1.2, 2.6)
        + '<path d="M3,26 L9,22 L12,24" stroke="#6E2A1E" stroke-width="0.9" fill="none" opacity="0.8"/>')
save("anger/tile_ground_fill.svg", 32, 32, fill)
top_defs = f'''<linearGradient id="t" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#FFB25C"/><stop offset="0.12" stop-color="#C2501F"/>
  <stop offset="0.3" stop-color="{ANG["ash"]}"/><stop offset="0.5" stop-color="{ANG["basalt"]}"/></linearGradient>'''
crag = "M0,5 " + " ".join(f"L{x+3},{3 + (x*7)%4} L{x+6},{6 - (x*3)%3}" for x in range(0, 32, 6)) + " L32,5 L32,0 L0,0 Z"
top = (f'<rect width="32" height="32" fill="url(#t)"/>'
       + dots(19, 32, 32, 4, [ANG["deep"], ANG["basalt2"]], 1.0, 2.0, y0=14)
       + f'<path d="{crag}" fill="#7A3A22"/><rect width="32" height="1.4" fill="#FF8A3D"/>')
save("anger/tile_ground_top.svg", 32, 32, top, top_defs)
grate = ('<rect width="32" height="12" fill="#2A1C19"/><rect width="32" height="3" fill="#8C5A48"/>'
         '<rect y="10" width="32" height="2" fill="#1A100E"/>'
         + "".join(f'<rect x="{x}" y="3" width="2" height="7" fill="#6B4A3E"/>' for x in (3, 11, 19, 27))
         + '<rect width="32" height="1" fill="#FF8A3D" opacity="0.7"/>')
save("anger/plank.svg", 32, 12, grate)

# ---------------------------------------------------------------- Anger backdrops
sky_defs = '''<linearGradient id="s" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#1E0F12"/><stop offset="0.55" stop-color="#4A1A16"/><stop offset="1" stop-color="#8C2E1A"/></linearGradient>
<radialGradient id="g" cx="0.5" cy="0.5" r="0.5">
  <stop offset="0" stop-color="#FF6A2B" stop-opacity="0.55"/><stop offset="1" stop-color="#FF6A2B" stop-opacity="0"/></radialGradient>'''
smoke = ""
rnd = random.Random(41)
for i in range(9):
    cx, cy = rnd.uniform(0, W), rnd.uniform(40, 300); s_ = rnd.uniform(0.8, 1.8)
    for dx, dy, r in [(-40, 8, 34), (-8, -10, 44), (30, 2, 38), (60, 12, 26)]:
        smoke += f'<circle cx="{cx+dx*s_:.0f}" cy="{cy+dy*s_:.0f}" r="{r*s_:.0f}" fill="#2A1416" opacity="0.45"/>'
save("anger/bg_sky.svg", W, H, f'<rect width="{W}" height="{H}" fill="url(#s)"/><ellipse cx="300" cy="640" rx="520" ry="200" fill="url(#g)"/>' + smoke, sky_defs)
far, _ = hills(51, 470, 160, 3, "#2A1213")
# a couple of volcano cones with glowing tips on the far layer
cones = ""
for x in (260, 820):
    cones += (f'<path d="M{x-150},648 L{x-30},300 L{x+30},300 L{x+150},648 Z" fill="#2A1213"/>'
              f'<path d="M{x-30},300 L{x+30},300 L{x+12},318 L{x-12},318 Z" fill="#FF6A2B" opacity="0.8"/>')
save("anger/bg_hills_far.svg", W, H, far + cones)
near, pts = hills(57, 560, 90, 3, "#160B0C")
seams = ""
rnd = random.Random(7)
for i in range(10):
    x = rnd.uniform(20, W - 20); y = min(p[1] for p in pts if abs(p[0] - x) < 8)
    seams += f'<path d="M{x:.0f},{y+6:.0f} L{x+rnd.uniform(-20,20):.0f},{y+40:.0f} L{x+rnd.uniform(-10,10):.0f},{y+80:.0f}" stroke="#FF6A2B" stroke-width="2" fill="none" opacity="0.6"/>'
save("anger/bg_hills_near.svg", W, H, near + seams)
emb_bg = ""
rnd = random.Random(23)
for i in range(60):
    x, y = rnd.uniform(0, W), rnd.uniform(0, 600); r = rnd.uniform(0.8, 2.2)
    emb_bg += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r:.1f}" fill="{rnd.choice(["#FF8A3D", "#FFB25C", "#FF6A2B"])}" opacity="{rnd.uniform(0.4, 0.9):.2f}"/>'
save("anger/bg_embers.svg", W, H, emb_bg)

# ---------------------------------------------------------------- The Charger (96×64, origin centre, faces +x)
ch_defs = '''<linearGradient id="c" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#6E4A3E"/><stop offset="1" stop-color="#3A2622"/></linearGradient>'''
charger = ('<rect x="20" y="44" width="9" height="16" rx="3" fill="#2A1C19"/><rect x="36" y="46" width="9" height="14" rx="3" fill="#2A1C19"/>'
           '<rect x="56" y="44" width="9" height="16" rx="3" fill="#2A1C19"/><rect x="70" y="46" width="9" height="14" rx="3" fill="#2A1C19"/>'
           '<path d="M12,40 C10,22 30,14 52,16 C70,18 80,24 82,40 C82,50 70,52 50,52 C30,52 14,52 12,40 Z" fill="url(#c)"/>'
           '<path d="M22,22 L30,30 L40,20 L48,30 L58,20 L66,28" stroke="#FF6A2B" stroke-width="1.6" fill="none" opacity="0.7"/>'
           # head lowered, horns forward
           '<path d="M70,30 C80,26 92,32 92,42 C92,50 84,54 76,52 C70,50 68,40 70,30 Z" fill="#4A302A"/>'
           '<path d="M80,30 C88,22 94,18 95,12" stroke="#D8C3A8" stroke-width="3.2" fill="none" stroke-linecap="round"/>'
           '<path d="M76,32 C80,26 82,22 81,18" stroke="#BFA98E" stroke-width="2.6" fill="none" stroke-linecap="round"/>'
           '<circle cx="85" cy="40" r="2" fill="#FFB25C"/>'
           '<path d="M88,48 Q90,50 92,48" stroke="#1A100E" stroke-width="1.2" fill="none"/>')
save("enemies/charger.svg", 96, 64, charger, ch_defs)

# Spitter (48×48, mounted on a wall to its left, faces +x)
sp = ('<path d="M0,6 C14,4 26,10 30,22 C34,34 24,44 0,42 Z" fill="#4A302A"/>'
      '<path d="M0,10 C10,10 18,14 22,22" stroke="#6E4A3E" stroke-width="2" fill="none"/>'
      '<circle cx="30" cy="26" r="10" fill="#FF6A2B"/><circle cx="30" cy="26" r="6" fill="#FFB25C"/>'
      '<circle cx="31" cy="24" r="2.4" fill="#FFF3D1"/>')
save("enemies/spitter.svg", 48, 48, sp)

# Slag-king crust plate (40×40) and core (120×110)
plate = ('<path d="M4,10 L18,2 L36,6 L38,24 L30,38 L10,36 L2,24 Z" fill="#3A2622"/>'
         '<path d="M4,10 L18,2 L36,6" stroke="#7A5248" stroke-width="2" fill="none"/>'
         '<path d="M10,16 L20,22 L30,16 M20,22 L18,32" stroke="#FF6A2B" stroke-width="1.4" fill="none" opacity="0.8"/>')
save("enemies/slag_plate.svg", 40, 40, plate)
core_defs = '''<radialGradient id="k" cx="0.5" cy="0.55" r="0.6">
  <stop offset="0" stop-color="#FFF3D1"/><stop offset="0.35" stop-color="#FFB25C"/><stop offset="0.75" stop-color="#FF6A2B"/><stop offset="1" stop-color="#8C2E1A"/></radialGradient>'''
core = f'<path d="{blob_path(60, 58, 50, 0.08, n=14, seed=12, squash=0.9)}" fill="url(#k)"/>'
save("enemies/slag_core.svg", 120, 110, core, core_defs)

# The Furnace (320×420, origin centre). Iron mass, faceless, a glowing gash.
fur_defs = '''<linearGradient id="f" x1="0" y1="0" x2="1" y2="0">
  <stop offset="0" stop-color="#2A1C19"/><stop offset="0.5" stop-color="#4A3A36"/><stop offset="1" stop-color="#1E1412"/></linearGradient>
<radialGradient id="fg" cx="0.5" cy="0.5" r="0.5">
  <stop offset="0" stop-color="#FFF3D1"/><stop offset="0.4" stop-color="#FFB25C"/><stop offset="1" stop-color="#C2361C"/></radialGradient>'''
furnace = ('<path d="M40,420 L30,180 C30,80 90,20 160,20 C230,20 290,80 290,180 L280,420 Z" fill="url(#f)"/>'
           + "".join(f'<rect x="{30+i*2}" y="{120+i*70}" width="{260-i*4}" height="10" fill="#6B5A55" opacity="0.7"/>' for i in range(4))
           + "".join(f'<circle cx="{x}" cy="{y}" r="4" fill="#1A100E"/>' for x in (50, 270) for y in (125, 195, 265, 335))
           + '<path d="M90,170 Q160,150 230,170 Q160,200 90,170 Z" fill="url(#fg)"/>'     # the gash
           + '<path d="M60,240 L110,300 L90,360 M220,250 L180,310 L200,380" stroke="#FF6A2B" stroke-width="3" fill="none" opacity="0.7"/>')
save("enemies/furnace.svg", 320, 420, furnace, fur_defs)

# Vent nozzle in the floor (48×16)
vent = ('<path d="M2,16 L8,4 L40,4 L46,16 Z" fill="#2A1C19"/><rect x="10" y="4" width="28" height="4" fill="#FF6A2B"/>'
        '<rect x="14" y="5" width="20" height="2" fill="#FFB25C"/>')
save("anger/vent.svg", 48, 16, vent)
print("anger world art ok")

# ---------------------------------------------------------------- Head layer (64×96, origin = centre (32,48))
# Eyeless. A smooth pearl head on a short neck — it perceives, it doesn't see yet.
head_defs = f'''<radialGradient id="h" cx="0.4" cy="0.35" r="0.7">
  <stop offset="0" stop-color="{PEARL['core']}"/><stop offset="0.55" stop-color="{PEARL['mid']}"/>
  <stop offset="1" stop-color="{PEARL['deep']}"/></radialGradient>'''
head = ('<path d="M28,22 L36,22 L35,30 L29,30 Z" fill="#A992DE"/>'
        f'<path d="{blob_path(32, 12, 11.5, 0.03, n=12, seed=21)}" fill="url(#h)"/>'
        '<ellipse cx="28" cy="7" rx="3.5" ry="2.2" fill="#FFFFFF" opacity="0.8"/>'
        '<path d="M26,14 Q32,15.5 38,14" stroke="#A992DE" stroke-width="0.9" fill="none" opacity="0.6"/>')
save("player/blob_head.svg", 64, 96, head, head_defs)

# Echo: the blob's silhouette in pale rain-blue (64×64)
echo_defs = '''<radialGradient id="ec" cx="0.45" cy="0.4" r="0.7">
  <stop offset="0" stop-color="#E8F1FF"/><stop offset="1" stop-color="#7FA6D6"/></radialGradient>'''
save("player/echo.svg", 64, 64, f'<path d="{blob_path(32, 32, 21.5, 0.035)}" fill="url(#ec)"/>', echo_defs)
print("head ok")

# ================================================================ SADNESS
SAD = dict(slate="#3C4A5C", slate2="#4A5A6E", deep="#26303D", wet="#7F9BB8", foam="#C9D9EA",
           blue="#185FA5", fog="#8FA3B8")
fill = f'<rect width="32" height="32" fill="{SAD["slate"]}"/>' + dots(29, 32, 32, 5, [SAD["deep"], SAD["slate2"]], 1.2, 2.4)
save("sadness/tile_ground_fill.svg", 32, 32, fill)
top_defs = f'''<linearGradient id="t" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="{SAD["foam"]}"/><stop offset="0.12" stop-color="{SAD["wet"]}"/>
  <stop offset="0.35" stop-color="{SAD["slate2"]}"/><stop offset="0.55" stop-color="{SAD["slate"]}"/></linearGradient>'''
drip = "M0,3 " + " ".join(f"L{x+2},3 L{x+3},{6 + (x % 3)} L{x+4},3" for x in range(0, 32, 5)) + " L32,3 L32,0 L0,0 Z"
top = (f'<rect width="32" height="32" fill="url(#t)"/>' + dots(31, 32, 32, 4, [SAD["deep"]], 1.0, 1.8, y0=14)
       + f'<path d="{drip}" fill="{SAD["wet"]}"/><rect width="32" height="1.2" fill="{SAD["foam"]}"/>')
save("sadness/tile_ground_top.svg", 32, 32, top, top_defs)
wood = ('<rect width="32" height="12" fill="#5C5248"/><rect width="32" height="2.5" fill="#8C8276"/>'
        '<path d="M0,6 Q8,5 16,6.5 T32,6" stroke="#463E36" stroke-width="1" fill="none"/>'
        '<rect y="10" width="32" height="2" fill="#2F2A25"/>')
save("sadness/plank.svg", 32, 12, wood)

sky_defs = '''<linearGradient id="s" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#2B3647"/><stop offset="0.6" stop-color="#4E5F75"/><stop offset="1" stop-color="#7D8FA6"/></linearGradient>'''
save("sadness/bg_sky.svg", W, H, f'<rect width="{W}" height="{H}" fill="url(#s)"/>'
     + "".join(f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="#9AABC0" opacity="0.18"/>'
               for x, y, rx, ry in [(200, 120, 260, 50), (700, 80, 320, 60), (1000, 180, 240, 40)]), sky_defs)
far, pts = hills(61, 520, 60, 2, "#3A475A")
towers = ""
rnd = random.Random(71)
for i in range(7):
    x = rnd.uniform(40, W - 40); h_ = rnd.uniform(140, 300); w_ = rnd.uniform(26, 50)
    y = min(p[1] for p in pts if abs(p[0] - x) < 8)
    towers += (f'<rect x="{x-w_/2:.0f}" y="{y-h_:.0f}" width="{w_:.0f}" height="{h_+20:.0f}" fill="#3A475A"/>'
               f'<rect x="{x-3:.0f}" y="{y-h_+30:.0f}" width="6" height="10" fill="#C9D9EA" opacity="0.35"/>')
save("sadness/bg_far.svg", W, H, towers + far)
near, _ = hills(67, 590, 40, 2, "#2A3442")
save("sadness/bg_near.svg", W, H, near)
rain = ""
rnd = random.Random(77)
for i in range(140):
    x, y = rnd.uniform(0, W), rnd.uniform(0, H); l = rnd.uniform(10, 22)
    rain += f'<path d="M{x:.0f},{y:.0f} l-3,{l:.0f}" stroke="#C9D9EA" stroke-width="1" opacity="{rnd.uniform(0.15, 0.4):.2f}"/>'
save("sadness/bg_rain.svg", W, H, rain)

# Weeper (48×48): a drifting grey shape with long tear-streaks.
weep = ('<path d="M24,4 C36,4 42,14 40,24 C38,34 30,40 24,44 C18,40 10,34 8,24 C6,14 12,4 24,4 Z" fill="#6B7A8F" opacity="0.92"/>'
        '<ellipse cx="18" cy="20" rx="2.2" ry="3" fill="#26303D"/><ellipse cx="30" cy="20" rx="2.2" ry="3" fill="#26303D"/>'
        '<path d="M18,24 L17,36 M30,24 L31,38" stroke="#C9D9EA" stroke-width="1.6" stroke-linecap="round"/>')
save("enemies/weeper.svg", 48, 48, weep)

# Procession figure (40×128): small grey hooded walker, head bowed. Origin centre.
fig = ('<path d="M20,6 C27,6 30,12 30,20 L32,60 L36,124 L4,124 L8,60 L10,20 C10,12 13,6 20,6 Z" fill="#596777"/>'
       '<path d="M12,20 C14,12 26,12 28,20 C26,26 14,26 12,20 Z" fill="#3C4A5C"/>'
       '<path d="M10,70 L30,70" stroke="#4A5868" stroke-width="2"/>')
save("enemies/procession_figure.svg", 40, 128, fig)

# The Drowning One (900×700): vast, head bowed, shoulders, the camera can't frame it.
dr_defs = '''<linearGradient id="d" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#2A3A52"/><stop offset="1" stop-color="#121A26"/></linearGradient>'''
drown = ('<path d="M60,700 C80,520 200,430 330,410 C360,330 400,280 450,280 C500,280 540,330 570,410 C700,430 820,520 840,700 Z" fill="url(#d)"/>'
         '<path d="M392,330 C410,300 490,300 508,330" stroke="#3E5370" stroke-width="6" fill="none" opacity="0.6"/>'
         '<path d="M150,600 C220,560 300,560 360,600 M540,600 C600,560 680,560 750,600" stroke="#3E5370" stroke-width="4" fill="none" opacity="0.5"/>')
save("enemies/drowning_one.svg", 900, 700, drown, dr_defs)
# its hand (120×120), fingers up, origin centre
hand = ('<path d="M30,118 C24,90 20,70 22,54 L26,20 C27,14 33,14 34,20 L36,48 L40,10 C41,3 48,3 49,10 L50,46 '
        'L56,8 C57,1 64,1 65,8 L64,48 L72,18 C73,12 80,12 80,18 L76,58 C90,52 100,56 98,64 C88,72 82,84 80,96 C78,108 74,116 70,118 Z" fill="#2E4058"/>'
        '<path d="M34,60 L74,62" stroke="#3E5370" stroke-width="2" opacity="0.6"/>')
save("enemies/drowning_hand.svg", 120, 120, hand)

# The Leftover (Joy in Sadness): a too-bright balloon with a frozen smile (80×110)
bal_defs = '''<radialGradient id="b" cx="0.4" cy="0.35" r="0.7">
  <stop offset="0" stop-color="#FFF6D8"/><stop offset="0.5" stop-color="#FFD268"/><stop offset="1" stop-color="#F5A623"/></radialGradient>'''
bal = ('<path d="M40,98 Q44,104 38,110" stroke="#F2745B" stroke-width="1.5" fill="none"/>'
       '<ellipse cx="40" cy="44" rx="32" ry="40" fill="url(#b)"/><path d="M36,84 L44,84 L40,92 Z" fill="#F5A623"/>'
       '<ellipse cx="30" cy="36" rx="3" ry="4.5" fill="#3B2523"/><ellipse cx="50" cy="36" rx="3" ry="4.5" fill="#3B2523"/>'
       '<path d="M22,50 Q40,72 58,50" stroke="#7A2E1A" stroke-width="3" fill="none" stroke-linecap="round"/>'
       '<ellipse cx="28" cy="22" rx="8" ry="5" fill="#FFFBEA" opacity="0.7" transform="rotate(-25 28 22)"/>')
save("enemies/leftover.svg", 80, 110, bal, bal_defs)
print("sadness art ok")
