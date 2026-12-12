"""Generates World 04 — Fear: shared scenes + rooms + the Unspoken's arena +
the ending. Run from the repo root: python3 tools/generate_fear.py
(Art first: python3 tools/generate_fear_art.py)"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from roomlib import *

F_ = "res://worlds/fear/"
def w(path, text): open(ROOT + path, "w").write(text)

w("worlds/fear/platform_fear.tscn", '''[gd_scene load_steps=5 format=3]

[ext_resource type="PackedScene" path="res://worlds/common/platform.tscn" id="1_base"]
[ext_resource type="Texture2D" path="res://art/fear/tile_ground_top.svg" id="2_top"]
[ext_resource type="Texture2D" path="res://art/fear/tile_ground_fill.svg" id="3_fill"]
[ext_resource type="Texture2D" path="res://art/fear/plank.svg" id="4_plank"]

[node name="Platform" instance=ExtResource("1_base")]
top_texture = ExtResource("2_top")
fill_texture = ExtResource("3_fill")
plank_texture = ExtResource("4_plank")
color = Color(0.17, 0.13, 0.25, 1)
lip_color = Color(0.66, 0.57, 0.87, 1)
''')
w("worlds/fear/fear_backdrop.tscn", '''[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://worlds/common/backdrop.gd" id="1_bd"]
[ext_resource type="Texture2D" path="res://art/fear/bg_sky.svg" id="2_sky"]
[ext_resource type="Texture2D" path="res://art/fear/bg_far.svg" id="3_far"]
[ext_resource type="Texture2D" path="res://art/fear/bg_near.svg" id="4_near"]
[ext_resource type="Texture2D" path="res://art/fear/bg_motes.svg" id="5_motes"]

[node name="FearBackdrop" type="CanvasLayer"]
layer = -10
script = ExtResource("1_bd")
speeds = PackedFloat32Array(0, 0.08, 0.3, 0.6)

[node name="Sky" type="Sprite2D" parent="."]
texture = ExtResource("2_sky")
centered = false

[node name="Far" type="Sprite2D" parent="."]
texture = ExtResource("3_far")
centered = false

[node name="Near" type="Sprite2D" parent="."]
texture = ExtResource("4_near")
centered = false

[node name="Motes" type="Sprite2D" parent="."]
texture = ExtResource("5_motes")
centered = false
''')

WALL = (0.17, 0.13, 0.25, 1)

def fear_room(name, path, w_, h_):
    r = Room(name, path, w_, h_, (0.07, 0.05, 0.11, 1))
    r.backdrop = "res://worlds/fear/fear_backdrop.tscn"
    r.platform_scene = "res://worlds/fear/platform_fear.tscn"
    r.fill_texture = "res://art/fear/tile_ground_fill.svg"
    r.lip_color = (0.66, 0.57, 0.87, 1)
    return r

def inst(r, name, scene, x, y, parent=".", props=""):
    i = r.need("PackedScene", scene)
    r.node(f'[node name="{name}" parent="{parent}" instance=ExtResource("{i}")]\nposition = {v(x, y)}\n{props}')

def barrier(r, name, x, y, w_, h_):
    inst(r, name, F_ + "gaze_barrier.tscn", x, y, "Level", f"size = {v(w_, h_)}\n")

def spikes(r, name, x, floor_y, w_):
    """Gaze spikes: hurt unless the blob is Unmade. Sit on top of the floor."""
    inst(r, name, "res://worlds/common/hazard.tscn", x, floor_y - 22, "Level",
         f"size = {v(w_, 22)}\nhot = false\nseen = true\n")

def lurker(r, name, x, y): inst(r, name, "res://enemies/lurker/lurker.tscn", x, y, "Enemies")

def memory(r, name, x, y, w_):
    inst(r, name, "res://worlds/common/memory_platform.tscn", x, y, "Level", f"size = {v(w_, 12)}\n")

def respawn(r, name, x, y):
    r.node(f'[node name="{name}" type="Marker2D" parent="Entries" groups=["respawn_point"]]\nposition = {v(x, y)}\n')

def write(r, player_pos, body, extra=None):
    def wrapped(rr):
        rr.folder("Enemies")
        body(rr)
    r.write([], player_pos, wrapped, extra)

# ------------------------------------------------------------------ F1 The Threshold
# Arrived from the Furnace's still point. Fear is the guardian in front of
# grief; the way in is three narrow ledges over the dark, watched by Lurkers.
def f1(r):
    F = 560
    r.ground("Floor", -32, F, 1032, 120, parent="Level")
    r.ground("FloorEast", 1400, F, 632, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("Ledge1", 1040, 500, 96, 12, parent="Level")
    r.ground("Ledge2", 1190, 450, 96, 12, parent="Level")
    r.ground("Ledge3", 1320, 500, 64, 12, parent="Level")
    r.killzone(1000, 700, 420, 60)
    lurker(r, "Lurker1", 700, 420)
    lurker(r, "Lurker2", 1700, 400)
    for i, (x, y) in enumerate([(300, 540), (560, 540), (1090, 480), (1240, 430), (1600, 540)]):
        r.pickup("frag", f"f1_frag_{i+1}", x, y)
    r.pickup("heal", "f1_heal_1", 1900, F - 22)
    r.transition("ToWatcher", 1980, F - 300, 40, 300, F_ + "room_f2_watcher.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 1920, F - 20, face_left=True)
r = fear_room("RoomF1Threshold", "worlds/fear/room_f1_threshold.tscn", 2000, 648)
write(r, (100, 540), f1)

# ------------------------------------------------------------------ F2 The Watcher
# A corridor sealed by a wall of eyes. The Watcher walks through it. Twice.
def f2(r):
    F = 560
    r.ground("Floor", -32, F, 1664, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("Ceiling", -32, -200, 1664, 420, parent="Level")
    barrier(r, "Barrier", 880, 220, 40, 340)
    wid = r.need("PackedScene", "res://enemies/watcher/watcher.tscn")
    r.node(f'[node name="Watcher" parent="Enemies" instance=ExtResource("{wid}")]\nposition = Vector2(900, 560)\n'
           'near_x = -150.0\nfar_x = 150.0\n')
    spikes(r, "Spikes", 1140, F, 160)              # practice: Unmake to walk across
    r.pickup("heal", "f2_heal_1", 1450, F - 22)
    r.pickup("frag", "f2_frag_1", 400, F - 20)
    r.transition("ToThreshold", 0, F - 160, 20, 160, F_ + "room_f1_threshold.tscn", "from_east")
    r.transition("ToStair", 1580, F - 160, 40, 160, F_ + "room_f3_stair.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 1530, F - 20, face_left=True)
r = fear_room("RoomF2Watcher", "worlds/fear/room_f2_watcher.tscn", 1600, 648)
write(r, (100, 540), f2)

# ------------------------------------------------------------------ F3 The Dark Stair
# Down, through the dark. A still point at the bottom. Behind a false wall at
# the bottom-left: the Stillness glyph. Halfway down, in the right wall, a
# second wall of eyes hides the way to something that's scared.
def f3(r):
    F = 1240
    r.ground("Floor", -32, F, 1216, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 1600, parent="Level")
    r.ground("WallRightTop", 1152, -200, 32, 680, parent="Level")      # gap 480-620: the Tantrum's door
    r.ground("WallRightBottom", 1152, 620, 32, 460, parent="Level")    # open below 1080: the way on
    r.ground("L0", 0, 320, 300, 24, parent="Level")
    for n, x, top, w_ in [("L1", 380, 440, 180), ("L2", 640, 560, 200), ("L3", 900, 620, 252),
                          ("L4", 520, 760, 340), ("L5", 240, 900, 220), ("L6", 560, 1060, 220)]:
        r.platform(n, x, top, w_, 12, parent="Level")
    barrier(r, "TantrumBarrier", 1112, 620 - 140, 40, 140)
    lurker(r, "Lurker1", 760, 440)
    lurker(r, "Lurker2", 400, 1000)
    # The cache: a false wall in the bottom-left, Stillness behind it.
    r.ground("CacheRoof", 0, F - 140, 140, 20, parent="Level")
    inst(r, "FalseWall", "res://worlds/common/false_wall.tscn", 140, F - 140, "Level",
         'size = Vector2(32, 140)\ncolor = Color(0.17, 0.13, 0.25, 1)\n')
    r.glyph("StillnessGlyph", "stillness", 60, F - 28)
    spikes(r, "CacheSpikes", 260, F, 200)          # the cache is only for the Unmade
    r.still_point("StillPoint", 700, F, 'color = Color(0.78, 0.7, 1, 1)\n')
    r.entry("From_Still_Point", 780, F - 20)
    for i, (x, y) in enumerate([(470, 420), (740, 540), (1000, 600), (600, 740), (330, 880)]):
        r.pickup("frag", f"f3_frag_{i+1}", x, y)
    r.transition("ToWatcher", 0, 160, 20, 160, F_ + "room_f2_watcher.tscn", "from_east")
    r.transition("ToTantrum", 1150, 480, 40, 140, F_ + "room_f3h_tantrum.tscn", "from_west")
    r.transition("ToAudience", 1132, F - 160, 40, 160, F_ + "room_f4_audience.tscn", "from_west")
    r.entry("From_West", 100, 300)
    r.entry("From_Tantrum", 1060, 600, face_left=True)
    r.entry("From_East", 1080, F - 20, face_left=True)
r = fear_room("RoomF3Stair", "worlds/fear/room_f3_stair.tscn", 1152, 1296)
write(r, (100, 300), f3)

# ------------------------------------------------------------------ F3H The Tantrum (Anger in Fear, hidden)
def f3h(r):
    F = 560
    r.ground("Floor", -32, F, 1216, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("WallRight", 1152, -200, 32, 900, parent="Level")
    r.ground("Ceiling", -32, -200, 1216, 360, parent="Level")
    r.transition("ToStair", 0, F - 160, 20, 160, F_ + "room_f3_stair.tscn", "from_tantrum")
    r.entry("From_West", 90, F - 20)
r = Room("RoomF3HTantrum", "worlds/fear/room_f3h_tantrum.tscn", 1152, 648, (0.3, 0.1, 0.08, 1))  # Anger look, on purpose
tid = r.need("PackedScene", "res://enemies/tantrum/tantrum.tscn")
trig = r.need("Script", "res://worlds/boss_entry_trigger.gd")
trig_shape = r.sub_rect(40, 300)
write(r, (90, 540), f3h, [
    f'[node name="Tantrum" parent="." instance=ExtResource("{tid}")]\nposition = Vector2(820, 540)\n',
    f'[node name="StartTrigger" type="Area2D" parent="." node_paths=PackedStringArray("boss")]\n'
    f'position = Vector2(340, 420)\nscript = ExtResource("{trig}")\nboss = NodePath("../Tantrum")\n',
    f'[node name="Shape" type="CollisionShape2D" parent="StartTrigger"]\nshape = SubResource("{trig_shape}")\n',
])

# ------------------------------------------------------------------ F4 The Audience
# A long hall. Eyes in the ceiling sweep cones of sight across the floor.
# Floating slabs throw shadows; wait in the shade, Unmake across the light,
# or go Still and let it slide past.
def f4(r):
    F = 560
    r.ground("Floor", -32, F, 2464, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("WallRight", 2400, -200, 32, 900, parent="Level")
    r.ground("Ceiling", -32, -200, 2464, 400, parent="Level")
    for i, x in enumerate([260, 700, 1150, 1600, 2050]):
        r.ground(f"Shade{i+1}", x, 456, 150, 20, parent="Level")
        respawn(r, f"Shade{i+1}Spot", x + 75, F - 20)
    for i, (x, ph) in enumerate([(480, 0.0), (930, 0.35), (1380, 0.7), (1830, 0.15), (2250, 0.5)]):
        inst(r, f"Eye{i+1}", F_ + "audience_eye.tscn", x, 226, "Level",
             f"sweep_from = 55.0\nsweep_to = 125.0\nperiod = 4.5\nreach = 520.0\nhalf_angle = 10.0\nphase = {ph}\n")
    for i, x in enumerate([335, 775, 1225, 1675, 2125]):
        r.pickup("frag", f"f4_frag_{i+1}", x, F - 20)
    r.pickup("heal", "f4_heal_1", 1225, F - 50)
    r.transition("ToStair", 0, F - 160, 20, 160, F_ + "room_f3_stair.tscn", "from_east")
    r.transition("ToApproach", 2380, F - 160, 20, 160, F_ + "room_f5_approach.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 2330, F - 20, face_left=True)
    respawn(r, "StartSpot", 100, F - 20)
r = fear_room("RoomF4Audience", "worlds/fear/room_f4_audience.tscn", 2400, 648)
write(r, (100, 540), f4)

# ------------------------------------------------------------------ F5 The Approach
def f5(r):
    F = 560
    r.ground("Floor", -32, F, 1216, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("Ceiling", -32, -200, 1216, 400, parent="Level")
    r.pickup("bigheal", "f5_bigheal_1", 300, F - 14)
    barrier(r, "LastEyes", 820, 200, 40, 360)
    r.transition("ToAudience", 0, F - 160, 20, 160, F_ + "room_f4_audience.tscn", "from_east")
    r.transition("ToUnspoken", 1132, F - 160, 40, 160, F_ + "arena_unspoken.tscn", "from_west")
    r.entry("From_West", 100, F - 20)
    r.entry("From_East", 1080, F - 20, face_left=True)
r = fear_room("RoomF5Approach", "worlds/fear/room_f5_approach.tscn", 1152, 648)
write(r, (100, 540), f5)

# ------------------------------------------------------------------ Arena: the Unspoken
def arena(r):
    F = 600
    BOSS = 1 | 8
    r.ground("Floor", -32, F, 1464, 120, layers=BOSS, parent="Level")
    r.ground("WallLeft", -64, -400, 64, 1100, layers=BOSS, parent="Level")
    r.ground("WallRight", 1400, -400, 64, 1100, layers=BOSS, parent="Level")
    r.entry("From_West", 80, F - 20)
r = fear_room("ArenaUnspoken", "worlds/fear/arena_unspoken.tscn", 1400, 648)
un = r.need("PackedScene", "res://enemies/unspoken/unspoken.tscn")
still = r.need("PackedScene", "res://worlds/still_point.tscn")
rs = r.need("Script", "res://enemies/joy_boss/reward_sequence.gd")
door = r.need("Script", "res://worlds/arena_door.gd")
trig = r.need("Script", "res://worlds/boss_entry_trigger.gd")
door_shape = r.sub_rect(24, 160); trig_shape = r.sub_rect(40, 300)
tail = [
    '[node name="Darkness" type="CanvasModulate" parent="."]\ncolor = Color(0.9, 0.88, 1, 1)\n',
    f'[node name="Unspoken" parent="." node_paths=PackedStringArray("darkness") instance=ExtResource("{un}")]\nposition = Vector2(700, 340)\n'
    'arena_left = 40.0\narena_right = 1360.0\nfloor_y = 600.0\ndarkness = NodePath("../Darkness")\n',
    f'[node name="StillPoint" parent="." instance=ExtResource("{still}")]\nposition = Vector2(700, 600)\n'
    f'mode = 1\nstart_hidden = true\nnext_scene = "res://worlds/sadness/room_s1_shore.tscn"\ncolor = Color(0.95, 0.93, 1, 1)\n',
    f'[node name="Door" type="StaticBody2D" parent="."]\nposition = Vector2(12, 520)\nscript = ExtResource("{door}")\n',
    '[node name="Visual" type="Polygon2D" parent="Door"]\ncolor = Color(0.17, 0.13, 0.25, 1)\npolygon = PackedVector2Array(-12, -80, 12, -80, 12, 80, -12, 80)\n',
    f'[node name="Shape" type="CollisionShape2D" parent="Door"]\nshape = SubResource("{door_shape}")\n',
    f'[node name="EntryTrigger" type="Area2D" parent="." node_paths=PackedStringArray("boss", "door")]\n'
    f'position = Vector2(220, 450)\nscript = ExtResource("{trig}")\nboss = NodePath("../Unspoken")\ndoor = NodePath("../Door")\n',
    f'[node name="Shape" type="CollisionShape2D" parent="EntryTrigger"]\nshape = SubResource("{trig_shape}")\n',
    f'[node name="RewardSequence" type="Node" parent="." node_paths=PackedStringArray("boss", "player", "still_point", "post_boss_music")]\n'
    f'script = ExtResource("{rs}")\nreward_ability = "remember"\nreveal_component = "Head"\nboss = NodePath("../Unspoken")\nplayer = NodePath("../Player")\n'
    'still_point = NodePath("../StillPoint")\npost_boss_music = NodePath("../PostBossMusic")\n',
    '[node name="PostBossMusic" type="AudioStreamPlayer" parent="."]\n',
]
r.write([], (80, 580), lambda rr: (rr.folder("Enemies"), arena(rr)), tail)

# ------------------------------------------------------------------ The ending
def ending(r):
    F = 560
    r.ground("Floor", -32, F, 1216, 120, parent="Level")
    r.ground("WallLeft", -32, -200, 32, 900, parent="Level")
    r.ground("WallRight", 1152, -200, 32, 900, parent="Level")
    r.entry("From_West", 120, F - 20)
r = fear_room("Ending", "worlds/fear/ending.tscn", 1152, 648)
r.backdrop = None
r.bg = (0.05, 0.04, 0.08, 1)
dream = r.need("Texture2D", "res://art/fear/dreamer.svg")
end = r.need("Script", F_ + "ending.gd")
tail = [
    '[node name="Glow" type="Polygon2D" parent="."]\ncolor = Color(1, 0.95, 0.85, 0.12)\n'
    'polygon = PackedVector2Array(780, 560, 900, 330, 1020, 560)\n',
    f'[node name="Dreamer" type="Sprite2D" parent="."]\nposition = Vector2(900, 522)\ntexture = ExtResource("{dream}")\n',
    '[node name="Hint" type="Label" parent="."]\ntext = "[E]"\n',
    '[node name="Overlay" type="CanvasLayer" parent="."]\nlayer = 50\n',
    '[node name="White" type="ColorRect" parent="Overlay"]\nanchors_preset = 15\nanchor_right = 1.0\nanchor_bottom = 1.0\n'
    'mouse_filter = 2\ncolor = Color(0.98, 0.97, 1, 1)\n',
    '[node name="Credits" type="Label" parent="Overlay"]\noffset_left = 276.0\noffset_right = 876.0\noffset_bottom = 900.0\n'
    'theme_override_colors/font_color = Color(0.26, 0.19, 0.37, 1)\ntheme_override_font_sizes/font_size = 18\n'
    'horizontal_alignment = 1\n',
    f'[node name="EndingDirector" type="Node2D" parent="." node_paths=PackedStringArray("dreamer", "hint", "white", "credits")]\n'
    f'script = ExtResource("{end}")\ndreamer = NodePath("../Dreamer")\nhint = NodePath("../Hint")\n'
    'white = NodePath("../Overlay/White")\ncredits = NodePath("../Overlay/Credits")\n',
]
write(r, (120, 540), ending, tail)
print("fear ok")
