"""Generates Formless room scenes (.tscn) from compact layout descriptions.
All coordinates are pixels, y grows downward. Platform positions are TOP-LEFT corners."""
import math, os

import pathlib
ROOT = str(pathlib.Path(__file__).resolve().parent.parent) + "/"

# Shared scenes ---------------------------------------------------------------
SHARED = {
"worlds/common/platform.tscn": '''[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://worlds/common/platform.gd" id="1_plat"]
[ext_resource type="Texture2D" path="res://art/joy/tile_ground_top.svg" id="2_top"]
[ext_resource type="Texture2D" path="res://art/joy/tile_ground_fill.svg" id="3_fill"]
[ext_resource type="Texture2D" path="res://art/joy/plank.svg" id="4_plank"]

[node name="Platform" type="StaticBody2D"]
texture_repeat = 2
script = ExtResource("1_plat")
top_texture = ExtResource("2_top")
fill_texture = ExtResource("3_fill")
plank_texture = ExtResource("4_plank")
''',
"worlds/joy/joy_backdrop.tscn": '''[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://worlds/common/backdrop.gd" id="1_bd"]
[ext_resource type="Texture2D" path="res://art/joy/bg_sky.svg" id="2_sky"]
[ext_resource type="Texture2D" path="res://art/joy/bg_hills_far.svg" id="3_far"]
[ext_resource type="Texture2D" path="res://art/joy/bg_hills_near.svg" id="4_near"]
[ext_resource type="Texture2D" path="res://art/joy/bg_confetti.svg" id="5_conf"]

[node name="JoyBackdrop" type="CanvasLayer"]
layer = -10
script = ExtResource("1_bd")
speeds = PackedFloat32Array(0, 0.15, 0.35, 0.6)

[node name="Sky" type="Sprite2D" parent="."]
texture = ExtResource("2_sky")
centered = false

[node name="HillsFar" type="Sprite2D" parent="."]
texture = ExtResource("3_far")
centered = false

[node name="HillsNear" type="Sprite2D" parent="."]
texture = ExtResource("4_near")
centered = false

[node name="Confetti" type="Sprite2D" parent="."]
texture = ExtResource("5_conf")
centered = false
''',
"worlds/common/pickup.tscn": '''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://worlds/common/pickup.gd" id="1_pick"]

[sub_resource type="CircleShape2D" id="CircleShape2D_pick"]
radius = 12.0

[node name="Pickup" type="Area2D"]
script = ExtResource("1_pick")

[node name="Shape" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_pick")
''',
"worlds/joy/breakable_block.tscn": '''[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://worlds/joy/breakable_block.gd" id="1_block"]
[ext_resource type="Texture2D" path="res://art/joy/breakable_block.svg" id="2_tex"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_solid"]
size = Vector2(32, 32)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_hurt"]
size = Vector2(36, 36)

[node name="BreakableBlock" type="StaticBody2D"]
z_index = 1
script = ExtResource("1_block")

[node name="Visual" type="Sprite2D" parent="."]
texture = ExtResource("2_tex")

[node name="Collider" type="CollisionShape2D" parent="."]
shape = SubResource("RectangleShape2D_solid")

[node name="Hurtbox" type="Area2D" parent="." groups=["enemy_hurtbox"]]

[node name="HurtShape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("RectangleShape2D_hurt")
''',
"worlds/common/glyph.tscn": '''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://worlds/common/glyph.gd" id="1_glyph"]

[sub_resource type="CircleShape2D" id="CircleShape2D_glyph"]
radius = 14.0

[node name="Glyph" type="Area2D"]
script = ExtResource("1_glyph")

[node name="Shape" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_glyph")
''',
"worlds/still_point.tscn": '''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://worlds/still_point.gd" id="1_still"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_still"]
size = Vector2(60, 40)

[node name="StillPoint" type="Area2D"]
script = ExtResource("1_still")

[node name="Shape" type="CollisionShape2D" parent="."]
position = Vector2(0, -20)
shape = SubResource("RectangleShape2D_still")
''',
}

KIND = {"frag": 0, "med": 1, "cache": 2, "heal": 3, "bigheal": 4}

def v(x, y): return f"Vector2({x:g}, {y:g})"
def col(c): return "Color(" + ", ".join(f"{x:g}" for x in c) + ")"

