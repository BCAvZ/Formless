# World 03 — Fear (as built, PR #9; moved to third in the world reorder)

Branch `claude/world-fear`; reorder on `claude/project-thread-b031r9`. Covered by `tests/suites/test_08_fear_verbs.gd` + `test_09_fear.gd`.

Fear is the **guardian in front of grief**: it tries to scare the blob away so it never has to face Sadness. You arrive from the Furnace with Swipe, Legs, Slam, Strike and Arms, and leave with the head (Remember).

## The idea
Fear is about **being looked at**. Eyes are the motif in everything: walls, spikes, enemies, the boss. Its verb is the opposite of being seen: **Unmake** — fading partly out of existence.

## Verbs and glyph
| Verb | Input | What it does | Cost |
|---|---|---|---|
| **Unmake** (taught by the Watcher) | hold F / LB | Blob fades. Passes "seen" things: gaze barriers, gaze spikes, Lurker touch, the Unspoken's Reach. The Audience can't see you. **No Swipe / Slam / Strike** while faded. | 1 HP every 2.5s. Never takes the last HP: at 1 HP it lets go for you (and you must release the button before fading again). |
| **Stillness** (glyph, hidden) | stand still 3s | Blob goes "unseen" (Lurkers + Audience lose it). Moving or acting ends it. | — |
| **Voice** (the Drowning One's gift, Sadness) | E / L3 | A mouth and open eyes appear. The blob says "...I'm here." Anything in the `voice_listener` group within 260px hears it. Used by the ending. | 1 HP per word (never the last). |

Reforming *inside* a gaze barrier: the eyes push you out the nearer side, 1 HP.

## Rooms
| Room | What's there |
|---|---|
| **F1 Threshold** | Arrival from the Furnace's still point. A pit crossed on three narrow ledges, two Lurkers watching. (It used to need memory platforms; the blob has no head yet now.) |
| **F2 Watcher** | A corridor sealed by a wall of eyes. The **Watcher** (tall, one eye, harmless) fades and walks through it. Watch it cross twice → Unmake. It's gone when you come through. Gaze spikes after, to practise. |
| **F3 Dark Stair** | Vertical descent. **Still point** at the bottom. Bottom-left: gaze spikes → false wall → **Stillness** glyph. Halfway down, a small wall of eyes in the right wall hides the Tantrum. |
| **F3H The Tantrum** (hidden, "Anger in Fear") | A small red shape throwing a fit: Charge (wind-up shake) and Stomp (shockwave). Faster as it's hurt. At 0 HP it doesn't die — it curls up and cries. Full heal. Flag `tantrum_calmed`. |
| **F4 Audience** | Long hall. Five ceiling eyes sweep cones of sight (real shadows from floating slabs). Caught = 1 HP and back to the nearest shade behind you (`respawn_point` markers). Wait in shade, Unmake across light, or go Still. |
| **F5 Approach** | Big heal, one last wall of eyes, the arena. |

## The Unspoken (boss)
A vast shape with many eyes and **no mouth**. Never makes a sound. Cycle: Reach → Whisper → Reach → Witness.
- **Reach** — a hand sweeps the arena, low (jump it) or high (walk under). It's "seen": Unmake passes through. A pale afterimage shows the path first.
- **Whisper** — words that all mean "turn back" ("go back", "not yet", "don't look", "I'm scared"…) fall from the dark, telegraphed by shadows. *Heard*, not seen: Unmake doesn't help.
- **Witness** — the great eye comes down to the floor and opens. While open, **every hit taken counts double** (`Health.incoming_multiplier`), and its gaze sweeps the floor (Unmake to let it pass). **Only a charged Strike hurts it.** Two charged hits close it; the room gets darker.
- Three phases. Then all its eyes close. Reward sequence → **Remember** (the head fades in) → still point → Sadness S1.

## The ending (reached from Sadness)
The scene still lives at `worlds/fear/ending.tscn` (its art is Fear's). The Drowning One's still point leads here. A small dark room. Someone asleep, curled in a little light — the dreamer. Walk up, speak. "...I'm here." They stir. White. Credits. Title. (A faint [E] hint appears if you wait near them for 6s.) Flag `game_complete`.

## Decisions made while building (flag anything you'd change)
- Unmake drain is 2.5s/HP because max HP is 3 (a faster drain made it nearly unusable).
- Audience catches send you to shade, not "last safe ground" — otherwise you'd respawn in the light and get caught again.
- The Tantrum gives a full heal + a flag, no ability: it's a story beat ("it was scared"), like the Party.
- The credits name Bart as the author, Claude as coding partner, and list inspirations (Hollow Knight, Silksong, Celeste, Metroid Dread, Inside Out).

## Regenerating
`python3 tools/generate_fear_art.py` then `python3 tools/generate_fear.py` (overwrites Fear scenes).
