# World 04 — Sadness (as built, PRs #7–8; moved to last in the world reorder)

The last world. Slow, heavy, beautiful. The world pushes back. Linger is the verb, and the Drowning One gives the last piece of form: **Voice** (mouth and open eyes). Its still point leads to the ending.

## Abilities in play
- Arriving from Fear with: Swipe, Legs, Slam, Strike, Arms (wall cling/jump), Unmake, Remember (the head), and Stillness if found.
- **Linger** (V / pad RB, taught by the Mirror): a ~0.35s pirouette leaves an echo for 3s; press again to snap back (brief i-frames). Echoes weigh light plates, absorb one hit, anchor you against currents.
- **Voice** (Drowning One reward): mouth and open eyes. Used by the ending ("...I'm here."); see `world-03-fear.md` for how Voice works.

## Rooms
| Room | Content |
|---|---|
| S1 Shore | Arrival from the Unspoken's still point. Rain, a headwind current (dash through it), 2 Weepers, a 140px cliff (charged jump + mantle) |
| S2 Flooded Chamber | **The Mirror**: replays your path 2s late; hit it 3 times (it leaves echoes) → Linger. Your own echo in its path dissolves it → gate opens |
| S3 Scales | Two light plates (blob + echo) open the climb; REST still point; a gust over the upper gap (dash-jump against it); a second plate pair opens the Party passage |
| S3P The Party (hidden) | **Joy in Sadness**, see below |
| S4 Procession | Endless hooded figures walking at you (2.6s cadence, waves of 5, one 3s pause that punishes contact). Uninjurable: dash through them (i-frames), wait in the gaps |
| S5 Descent | Down through an undertow, Weepers |
| Arena | **The Drowning One**: Tide Pull (anchor with an echo), Old Song (sinking columns), Hand Reach (slow; caught = held, breaking free costs 1 HP). If the hand closes on an echo it is held open: Strike it. 3 windows. Telegraphs lengthen each phase |

## Joy in Sadness: "The Leftover"
A balloon from the Reveler's party that never got the news, in a room that's far too warm (Joy tiles and sky inside Sadness). It greets you: "...SMILE!"
- **Walk to it:** it embraces you and holds on too long, then "...you used to be FUN." and it pops into confetti.
- **Walk away:** it follows, deflating. "...nobody stays."
Both end back in S3 with the passage sealed (`party_sealed`). Nothing is granted.

## Decisions made while building
- REST still points now need **Up** while standing in the pool (bench-style); walking through no longer rests you. World-end still points still trigger on arrival.
- Procession is a "pass through" gauntlet in side view: figures walk toward you; the verbs are dash i-frames, waiting in gaps, and Linger to retreat.
- Drowning One damage = Strike / Swipe / Slam on the echo-held hand (spec: "a window to act").
- Mirror contact doesn't destroy echoes (`spares_echoes` group), so it can recognise yours.
- Deferred: Pas, Tide, Drown, Echo of an echo, Procession glyphs; the Returned (needs Voice).