class Room:
    def __init__(self, name, path, w, h, bg, hud=True):
        self.name, self.path, self.w, self.h, self.bg, self.hud = name, path, w, h, bg, hud
        self.backdrop = "res://worlds/joy/joy_backdrop.tscn"
        self.ext = []      # (type, path, id)
        self.subs = []     # text blocks
        self.nodes = []    # text blocks
        self._n = 0
        self.ext_id = {}
        for t, p in [("PackedScene", "res://player/player.tscn"),
                     ("PackedScene", "res://worlds/common/platform.tscn"),
                     ("Script", "res://worlds/common/room_camera.gd"),
                     ("Script", "res://worlds/common/room_transition.gd"),
                     ("Script", "res://worlds/common/room_entry.gd"),
                     ("Script", "res://worlds/kill_zone.gd")]:
            self.need(t, p)
        if hud: self.need("PackedScene", "res://hud/hud.tscn")

    def need(self, t, p):
        if p not in self.ext_id:
            i = f"{len(self.ext_id)+1}_{os.path.basename(p).split('.')[0][:8]}"
            self.ext_id[p] = i
            self.ext.append((t, p, i))
        return self.ext_id[p]

    def sub_rect(self, w, h):
        self._n += 1
        sid = f"RectangleShape2D_{self._n}"
        self.subs.append(f'[sub_resource type="RectangleShape2D" id="{sid}"]\nsize = {v(w, h)}\n')
        return sid

    def node(self, text): self.nodes.append(text)

    # --- builders ---
    def platform(self, name, x, y, w, h, one_way=True, layers=1, parent=".", color=None):
        pid = self.need("PackedScene", "res://worlds/common/platform.tscn")
        s = f'[node name="{name}" parent="{parent}" instance=ExtResource("{pid}")]\nposition = {v(x, y)}\n'
        if layers != 1: s += f"collision_layer = {layers}\n"
        s += f"size = {v(w, h)}\n"
        if not one_way: s += "one_way = false\n"
        if color: s += f"color = {col(color)}\n"
        self.node(s)

    def ground(self, name, x, y, w, h, layers=1, parent="."):
        self.platform(name, x, y, w, h, one_way=False, layers=layers, parent=parent)

    def mound(self, name, x, floor_y, w, h, parent="Level"):
        """A smooth hump the blob can walk over (slope) or Hop across."""
        n = 12
        pts = [(x + w * i / n, floor_y - h * math.sin(math.pi * i / n)) for i in range(n + 1)]
        pts += [(x + w, floor_y + 4), (x, floor_y + 4)]
        flat = ", ".join(f"{a:g}, {b:g}" for a, b in pts)
        self.node(f'[node name="{name}" type="StaticBody2D" parent="{parent}"]\n')
        self.node(f'[node name="Shape" type="CollisionPolygon2D" parent="{parent}/{name}"]\npolygon = PackedVector2Array({flat})\n')
        tex = self.need("Texture2D", "res://art/joy/tile_ground_fill.svg")
        self.node(f'[node name="Visual" type="Polygon2D" parent="{parent}/{name}"]\ntexture_repeat = 2\ntexture = ExtResource("{tex}")\npolygon = PackedVector2Array({flat})\n')
        self.node(f'[node name="Lip" type="Line2D" parent="{parent}/{name}"]\npoints = PackedVector2Array({", ".join(f"{a:g}, {b:g}" for a, b in pts[:13])})\nwidth = 4.0\ndefault_color = Color(1, 0.894, 0.604, 1)\n')

    def pickup(self, kind, pid, x, y, parent="Pickups"):
        sid = self.need("PackedScene", "res://worlds/common/pickup.tscn")
        nm = pid.split("_", 1)[1].title().replace("_", "")
        self.node(f'[node name="{nm}" parent="{parent}" instance=ExtResource("{sid}")]\n'
                  f'position = {v(x, y)}\nkind = {KIND[kind]}\npickup_id = "{pid}"\n')

    def glyph(self, name, ability, x, y, parent="Pickups"):
        gid = self.need("PackedScene", "res://worlds/common/glyph.tscn")
        self.node(f'[node name="{name}" parent="{parent}" instance=ExtResource("{gid}")]\nposition = {v(x, y)}\nability_name = "{ability}"\n')

    def still_point(self, name, x, floor_y, extra=""):
        sid = self.need("PackedScene", "res://worlds/still_point.tscn")
        self.node(f'[node name="{name}" parent="." instance=ExtResource("{sid}")]\nposition = {v(x, floor_y)}\n{extra}')

    def block(self, name, x, y, parent="Breakables"):
        bid = self.need("PackedScene", "res://worlds/joy/breakable_block.tscn")
        self.node(f'[node name="{name}" parent="{parent}" instance=ExtResource("{bid}")]\nposition = {v(x, y)}\n')

    def transition(self, name, x, y, w, h, target, entry, parent="Transitions"):
        sid = self.sub_rect(w, h)
        tid = self.need("Script", "res://worlds/common/room_transition.gd")
        self.node(f'[node name="{name}" type="Area2D" parent="{parent}"]\nposition = {v(x + w/2, y + h/2)}\n'
                  f'script = ExtResource("{tid}")\ntarget_scene = "{target}"\ntarget_entry = "{entry}"\n')
        self.node(f'[node name="Shape" type="CollisionShape2D" parent="{parent}/{name}"]\nshape = SubResource("{sid}")\n')

    def entry(self, name, x, y, face_left=False, parent="Entries"):
        eid = self.need("Script", "res://worlds/common/room_entry.gd")
        s = f'[node name="{name}" type="Marker2D" parent="{parent}"]\nposition = {v(x, y)}\nscript = ExtResource("{eid}")\nentry_name = "{name.lower()}"\n'
        if face_left: s += "face_left = true\n"
        self.node(s)

    def killzone(self, x, y, w, h):
        sid = self.sub_rect(w, h)
        kid = self.need("Script", "res://worlds/kill_zone.gd")
        self.node(f'[node name="KillZone" type="Area2D" parent="."]\nposition = {v(x + w/2, y + h/2)}\nscript = ExtResource("{kid}")\n')
        self.node(f'[node name="KillZoneShape" type="CollisionShape2D" parent="KillZone"]\nshape = SubResource("{sid}")\n')

    def poly(self, name, pts, color, parent=".", z=None):
        s = f'[node name="{name}" type="Polygon2D" parent="{parent}"]\n'
        if z is not None: s += f"z_index = {z}\n"
        s += f"color = {col(color)}\npolygon = PackedVector2Array(" + ", ".join(f"{x:g}, {y:g}" for x, y in pts) + ")\n"
        self.node(s)

    def folder(self, name, parent="."):
        self.node(f'[node name="{name}" type="Node2D" parent="{parent}"]\n')

    def write(self, header_nodes, player_pos, body_builder, tail_nodes=""):
        # Assemble: root, background, level folders (body), player, camera, HUD.
        self.nodes = []
        self.node(f'[node name="{self.name}" type="Node2D"]\n')
        if not self.backdrop:
            self.node(f'[node name="Background" type="ColorRect" parent="."]\nz_index = -30\n'
                      f'offset_right = {self.w:g}\noffset_bottom = {self.h:g}\ncolor = {col(self.bg)}\n')
        if self.backdrop:
            bid = self.need("PackedScene", self.backdrop)
            self.node(f'[node name="Backdrop" parent="." instance=ExtResource("{bid}")]\n')
        for t in header_nodes: self.node(t)
        for f in ["Level", "Pickups", "Breakables", "Transitions", "Entries"]:
            self.folder(f)
        body_builder(self)
        pl = self.need("PackedScene", "res://player/player.tscn")
        self.node(f'[node name="Player" parent="." instance=ExtResource("{pl}")]\nposition = {v(*player_pos)}\n')
        cam = self.need("Script", "res://worlds/common/room_camera.gd")
        self.node(f'[node name="RoomCamera" type="Camera2D" parent="."]\nposition = {v(*player_pos)}\n'
                  f'script = ExtResource("{cam}")\nroom_size = {v(self.w, self.h)}\n')
        if self.hud:
            hid = self.need("PackedScene", "res://hud/hud.tscn")
            self.node(f'[node name="HUD" parent="." instance=ExtResource("{hid}")]\n')
        if tail_nodes:
            for t in tail_nodes if isinstance(tail_nodes, list) else [tail_nodes]: self.node(t)
        out = f"[gd_scene load_steps={len(self.ext)+len(self.subs)+1} format=3]\n\n"
        out += "".join(f'[ext_resource type="{t}" path="{p}" id="{i}"]\n' for t, p, i in self.ext) + "\n"
        out += "\n".join(self.subs) + ("\n" if self.subs else "")
        out += "\n".join(self.nodes)
        open(ROOT + self.path, "w").write(out)
        print("wrote", self.path)


