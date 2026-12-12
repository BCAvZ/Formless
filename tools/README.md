# tools/

Python scripts that generated some of the project's files. Godot ignores
this folder (`.gdignore`).

| Script | Generates |
|---|---|
| `generate_art.py` | All SVGs in `art/` |
| `generate_rooms.py` | Joy room scenes, shared world scenes (platform, pickup, glyph, block, still point, backdrop) |
| `generate_boss_scenes.py` | `enemies/joy_boss/*.tscn` |
| `roomlib.py` | Shared helper (the `Room` class) every room generator uses |
| `generate_anger.py` | Anger rooms, the Furnace arena, Anger entity scenes |
| `generate_sadness.py` | Sadness rooms, the Party, the Drowning One's arena, Sadness entity scenes |
| `generate_fear_art.py` | Fear art: tiles, backdrop, Lurker, Watcher, Tantrum, the Unspoken, the dreamer |
| `generate_pixel_player.py` | The pixel-art player sheets in `art/player/pixel/` (needs Pillow: `pip install pillow`) |
| `generate_pixel_joy.py` | Joy's pixel tiles and parallax backdrop in `art/joy/pixel/` (Pillow) |
| `generate_pixel_anger.py` | Anger's pixel tiles, blocks, vent and backdrop in `art/anger/pixel/` (Pillow) |
| `generate_pixel_sadness.py` | Sadness's pixel tiles and rainy backdrop in `art/sadness/pixel/` (Pillow) |
| `generate_pixel_fear.py` | Fear's pixel tiles and watching-eyes backdrop in `art/fear/pixel/` (Pillow) |
| `generate_pixel_ui.py` | The pixel font (`.fnt` bitmap font), HUD pips, buttons, slider, toggle and title vignette in `art/ui/pixel/` (Pillow) |
| `apply_pixel_groups.py` | Turns a world's room groups and boss roots into pixel groups (edits .tscn) |
| `generate_audio.py` | All music + sound effects in `audio/` (numpy + ffmpeg) |
| `generate_map_layouts.py` | The map layouts in `worlds/map/*_layout.tres` (reads room scenes, never writes them; safe to re-run) |
| `generate_fear.py` | Fear rooms (F1–F5, F3H), the Unspoken's arena, the ending, Fear's platform + backdrop |

**Careful:** re-running a scene generator overwrites those `.tscn` files.
Once you start editing a room in the Godot editor, edit it there and stop
re-generating it.

Requires Python 3 (no extra packages). Run from the repo root, e.g.
`python3 tools/generate_art.py`.
