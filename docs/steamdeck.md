# Playing on Steam Deck

Formless ships a **native Linux** build for the Deck (not the Windows build through Proton).
SteamOS *is* Linux, so a native build skips the Windows-translation layer: it starts faster,
needs no compatibility settings, and saves land in a normal Linux folder
(`~/.local/share/godot/app_userdata/Formless/`).

## Build it

```
bash tools/steamdeck/package.sh      # → build/Formless-steamdeck-<commit>.zip
```
The zip holds `Formless.x86_64` (game, data embedded), `install.sh` and `formless.png` (icon).

## Install (Desktop Mode)

1. Steam button → Power → **Switch to Desktop**.
2. Download `Formless-steamdeck-<commit>.zip` (e.g. from the project file library in the browser).
3. In Dolphin (file manager) right-click the zip → **Extract → Extract archive here**.
4. Open the `Formless` folder, double-click **install.sh** → **Execute**.
   (If it opens in a text editor instead: right-click the folder background → Open Terminal Here → `bash install.sh`.)
5. The installer copies the game to `~/Games/Formless`, adds an app-menu entry, and adds it to Steam.
   If it says it couldn't add it to Steam: app menu → Games → right-click **Formless** → **Add to Steam**.
6. Double-click **Return to Gaming Mode**. Formless is under Library → Non-Steam.

## Controls (Steam Deck / any Xbox-style pad)

| Button | Does |
|---|---|
| Left stick / D-pad | Move, aim down (↓) for down-attacks, ↑ to rest at still points |
| A | Hop (jump) — also confirms in menus |
| X | Swipe |
| B | Slam — also "back" in menus |
| Y | Strike |
| RB | Linger |
| LB (hold) | Unmake |
| RT (or L3) | Voice |
| Start | Pause |

Verbs unlock as the blob gains its body; early on only move, Hop and Swipe do anything.

## Screen

The game draws a 320×180 pixel-art canvas. The Deck is 1280 wide, so each art pixel is exactly
4×4 screen pixels (crisp, no blur). The Deck's screen is 16:10, a little taller than the game's 16:9,
so there are thin black bars (40 px) above and below. On first launch on a Deck the game starts fullscreen.