for p, txt in SHARED.items():
    open(ROOT + p, "w").write(txt)

JOY_BG_MUTED = (0.98, 0.94, 0.84, 1)
JOY_BG = (1.0, 0.937, 0.77, 1)       # #FFEFC4 sky
JOY_BG_HOT = (1.0, 0.87, 0.63, 1)    # #FFDDA0
R = "res://worlds/joy/"

# ---------------------------------------------------------------- Room 1
def room1(r):
    F = 560
    r.ground("Floor", -32, F, 1216, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.mound("Bump", 500, F, 120, 30)    # optional little Hop invitation — walkable slope
    r.pickup("frag", "r01_frag_1", 330, F - 20)
    r.pickup("frag", "r01_frag_2", 800, F - 20)
    r.transition("ToGarden", 1132, F - 160, 40, 160, R + "room_02_garden.tscn", "from_west")
    r.entry("From_East", 1070, F - 20, face_left=True)
r = Room("Room01Wake", "worlds/joy/room_01_wake.tscn", 1152, 648, JOY_BG_MUTED, hud=False)
r.write([], (90, 540), room1)

# ---------------------------------------------------------------- Room 2
def room2(r):
    F = 560
    r.ground("Floor", -32, F, 1532, 120, parent="Level")             # 0 → 1500
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.platform("Deco1", 300, F - 30, 90, 10, parent="Level")
    r.platform("Deco2", 620, F - 30, 90, 10, parent="Level")
    # Hop-practice pillars over a pit (45px steps, 60–70px gaps)
    r.ground("Step1", 1560, F - 45, 80, 200, parent="Level")
    r.ground("Step2", 1710, F - 90, 80, 250, parent="Level")
    r.ground("Step3", 1860, F - 45, 80, 200, parent="Level")
    r.ground("ExitLedge", 2010, F - 40, 326, 200, parent="Level")     # ~40px up, single Hop
    r.ground("WallRight", 2304, -200, 32, 560, parent="Level")
    for i, x in enumerate([220, 380, 540]):
        r.pickup("frag", f"r02_frag_{i+1}", x, F - 20)
    r.pickup("heal", "r02_heal_1", 1100, F - 22)
    r.pickup("heal", "r02_heal_2", 1316, F - 32)                      # inside the cluster
    for i, (x, y) in enumerate([(1300, F - 16), (1300, F - 48), (1332, F - 16), (1332, F - 48)]):
        r.block(f"Block{i+1}", x, y)
    r.transition("ToWake", 0, F - 160, 20, 160, R + "room_01_wake.tscn", "from_east")
    r.transition("ToClimb", 2284, F - 200, 40, 160, R + "room_03_climb.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 2200, F - 60, face_left=True)
    r.killzone(1500, 720, 520, 60)
hug = '''[node name="Hugger" parent="." instance=ExtResource("HUG")]
position = Vector2(900, 549)
'''
r = Room("Room02Garden", "worlds/joy/room_02_garden.tscn", 2304, 648, JOY_BG)
hid = r.need("PackedScene", "res://enemies/hugger/hugger.tscn")
r.write([], (90, 540), room2, hug.replace("HUG", hid))

# ---------------------------------------------------------------- Room 3
def room3(r):
    F = 916
    W, H = 1152, 972
    r.ground("Floor", -32, F, W + 64, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 64, F + 200, parent="Level")          # inner face at x=32
    r.ground("WallRight", W, -200, 32, F + 200, parent="Level")
    plats = [  # name, x, top, w      (40–50px up, 50–70px lateral gaps)
        ("P1", 150, 871, 100), ("P2", 310, 821, 100), ("P3", 330, 731, 100),
        ("P4", 380, 686, 100), ("P5", 545, 636, 100), ("P6", 695, 591, 100),
        ("P7", 855, 546, 100), ("P8", 700, 501, 100), ("P9", 540, 456, 100),
        ("P10", 700, 411, 100)]
    for n, x, top, w in plats:
        r.platform(n, x, top, w, 12, parent="Level")
    # Optional, hard: narrow ledges from P9 up to the top-left corner → Feather.
    for n, x, top, w in [("G1", 400, 410, 70), ("G2", 270, 362, 60), ("G3", 140, 314, 60), ("G4", 32, 268, 58)]:
        r.platform(n, x, top, w, 12, parent="Level")
    r.glyph("Feather", "feather", 62, 240)
    r.platform("CaveLedge", 32, 781, 228, 12, parent="Level")              # "Platform 2.5"
    r.platform("ExitLedge", 850, 371, 302, 12, parent="Level")
    smalls = [(200, 851), (360, 801), (600, 616), (905, 526), (590, 436)]
    for i, (x, y) in enumerate(smalls):
        r.pickup("frag", f"r03_frag_{i+1}", x, y)
    r.pickup("med", "r03_med_1", 380, 711)
    r.pickup("heal", "r03_heal_1", 1060, 351)
    r.block("Block1", 1000, 355)
    r.block("Block2", 1000, 323)
    r.transition("ToGarden", 32, F - 160, 20, 160, R + "room_02_garden.tscn", "from_east")
    r.transition("ToLongStretch", 1132, 231, 40, 140, R + "room_05_long_stretch.tscn", "from_west")
    r.entry("From_West", 110, F - 20)
    r.entry("From_East", 1100, 351, face_left=True)
    r.entry("From_Specter_Cave", 110, 761)
    # Mid-world rest: heals and saves. Continue resumes at From_Still_Point.
    r.still_point("StillPoint", 700, F)
    r.entry("From_Still_Point", 790, F - 20)
    r.killzone(-100, 1040, W + 200, 60)

def cave_nodes(r):
    sid = r.sub_rect(26, 60)
    wall = r.sub_rect(32, 60)
    ce = r.need("Script", "res://worlds/joy/cave_entrance.gd")
    rt = r.need("Script", "res://worlds/common/room_transition.gd")
    return [
        f'[node name="CaveEntrance" type="Node2D" parent="."]\nposition = Vector2(32, 721)\nscript = ExtResource("{ce}")\n',
        '[node name="Mouth" type="Polygon2D" parent="CaveEntrance"]\ncolor = Color(0.36, 0.25, 0.2, 1)\n'
        'polygon = PackedVector2Array(0, 60, 0, 6, 14, 0, 30, 10, 30, 60)\n',
        f'[node name="Transition" type="Area2D" parent="CaveEntrance"]\nposition = Vector2(13, 30)\n'
        f'script = ExtResource("{rt}")\ntarget_scene = "{R}room_04_hollow.tscn"\ntarget_entry = "from_east"\n',
        f'[node name="Shape" type="CollisionShape2D" parent="CaveEntrance/Transition"]\nshape = SubResource("{sid}")\n',
        '[node name="Seal" type="StaticBody2D" parent="CaveEntrance"]\nvisible = false\ncollision_layer = 0\n',
        '[node name="Visual" type="Polygon2D" parent="CaveEntrance/Seal"]\ncolor = Color(0.72, 0.44, 0.11, 1)\n'
        'polygon = PackedVector2Array(0, 0, 32, 0, 32, 60, 0, 60)\n',
        f'[node name="Shape" type="CollisionShape2D" parent="CaveEntrance/Seal"]\nposition = Vector2(16, 30)\nshape = SubResource("{wall}")\n',
    ]
r = Room("Room03Climb", "worlds/joy/room_03_climb.tscn", 1152, 972, JOY_BG)
r.write([], (110, 896), room3, cave_nodes(r))

# ---------------------------------------------------------------- Room 4
# The Hollow (MetriodDreamiaSpecterImpl.html). Entry lower-right from Room 3.
# Walking left: the palette drains (T1, T2). In the left third the encounter
# trigger fires (T3). The Specter rises between the blob and the way back;
# the only other way out is the upper-left ledge — which needs a Hop.
def room4(r):
    F = 560
    r.ground("Floor", -32, F, 2368, 120, parent="Level")
    r.ground("WallLeftLow", -32, 400, 32, 160, parent="Level")
    r.ground("WallLeftHigh", -32, -200, 32, 520, parent="Level")
    r.platform("CacheShelf", 1930, F - 45, 90, 12, parent="Level")
    r.pickup("cache", "r04_cache_1", 1975, F - 70)
    # Upper exit: a ledge 80px up, reachable only by Hopping off the ramp.
    r.platform("UpperExit", 0, F - 80, 200, 12, parent="Level")
    r.mound("Ramp", 200, F, 140, 26)
    r.poly("ExitMouth", [(0, 400), (26, 392), (40, 420), (40, 480), (0, 480)], (0.3, 0.22, 0.18, 1), parent="Level")
    # (No transition here on purpose: the ledge looks like an exit, but Fear
    # doesn't let you leave that way. Standing on it just means the Specter
    # comes to you.)
    # Ceiling pressing down as you go deeper — claustrophobic by Joy standards.
    r.poly("Ceiling", [(0, 0), (2304, 0), (2304, 120), (1600, 170), (900, 250), (300, 300), (0, 310)],
           (0.55, 0.42, 0.3, 1), parent="Level")
    for i, x in enumerate([500, 1050, 1500, 1950]):
        r.poly(f"Stalactite{i+1}", [(x - 22, 140 + i * 8 + (300 - x / 8)), (x + 22, 140 + i * 8 + (300 - x / 8)), (x + 2, 230 + i * 8 + (300 - x / 8))],
               (0.5, 0.38, 0.27, 1), parent="Level")
    tt = r.need("Script", "res://worlds/common/tint_trigger.gd")
    for i, (x, c) in enumerate([(1700, (0.85, 0.83, 0.8, 1)), (1100, (0.66, 0.65, 0.68, 1))]):
        sid = r.sub_rect(40, 300)
        r.node(f'[node name="Desaturate{i+1}" type="Area2D" parent="Triggers" node_paths=PackedStringArray("canvas_modulate")]\n'
               f'position = Vector2({x}, {F - 150})\nscript = ExtResource("{tt}")\ncanvas_modulate = NodePath("../../Gloom")\n'
               f'target_color = {col(c)}\nfade_time = 2.0\n')
        r.node(f'[node name="Shape" type="CollisionShape2D" parent="Triggers/Desaturate{i+1}"]\nshape = SubResource("{sid}")\n')
    r.transition("ToClimb", 2284, F - 160, 40, 160, R + "room_03_climb.tscn", "from_specter_cave")
    r.entry("From_East", 2220, F - 20, face_left=True)

def specter_nodes(r):
    F = 560
    enc = r.need("Script", "res://worlds/joy/specter_encounter.gd")
    tb = r.need("Texture2D", "res://art/enemies/specter_body.svg")
    th = r.need("Texture2D", "res://art/enemies/specter_head.svg")
    tc = r.need("Texture2D", "res://art/enemies/specter_claw.svg")
    trig = r.sub_rect(40, 300); run = r.sub_rect(400, 300); eng = r.sub_rect(160, 300); seal = r.sub_rect(30, 400)
    return [
        # The Specter: root at its feet so scaling keeps it standing on the floor.
        f'[node name="Specter" type="Node2D" parent="."]\nposition = Vector2(880, {F})\n',
        '[node name="Figure" type="Node2D" parent="Specter"]\nposition = Vector2(0, -130)\n',
        f'[node name="Body" type="Sprite2D" parent="Specter/Figure"]\nposition = Vector2(0, 60)\ntexture = ExtResource("{tb}")\n',
        f'[node name="ClawBack" type="Sprite2D" parent="Specter/Figure"]\nposition = Vector2(10, 46)\ntexture = ExtResource("{tc}")\noffset = Vector2(-31, 0)\nflip_h = true\n',
        f'[node name="ClawFront" type="Sprite2D" parent="Specter/Figure"]\nposition = Vector2(-16, 52)\ntexture = ExtResource("{tc}")\noffset = Vector2(-31, 0)\nflip_h = true\n',
        '[node name="Head" type="Node2D" parent="Specter/Figure"]\n',
        f'[node name="Sprite" type="Sprite2D" parent="Specter/Figure/Head"]\nposition = Vector2(0, -22)\ntexture = ExtResource("{th}")\n',
        f'[node name="EncounterTrigger" type="Area2D" parent="Triggers"]\nposition = Vector2(760, {F - 150})\n',
        f'[node name="Shape" type="CollisionShape2D" parent="Triggers/EncounterTrigger"]\nshape = SubResource("{trig}")\n',
        f'[node name="RunZone" type="Area2D" parent="Triggers"]\nposition = Vector2(200, {F - 150})\n',
        f'[node name="Shape" type="CollisionShape2D" parent="Triggers/RunZone"]\nshape = SubResource("{run}")\n',
        f'[node name="EngageZone" type="Area2D" parent="Triggers"]\nposition = Vector2(840, {F - 150})\n',
        f'[node name="Shape" type="CollisionShape2D" parent="Triggers/EngageZone"]\nshape = SubResource("{eng}")\n',
        f'[node name="EntrySeal" type="StaticBody2D" parent="."]\nposition = Vector2(975, {F - 200})\n',
        '[node name="Visual" type="Polygon2D" parent="EntrySeal"]\ncolor = Color(0.17, 0.13, 0.25, 1)\n'
        'polygon = PackedVector2Array(-15, -200, 15, -200, 15, 200, -15, 200)\n',
        f'[node name="Shape" type="CollisionShape2D" parent="EntrySeal"]\nshape = SubResource("{seal}")\n',
        f'[node name="SpecterEncounter" type="Node" parent="." node_paths=PackedStringArray("specter", "head", "claws", "encounter_trigger", "run_zone", "engage_zone", "entry_seal", "gloom")]\n'
        f'script = ExtResource("{enc}")\nspecter = NodePath("../Specter")\nhead = NodePath("../Specter/Figure/Head")\n'
        'claws = [NodePath("../Specter/Figure/ClawBack"), NodePath("../Specter/Figure/ClawFront")]\n'
        'encounter_trigger = NodePath("../Triggers/EncounterTrigger")\nrun_zone = NodePath("../Triggers/RunZone")\n'
        'engage_zone = NodePath("../Triggers/EngageZone")\nentry_seal = NodePath("../EntrySeal")\ngloom = NodePath("../Gloom")\n',
    ]

r = Room("Room04Hollow", "worlds/joy/room_04_hollow.tscn", 2304, 648, (0.93, 0.86, 0.7, 1))
r.backdrop = None   # a cave: no sky
r.write(['[node name="Gloom" type="CanvasModulate" parent="."]\n', '[node name="Triggers" type="Node2D" parent="."]\n'],
        (2220, 540), room4, specter_nodes(r))

# ---------------------------------------------------------------- Room 5
def room5(r):
    W, H = 3456, 972
    T = 500        # Section A height
    L = 900        # low ground (Sections B/C)
    r.ground("WallLeft", -32, -200, 32, 1300, parent="Level")
    r.ground("StartGround", -32, T, 332, H - T + 60, parent="Level")       # 0 → 300
    # Section A: rhythmic run-and-Hop chain over a pit (70px gaps)
    for n, x, top in [("A1", 370, 500), ("A2", 530, 500), ("A3", 690, 490), ("A4", 850, 500), ("A5", 1010, 490)]:
        r.platform(n, x, top, 90, 12, parent="Level")
    r.ground("Landing", 1170, T, 330, H - T + 60, parent="Level")          # 1170 → 1500
    # Optional long Hop-only chain climbing over the pit → Buoyant.
    # Starts over the start ground and stays ≥90px above the main chain so
    # ordinary Hops across the pit never land on it by accident.
    upper = [(160, 455), (280, 410), (400, 365), (530, 365), (650, 320), (780, 320),
             (900, 275), (1030, 275), (1150, 230)]
    for i, (x, top) in enumerate(upper):
        r.platform(f"U{i+1}", x, top, 60, 12, parent="Level")
    r.platform("BuoyantLedge", 1280, 230, 100, 12, parent="Level")
    r.glyph("Buoyant", "buoyant", 1330, 205)
    # Hidden cache: shelf + pillar, gated by two stacked blocks
    # Hidden cache: a raised nook you can walk underneath (74px clearance).
    # Step (one-way, 45 up) → shelf (45 up) → two stacked blocks → the cache.
    r.platform("CacheStep", 1180, T - 45, 60, 12, parent="Level")
    r.ground("CacheShelf", 1250, T - 90, 200, 16, parent="Level")
    r.ground("CacheWall", 1430, T - 170, 20, 80, parent="Level")
    r.block("CacheBlock1", 1330, T - 90 - 16)
    r.block("CacheBlock2", 1330, T - 90 - 48)
    for i, x in enumerate([1360, 1380, 1400]):
        r.pickup("frag", f"r05_cachefrag_{i+1}", x, T - 110)
    r.pickup("med", "r05_cachemed_1", 1408, T - 118)
    # Section B: the drop. Medium fragment hangs mid-fall.
    r.pickup("med", "r05_med_1", 1560, 700)
    r.ground("LowGround", 1500, L, 1610, H - L + 60, parent="Level")       # 1500 → 3110
    # Section C: required cluster (3 stacked) gating the heal, then the climb
    # Two stacked (64px — taller than a Hop) plus one beside: one Swipe clears it.
    for i, (x, y) in enumerate([(2260, L - 16), (2260, L - 48), (2292, L - 16)]):
        r.block(f"GateBlock{i+1}", x, y)
    r.pickup("heal", "r05_heal_1", 2310, L - 22)
    for n, x, top in [("C1", 2460, 855), ("C2", 2610, 810), ("C3", 2640, 765), ("C4", 2790, 720),
                      ("C5", 2810, 675), ("C6", 2960, 630)]:
        r.platform(n, x, top, 90, 12, parent="Level")
    r.ground("ExitGround", 3110, 590, 378, H - 590 + 60, parent="Level")
    r.ground("WallRight", W, -200, 32, 650, parent="Level")
    smalls = [(150, T - 20), (415, T - 20), (735, T - 30), (1055, T - 30), (1800, L - 20), (2050, L - 20)]
    for i, (x, y) in enumerate(smalls):
        r.pickup("frag", f"r05_frag_{i+1}", x, y)
    r.transition("ToClimb", 0, T - 160, 20, 160, R + "room_03_climb.tscn", "from_east")
    r.transition("ToApproach", 3436, 450, 40, 140, R + "room_06_approach.tscn", "from_west")
    r.entry("From_West", 100, T - 20)
    r.entry("From_East", 3380, 570, face_left=True)
    r.killzone(300, 1000, 870, 60)
r = Room("Room05LongStretch", "worlds/joy/room_05_long_stretch.tscn", 3456, 972, JOY_BG_HOT)
r.write([], (100, 480), room5)

# ---------------------------------------------------------------- Room 6
def room6(r):
    F = 560
    r.ground("Floor", -32, F, 1792, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("WallRight", 1728, -200, 32, 900, parent="Level")
    r.platform("Deco1", 380, F - 45, 100, 12, parent="Level")
    r.platform("Deco2", 1100, F - 45, 100, 12, parent="Level")
    # Walls sloping inward toward the door — the room narrows.
    r.poly("CeilingSlope", [(0, 0), (1728, 0), (1728, 400), (1200, 330), (600, 250), (0, 200)],
           (0.95, 0.72, 0.36, 1), parent="Level")
    # Light intensifying to the right (oversweet)
    for i in range(5):
        x = 300 + i * 280
        r.poly(f"Glow{i+1}", [(x, 200), (x + 200, 200), (x + 200, F), (x, F)],
               (1, 0.95, 0.75, 0.05 + 0.05 * i), parent="Level", z=-5)
    # The door — large, amber-gold, almost glowing
    r.poly("Door", [(1650, F), (1650, 400), (1689, 380), (1728, 400), (1728, F)], (0.96, 0.69, 0.18, 1), parent="Level")
    r.poly("DoorGlow", [(1630, F), (1630, 380), (1689, 355), (1748, 380), (1748, F)], (1, 0.9, 0.6, 0.3), parent="Level", z=-1)
    r.pickup("bigheal", "r06_bigheal_1", 860, F - 14)
    r.pickup("frag", "r06_frag_1", 1550, F - 20)
    tt = r.need("Script", "res://worlds/common/tint_trigger.gd")
    sid = r.sub_rect(40, 300)
    r.node(f'[node name="Oversweet" type="Area2D" parent="Triggers" node_paths=PackedStringArray("canvas_modulate")]\n'
           f'position = Vector2(700, {F - 150})\nscript = ExtResource("{tt}")\ncanvas_modulate = NodePath("../../Glare")\n'
           f'target_color = Color(1.08, 1.02, 0.86, 1)\nfade_time = 4.0\n')
    r.node(f'[node name="Shape" type="CollisionShape2D" parent="Triggers/Oversweet"]\nshape = SubResource("{sid}")\n')
    r.transition("ToLongStretch", 0, F - 160, 20, 160, R + "room_05_long_stretch.tscn", "from_east")
    r.transition("ToArena", 1660, F - 160, 60, 160, "res://worlds/joy_boss_arena.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
r = Room("Room06Approach", "worlds/joy/room_06_approach.tscn", 1728, 648, (1.0, 0.85, 0.55, 1))
r.write(['[node name="Glare" type="CanvasModulate" parent="."]\n', '[node name="Triggers" type="Node2D" parent="."]\n'],
        (100, 540), room6)

# ---------------------------------------------------------------- Room 7: Arena
def arena(r):
    F = 600
    BOSS = 1 | 8
    r.ground("Floor", -32, F, 2368, 120, layers=BOSS, parent="Level")
    r.ground("WallLeft", -64, -400, 64, 1100, layers=BOSS, parent="Level")
    r.ground("WallRight", 2304, -400, 64, 1100, layers=BOSS, parent="Level")
    # Two low platforms at ~1/3 and ~2/3 — layer 1 only, the boss ignores them
    r.platform("PlatformLeft", 708, F - 45, 120, 12, parent="Level")
    r.platform("PlatformRight", 1476, F - 45, 120, 12, parent="Level")
    r.entry("From_West", 80, F - 20)
    r.killzone(-100, 760, 2504, 60)
r = Room("JoyBossArena", "worlds/joy_boss_arena.tscn", 2304, 648, (1.0, 0.92, 0.7, 1))
boss = r.need("PackedScene", "res://enemies/joy_boss/joy_boss.tscn")
still = r.need("PackedScene", "res://worlds/still_point.tscn")
rs = r.need("Script", "res://enemies/joy_boss/reward_sequence.gd")
door = r.need("Script", "res://worlds/arena_door.gd")
trig = r.need("Script", "res://worlds/boss_entry_trigger.gd")
door_shape = r.sub_rect(24, 160)
trig_shape = r.sub_rect(40, 300)
tail = [
    f'[node name="JoyBoss" parent="." instance=ExtResource("{boss}")]\nposition = Vector2(1152, -200)\n',
    f'[node name="StillPoint" parent="." instance=ExtResource("{still}")]\nposition = Vector2(1152, 600)\n'
    'mode = 1\nstart_hidden = true\nnext_scene = "res://ui/title_screen.tscn"\n',
    f'[node name="Door" type="StaticBody2D" parent="."]\nposition = Vector2(12, 520)\nscript = ExtResource("{door}")\n',
    '[node name="Visual" type="Polygon2D" parent="Door"]\ncolor = Color(0.96, 0.69, 0.18, 1)\n'
    'polygon = PackedVector2Array(-12, -80, 12, -80, 12, 80, -12, 80)\n',
    f'[node name="Shape" type="CollisionShape2D" parent="Door"]\nshape = SubResource("{door_shape}")\n',
    f'[node name="EntryTrigger" type="Area2D" parent="." node_paths=PackedStringArray("boss", "door")]\n'
    f'position = Vector2(220, 450)\nscript = ExtResource("{trig}")\nboss = NodePath("../JoyBoss")\ndoor = NodePath("../Door")\n',
    f'[node name="Shape" type="CollisionShape2D" parent="EntryTrigger"]\nshape = SubResource("{trig_shape}")\n',
    f'[node name="RewardSequence" type="Node" parent="." node_paths=PackedStringArray("boss", "player", "still_point", "post_boss_music")]\n'
    f'script = ExtResource("{rs}")\nboss = NodePath("../JoyBoss")\nplayer = NodePath("../Player")\n'
    f'still_point = NodePath("../StillPoint")\npost_boss_music = NodePath("../PostBossMusic")\n',
    '[node name="PostBossMusic" type="AudioStreamPlayer" parent="."]\n',
]
r.write([], (80, 580), arena, tail)
