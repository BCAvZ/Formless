# Status

_Last updated: 2026-12-12_

## Where things stand

- **The whole game is built** — all four worlds, every boss, the ending, original art and audio — as **10 stacked PRs (#1–#10)** on `BCAvZ/Formless`. None are merged yet; `main` is still at Session 7.
- Headless test suite: **85 tests, 252 checks, 0 failures** (Godot 4.6.1). Windows and Linux release exports were built and launched.
- **Not yet done: Bart playing it in the Godot editor.** The headless bots prove the routes are completable; they don't prove it *feels* right.

| PR | Branch | Scope |
|---|---|---|
| #1 | `claude/spec-build-s8-s10` | Sessions 8–10: the Reveler, Legs + reward sequence, Joy rooms, test harness |
| #2 | `claude/movement-silksong` | Silksong-style controller feel; Feather + Buoyant glyphs |
| #3 | `claude/art-pass` | Original vector art; asset provenance + LICENSE |
| #4 | `claude/save-and-flow` | Save, title Continue/New, still points, world-to-world flow, pause, Specter |
| #5 | `claude/anger-verbs` | Slam, Strike + Arms |
| #6 | `claude/world-anger` | Anger rooms, Charger, Spitters, Slag-king, Furnace |
| #7 | `claude/sadness-mechanics` | Linger, currents, plates, memory platforms, false walls |
| #8 | `claude/world-sadness` | Sadness rooms, Mirror, Party, Procession, Drowning One → Remember |
| #9 | `claude/world-fear` | Fear rooms, Unmake, Stillness, Watcher, Audience, Tantrum, the Unspoken, the ending |
| #10 | `claude/audio-polish` | Music + SFX, juice, settings, export presets |

Each PR targets the previous one's branch; GitHub re-targets the next one after each merge. **Merge #1 first.**

## World reorder (2026-12-12)

The worlds now run **Joy → Anger → Fear → Sadness → ending**. Fear guards the way to grief; the Unspoken gives the head (Remember) and the Drowning One gives Voice. Built on top of the art stack (on `claude/pixel-ui`, PR #21) in branch `claude/project-thread-b031r9`. Suite on that branch: **96 tests, 293 checks, 0 failures**. The PR table below is the original build; the art PRs #13–#17 and #21 sit on top of #10.

## Collectibles (2026-12-12)

Pulse shards (3 = one more health pip, up to 6), a fragment counter and enemy fragment drops, twelve keepsakes (the dreamer's life in objects, on the pause shelf and in the ending room) and the Hoarder (a silent merchant: Lantern seed, a Pulse shard, the Last gift). First-visit items are placed in every world; return-trip items wait for the connected map. Branch `claude/project-thread-k99ffw`, stacked on the world reorder (PR #22). Suite on that branch: **106 tests, 341 checks, 0 failures**. See `docs/design/collectibles.md`.

## Next up

1. **Play-test PR #1** with the checklist in `docs/design/spec-build-s8-s10.md`. Log anything off as a GitHub issue or in the project chat.
2. **Confirm or change** the "Decisions made while building" listed in each PR / world doc (7 in the S8–S10 doc).
3. **Merge #1 → #10 in order**, play-testing each world as it lands.
4. Then: polish and backlog (`docs/design/backlog.md`).

## Working mode

Bart directs and play-tests; Claude builds. See `CLAUDE.md`.
