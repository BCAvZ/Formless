# Bosses and mid-bosses

Design reference, condensed from the original Bosses doc (May 2026). For **what was actually built**, the world docs (`world-02-anger.md` and so on) and the code take precedence. Where the two differ, the "as built" note says so.

**Patterns (locked):** the world boss is the emotion itself. Every world boss has 3 HP, 3 phases and 3 attacks, and its phases are visible on its body. A mid-boss either *teaches* a verb (its behaviour shows the move and the player learns by imitating it) or acts as a *wall* that tests the verb the player just learned.

---

## Joy

**The Hugger** (mid-boss, teacher). A teddy-bear-like creature that wants to hold the blob. It walks up and locks the blob in an embrace. It isn't hostile, just suffocatingly affectionate. The player escapes by firing an attack, which teaches **Swipe**. One-shot: it doesn't come back after respawn.

**The Reveler** (world boss). Joy that doesn't know when to stop: bouncy, bright, always smiling. Its phases go cheerful, then frantic, then desperate. Attacks: Bounce Slam, Confetti Burst, Embrace. It can only be damaged while it pants after an attack. On its own it reads as a friendly cartoon; in context, it's what keeps the blob from leaving Joy. Reward: **Legs**, discovered rather than granted.

## Anger

**The Charger** (mid-boss, teacher). A heavy four-legged creature in a narrow corridor. It paws the ground (~0.6 s telegraph), charges until it hits a wall, then staggers. The player dodges three charges and learns **Slam** by imitating it. It is spent, not killed.

**The Slag-king** (mid-boss, wall). A bloated, half-cooled lump wedged in a doorway. It never treats the blob as an opponent, only as weather. The player Slams off its crust, then hits the molten core before the crust re-cools. Floor vents fire throughout and lava waves roll across. When beaten it cools into part of the floor, so the way forward is made of what was blocking it.

**The Furnace** (world boss). An immovable iron mass embedded in the arena: the boss *is* the room. It has chain-and-flame limbs and a glowing gash for a face. It doesn't get desperate, it gets *worse*.
- *Chain Lash:* a sweeping chain. Low means jump; high means stay down.
- *Ember Spit:* arcing globs, 3, then 5, then 7 (plus one aimed shot in phase 3).
- *Vent Roar* (phase 3): it inhales, then fire fills the upper arena.
- *Defeat:* Slam the core while it inhales. Reward: **Strike + Arms**. As built: the core sits at floor height so a grounded dash reaches it, and the limb-anchors were deferred.

## Fear (world 3, the guardian)

Fear stands in front of grief and tries to scare the blob away before it can reach it.

**The Watcher** (mid-boss, teacher). Tall, one eye, harmless. It fades and walks through a wall of eyes. The player watches it cross and learns **Unmake**. It's gone when the player looks back.

**The Audience** (mid-boss, wall). A long dark hall of unmoving figures whose eyes sweep cones of sight. Being seen hurts. Shade, Unmake and Stillness get the player across. This is the first encounter that punishes raw movement, and there is no triumph at the end. As built: getting caught costs 1 HP and sends the blob back to the nearest shade.

**The Unspoken** (world boss). Many eyes, no mouth, never makes a sound. A tall, incomplete silhouette that's mostly dark. Its cycle is Reach, Whisper, Reach, Witness.
- *Reach:* a hand sweeps the arena. Unmake passes through it. A pale afterimage shows its path first (this used to need Remember; now it's part of the telegraph).
- *Whisper:* words that all mean "turn back" ("go back", "not yet", "don't look", "I'm scared") fall from the dark. They are heard, not seen, so Unmake doesn't help.
- *Witness:* the great eye opens on the floor. Damage taken counts double. Only a charged Strike hurts it.
- *Defeat:* charged Strikes during Witness. Reward: **Remember** (the head). Once Fear is faced, the blob can remember what it was guarding.

## Sadness (world 4, the last)

**The Mirror** (mid-boss, teacher). A pale double of the blob that replays the player's movement two seconds late. Hitting it leaves echoes. The player learns **Linger**, and the Mirror dissolves gently when its path meets the player's own echo. It's a recognition, not a kill. No music, only ripples.

**The Procession** (mid-boss, wall). An endless line of grey figures that never look at the blob and can't be hurt. Contact damage is incidental, the way wind is. The cadence breaks into dense waves, and once the whole line pauses for about 3 s: a gift and a trap. The boss isn't the figures; it's the indifference. As built: the figures walk *toward* the player in side view, and the player gets through with dash i-frames, by waiting in the gaps, and with Linger.

**The Drowning One** (world boss). Vast, underwater, head bowed. The camera can never frame all of it. It is the slowest fight in the game, with choral music and long silences. In each phase more of the body rises into view, and in phase 3 it finally looks at the blob. Its telegraphs get *longer* over the fight, not shorter.
- *Tide Pull:* a current drags the blob toward it. Anchor with an echo.
- *Old Song:* slow columns of sound-pressure sink through the arena.
- *Hand Reach:* a slow hand closes where the blob was. Getting caught means being held, and breaking free costs 1 HP.
- *Defeat:* when the hand closes on an echo, it is held open. That opens a window to strike. Three windows. It doesn't die, exactly; it looks up and hands something over. Reward: **Voice** (mouth and open eyes). It is the last boss: after grief, the blob can speak.

---

## Hidden encounters ("X in Y")

- **Fear in Joy: the Specter** (Joy, the Hollow cave). Built. It ends the same way on either branch, and recognition stays private.
- **Joy in Sadness: the Leftover** (Sadness, the Party). Built; see `world-04-sadness.md`.
- **Anger in Fear: the Tantrum** (Fear, F3H). Built; see `world-03-fear.md`.
- Other pairings (Sadness in Anger, Fear in Sadness, …) are undesigned. Decide which are worth making.
