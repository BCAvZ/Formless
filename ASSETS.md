# Asset provenance

Every visual asset in `art/` is original work made for Formless. Nothing is
downloaded, traced or derived from third-party art, stock libraries or other
games.

| Asset | How it was made |
|---|---|
| `art/anger/pixel/*.png` (Anger tiles + backdrop) | Drawn as pixel code by `tools/generate_pixel_anger.py` |
| `art/joy/pixel/*.png` (Joy tiles + backdrop) | Drawn as pixel code by `tools/generate_pixel_joy.py` |
| `art/player/pixel/*.png` (pixel-art player, every form, and the echo ghost) | Drawn as pixel code by `tools/generate_pixel_player.py` (poses → masks → shading), same process as below |
| `art/sadness/pixel/*.png` (Sadness tiles + backdrop) | Drawn as pixel code by `tools/generate_pixel_sadness.py` |
| `art/fear/pixel/*.png` (Fear tiles + backdrop) | Drawn as pixel code by `tools/generate_pixel_fear.py` |
| `art/ui/pixel/*` (pixel font, HUD pips, menu boxes) | Drawn as pixel code by `tools/generate_pixel_ui.py`; the "Formless" font is our own, no licence needed |
| `art/fear/*.svg`, Fear creatures (`lurker`, `watcher`, `tantrum`, `unspoken*`, `witness_eye`), `art/player/blob_mouth.svg` | Drawn as vector code by `tools/generate_fear_art.py` (blob mouth hand-written SVG), same process as below |
| `art/**/*.svg` | Drawn as vector code by `tools/generate_art.py`, written for this project with AI assistance (Claude) and directed, reviewed and selected by Bart |
| In-game shapes (pickups, still point, confetti, shockwaves, boss face) | Drawn at runtime by the scripts that own them |
| Palettes | From the project's own art-style notes (Joy pass 1) |

The generator script is the source for the art: change a colour or shape there,
re-run `python3 tools/generate_art.py` (or `generate_fear_art.py`), and Godot re-imports the SVGs.

Fonts: Godot's built-in default font only.

**Audio** (`audio/music/*.ogg`, `audio/sfx/*.ogg`): every track and sound is
synthesized from scratch (oscillators, envelopes, filtered noise, a simple
convolution reverb) by `tools/generate_audio.py`, written for this project
with AI assistance (Claude). No samples, loops or third-party audio of any
kind. Re-run the script to regenerate.

Movement feel takes inspiration from Hollow Knight: Silksong (acceleration,
apex hang, ledge mantle, cloak drift). That's game-design inspiration only:
no code, art, audio or other material from Silksong is used.

Keep this file updated whenever assets are added, especially third-party ones
(record source, author and licence).
