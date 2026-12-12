# Golden rules scorecard: first pass (2026-12-12)

Everything already built (PRs #1–#10), scored against `golden-rules.md`. Scored from the design docs and the code on `claude/audio-polish`, **not from play-testing**, so rules 6 and 7 (feel, fairness) are provisional until Bart has played it.

**Pass** = follows the rule. **Tension** = partly, or on purpose with a cost. **Fail** = breaks it.

## The headline

Formless is strong where it's most *Formless*: the verbs feel like their emotions (rule 12), creatures teach by doing (rule 9), and the bosses are exams on the newest verb (rule 8). That's the hard part, and it's done.

Where it's weakest is the *metroidvania* part. Three findings matter most:

1. **The world doesn't remember you (rule 2: fail).** Each world is a one-way chain of rooms, and a world's last still point carries you forward for good. You can never return to Joy with Legs, Slam or Unmake. Inside a world there's barely any return either (the one real example: the A1 cache that needs Slam from A2). Today Formless plays more like Celeste's chapter structure than like Hollow Knight. The backlog already wants "Joy as the most-revisited world"; this is the evidence for it. **Bart's call (2026-12-12): full metroidvania.** The worlds will connect into one map with a map screen and fast travel. Not built yet.
2. **Some verbs are keys, not ways to play (rule 1: tension).** Slam, Linger and Unmake are excellent: each one moves you, fights for you and means something. Stillness, Remember and Voice each do one or two narrow jobs. Voice is fine as the final word (it *is* the thesis), but Remember deserves more places to matter.
3. **Death costs almost nothing, so resting means little (rule 5: pass, with a side effect).** Dying reloads the room at full health. That's the Celeste model, and it makes the runback rule an easy pass. The side effect: heal pickups and mid-world still points barely matter, because death already heals you. That's coherent, but it should be a decision, not an accident.

## Feature by feature

| Feature | Rules | Score | Why |
|---|---|---|---|
| **Movement controller** (accel, apex hang, fall cap, fast-fall) | 6 | Pass | Coyote time and jump buffer (0.1 s) on both Hop and Legs; Silksong-style feel. No corner correction found in code; add it if play-testing shows head-bonks. |
| **Hop-only Joy** (no jump before Legs) | 6 | Tension (on purpose) | Breaks "great from minute one" deliberately so Legs lands. Locked in DECISIONS. Watch that Joy isn't *tedious* in play-test. |
| **Swipe**, taught by the **Hugger** | 1, 9, 12 | Pass | Fights and breaks blocks. You learn it by escaping a hug: teaching by doing, and joy-as-smothering in the hands. |
| **Legs** (jump, charged jump, mantle) | 1, 3 | Pass / Tension | A real new way to move. But since Joy can't be revisited, the ledges you *couldn't* reach before Legs never pay off. |
| **The Reveler** | 7, 8, 12 | Pass | Only hurtable while it pants: a clear "now!" window. Phases visible on its body. |
| **Slam**, taught by the **Charger** | 1, 9, 12 | Pass | Traversal, i-frames, brittle rock, plates, boss damage. Learned by watching a charge hit a wall. Anger = commitment. |
| **The Slag-king** | 8, 10 | Pass | Tests Slam under pressure; it cools into the floor you walk on. Great environmental storytelling. |
| **Strike + Arms** (melee, heavy swing, pogo, wall cling/jump) | 1 | Pass | Changes both fighting and climbing. |
| **The Furnace** | 7, 8 | Pass | Low lash = jump, high lash = stay down: one clear rule. Inhale = window. Exam on Slam. |
| **Linger**, taught by the **Mirror** | 1, 9, 12 | Pass | The best verb in the game by these rules: plates, currents, absorbing a hit, snapping back, and the boss. Grief as leaving a trace of yourself. |
| **Currents, plates, gusts** | 9, 12 | Pass | Sadness literally pushes back. |
| **The Procession** | 7, 12 | Tension | Indifference as a gauntlet is a great idea. Risk: during the 3 s pause, contact is punished. The figures stopping is itself a tell, but play-test whether players read it as "safe" or "danger"; if they guess wrong, add a sound cue. |
| **The Drowning One** | 8, 12 | Pass | Tests Linger; telegraphs *lengthen*, which is sadness in a mechanic. |
| **Remember** (memory platforms, false-wall outlines, afterimages) | 1, 2 | Tension | Three uses, but all in Sadness/Fear. It's the perfect backtracking verb ("see what was here before") and no earlier world uses it. |
| **Unmake**, taught by the **Watcher** | 1, 6, 9, 12 | Pass | Traversal, defence, stealth. Costs health but never takes the last point: punishing on purpose, never cruel. Fear-only for now. |
| **The Audience** | 5, 7, 12 | Pass | Caught = back to the nearest shade, not the start of the hall. Cones of sight are visible. |
| **The Unspoken** | 7, 8, 12 | Pass / Tension | A true final exam (charged Strike, Unmake, Remember). Witness doubles damage taken with only 3 HP: check in play-test that it reads as tense, not unfair. |
| **Voice** | 1 | Tension (on purpose) | One use: the ending. Right for a final word; the backlog's "Voice vocabulary" is the expensive fix if it should ever do more. |
| **Hidden encounters** (Specter, Party, Tantrum) | 11, 12 | Pass | Curiosity pays in story; each is the "X in Y" idea done well. |
| **Glyphs** (Feather, Buoyant, Magma walk, Stillness) | 1, 11 | Pass / Tension | Good rewards for detours. Stillness only matters in two places. |
| **Fragments** (score pickups) | 11 | Tension | Collected but never shown or spent, so they don't pull the player anywhere. Already an open question in the backlog. |
| **Death and still points** | 5 | Pass (see headline 3) | Seconds from death to retry. Still point before every boss. |
| **World structure** (one-way worlds, linear rooms) | 2, 3, 4 | Fail / Tension / Pass | See headline 1. No map, but none is needed at this size (rule 4 passes for now). Adding return routes will make a map necessary. |

## Suggested next moves

Each is in `backlog.md`; none is built.

1. **Connect the worlds into one map** (decided: full metroidvania). Design the connections, a map screen and fast travel, and give each earlier world things only later verbs reach (Legs ledges in Joy, Remember's memory platforms in Joy and Anger).
2. **Give Remember a past.** Memory anchors in Joy and Anger: places where Remember shows what was there before. Fixes rule 1 for Remember and rule 2 at the same time.
3. **Show the fragments**, or turn them into something (the merchant idea), so detours have a visible payoff.
