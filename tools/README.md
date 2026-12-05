# tools/

Python scripts that generated some of the project's files. Godot ignores
this folder (`.gdignore`).

| Script | Generates |
|---|---|
| `generate_art.py` | All SVGs in `art/` |
| `generate_rooms.py` | Joy room scenes, shared world scenes (platform, pickup, glyph, block, still point, backdrop) |
| `generate_boss_scenes.py` | `enemies/joy_boss/*.tscn` |

**Careful:** re-running a scene generator overwrites those `.tscn` files.
Once you start editing a room in the Godot editor, edit it there and stop
re-generating it.

Requires Python 3 (no extra packages). Run from the repo root, e.g.
`python3 tools/generate_art.py`.
