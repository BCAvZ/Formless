"""Turn a world's rooms and creatures into pixel groups (edits .tscn files).

    python3 tools/apply_pixel_groups.py <world> <room.tscn>... --roots <entity.tscn>...

For each room: the top-level Level / Pickups / Breakables / Enemies / Props
nodes become CanvasGroups with worlds/common/pixel_group_<world>.tres.
For each --roots scene: the scene's root node becomes a CanvasGroup with the
same material (fine for any root that is a plain Node2D).
Safe to re-run: files that already use the material are skipped.
"""
import re
import sys

GROUPS = ["Level", "Pickups", "Breakables", "Enemies", "Props", "Decor", "Glyphs"]


def add_material(s, world):
    if "pixel_group_" in s:
        return s, False
    m = re.search(r"\[gd_scene[^\]]*\]\n", s)
    res = f'\n[ext_resource type="Material" path="res://worlds/common/pixel_group_{world}.tres" id="90_pixgrp"]\n'
    return s.replace(m.group(0), m.group(0) + res, 1), True


def room(path, world):
    s = open(path).read()
    s, fresh = add_material(s, world)
    if not fresh:
        return
    n = 0
    for name in GROUPS:
        old = f'[node name="{name}" type="Node2D" parent="."]\n'
        if old in s:
            s = s.replace(old, f'[node name="{name}" type="CanvasGroup" parent="."]\nmaterial = ExtResource("90_pixgrp")\n')
            n += 1
    open(path, "w").write(s)
    print(path, "groups:", n)


def root(path, world):
    s = open(path).read()
    s, fresh = add_material(s, world)
    if not fresh:
        return
    m = re.search(r'\[node name="([^"]+)" type="Node2D"\]\n', s)
    if not m:
        print(path, "root is not a Node2D, skipped")
        return
    s = s.replace(m.group(0), f'[node name="{m.group(1)}" type="CanvasGroup"]\nmaterial = ExtResource("90_pixgrp")\n', 1)
    open(path, "w").write(s)
    print(path, "root ->", m.group(1))


if __name__ == "__main__":
    world = sys.argv[1]
    args = sys.argv[2:]
    roots = args[args.index("--roots") + 1:] if "--roots" in args else []
    rooms = args[:args.index("--roots")] if "--roots" in args else args
    for r in rooms:
        room(r, world)
    for r in roots:
        root(r, world)
