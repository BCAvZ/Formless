# Formless

A vibe-coded metroidvania built in Godot 4 — my first ever game project.

The player controls a formless blob, a dream trying to become real. To exist, it must pass through four standalone emotional worlds — Joy, Anger, Sadness, Fear — each ending in a boss that embodies the emotion itself. Completing a world adds to the blob's form. The final form is the sum of all four.

## Status

**Sessions 1–7 complete** (on `main`): blob movement, squash & stretch, Hop (A) + Swipe (X), Hugger lock-and-teach, AbilityManager + Health autoloads, death/respawn, fall damage, HUD.

**Branch `claude/spec-build-s8-s10` — Sessions 8–10 built from the spec docs, not yet tested in the editor.**
- Session 8: shockwave HitArea (`player_attack`), the Reveler (`enemies/joy_boss/`) — 3 HP, 3 phases, Bounce Slam / Confetti Burst / Embrace, pant window, boss arena
- Session 9: Legs (`player/legs.gd`) — tap A variable jump, Down + A charged jump; reward sequence; still point; title screen (now the main scene)
- Session 10: seven-room Joy world (`worlds/joy/`), WorldState autoload, room transitions, pickups, breakable blocks. The Hollow's Specter encounter is a stub (Session 11)

The old `worlds/world.tscn` sandbox is untouched and no longer the main scene.

## Project structure

```
res://
├── player/          Player scene + components (hop, swipe, legs, squash_stretch, hurtbox, shockwave)
├── enemies/
│   ├── hugger/
│   └── joy_boss/    The Reveler, confetti, slam shockwave, reward sequence
├── worlds/
│   ├── common/      Reusable room parts: platform, camera, transitions, entries, pickups, tint triggers
│   ├── joy/         The six Joy rooms + breakable block + cave entrance
│   ├── joy_boss_arena.tscn, still_point.*, arena_door.gd, boss_entry_trigger.gd
├── hud/             Health pips
├── ui/              Title screen
└── autoloads/       AbilityManager, Health, WorldState
```

Files are grouped by feature, not by type. See `MetriodDreamiaArchitecture.html` for full architectural notes.

## Controls

Arrows move · A = Hop (Legs: jump, hold for height) · Down + A = charged Legs jump · hold Down in the air = fast-fall · X = Swipe · Esc = pause. Gamepad: A jump, X Swipe, Start pause.

## Tech

- **Engine:** Godot 4 (GDScript)
- **Pattern:** Composition — Player is a tree of focused component nodes, `player.gd` is a thin coordinator
- **Persistence:** Autoloads for cross-scene state (ability unlocks, world progress)
- **Scene references:** `@export var: PackedScene` wired in editor — no hardcoded `preload()` paths

## Running locally

1. Clone the repo
2. Open Godot 4
3. Import the project (`project.godot` at the root)
4. F5 to run

## Notes

This is a learning project. The guiding principle is finish over perfect — one mechanic at a time, ship the demo ugly. Code is intentionally simple and well-commented for beginner readability.
