# Collectibles

What the blob can find, what each thing is for, and where the first ones are. The blob has no inventory: it absorbs things, and every collectible changes the blob or the world rather than a list in a menu. Full design and reasoning: the Claude Doc "Formless collectibles design" (https://claude.ai/artifact/FEAeZsCMHhsoT23JcqyBqV).

## The five kinds

| Kind | What it gives | How many | Code |
|---|---|---|---|
| Fragments | Currency, spent at the Hoarder. Never lost on death. | ~110 placed, +1 per enemy kill | `pickup.gd` kinds 0–2, `WorldState.score` |
| Pulse shards | 3 shards = 1 extra health pip, from 3 up to 6 | 9: one first-visit per world, four behind return locks, one sold | `pickup.gd` kind 5, `Health.add_pulse_shard()` |
| Keepsakes | An object from the dreamer's life; shows on the pause shelf and in the ending room | 12, three per world (one first-visit, two behind return locks) | `pickup.gd` kind 6 + `keepsake_id`, `worlds/common/keepsakes.gd` |
| Glyphs | A hidden passive skill, never explained | 4 (Feather, Buoyant, Magma walk, Stillness) | `glyph.gd` |
| Heals | Health on the spot | as placed | `pickup.gd` kinds 3–4 |

Fragments and heals take their world's colour (sunbeam, ember, pale violet, rain). Keepsakes keep real-world colours on purpose: they come from outside the dream.

## Pulse shards

The HUD shows `Health.max_hp` pips plus a see-through "next pip" that fills by thirds. A new pip arrives full and tops health up. Shards are saved with the run. Death still reloads the room at full health, so extra pips matter inside a hard room or boss fight, which is where they should.

## Keepsakes

Ordered by the dreamer's age, one life stage per world:

| World | First visit (placed) | Return trip | Return trip |
|---|---|---|---|
| Joy (childhood, first love) | wind-up toy | favourite meal | photo of two people holding hands |
| Anger (growing up) | cracked, glued mug | crumpled letter | key on a snapped ring |
| Fear (the warning signs) | night-light, off | unopened envelope | hospital visitor's badge |
| Sadness (the loss) | the photo, torn in half | dinner for two, one plate untouched | the toy, worn out |

Echoes: photo → torn photo, meal → dinner, toy → worn toy. The pause shelf shows all twelve in age order (missing ones as faint shadows). The ending room shows every keepsake found; the night-light is on, and if both photos were found the torn one is taped back together.

## The Hoarder

A silent heap of a blob by the first still point of Anger (A3 Vents), Fear (F3 Stair) and Sadness (S3 Scales). Stand on a ware and hold Up to buy. Prices are shown as chips (big = 10, small = 1).

| Ware | Price | Effect | Offered in |
|---|---|---|---|
| Lantern seed | 30 | False walls and rare pickups (caches, shards, keepsakes) shimmer | Anger, Fear, Sadness |
| Pulse shard | 45 | One of the nine shards | Fear, Sadness |
| Last gift | everything you hold | Sadness only: stand at the Hoarder and hold Up. Once given 20 in total, it settles into a small sitting figure. | Sadness |

## First-visit placements

| Room | Item | Why there |
|---|---|---|
| Joy Climb | Pulse shard on G2, on the detour to Feather | seen from the climb, off the main path |
| Joy Long Stretch | toy, on the Buoyant ledge | the hardest reach in Joy |
| Anger Ash Run | Pulse shard over the second lava pit | a risky jump for a reward |
| Anger Ash Run | mug, beside the medium chip over the first pit | reached with a Slam dash |
| Fear Watcher | Pulse shard over the spikes past the Watcher | risk while being watched |
| Fear Tantrum (hidden) | night-light, behind the Tantrum | rewards finding the hidden room |
| Sadness Shore | Pulse shard inside the headwind | crossed against the current |
| Sadness Party (hidden) | torn photo, past the Leftover | rewards finding the hidden room |

Return-trip shards, keepsakes and caches go behind the connected map's return locks (see the map design).
