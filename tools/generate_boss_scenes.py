import math
def pv(points):
    return "PackedVector2Array(" + ", ".join(f"{x:.1f}, {y:.1f}" for x,y in points) + ")"
def ellipse(cx, cy, rx, ry, n=20):
    return [(cx+rx*math.cos(2*math.pi*i/n), cy+ry*math.sin(2*math.pi*i/n)) for i in range(n)]
def stick(x1,y1,x2,y2,w):
    dx,dy=x2-x1,y2-y1; L=math.hypot(dx,dy); nx,ny=-dy/L*w/2,dx/L*w/2
    return [(x1+nx,y1+ny),(x2+nx,y2+ny),(x2-nx,y2-ny),(x1-nx,y1-ny)]
import pathlib
R = str(pathlib.Path(__file__).resolve().parent.parent / "enemies/joy_boss") + "/"
# --- boss ---
body = ellipse(0,-6,56,44,24)
legL = stick(-18,28,-24,50,7) ; legR = stick(17,28,21,50,6)   # slightly mismatched, springy
footL = ellipse(-25,49,9,4,10); footR = ellipse(22,49,8,4,10)
armL = stick(0,0,-30,-26,6); armR = stick(0,0,30,-26,6)        # drawn from the shoulder pivot
eyeL = ellipse(0,0,6,8,12); eyeR = ellipse(0,0,6,8,12)
shine = ellipse(-22,-28,12,7,12)
boss = f'''[gd_scene load_steps=8 format=3]

[ext_resource type="Script" path="res://enemies/joy_boss/joy_boss.gd" id="1_boss"]
[ext_resource type="PackedScene" path="res://enemies/joy_boss/confetti.tscn" id="2_confetti"]
[ext_resource type="PackedScene" path="res://enemies/joy_boss/slam_shockwave.tscn" id="3_slam"]
[ext_resource type="Texture2D" path="res://art/enemies/reveler_body.svg" id="4_body"]

[sub_resource type="CircleShape2D" id="CircleShape2D_body"]
radius = 50.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hurt"]
radius = 52.0

[sub_resource type="CircleShape2D" id="CircleShape2D_contact"]
radius = 46.0

[sub_resource type="RectangleShape2D" id="RectangleShape2D_embrace"]
size = Vector2(130, 34)

[node name="JoyBoss" type="CharacterBody2D"]
collision_layer = 8
collision_mask = 8
script = ExtResource("1_boss")
confetti_scene = ExtResource("2_confetti")
slam_shockwave_scene = ExtResource("3_slam")

[node name="BossHitbox" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_body")

[node name="Model" type="Node2D" parent="."]
position = Vector2(0, 50)

[node name="Spin" type="Node2D" parent="Model"]
position = Vector2(0, -50)

[node name="LegLeft" type="Polygon2D" parent="Model/Spin"]
color = Color(0.84, 0.5, 0.1, 1)
polygon = {pv(legL)}

[node name="LegRight" type="Polygon2D" parent="Model/Spin"]
color = Color(0.84, 0.5, 0.1, 1)
polygon = {pv(legR)}

[node name="FootLeft" type="Polygon2D" parent="Model/Spin"]
color = Color(0.84, 0.5, 0.1, 1)
polygon = {pv(footL)}

[node name="FootRight" type="Polygon2D" parent="Model/Spin"]
color = Color(0.84, 0.5, 0.1, 1)
polygon = {pv(footR)}

[node name="ArmLeft" type="Polygon2D" parent="Model/Spin"]
visible = false
position = Vector2(-50, -6)
color = Color(0.84, 0.5, 0.1, 1)
polygon = {pv(armL)}

[node name="ArmRight" type="Polygon2D" parent="Model/Spin"]
visible = false
position = Vector2(50, -6)
color = Color(0.84, 0.5, 0.1, 1)
polygon = {pv(armR)}

[node name="Body" type="Sprite2D" parent="Model/Spin"]
position = Vector2(0, -6)
texture = ExtResource("4_body")

[node name="EyeLeft" type="Polygon2D" parent="Model/Spin"]
position = Vector2(-18, -20)
color = Color(0.25, 0.12, 0.05, 1)
polygon = {pv(eyeL)}

[node name="EyeRight" type="Polygon2D" parent="Model/Spin"]
position = Vector2(18, -20)
color = Color(0.25, 0.12, 0.05, 1)
polygon = {pv(eyeR)}

[node name="Mouth" type="Polygon2D" parent="Model/Spin"]
color = Color(0.45, 0.12, 0.08, 1)

[node name="Hurtbox" type="Area2D" parent="." groups=["enemy_hurtbox"]]

[node name="HurtShape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("CircleShape2D_hurt")

[node name="ContactArea" type="Area2D" parent="." groups=["damage"]]

[node name="ContactShape" type="CollisionShape2D" parent="ContactArea"]
shape = SubResource("CircleShape2D_contact")
disabled = true

[node name="EmbraceArea" type="Area2D" parent="." groups=["damage"]]

[node name="EmbraceShape" type="CollisionShape2D" parent="EmbraceArea"]
position = Vector2(0, 33)
shape = SubResource("RectangleShape2D_embrace")
disabled = true
'''
open(R+"joy_boss.tscn","w").write(boss)

streamer = [(-7,-3),(0,-5),(7,-3),(5,0),(7,3),(0,5),(-7,3),(-5,0)]
open(R+"confetti.tscn","w").write(f'''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://enemies/joy_boss/confetti.gd" id="1_conf"]

[sub_resource type="CircleShape2D" id="CircleShape2D_conf"]
radius = 6.0

[node name="Confetti" type="Area2D" groups=["damage"]]
script = ExtResource("1_conf")

[node name="Shape" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_conf")

[node name="Visual" type="Polygon2D" parent="."]
polygon = {pv(streamer)}
''')

open(R+"slam_shockwave.tscn","w").write('''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://enemies/joy_boss/slam_shockwave.gd" id="1_slam"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_slam"]
size = Vector2(160, 24)

[node name="SlamShockwave" type="Area2D" groups=["damage"]]
script = ExtResource("1_slam")

[node name="Shape" type="CollisionShape2D" parent="."]
position = Vector2(0, -12)
shape = SubResource("RectangleShape2D_slam")
''')
print("ok")
