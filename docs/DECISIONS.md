# Decisions and lessons

Locked calls. Don't re-open these unless Bart asks. Per-world build decisions are listed in each world doc under "Decisions made while building".

## Design — locked

- **The boss is the emotion itself**, in all four worlds — not a guardian or representative of it.
- **No jump before Legs** (Option B). Before the Joy boss the blob only has Hop (a small bounce). Legs is *discovered*, not granted: after the fight the player presses A and finds out they can jump. This keeps the unlock's weight.
- **Ability rework (Session 7):** Squeeze was split into **Hop** (A, from spawn) and **Swipe** (X, taught by the Hugger). Reason: gating the basic attack until a boss was too late for a metroidvania core loop; the split gives early combat and keeps the Legs moment.
- **Joy layout tuned to Hop scale:** platform heights 40–50px, lateral gaps 60–80px.
- **Specter encounter:** recognition is entirely private (no tracking flag); Hop is disabled during the run sequence (not Swipe); the encounter ends the same way on either branch.
- **Naming:** world bosses get role-names (the Reveler, the Furnace, the Drowning One, the Unspoken); mid-bosses get plain behavioural names (Hugger, Charger, Slag-king, Mirror, Procession, Watcher, Audience).
- **Boss rhythm:** 3 HP, 3 phases, 3 attacks for every world boss. Phase changes are *visible* on the boss, not health bars.
- **Teaching pattern:** a mid-boss's behaviour teaches the verb; resolved by imitation.
- **Movement mapping (approved: "feel + map verbs"):** Silksong feel — snappy acceleration, apex hang, fall cap, hold Down to fast-fall; Legs = ledge mantle; Feather glyph = cloak drift; Slam = dash with momentum carry (Down in air = dive-stomp); Arms = wall cling + wall jump; aerial Strike = down-pogo.
- **Art and audio are original**, generated as code for this project (no third-party assets). Repo is "all rights reserved".
- **No voice acting, minimal text.** One short line per story beat at most.

## Build decisions — Bart's review (2026-12-06)

Bart reviewed the calls Claude made while building PRs #1–#10 in the sheet "Formless build decisions: confirm or change" (https://claude.ai/artifact/N581VVym5byJxPoAnw2qCm). The sheet is the live record; this is a snapshot.

**Confirmed (locked):**
- The Leftover (hidden Joy-in-Sadness room) as built, including its lines.
- The ending: the dreamer, "...I'm here.", white, credits; faint [E] hint after 6 s.
- Credits: Bart as author, Claude as coding partner, inspirations listed.
- Specter: cuts off the way back (right), false exit up-left.
- Music: hidden rooms play their guest emotion; arenas silent until the boss wakes; hard cut when a boss falls.
- Anger's small enemy is the **Ember** (not "Cinder", which is a glyph).
- Charged Legs jump = hold Down + A.
- Slam is press-to-dash, not hold-and-release.
- Resting needs Up while standing in the pool; world-end still points trigger on arrival.
- Esc / Start opens the pause menu.
- Apex hang only with Legs; Hop stays clumsy.
- Audience catch = 1 HP and back to the nearest shade.
- Witness: double damage taken while open; only a charged Strike hurts it.
- Furnace: only Slam into the inhaling core, at floor height.
- Drowning One: any attack on the echo-held hand; breaking free of the hand costs 1 HP.
- Resting at still points is unlimited (for now).

**Change requested:** the Tantrum (hidden Anger-in-Fear room). What to change is still to be decided.

**Judge in play-testing:** the button map (especially Voice on pad L3), camera zoom 1.5×, Unmake drain (1 HP / 2.5 s).

**Not yet reviewed:** Voice says one line only; the level and encounter calls (Joy Room 3 climb, mid-Joy rest point, Specter dead-end ledge, Procession, Mirror sparing echoes, glyph spots, deferred list).

## Process — locked

- **Docs reflect reality, not intent.** Update docs *after* shipping. (Docs once described a HUD that didn't exist, which cost a debugging session.)
- **Decisions get written down as soon as they're made**, with the reason.
- **Defer explicitly** ("defer to full game") instead of half-doing polish.

## Technical lessons

- **No hard-coded `preload()` paths.** Use `@export var scene: PackedScene`. Exception: rooms that reference each other both ways use `@export_file` (PackedScene can't load circular references).
- **Move files only in a way that keeps Godot's references intact** (in the editor that's the FileSystem dock, never the OS file explorer; from code, update every `res://` path and `.uid`).
- **Autoloads survive scene reloads** — that's where persistent state (abilities, world flags, save) belongs.
- **Camera lives in each room** (RoomCamera), not on the Player — the Player node's scale squashes every frame.
- **Physics layer 4 = "boss":** arena floor/walls are on layers 1+4, the boss only collides with 4, so it ignores platforms and never bumps the blob.
- **Swipe recoil only off the `enemy_hurtbox` group** — otherwise the attack hit the blob's own Hurtbox first.
- **Enemies never physically collide with the blob** (collision exception); only damage areas hurt.
- **Built-in nodes are added with Add Child Node**, not dragged from the FileSystem dock (a Session 6 gotcha).
- **Re-running a `tools/` scene generator overwrites the scene.** Stop regenerating a room once it's hand-tuned.
- **Sprites:** no outlines or SVG filters (squash/stretch scales the whole Player up to 1.5×0.5; Godot's SVG importer doesn't support filters). 1 world unit = 1 px.
