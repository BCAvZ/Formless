"""Generates the map layout resources in worlds/map/ (one per world).

The pause map and the HUD minimap both draw from these. Each room is a
rectangle in "map space" (measured in world pixels, so a room's rect has the
room's own size). Rooms are separate scenes with no shared coordinates, so
this script lays them out:

  1. Start each world at its first room, at (0, 0).
  2. Walk through its doors (RoomTransitions). A neighbour goes on the side of
     the room the door is on, shifted up or down so the two doorways line up.
  3. Rooms whose doors don't line up in a flat picture (the game's rooms are
     a dream: some fold back on themselves) get a hand-placed position in
     OVERRIDES below.

It also records, per room, where its doors and still points are (so the map
can draw door gaps and rest pools), read straight from the .tscn files.

Safe to re-run any time: it only READS room scenes and only WRITES
worlds/map/*_layout.tres. Run it after adding a room, a door or a still point:
    python3 tools/generate_map_layouts.py
"""
import re, glob, pathlib, collections

ROOT = pathlib.Path(__file__).resolve().parent.parent

# World order (Bart, 2026-12-12): Joy, Anger, Fear, Sadness.
# Colours are the world accents from the UI spec (docs/design/ui.md).
WORLDS = [
    ("joy", "res://worlds/joy/room_01_wake.tscn", "#FFE49A"),
    ("anger", "res://worlds/anger/room_a1_kiln_gate.tscn", "#FF8C5A"),
    ("fear", "res://worlds/fear/room_f1_threshold.tscn", "#BE96FF"),
    ("sadness", "res://worlds/sadness/room_s1_shore.tscn", "#8CBEF0"),
]

# Rooms that don't live in their world's folder.
WORLD_OF = {
    "res://worlds/joy_boss_arena.tscn": "joy",
    "res://worlds/fear/ending.tscn": "sadness",   # the ending follows the Drowning One
}

# Hand-placed rooms, where the automatic walk would stack rooms on top of
# each other. Each is placed relative to an already-placed room:
#   room: (anchor room, dx, dy)   -> room's top-left = anchor's top-left + (dx, dy)
# Applied in order, after the automatic walk.
S = "res://worlds/sadness/"
OVERRIDES = {
    # Fear: the Tantrum's hideout sits a little higher so it clears the Audience.
    "res://worlds/fear/room_f3h_tantrum.tscn": ("res://worlds/fear/room_f3_stair.tscn", 1152, 0),
    # Sadness: Scales' upper exit leads "west" into the Procession, whose far
    # end leads on east into the Descent. Drawn flat that loops back over
    # Scales, so the Procession runs along the top of the world instead.
    S + "room_s4_procession.tscn": (S + "room_s3_scales.tscn", -800, -1150),
    S + "room_s5_descent.tscn": (S + "room_s3_scales.tscn", 1600, -1150),
    S + "arena_drowning.tscn": (S + "room_s3_scales.tscn", 2752, -510),
    "res://worlds/fear/ending.tscn": (S + "arena_drowning.tscn", 1400, 0),
}

def vec(s):
    m = re.match(r"Vector2\(([-\d.e]+), ([-\d.e]+)\)", s)
    return (float(m.group(1)), float(m.group(2)))


def parse_room(path):
    txt = path.read_text()
    room = {"size": None, "doors": [], "entries": {}, "pools": []}
    for blk in re.split(r"\n(?=\[)", txt):
        m = re.match(r'\[node name="([^"]+)"(?: type="[^"]+")?(?: parent="([^"]*)")?', blk)
        if not m:
            continue
        props = dict(re.findall(r"^(\w+) = (.+)$", blk, re.M))
        pos = vec(props["position"]) if "position" in props else (0.0, 0.0)
        if "room_size" in props:
            room["size"] = vec(props["room_size"])
        if "target_scene" in props:
            room["doors"].append((pos, props["target_scene"].strip('"'),
                                  props.get("target_entry", '"from_west"').strip('"')))
        if "entry_name" in props and m.group(2) == "Entries":
            room["entries"][props["entry_name"].strip('"')] = pos
        if m.group(1) == "StillPoint":
            room["pools"].append((pos, props.get("entry_name", '"from_still_point"').strip('"')))
    return room


