"""Shared helpers for generating Formless room scenes (.tscn).
All coordinates are pixels, y grows downward. Platform positions are TOP-LEFT corners."""
import math, os, pathlib
ROOT = str(pathlib.Path(__file__).resolve().parent.parent) + "/"

KIND = {"frag": 0, "med": 1, "cache": 2, "heal": 3, "bigheal": 4}

def v(x, y): return f"Vector2({x:g}, {y:g})"
def col(c): return "Color(" + ", ".join(f"{x:g}" for x in c) + ")"

class Room:
    def __init__(self, name, path, w, h, bg, hud=True):
        self.name, self.path, self.w, self.h, self.bg, self.hud = name, path, w, h, bg, hud
        self.backdrop = "res://worlds/joy/joy_backdrop.tscn"
        self.platform_scene = "res://worlds/common/platform.tscn"
        self.fill_texture = "res://art/joy/tile_ground_fill.svg"
        self.lip_color = (1, 0.894, 0.604, 1)
        self.ext = []      # (type, path, id)
        self.subs = []     # text blocks
        self.nodes = []    # text blocks
        self._n = 0
        self.ext_id = {}
        for t, p in [("PackedScene", "res://player/player.tscn"),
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
        pid = self.need("PackedScene", self.platform_scene)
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
        tex = self.need("Texture2D", self.fill_texture)
        self.node(f'[node name="Visual" type="Polygon2D" parent="{parent}/{name}"]\ntexture_repeat = 2\ntexture = ExtResource("{tex}")\npolygon = PackedVector2Array({flat})\n')
        self.node(f'[node name="Lip" type="Line2D" parent="{parent}/{name}"]\npoints = PackedVector2Array({", ".join(f"{a:g}, {b:g}" for a, b in pts[:13])})\nwidth = 4.0\ndefault_color = {col(self.lip_color)}\n')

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


