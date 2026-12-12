# Full-game roadmap (Dec 2026) — built

Ten stacked PRs on BCAvZ/Formless, each built on the previous one with passing headless play-tests (`tests/`). Merge in order, #1 first; GitHub re-targets the next one after each merge. Current merge status: `docs/STATUS.md`.

| PR | Branch | Scope |
|---|---|---|
| #1 | `claude/spec-build-s8-s10` | Sessions 8–10 (Reveler, Legs + reward, Joy rooms) + play-test harness |
| #2 | `claude/movement-silksong` | Silksong-style controller feel (accel/decel, apex hang, fall cap, fast-fall, Legs ledge mantle); Feather + Buoyant glyphs |
| #3 | `claude/art-pass` | Original vector art; asset provenance + LICENSE |
| #4 | `claude/save-and-flow` | SaveGame, title Continue/New, still points, world-to-world flow, pause menu, Specter encounter |
| #5 | `claude/anger-verbs` | Slam (dash + dive-stomp), Strike + Arms (wall cling/jump, down-pogo) |
| #6 | `claude/world-anger` | Anger rooms, Charger, Spitters, Slag King, Furnace |
| #7 | `claude/sadness-mechanics` | Linger, currents, plates, memory platforms, false walls |
| #8 | `claude/world-sadness` | Sadness rooms, Mirror, Party, Procession, Drowning One → Remember |
| #9 | `claude/world-fear` | Fear: Unmake, Stillness, Voice, Watcher, Audience, Tantrum, the Unspoken, the ending |
| #10 | `claude/audio-polish` | Original synthesized music + SFX, dust juice, settings (volume, fullscreen), export presets |

Final state: **85 automated tests, 252 checks, 0 failures** (Godot 4.6.1, headless). Windows and Linux release exports built and ran.

## Silksong mapping (approved: "feel + map verbs")
- **Controller:** snappy acceleration, a short apex hang while holding jump, a terminal fall speed, hold Down to fast-fall.
- **Legs:** ledge mantle (Hornet's quick climb).
- **Feather glyph:** cloak drift.
- **Slam:** a dash with momentum carry; in the air, a diagonal dive-stomp.
- **Arms:** wall cling + wall jump; an aerial Strike is a down-pogo.

## Art, audio and ownership
All art and audio is original, generated as code (SVG / numpy synthesis) for this project, with no third-party assets. Purely AI-generated material may have limited copyright protection (US Copyright Office guidance); Bart's own selection, edits and arrangement strengthen his claim, as does the game as a whole work. The repo is marked "all rights reserved". Not legal advice.
