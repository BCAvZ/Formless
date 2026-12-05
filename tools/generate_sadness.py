"""Generates World 03 — Sadness: entity scenes + rooms + arena.
Run from the repo root: python3 tools/generate_sadness.py"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from roomlib import *

S = "res://worlds/sadness/"
def w(path, text): open(ROOT + path, "w").write(text)

w("worlds/sadness/platform_sadness.tscn", '''[gd_scene load_steps=5 format=3]

[ext_resource type="PackedScene" path="res://worlds/common/platform.tscn" id="1_base"]
[ext_resource type="Texture2D" path="res://art/sadness/tile_ground_top.svg" id="2_top"]
[ext_resource type="Texture2D" path="res://art/sadness/tile_ground_fill.svg" id="3_fill"]
[ext_resource type="Texture2D" path="res://art/sadness/plank.svg" id="4_plank"]

[node name="Platform" instance=ExtResource("1_base")]
top_texture = ExtResource("2_top")
fill_texture = ExtResource("3_fill")
plank_texture = ExtResource("4_plank")
color = Color(0.24, 0.29, 0.36, 1)
lip_color = Color(0.79, 0.85, 0.92, 1)
''')
w("worlds/sadness/sadness_backdrop.tscn", '''[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://worlds/common/backdrop.gd" id="1_bd"]
[ext_resource type="Texture2D" path="res://art/sadness/bg_sky.svg" id="2_sky"]
[ext_resource type="Texture2D" path="res://art/sadness/bg_far.svg" id="3_far"]
[ext_resource type="Texture2D" path="res://art/sadness/bg_near.svg" id="4_near"]
[ext_resource type="Texture2D" path="res://art/sadness/bg_rain.svg" id="5_rain"]

[node name="SadnessBackdrop" type="CanvasLayer"]
layer = -10
script = ExtResource("1_bd")
speeds = PackedFloat32Array(0, 0.1, 0.25, 0.7)

[node name="Sky" type="Sprite2D" parent="."]
texture = ExtResource("2_sky")
centered = false

[node name="Far" type="Sprite2D" parent="."]
texture = ExtResource("3_far")
centered = false

[node name="Near" type="Sprite2D" parent="."]
texture = ExtResource("4_near")
centered = false

[node name="Rain" type="Sprite2D" parent="."]
texture = ExtResource("5_rain")
centered = false
''')
w("enemies/weeper/weeper.tscn", '''[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://enemies/weeper/weeper.gd" id="1_w"]
[ext_resource type="Texture2D" path="res://art/enemies/weeper.svg" id="2_tex"]

[sub_resource type="CircleShape2D" id="C_w"]
radius = 18.0

[node name="Weeper" type="CharacterBody2D"]
collision_layer = 0
collision_mask = 0
script = ExtResource("1_w")
max_hp = 2
burst_color = Color(0.5, 0.62, 0.78, 1)

[node name="Model" type="Sprite2D" parent="."]
texture = ExtResource("2_tex")

[node name="Hurtbox" type="Area2D" parent="." groups=["enemy_hurtbox"]]

[node name="Shape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("C_w")

[node name="ContactArea" type="Area2D" parent="." groups=["damage"]]

[node name="Shape" type="CollisionShape2D" parent="ContactArea"]
shape = SubResource("C_w")
''')
w("enemies/mirror/mirror.tscn", '''[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://enemies/mirror/mirror.gd" id="1_m"]
[ext_resource type="Texture2D" path="res://art/player/echo.svg" id="2_tex"]

[sub_resource type="CircleShape2D" id="C_m"]
radius = 19.0

[node name="Mirror" type="Node2D"]
script = ExtResource("1_m")

[node name="Model" type="Sprite2D" parent="."]
modulate = Color(0.92, 0.95, 1, 1)
texture = ExtResource("2_tex")

[node name="Hurtbox" type="Area2D" parent="." groups=["enemy_hurtbox"]]

[node name="Shape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("C_m")

[node name="Contact" type="Area2D" parent="." groups=["damage", "spares_echoes"]]

[node name="Shape" type="CollisionShape2D" parent="Contact"]
shape = SubResource("C_m")
''')
w("worlds/sadness/procession_figure.tscn", '''[gd_scene load_steps=3 format=3]

[ext_resource type="Texture2D" path="res://art/enemies/procession_figure.svg" id="1_tex"]

[sub_resource type="RectangleShape2D" id="R_f"]
size = Vector2(24, 118)

[node name="Figure" type="Node2D"]

[node name="Sprite" type="Sprite2D" parent="."]
position = Vector2(0, -64)
texture = ExtResource("1_tex")

[node name="Contact" type="Area2D" parent="." groups=["damage"]]

[node name="Shape" type="CollisionShape2D" parent="Contact"]
position = Vector2(0, -60)
shape = SubResource("R_f")
''')
w("enemies/drowning_one/drowning_one.tscn", '''[gd_scene load_steps=7 format=3]

[ext_resource type="Script" path="res://enemies/drowning_one/drowning_one.gd" id="1_d"]
[ext_resource type="Texture2D" path="res://art/enemies/drowning_one.svg" id="2_body"]
[ext_resource type="Texture2D" path="res://art/enemies/drowning_hand.svg" id="3_hand"]

[sub_resource type="CircleShape2D" id="C_hand"]
radius = 44.0

[sub_resource type="RectangleShape2D" id="R_tide"]
size = Vector2(1300, 260)

[sub_resource type="RectangleShape2D" id="R_hands"]
size = Vector2(80, 200)

[node name="DrowningOne" type="Node2D"]
script = ExtResource("1_d")

[node name="Silhouette" type="Sprite2D" parent="."]
z_index = -5
position = Vector2(0, 120)
texture = ExtResource("2_body")

[node name="Hand" type="Node2D" parent="."]
position = Vector2(-150, 120)

[node name="Sprite" type="Sprite2D" parent="Hand"]
texture = ExtResource("3_hand")

[node name="Hurtbox" type="Area2D" parent="Hand" groups=["enemy_hurtbox"]]
monitoring = false

[node name="Shape" type="CollisionShape2D" parent="Hand/Hurtbox"]
shape = SubResource("C_hand")

[node name="Tide" type="Area2D" parent="."]
position = Vector2(-650, -130)

[node name="Shape" type="CollisionShape2D" parent="Tide"]
shape = SubResource("R_tide")

[node name="Ripple" type="ColorRect" parent="Tide"]
offset_left = -650.0
offset_top = 90.0
offset_right = 650.0
offset_bottom = 130.0
color = Color(0.7, 0.82, 1, 0.3)

[node name="TideHands" type="Area2D" parent="." groups=["damage"]]
position = Vector2(-20, -100)

[node name="Shape" type="CollisionShape2D" parent="TideHands"]
shape = SubResource("R_hands")
''')

def sad_room(name, path, w_, h_):
    r = Room(name, path, w_, h_, (0.17, 0.21, 0.27, 1))
    r.backdrop = "res://worlds/sadness/sadness_backdrop.tscn"
    r.platform_scene = "res://worlds/sadness/platform_sadness.tscn"
    r.fill_texture = "res://art/sadness/tile_ground_fill.svg"
    r.lip_color = (0.79, 0.85, 0.92, 1)
    return r

def inst(r, name, scene, x, y, parent=".", props=""):
    i = r.need("PackedScene", scene)
    r.node(f'[node name="{name}" parent="{parent}" instance=ExtResource("{i}")]\nposition = {v(x, y)}\n{props}')

def current(r, name, x, y, w_, h_, push):
    inst(r, name, "res://worlds/common/current.tscn", x, y, "Level", f"size = {v(w_, h_)}\npush = {v(*push)}\n")

def weeper(r, name, x, y): inst(r, name, "res://enemies/weeper/weeper.tscn", x, y, "Enemies")

def write(r, player_pos, body, extra=None):
    def wrapped(rr):
        rr.folder("Enemies")
        body(rr)
    r.write([], player_pos, wrapped, extra)

# ------------------------------------------------------------------ S1 The Shore
def s1(r):
    F = 560
    r.ground("Floor", -32, F, 2064, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    current(r, "Headwind", 600, 300, 800, 260, (-110, 0))
    r.ground("Cliff", 1620, F - 140, 412, 140, parent="Level")          # charged jump or mantle
    weeper(r, "Weeper1", 900, 470)
    weeper(r, "Weeper2", 1450, 460)
    for i, x in enumerate([300, 700, 1100, 1300]):
        r.pickup("frag", f"s1_frag_{i+1}", x, F - 20)
    r.pickup("med", "s1_med_1", 1900, F - 160)
    r.transition("ToChamber", 1980, F - 300, 40, 160, S + "room_s2_chamber.tscn", "from_west")
    r.entry("From_East", 1920, F - 160, face_left=True)
r = sad_room("RoomS1Shore", "worlds/sadness/room_s1_shore.tscn", 2000, 648)
write(r, (120, 540), s1)

# ------------------------------------------------------------------ S2 The Flooded Chamber (Mirror)
def s2(r):
    F = 560
    r.ground("Floor", -32, F, 1664, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("Ceiling", -32, -200, 1664, 420, parent="Level")
    inst(r, "Gate", "res://worlds/common/gate.tscn", 1450, 220, "Level", "size = Vector2(32, 340)\ncolor = Color(0.24, 0.29, 0.36, 1)\n")
    mid = r.need("PackedScene", "res://enemies/mirror/mirror.tscn")
    r.node(f'[node name="Mirror" parent="Enemies" node_paths=PackedStringArray("gate") instance=ExtResource("{mid}")]\n'
           f'position = Vector2(100, 540)\ngate = NodePath("../../Level/Gate")\n')
    r.poly("Water", [(0, 520), (1600, 520), (1600, 560), (0, 560)], (0.5, 0.65, 0.85, 0.25), parent="Level", z=3)
    r.pickup("heal", "s2_heal_1", 1520, F - 22)
    r.transition("ToShore", 0, F - 160, 20, 160, S + "room_s1_shore.tscn", "from_east")
    r.transition("ToScales", 1580, F - 160, 40, 160, S + "room_s3_scales.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 1530, F - 20, face_left=True)
r = sad_room("RoomS2Chamber", "worlds/sadness/room_s2_chamber.tscn", 1600, 648)
write(r, (100, 540), s2)

# ------------------------------------------------------------------ S3 The Scales (plates, current gap, still point, Party entrance)
def s3(r):
    F = 916
    r.ground("Floor", -32, F, 1664, 120, parent="Level")
    r.ground("WallLeft", -32, -400, 32, 1500, parent="Level")
    r.ground("WallRight", 1568, -400, 32, 1500, parent="Level")
    # Lower level: blob on one plate, echo on the other → the gate to the climb.
    plate = r.need("PackedScene", "res://worlds/common/weight_plate.tscn")
    for n, x in [("PlateA", 480), ("PlateB", 800)]:
        r.node(f'[node name="{n}" parent="Level" instance=ExtResource("{plate}")]\nposition = Vector2({x}, {F})\n')
    inst(r, "Gate", "res://worlds/common/gate.tscn", 1200, F - 180, "Level", "size = Vector2(32, 180)\ncolor = Color(0.24, 0.29, 0.36, 1)\n")
    pg = r.need("Script", "res://worlds/common/plate_gate.gd")
    r.node(f'[node name="PlateGate" type="Node" parent="Level" node_paths=PackedStringArray("plates", "gate")]\nscript = ExtResource("{pg}")\n'
           'plates = [NodePath("../PlateA"), NodePath("../PlateB")]\ngate = NodePath("../Gate")\nflag = "s3_gate_1"\n')
    r.still_point("StillPoint", 200, F, 'color = Color(0.75, 0.85, 1, 1)\n')
    r.entry("From_Still_Point", 300, F - 20)
    # The climb (right side) up to the upper floor.
    for n, x, top, w_ in [("P1", 1460, 826, 108), ("P2", 1300, 736, 120), ("P3", 1460, 646, 108), ("P4", 1440, 560, 128)]:
        r.platform(n, x, top, w_, 12, parent="Level")
    # Upper floor, split by a gap the current blows back across.
    r.ground("UpperRight", 900, 560, 540, 24, parent="Level")
    r.ground("UpperLeft", 0, 560, 700, 24, parent="Level")
    current(r, "Gust", 640, 300, 320, 280, (-150, 0))
    # Party entrance: a shelf above the exit, behind a second plate puzzle.
    r.platform("Shelf", 0, 470, 240, 12, parent="Level")
    for n, x in [("PlateC", 320), ("PlateD", 600)]:
        r.node(f'[node name="{n}" parent="Level" instance=ExtResource("{plate}")]\nposition = Vector2({x}, 560)\n')
    inst(r, "PartyGate", "res://worlds/common/gate.tscn", 200, 380, "Level", "size = Vector2(32, 90)\ncolor = Color(0.95, 0.7, 0.3, 1)\n")
    r.node(f'[node name="PartyPlates" type="Node" parent="Level" node_paths=PackedStringArray("plates", "gate")]\nscript = ExtResource("{pg}")\n'
           'plates = [NodePath("../PlateC"), NodePath("../PlateD")]\ngate = NodePath("../PartyGate")\nflag = "s3_party_gate"\n')
    for i, (x, y) in enumerate([(600, 896), (1100, 896), (1500, 806), (1000, 540), (400, 540)]):
        r.pickup("frag", f"s3_frag_{i+1}", x, y)
    r.transition("ToChamber", 0, F - 160, 20, 160, S + "room_s2_chamber.tscn", "from_east")
    r.transition("ToProcession", 0, 480, 20, 80, S + "room_s4_procession.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 100, 540)
    r.entry("From_Party", 110, 450)

def party_entrance(r):
    ce = r.need("Script", "res://worlds/joy/cave_entrance.gd")
    rt = r.need("Script", "res://worlds/common/room_transition.gd")
    sid = r.sub_rect(24, 70); wall = r.sub_rect(32, 80)
    return [
        f'[node name="PartyEntrance" type="Node2D" parent="."]\nposition = Vector2(0, 390)\nscript = ExtResource("{ce}")\nsealed_flag = "party_sealed"\n',
        '[node name="Mouth" type="Polygon2D" parent="PartyEntrance"]\ncolor = Color(1, 0.8, 0.45, 0.8)\n'
        'polygon = PackedVector2Array(0, 80, 0, 4, 16, 0, 30, 8, 30, 80)\n',
        f'[node name="Transition" type="Area2D" parent="PartyEntrance"]\nposition = Vector2(12, 40)\n'
        f'script = ExtResource("{rt}")\ntarget_scene = "{S}room_s3p_party.tscn"\ntarget_entry = "from_west"\n',
        f'[node name="Shape" type="CollisionShape2D" parent="PartyEntrance/Transition"]\nshape = SubResource("{sid}")\n',
        '[node name="Seal" type="StaticBody2D" parent="PartyEntrance"]\nvisible = false\ncollision_layer = 0\n',
        '[node name="Visual" type="Polygon2D" parent="PartyEntrance/Seal"]\ncolor = Color(0.24, 0.29, 0.36, 1)\n'
        'polygon = PackedVector2Array(0, 0, 32, 0, 32, 80, 0, 80)\n',
        f'[node name="Shape" type="CollisionShape2D" parent="PartyEntrance/Seal"]\nposition = Vector2(16, 40)\nshape = SubResource("{wall}")\n',
    ]
r = sad_room("RoomS3Scales", "worlds/sadness/room_s3_scales.tscn", 1600, 972)
write(r, (100, 896), s3, party_entrance(r))

# ------------------------------------------------------------------ S3P The Party (Joy in Sadness, hidden)
def s3p(r):
    F = 560
    r.ground("Floor", -32, F, 1216, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("WallRight", 1152, -200, 32, 900, parent="Level")
    r.entry("From_West", 80, F - 20)
r = Room("RoomS3PParty", "worlds/sadness/room_s3p_party.tscn", 1152, 648, (1, 0.9, 0.7, 1))   # Joy look, on purpose
enc = r.need("Script", "res://worlds/sadness/party_encounter.gd")
tex = r.need("Texture2D", "res://art/enemies/leftover.svg")
trig = r.sub_rect(40, 300); appr = r.sub_rect(240, 300); leave = r.sub_rect(160, 300)
tail = [
    f'[node name="Leftover" type="Sprite2D" parent="."]\nposition = Vector2(760, 440)\ntexture = ExtResource("{tex}")\n',
    '[node name="Triggers" type="Node2D" parent="."]\n',
    f'[node name="Trigger" type="Area2D" parent="Triggers"]\nposition = Vector2(320, 410)\n',
    f'[node name="Shape" type="CollisionShape2D" parent="Triggers/Trigger"]\nshape = SubResource("{trig}")\n',
    f'[node name="Approach" type="Area2D" parent="Triggers"]\nposition = Vector2(760, 410)\n',
    f'[node name="Shape" type="CollisionShape2D" parent="Triggers/Approach"]\nshape = SubResource("{appr}")\n',
    f'[node name="Leave" type="Area2D" parent="Triggers"]\nposition = Vector2(80, 410)\n',
    f'[node name="Shape" type="CollisionShape2D" parent="Triggers/Leave"]\nshape = SubResource("{leave}")\n',
    '[node name="Glow" type="CanvasModulate" parent="."]\n',
    f'[node name="PartyEncounter" type="Node" parent="." node_paths=PackedStringArray("leftover", "trigger", "approach_zone", "leave_zone", "glow")]\n'
    f'script = ExtResource("{enc}")\nleftover = NodePath("../Leftover")\ntrigger = NodePath("../Triggers/Trigger")\n'
    'approach_zone = NodePath("../Triggers/Approach")\nleave_zone = NodePath("../Triggers/Leave")\nglow = NodePath("../Glow")\n',
]
r.write([], (80, 540), s3p, tail)

# ------------------------------------------------------------------ S4 The Procession
def s4(r):
    F = 560
    r.ground("Floor", -32, F, 2464, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("WallRight", 2400, -200, 32, 900, parent="Level")
    r.ground("Ceiling", -32, -200, 2464, 480, parent="Level")
    r.pickup("bigheal", "s4_bigheal_1", 160, F - 14)
    r.transition("ToScales", 0, F - 160, 20, 160, S + "room_s3_scales.tscn", "from_east")
    r.transition("ToDescent", 2380, F - 160, 20, 160, S + "room_s5_descent.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 2330, F - 20, face_left=True)
r = sad_room("RoomS4Procession", "worlds/sadness/room_s4_procession.tscn", 2400, 648)
pr = r.need("Script", "res://worlds/sadness/procession.gd")
fig = r.need("PackedScene", "res://worlds/sadness/procession_figure.tscn")
write(r, (100, 540), s4, [f'[node name="Procession" type="Node2D" parent="."]\nscript = ExtResource("{pr}")\n'
                          f'figure_scene = ExtResource("{fig}")\nspawn_x = 2250.0\ndespawn_x = 60.0\nfloor_y = 560.0\n'])

# ------------------------------------------------------------------ S5 The Descent
def s5(r):
    F = 1240
    r.ground("Floor", -32, F, 1216, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 1600, parent="Level")
    r.ground("WallRight", 1152, -200, 32, 1300, parent="Level")
    r.ground("L0", 0, 320, 300, 24, parent="Level")
    for n, x, top, w_ in [("L1", 380, 460, 180), ("L2", 620, 600, 200), ("L3", 300, 760, 200),
                          ("L4", 600, 900, 260), ("L5", 200, 1050, 220)]:
        r.platform(n, x, top, w_, 12, parent="Level")
    current(r, "Undertow", 300, 380, 700, 260, (90, 0))
    weeper(r, "Weeper1", 700, 520)
    weeper(r, "Weeper2", 420, 880)
    for i, (x, y) in enumerate([(470, 440), (720, 580), (400, 740), (730, 880), (310, 1030)]):
        r.pickup("frag", f"s5_frag_{i+1}", x, y)
    r.pickup("heal", "s5_heal_1", 1000, F - 22)
    r.transition("ToProcession", 0, 160, 20, 160, S + "room_s4_procession.tscn", "from_east")
    r.transition("ToDrowning", 1132, F - 160, 40, 160, S + "arena_drowning.tscn", "from_west")
    r.entry("From_West", 100, 300)
    r.entry("From_East", 1080, F - 20, face_left=True)
r = sad_room("RoomS5Descent", "worlds/sadness/room_s5_descent.tscn", 1152, 1296)
write(r, (100, 300), s5)

# ------------------------------------------------------------------ Arena: the Drowning One
def arena(r):
    F = 600
    BOSS = 1 | 8
    r.ground("Floor", -32, F, 1664, 120, layers=BOSS, parent="Level")
    r.ground("WallLeft", -64, -400, 64, 1100, layers=BOSS, parent="Level")
    r.ground("WallRight", 1320, -400, 64, 1100, layers=BOSS, parent="Level")
    r.entry("From_West", 80, F - 20)
r = sad_room("ArenaDrowning", "worlds/sadness/arena_drowning.tscn", 1400, 648)
dr = r.need("PackedScene", "res://enemies/drowning_one/drowning_one.tscn")
still = r.need("PackedScene", "res://worlds/still_point.tscn")
rs = r.need("Script", "res://enemies/joy_boss/reward_sequence.gd")
door = r.need("Script", "res://worlds/arena_door.gd")
trig = r.need("Script", "res://worlds/boss_entry_trigger.gd")
door_shape = r.sub_rect(24, 160); trig_shape = r.sub_rect(40, 300)
tail = [
    '[node name="Water" type="ColorRect" parent="."]\nz_index = 4\noffset_top = 140.0\noffset_right = 1400.0\noffset_bottom = 648.0\nmouse_filter = 2\ncolor = Color(0.35, 0.55, 0.8, 0.22)\n',
    f'[node name="DrowningOne" parent="." node_paths=PackedStringArray("water") instance=ExtResource("{dr}")]\nposition = Vector2(1300, 600)\n'
    'arena_left = 40.0\narena_right = 1290.0\nfloor_y = 600.0\nwater = NodePath("../Water")\n',
    f'[node name="StillPoint" parent="." instance=ExtResource("{still}")]\nposition = Vector2(640, 600)\n'
    'mode = 1\nstart_hidden = true\nnext_scene = "res://worlds/fear/room_f1_threshold.tscn"\ncolor = Color(0.75, 0.85, 1, 1)\n',
    f'[node name="Door" type="StaticBody2D" parent="."]\nposition = Vector2(12, 520)\nscript = ExtResource("{door}")\n',
    '[node name="Visual" type="Polygon2D" parent="Door"]\ncolor = Color(0.24, 0.29, 0.36, 1)\npolygon = PackedVector2Array(-12, -80, 12, -80, 12, 80, -12, 80)\n',
    f'[node name="Shape" type="CollisionShape2D" parent="Door"]\nshape = SubResource("{door_shape}")\n',
    f'[node name="EntryTrigger" type="Area2D" parent="." node_paths=PackedStringArray("boss", "door")]\n'
    f'position = Vector2(220, 450)\nscript = ExtResource("{trig}")\nboss = NodePath("../DrowningOne")\ndoor = NodePath("../Door")\n',
    f'[node name="Shape" type="CollisionShape2D" parent="EntryTrigger"]\nshape = SubResource("{trig_shape}")\n',
    f'[node name="RewardSequence" type="Node" parent="." node_paths=PackedStringArray("boss", "player", "still_point", "post_boss_music")]\n'
    f'script = ExtResource("{rs}")\nreward_ability = "remember"\nreveal_component = "Head"\nboss = NodePath("../DrowningOne")\nplayer = NodePath("../Player")\n'
    'still_point = NodePath("../StillPoint")\npost_boss_music = NodePath("../PostBossMusic")\n',
    '[node name="PostBossMusic" type="AudioStreamPlayer" parent="."]\n',
]
def arena_body(rr):
    rr.folder("Enemies")
    arena(rr)
r.write([], (80, 580), arena_body, tail)
print("sadness ok")
