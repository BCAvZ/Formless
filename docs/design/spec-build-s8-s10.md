# World 01 — Joy: Sessions 8–10 build (PR #1, branch `claude/spec-build-s8-s10`)

Built from the original Schedule, JoyBoss, Session7 and JoyWorld docs. **Not yet play-tested in the Godot editor.** Per "docs reflect reality", don't mark these done until the checklist below passes.

## Joy in one paragraph
Seven rooms, mostly linear with one optional branch: Wake → Garden (the Hugger teaches Swipe) → Climb (Specter cave entrance) → Hollow (optional; the Specter, "Fear in Joy") → Long Stretch → Approach → Arena (the Reveler). Tuned to Hop scale. After the Reveler: a 7-second reward sequence — grin slip, dissolve, **silence (the most important beat)**, legs fade in, music shift, control returns. The player discovers Legs by pressing A.

## What's on the branch
- **S8** — `shockwave.tscn` HitArea (r=20, `player_attack`). `enemies/joy_boss/`: joy_boss (DORMANT + 7 states, 3 HP/phases, Bounce Slam, Confetti Burst, Embrace, pant-only damage), confetti, slam_shockwave. `worlds/joy_boss_arena.tscn` with entry trigger + closing door.
- **S9** — `player/legs.gd` + LegLeft/LegRight, `reward_sequence.gd` (0.5 grin slip, 1.5 dissolve, 3.0 still point fades in, 5.0 legs, 5.75 unlock, 6.5 music, 7.0 control), `worlds/still_point.*`, `ui/title_screen.*` (main scene).
- **S10** — `WorldState` autoload, `worlds/common/` (platform, room_camera, room_transition, room_entry, pickup, tint_trigger), `worlds/joy/breakable_block`, rooms 01–06. (Specter encounter completed in PR #4.)

## Decisions made while building (confirm or change)
1. **Charged Legs jump = hold Down + A**, release A to launch. Spec said both "tap A = instant jump" and "hold A on ground = charge"; those conflict, so the crouch modifier separates them.
2. **Boss `defeated` fires immediately** on DEFEATED; the reward sequence calls `start_grin_slip()` / `start_dissolve()` on its timeline.
3. **Room scene changes use `@export_file`**, not PackedScene — rooms reference each other both ways (circular).
4. **Physics layer 4 = "boss"**: arena floor/walls are layers 1+4, boss only collides with 4.
5. **Swipe recoil only off `enemy_hurtbox` group** — the HitArea otherwise hit the blob's own Hurtbox first.
6. **Camera lives in each room** (RoomCamera), not on the Player.
7. Room 3 climb has 10 platforms + exit ledge (spec's ~7 only covered ~320px); exit is behind the 2-block cluster.

## Play-test checklist (in order)
1. Open the project, let it import. Check the Output panel for script errors.
2. F5 → title drifts colours, any key → Room 1.
3. Rooms 1→2: the Hugger teaches Swipe; Swipe shatters the 4-block cluster; heal inside.
4. Room 3 climb; cave on the left ledge → the Hollow desaturates in 3 stages → walk back right returns to the ledge.
5. Room 5: pit chain (fall = 1 HP + respawn), hidden cache shelf, drop, 3-block gate, climb.
6. Room 6 big heal → door → arena. Door closes, the Reveler drops in.
7. Swipe only hurts while it pants; phases recolour; arms appear in phase 2.
8. Defeat → silence → legs grow → A now jumps higher; Down+A charges; still point.
9. Die in the arena → arena reloads clean.
