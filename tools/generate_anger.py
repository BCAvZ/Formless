"""Generates World 02 — Anger: entity scenes + rooms + arena.
Run from the repo root: python3 tools/generate_anger.py"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from roomlib import *

A = "res://worlds/anger/"

def w(path, text):
    open(ROOT + path, "w").write(text)

# ------------------------------------------------------------------ entity scenes
w("worlds/anger/platform_anger.tscn", '''[gd_scene load_steps=5 format=3]

[ext_resource type="PackedScene" path="res://worlds/common/platform.tscn" id="1_base"]
[ext_resource type="Texture2D" path="res://art/anger/tile_ground_top.svg" id="2_top"]
[ext_resource type="Texture2D" path="res://art/anger/tile_ground_fill.svg" id="3_fill"]
[ext_resource type="Texture2D" path="res://art/anger/plank.svg" id="4_plank"]

[node name="Platform" instance=ExtResource("1_base")]
top_texture = ExtResource("2_top")
fill_texture = ExtResource("3_fill")
plank_texture = ExtResource("4_plank")
color = Color(0.23, 0.15, 0.13, 1)
lip_color = Color(1, 0.42, 0.17, 1)
''')

w("worlds/anger/anger_backdrop.tscn", '''[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://worlds/common/backdrop.gd" id="1_bd"]
[ext_resource type="Texture2D" path="res://art/anger/bg_sky.svg" id="2_sky"]
[ext_resource type="Texture2D" path="res://art/anger/bg_hills_far.svg" id="3_far"]
[ext_resource type="Texture2D" path="res://art/anger/bg_hills_near.svg" id="4_near"]
[ext_resource type="Texture2D" path="res://art/anger/bg_embers.svg" id="5_emb"]

[node name="AngerBackdrop" type="CanvasLayer"]
layer = -10
script = ExtResource("1_bd")
speeds = PackedFloat32Array(0, 0.12, 0.3, 0.55)

[node name="Sky" type="Sprite2D" parent="."]
texture = ExtResource("2_sky")
centered = false

[node name="Far" type="Sprite2D" parent="."]
texture = ExtResource("3_far")
centered = false

[node name="Near" type="Sprite2D" parent="."]
texture = ExtResource("4_near")
centered = false

[node name="Embers" type="Sprite2D" parent="."]
texture = ExtResource("5_emb")
centered = false
''')

w("enemies/charger/charger.tscn", '''[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://enemies/charger/charger.gd" id="1_ch"]
[ext_resource type="Texture2D" path="res://art/enemies/charger.svg" id="2_tex"]

[sub_resource type="RectangleShape2D" id="R_body"]
size = Vector2(80, 44)

[sub_resource type="RectangleShape2D" id="R_hurt"]
size = Vector2(88, 52)

[sub_resource type="RectangleShape2D" id="R_contact"]
size = Vector2(84, 46)

[node name="Charger" type="CharacterBody2D"]
collision_layer = 0
script = ExtResource("1_ch")
max_hp = 4
burst_color = Color(0.43, 0.29, 0.24, 1)

[node name="Model" type="Sprite2D" parent="."]
position = Vector2(0, -6)
texture = ExtResource("2_tex")

[node name="Collider" type="CollisionShape2D" parent="."]
shape = SubResource("R_body")

[node name="Hurtbox" type="Area2D" parent="." groups=["enemy_hurtbox"]]

[node name="Shape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("R_hurt")

[node name="ContactArea" type="Area2D" parent="." groups=["damage"]]

[node name="Shape" type="CollisionShape2D" parent="ContactArea"]
shape = SubResource("R_contact")
disabled = true
''')

w("enemies/spitter/glob.tscn", '''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://enemies/spitter/glob.gd" id="1_g"]

[sub_resource type="CircleShape2D" id="C_g"]
radius = 8.0

[node name="Glob" type="Area2D" groups=["damage"]]
script = ExtResource("1_g")

[node name="Shape" type="CollisionShape2D" parent="."]
shape = SubResource("C_g")
''')

w("enemies/spitter/spitter.tscn", '''[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://enemies/spitter/spitter.gd" id="1_sp"]
[ext_resource type="Texture2D" path="res://art/enemies/spitter.svg" id="2_tex"]
[ext_resource type="PackedScene" path="res://enemies/spitter/glob.tscn" id="3_glob"]

[sub_resource type="CircleShape2D" id="C_hurt"]
radius = 18.0

[node name="Spitter" type="CharacterBody2D"]
collision_layer = 0
collision_mask = 0
script = ExtResource("1_sp")
glob_scene = ExtResource("3_glob")
max_hp = 3
knockback = 0.0
burst_color = Color(1, 0.42, 0.17, 1)

[node name="Model" type="Sprite2D" parent="."]
texture = ExtResource("2_tex")

[node name="Hurtbox" type="Area2D" parent="." groups=["enemy_hurtbox"]]

[node name="Shape" type="CollisionShape2D" parent="Hurtbox"]
position = Vector2(6, 2)
shape = SubResource("C_hurt")
''')

w("worlds/anger/vent.tscn", '''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://worlds/anger/vent.gd" id="1_v"]
[ext_resource type="Texture2D" path="res://art/anger/vent.svg" id="2_tex"]

[node name="Vent" type="Node2D"]
script = ExtResource("1_v")

[node name="Nozzle" type="Sprite2D" parent="."]
z_index = 1
position = Vector2(0, -2)
texture = ExtResource("2_tex")

[node name="Column" type="Area2D" parent="." groups=["damage"]]

[node name="Shape" type="CollisionShape2D" parent="Column"]
''')

w("worlds/common/slam_plate.tscn", '''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://worlds/common/slam_plate.gd" id="1_p"]

[sub_resource type="RectangleShape2D" id="R_p"]
size = Vector2(64, 30)

[node name="SlamPlate" type="Area2D"]
script = ExtResource("1_p")

[node name="Shape" type="CollisionShape2D" parent="."]
position = Vector2(0, -10)
shape = SubResource("R_p")

[node name="Base" type="Polygon2D" parent="."]
color = Color(0.16, 0.11, 0.1, 1)
polygon = PackedVector2Array(-34, 0, 34, 0, 30, -6, -30, -6)

[node name="Top" type="Polygon2D" parent="."]
color = Color(0.55, 0.4, 0.33, 1)
polygon = PackedVector2Array(-28, -6, 28, -6, 24, -12, -24, -12)
''')

w("worlds/common/gate.tscn", '''[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://worlds/common/gate.gd" id="1_g"]

[node name="Gate" type="StaticBody2D"]
script = ExtResource("1_g")
''')

w("worlds/anger/brittle_wall.tscn", '''[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://worlds/joy/breakable_block.gd" id="1_b"]
[ext_resource type="Texture2D" path="res://art/anger/brittle_block.svg" id="2_tex"]

[sub_resource type="RectangleShape2D" id="R_solid"]
size = Vector2(32, 176)

[sub_resource type="RectangleShape2D" id="R_hurt"]
size = Vector2(44, 180)

[node name="BrittleWall" type="StaticBody2D"]
z_index = 1
script = ExtResource("1_b")
breaks_on = PackedStringArray("slam", "strike_heavy")
shard_color = Color(1, 0.42, 0.17, 1)

[node name="Visual" type="Sprite2D" parent="."]
texture_repeat = 2
texture = ExtResource("2_tex")
region_enabled = true
region_rect = Rect2(0, 0, 32, 176)

[node name="Collider" type="CollisionShape2D" parent="."]
shape = SubResource("R_solid")

[node name="Hurtbox" type="Area2D" parent="." groups=["enemy_hurtbox"]]

[node name="Shape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("R_hurt")
''')

w("enemies/slag_king/slag_king.tscn", '''[gd_scene load_steps=8 format=3]

[ext_resource type="Script" path="res://enemies/slag_king/slag_king.gd" id="1_sk"]
[ext_resource type="Texture2D" path="res://art/enemies/slag_core.svg" id="2_core"]
[ext_resource type="Texture2D" path="res://art/enemies/slag_plate.svg" id="3_plate"]

[sub_resource type="RectangleShape2D" id="R_block"]
size = Vector2(200, 260)

[sub_resource type="CircleShape2D" id="C_core"]
radius = 48.0

[sub_resource type="CircleShape2D" id="C_plate"]
radius = 20.0

[node name="SlagKing" type="Node2D"]
script = ExtResource("1_sk")

[node name="Blocker" type="StaticBody2D" parent="."]

[node name="Shape" type="CollisionShape2D" parent="Blocker"]
position = Vector2(60, -70)
shape = SubResource("R_block")

[node name="Core" type="Sprite2D" parent="."]
texture = ExtResource("2_core")

[node name="CoreHurtbox" type="Area2D" parent="." groups=["enemy_hurtbox"]]
monitoring = false

[node name="Shape" type="CollisionShape2D" parent="CoreHurtbox"]
position = Vector2(-20, 0)
shape = SubResource("C_core")

[node name="Plates" type="Node2D" parent="."]

[node name="Plate1" type="Area2D" parent="Plates" groups=["enemy_hurtbox"]]
position = Vector2(-50, -34)

[node name="Sprite" type="Sprite2D" parent="Plates/Plate1"]
texture = ExtResource("3_plate")

[node name="Shape" type="CollisionShape2D" parent="Plates/Plate1"]
shape = SubResource("C_plate")

[node name="Plate2" type="Area2D" parent="Plates" groups=["enemy_hurtbox"]]
position = Vector2(-58, 4)
rotation = 0.6

[node name="Sprite" type="Sprite2D" parent="Plates/Plate2"]
texture = ExtResource("3_plate")

[node name="Shape" type="CollisionShape2D" parent="Plates/Plate2"]
shape = SubResource("C_plate")

[node name="Plate3" type="Area2D" parent="Plates" groups=["enemy_hurtbox"]]
position = Vector2(-46, 40)
rotation = -0.4

[node name="Sprite" type="Sprite2D" parent="Plates/Plate3"]
texture = ExtResource("3_plate")

[node name="Shape" type="CollisionShape2D" parent="Plates/Plate3"]
shape = SubResource("C_plate")
''')

def ellipse_pts(cx, cy, rx, ry, n=16):
    return ", ".join(f"{cx + rx*math.cos(2*math.pi*i/n):.1f}, {cy + ry*math.sin(2*math.pi*i/n):.1f}" for i in range(n))

w("enemies/furnace/furnace.tscn", f'''[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://enemies/furnace/furnace.gd" id="1_f"]
[ext_resource type="Texture2D" path="res://art/enemies/furnace.svg" id="2_tex"]
[ext_resource type="PackedScene" path="res://enemies/spitter/glob.tscn" id="3_glob"]

[sub_resource type="RectangleShape2D" id="R_block"]
size = Vector2(300, 420)

[sub_resource type="CircleShape2D" id="C_core"]
radius = 30.0

[node name="Furnace" type="Node2D"]
script = ExtResource("1_f")
glob_scene = ExtResource("3_glob")

[node name="Blocker" type="StaticBody2D" parent="."]
collision_layer = 9

[node name="Shape" type="CollisionShape2D" parent="Blocker"]
shape = SubResource("R_block")

[node name="Body" type="Sprite2D" parent="."]
texture = ExtResource("2_tex")

[node name="Gash" type="Polygon2D" parent="."]
position = Vector2(0, -40)
color = Color(1, 0.75, 0.4, 1)
polygon = PackedVector2Array({ellipse_pts(0, 0, 62, 12)})

[node name="Core" type="Node2D" parent="."]
position = Vector2(-168, 168)

[node name="Glow" type="Polygon2D" parent="Core"]
color = Color(1, 0.55, 0.2, 1)
polygon = PackedVector2Array({ellipse_pts(0, 0, 26, 30)})

[node name="Heart" type="Polygon2D" parent="Core"]
color = Color(1, 0.93, 0.75, 1)
polygon = PackedVector2Array({ellipse_pts(0, 0, 12, 15)})

[node name="Hurtbox" type="Area2D" parent="Core" groups=["enemy_hurtbox"]]
monitoring = false

[node name="Shape" type="CollisionShape2D" parent="Core/Hurtbox"]
shape = SubResource("C_core")
''')

# ------------------------------------------------------------------ room helper
def anger_room(name, path, w_, h_):
    r = Room(name, path, w_, h_, (0.2, 0.08, 0.07, 1))
    r.backdrop = "res://worlds/anger/anger_backdrop.tscn"
    r.platform_scene = "res://worlds/anger/platform_anger.tscn"
    r.fill_texture = "res://art/anger/tile_ground_fill.svg"
    r.lip_color = (1, 0.42, 0.17, 1)
    return r

def inst(r, name, scene, x, y, parent=".", props=""):
    i = r.need("PackedScene", scene)
    r.node(f'[node name="{name}" parent="{parent}" instance=ExtResource("{i}")]\nposition = {v(x, y)}\n{props}')

def lava(r, name, x, y, w_, h_=40):
    inst(r, name, "res://worlds/common/hazard.tscn", x, y, "Level", f"size = {v(w_, h_)}\n")

def ember(r, name, x, y): inst(r, name, "res://enemies/ember/ember.tscn", x, y, "Enemies")
def charger(r, name, x, y, props=""): inst(r, name, "res://enemies/charger/charger.tscn", x, y, "Enemies", props)
def spitter(r, name, x, y, facing): inst(r, name, "res://enemies/spitter/spitter.tscn", x, y, "Enemies", f"facing = {facing}\n")
def vent(r, name, x, floor_y, period=3.0, offset=0.0, height=140):
    inst(r, name, "res://worlds/anger/vent.tscn", x, floor_y, "Level", f"period = {period}\noffset = {offset}\nheight = {height}\n")

def write(r, player_pos, body, extra=None):
    def wrapped(rr):
        rr.folder("Enemies")
        body(rr)
    r.write([], player_pos, wrapped, extra)

# ------------------------------------------------------------------ A1 Kiln Gate
def a1(r):
    F = 560
    r.ground("Floor1", -32, F, 672, 120, parent="Level")
    r.ground("Floor2", 760, F, 872, 120, parent="Level")
    r.ground("PitBottom", 640, F + 46, 120, 74, parent="Level")
    lava(r, "Lava", 640, F + 6, 120)
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    # Cache behind brittle rock (needs Slam — come back after the Corridor).
    r.ground("CacheRoof", 40, F - 110, 120, 16, parent="Level")
    for i in range(3):
        inst(r, f"Brittle{i+1}", "res://worlds/anger/brittle_block.tscn", 176, F - 16 - 32 * i, "Breakables")
    r.pickup("med", "a1_med_1", 80, F - 22)
    for i, x in enumerate([420, 900, 1300]):
        r.pickup("frag", f"a1_frag_{i+1}", x, F - 20)
    for i, x in enumerate([980, 1060, 1140]):
        ember(r, f"Ember{i+1}", x, F - 12)
    r.transition("ToCorridor", 1580, F - 160, 40, 160, A + "room_a2_corridor.tscn", "from_west")
    r.entry("From_East", 1500, F - 20, face_left=True)
r = anger_room("RoomA1KilnGate", "worlds/anger/room_a1_kiln_gate.tscn", 1600, 648)
write(r, (300, 540), a1)

# ------------------------------------------------------------------ A2 Corridor (the Charger)
def a2(r):
    F = 560
    r.ground("Floor", -32, F, 1464, 120, parent="Level")
    r.ground("Ceiling", -32, -200, 1464, 580, parent="Level")          # corridor ~180px tall
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    inst(r, "Gate", "res://worlds/common/gate.tscn", 1200, 380, "Level", "size = Vector2(32, 180)\n")
    inst(r, "BrittleWall", "res://worlds/anger/brittle_wall.tscn", 1316, 472, "Breakables")
    charger(r, "Charger", 1050, F - 22, 'teacher = true\n')
    r.pickup("frag", "a2_frag_1", 1380, F - 20)
    r.transition("ToKiln", 0, F - 160, 20, 160, A + "room_a1_kiln_gate.tscn", "from_east")
    r.transition("ToVents", 1380, F - 160, 40, 160, A + "room_a3_vents.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 1250, F - 20, face_left=True)
r = anger_room("RoomA2Corridor", "worlds/anger/room_a2_corridor.tscn", 1400, 648)
write(r, (100, 540), a2)
# wire the gate to the Charger
s = open(ROOT + "worlds/anger/room_a2_corridor.tscn").read()
s = s.replace('teacher = true\n', 'teacher = true\ngate = NodePath("../../Level/Gate")\n')
s = s.replace('[node name="Charger" parent="Enemies"', '[node name="Charger" parent="Enemies" node_paths=PackedStringArray("gate")')
open(ROOT + "worlds/anger/room_a2_corridor.tscn", "w").write(s)

# ------------------------------------------------------------------ A3 Vents (tall climb)
def a3(r):
    F = 1240
    W_ = 1152
    r.ground("Floor", -32, F, W_ + 64, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 1600, parent="Level")
    r.ground("WallRight", W_, -200, 32, 1600, parent="Level")
    plats = [("L1", 520, 1150, 180), ("L2", 700, 1060, 180), ("L4", 600, 880, 200),
             ("L5", 300, 790, 220), ("L7", 300, 610, 180), ("L8", 560, 520, 200), ("L9", 820, 430, 180)]
    for n, x, top, w_ in plats:
        r.platform(n, x, top, w_, 12, parent="Level")
    r.platform("L3", 900, 970, 252, 12, parent="Level")
    r.ground("L6", 0, 700, 260, 24, parent="Level")
    r.ground("L10", 1040, 340, 112, 24, parent="Level")
    vent(r, "Vent1", 860, 1060, 2.6, 0.0, 120)
    vent(r, "Vent2", 410, 790, 2.8, 1.3, 120)
    vent(r, "Vent3", 660, 520, 2.4, 0.6, 120)
    spitter(r, "Spitter1", 1130, 880, -1.0)
    spitter(r, "Spitter2", 22, 340, 1.0)
    # Slam plate on L6 opens the gate between L7 and L8.
    inst(r, "Gate", "res://worlds/common/gate.tscn", 500, 450, "Level", "size = Vector2(32, 160)\n")
    pid = r.need("PackedScene", "res://worlds/common/slam_plate.tscn")
    r.node(f'[node name="Plate" parent="Level" node_paths=PackedStringArray("targets") instance=ExtResource("{pid}")]\n'
           f'position = Vector2(140, 700)\ntargets = [NodePath("../Gate")]\nflag = "a3_plate_1"\n')
    r.still_point("StillPoint", 300, F, 'color = Color(1, 0.6, 0.35, 1)\n')
    r.entry("From_Still_Point", 400, F - 20)
    for i, (x, y) in enumerate([(610, 1130), (860, 1040), (690, 860), (400, 770), (380, 590), (900, 410)]):
        r.pickup("frag", f"a3_frag_{i+1}", x, y)
    r.pickup("heal", "a3_heal_1", 1100, 950)
    r.transition("ToCorridor", 0, F - 160, 20, 160, A + "room_a2_corridor.tscn", "from_east")
    r.transition("ToDoorway", 1132, 200, 40, 140, A + "room_a4_doorway.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 1090, 320, face_left=True)
r = anger_room("RoomA3Vents", "worlds/anger/room_a3_vents.tscn", 1152, 1296)
write(r, (100, 1220), a3)

# ------------------------------------------------------------------ A4 Doorway (the Slag-king)
def a4(r):
    F = 560
    r.ground("Floor", -32, F, 1564, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("Lintel", 1220, -200, 312, 520, parent="Level")             # the doorway's top
    for i, (x, off) in enumerate([(420, 0.0), (680, 1.0), (940, 2.0)]):
        vent(r, f"Vent{i+1}", x, F, 3.0, off, 150)
    sk = r.need("PackedScene", "res://enemies/slag_king/slag_king.tscn")
    r.node(f'[node name="SlagKing" parent="." instance=ExtResource("{sk}")]\nposition = Vector2(1290, 500)\nwave_floor_y = {F}\n')
    r.pickup("bigheal", "a4_bigheal_1", 200, F - 14)
    r.transition("ToVents", 0, F - 160, 20, 160, A + "room_a3_vents.tscn", "from_east")
    r.transition("ToAshRun", 1480, F - 160, 40, 160, A + "room_a5_ash_run.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 1420, F - 20, face_left=True)
r = anger_room("RoomA4Doorway", "worlds/anger/room_a4_doorway.tscn", 1500, 648)
write(r, (100, 540), a4)

# ------------------------------------------------------------------ A5 Ash Run
def a5(r):
    F = 700
    r.ground("Start", -32, F, 632, 160, parent="Level")
    r.ground("PitFloor1", 600, F + 50, 260, 110, parent="Level")
    lava(r, "LavaPit1", 600, F + 10, 260)                                # dash-jump to cross
    r.ground("Mid", 860, F, 640, 160, parent="Level")
    r.ground("PitFloor2", 1500, F + 50, 140, 110, parent="Level")
    lava(r, "LavaPit2", 1500, F + 10, 140)
    r.ground("Far", 1640, F, 1592, 160, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 1100, parent="Level")
    r.ground("WallRight", 3200, -200, 32, 760, parent="Level")
    # Optional: Magma walk on a pillar — charged jump (Down + A) + mantle.
    r.ground("GlyphPillar", 1800, F - 240, 60, 240, parent="Level")
    r.glyph("MagmaWalk", "magma_walk", 1830, F - 266)
    lava(r, "LavaPool3", 2200, F - 10, 90, 12)
    lava(r, "LavaPool4", 2600, F - 10, 90, 12)
    charger(r, "Charger1", 1300, F - 22)
    charger(r, "Charger2", 2900, F - 22)
    for i, x in enumerate([1000, 1080, 1160, 2400]):
        ember(r, f"Ember{i+1}", x, F - 12)
    r.ground("SpitPillar", 2440, F - 120, 40, 120, parent="Level")
    spitter(r, "Spitter1", 2462, F - 140, -1.0)
    for i, x in enumerate([300, 1100, 1700, 2100, 2750, 3050]):
        r.pickup("frag", f"a5_frag_{i+1}", x, F - 20)
    r.pickup("med", "a5_med_1", 750, F - 120)                           # over the pit, mid dash-jump
    r.transition("ToDoorway", 0, F - 160, 20, 160, A + "room_a4_doorway.tscn", "from_east")
    r.transition("ToApproach", 3180, F - 160, 40, 160, A + "room_a6_approach.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 3120, F - 20, face_left=True)
    r.killzone(-100, 900, 3400, 60)
r = anger_room("RoomA5AshRun", "worlds/anger/room_a5_ash_run.tscn", 3200, 800)
write(r, (100, 680), a5)

# ------------------------------------------------------------------ A6 Approach
def a6(r):
    F = 560
    r.ground("Floor", -32, F, 1464, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("WallRight", 1400, -200, 32, 900, parent="Level")
    r.poly("CeilingSlope", [(0, 0), (1400, 0), (1400, 360), (900, 300), (400, 230), (0, 200)], (0.12, 0.06, 0.06, 1), parent="Level")
    r.poly("Door", [(1330, F), (1330, 400), (1365, 380), (1400, 400), (1400, F)], (0.42, 0.29, 0.26, 1), parent="Level")
    r.poly("DoorGlow", [(1310, F), (1310, 380), (1365, 350), (1420, 380), (1420, F)], (1, 0.42, 0.17, 0.35), parent="Level", z=-1)
    r.pickup("bigheal", "a6_bigheal_1", 700, F - 14)
    r.transition("ToAshRun", 0, F - 160, 20, 160, A + "room_a5_ash_run.tscn", "from_east")
    r.transition("ToFurnace", 1340, F - 160, 60, 160, A + "arena_furnace.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
r = anger_room("RoomA6Approach", "worlds/anger/room_a6_approach.tscn", 1400, 648)
write(r, (100, 540), a6)

# ------------------------------------------------------------------ Arena: the Furnace
def arena(r):
    F = 600
    BOSS = 1 | 8
    r.ground("Floor", -32, F, 1664, 120, layers=BOSS, parent="Level")
    r.ground("WallLeft", -64, -400, 64, 1100, layers=BOSS, parent="Level")
    r.ground("WallRight", 1600, -400, 64, 1100, layers=BOSS, parent="Level")
    r.entry("From_West", 80, F - 20)
    r.killzone(-100, 760, 1800, 60)
r = anger_room("ArenaFurnace", "worlds/anger/arena_furnace.tscn", 1600, 648)
fur = r.need("PackedScene", "res://enemies/furnace/furnace.tscn")
still = r.need("PackedScene", "res://worlds/still_point.tscn")
rs = r.need("Script", "res://enemies/joy_boss/reward_sequence.gd")
door = r.need("Script", "res://worlds/arena_door.gd")
trig = r.need("Script", "res://worlds/boss_entry_trigger.gd")
door_shape = r.sub_rect(24, 160)
trig_shape = r.sub_rect(40, 300)
tail = [
    f'[node name="Furnace" parent="." instance=ExtResource("{fur}")]\nposition = Vector2(1460, 390)\nfloor_y = 600.0\n',
    f'[node name="StillPoint" parent="." instance=ExtResource("{still}")]\nposition = Vector2(640, 600)\n'
    'mode = 1\nstart_hidden = true\nnext_scene = "res://worlds/fear/room_f1_threshold.tscn"\ncolor = Color(1, 0.6, 0.35, 1)\n',
    f'[node name="Door" type="StaticBody2D" parent="."]\nposition = Vector2(12, 520)\nscript = ExtResource("{door}")\n',
    '[node name="Visual" type="Polygon2D" parent="Door"]\ncolor = Color(0.42, 0.29, 0.26, 1)\n'
    'polygon = PackedVector2Array(-12, -80, 12, -80, 12, 80, -12, 80)\n',
    f'[node name="Shape" type="CollisionShape2D" parent="Door"]\nshape = SubResource("{door_shape}")\n',
    f'[node name="EntryTrigger" type="Area2D" parent="." node_paths=PackedStringArray("boss", "door")]\n'
    f'position = Vector2(220, 450)\nscript = ExtResource("{trig}")\nboss = NodePath("../Furnace")\ndoor = NodePath("../Door")\n',
    f'[node name="Shape" type="CollisionShape2D" parent="EntryTrigger"]\nshape = SubResource("{trig_shape}")\n',
    f'[node name="RewardSequence" type="Node" parent="." node_paths=PackedStringArray("boss", "player", "still_point", "post_boss_music")]\n'
    f'script = ExtResource("{rs}")\nreward_ability = "strike"\nreveal_component = "Arms"\nboss = NodePath("../Furnace")\nplayer = NodePath("../Player")\n'
    f'still_point = NodePath("../StillPoint")\npost_boss_music = NodePath("../PostBossMusic")\n',
    '[node name="PostBossMusic" type="AudioStreamPlayer" parent="."]\n',
]
def arena_body(rr):
    rr.folder("Enemies")
    arena(rr)
r.write([], (80, 580), arena_body, tail)
print("anger ok")