def res(p):
    return "res://" + str(p.relative_to(ROOT))


def main():
    rooms = {}
    for f in sorted(ROOT.glob("worlds/**/*.tscn")):
        r = parse_room(f)
        if r["size"]:
            rooms[res(f)] = r

    def world_of(p):
        return WORLD_OF.get(p, p.split("/")[3] if p.count("/") > 3 else "")

    out_dir = ROOT / "worlds/map"
    out_dir.mkdir(exist_ok=True)
    for world, start, color in WORLDS:
        members = [p for p in rooms if world_of(p) == world]
        pos = {start: (0.0, 0.0)}
        queue = collections.deque([start])
        while queue:
            a = queue.popleft()
            ra = rooms[a]
            aw, ah = ra["size"]
            for (dx, dy), target, entry in ra["doors"]:
                if target in pos or target not in members or target in OVERRIDES:
                    continue
                rb = rooms[target]
                bw, bh = rb["size"]
                ex, ey = rb["entries"].get(entry, (0.0, bh / 2))
                ax, ay = pos[a]
                # East door: neighbour to the right; west door: to the left.
                x = ax + aw if dx > aw / 2 else ax - bw
                # Line the doorways up. A door's trigger sits ~60 px above the
                # spawn point on the other side, so match those heights.
                y = ay + dy - (ey - 60)
                pos[target] = (x, y)
                queue.append(target)
        for p, (anchor, dx, dy) in OVERRIDES.items():
            if p in members:
                pos[p] = (pos[anchor][0] + dx, pos[anchor][1] + dy)
        missing = [p for p in members if p not in pos]
        if missing:
            raise SystemExit("No map position for: %s (add it to OVERRIDES)" % missing)
        # Snap to whole map pixels and shift so the world starts at (0, 0).
        minx = min(x for x, _ in pos.values())
        miny = min(y for _, y in pos.values())
        lines = []
        for p in sorted(members, key=lambda q: (pos[q][0], pos[q][1])):
            x, y = pos[p][0] - minx, pos[p][1] - miny
            w, h = rooms[p]["size"]
            doors = ", ".join("%g, %g" % d[0] for d in rooms[p]["doors"])
            pools = ", ".join("%g, %g" % q[0] for q in rooms[p]["pools"])
            lines.append((p, (round(x), round(y), w, h), doors, pools))
        write_tres(out_dir / ("%s_layout.tres" % world), world, color, lines)
        check_overlaps(world, lines)
    print("wrote worlds/map/*_layout.tres")


def check_overlaps(world, lines):
    for i, (p, a, _, _) in enumerate(lines):
        for q, b, _, _ in lines[i + 1:]:
            if a[0] < b[0] + b[2] and b[0] < a[0] + a[2] and a[1] < b[1] + b[3] and b[1] < a[1] + a[3]:
                print("WARNING %s: %s overlaps %s" % (world, p.split("/")[-1], q.split("/")[-1]))


def write_tres(path, world, color, lines):
    rects = ",\n".join('"%s": Rect2(%d, %d, %g, %g)' % ((p,) + r) for p, r, _, _ in lines)
    doors = ",\n".join('"%s": PackedVector2Array(%s)' % (p, d) for p, _, d, _ in lines)
    pools = ",\n".join('"%s": PackedVector2Array(%s)' % (p, s) for p, _, _, s in lines)
    path.write_text(
        '[gd_resource type="Resource" script_class="MapLayout" load_steps=2 format=3]\n\n'
        '[ext_resource type="Script" path="res://worlds/map/map_layout.gd" id="1_layout"]\n\n'
        "[resource]\n"
        'script = ExtResource("1_layout")\n'
        'world = "%s"\n'
        "color = Color(%s)\n"
        "rooms = {\n%s\n}\n"
        "doors = {\n%s\n}\n"
        "pools = {\n%s\n}\n" % (world, hexcol(color), rects, doors, pools))


def hexcol(h):
    h = h.lstrip("#")
    return ", ".join("%.3f" % (int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)) + ", 1"


if __name__ == "__main__":
    main()
