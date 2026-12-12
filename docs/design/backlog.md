# Backlog and open questions

Deferred, not forgotten. Distilled from the original Backlog, Skills, Enemies and Items docs (May 2026) plus the "deferred" notes from the PR #1–#10 build. Design something when it's next, not before.

## Content

- **Joy as the most-revisited world.** Joy should open up on return visits as heavier verbs arrive. Candidate enemies: **Bouncer** (a positional contact threat), **Twirler** (Joy's only ranged enemy, a small cousin of the Reveler), **Streamer** (an unkillable swing-puzzle). Backtrack-only enemies that only exist once a later verb is owned: **Smile** (needs Unmake), which reveals a wrong layer under Joy, and **Lingerer** (needs Remember), invisible memory-figures. (The Tantrum ended up in Fear instead.)
- **Anger:** **Stillburn**, a backtrack enemy that needs Linger.
- **Sadness:** **Drifter**, an ambient enemy that can't be killed. **The Returned** (needs Voice).
- **Fear:** **Outline** (a silhouette tied to the camera, banished with Unmake) and **Shape** (closes in when you look away). **Reflection** is a backtrack enemy that needs Voice, and a soft-cut candidate.
- **Remaining hidden encounters:** other "X in Y" pairings are undesigned.

## Systems (patterns already designed)

- **Reactive deaths:** each enemy gets `play_death(cause)`, so the death fits the verb that killed it. Example: a Hugger killed by Strike reacts with shock. Purely visual, but it adds a lot of tone.
- **Backtrack-tier guard:** an `AbilityManager.has()` check in `_ready()`. If the verb isn't owned, the enemy is removed with `queue_free`.
- **Uncatchable enemies:** no hurtbox that listens for `player_attack`, so trying harder can't break the encounter.
- **Voice vocabulary:** which words exist, where you overhear them (via Remember), and what each one does. This would be the most expensive subsystem in the game. Voice currently says one line.
- **Memory anchors:** Remember plays back "what was here before", including retroactive anchors in Joy and Anger.
- **Travelling merchant** between worlds, where fragments become spendable. Speculative wares: Compass shard, Soft tongue, Wax skin, Quiet step, Anchor stone.

## Glyphs not yet built

Anger: Counter, Hot blood, Cinder. Sadness: Pas (a sideways glide that ignores resistance), Tide, Drown, Echo of an echo, Procession. Fear: Hollow, Companion, Final word. Joy: Resonance.
(Built: Feather, Buoyant, Magma walk, Stillness.)

## Polish

- World reorder follow-ups (deferred): F1 could get a Fear-native crossing instead of plain ledges; Sadness could use the head it now arrives with (memory platforms, false walls are unused since F1 changed); the ending scene could move out of `worlds/fear/`; retune Fear/Sadness difficulty after Bart's play-test (Fear was tuned as the finale).

- Hugger: bear silhouette, breathing on approach, hand squish on grab, footsteps, squelch and sigh.
- Reveler: particle dissolve on defeat; camera shake on Slam.
- Legs flexing on jump.
- Specter: a real art pass on the Fear glimpse; drone and chuckle audio.
- Furnace limb-anchors that a charged Strike can destroy.
- Joy palette shifts: desaturation in the Hollow, slight oversaturation in the Approach, Reveler phase tints.
- Map: the pool's surface briefly shows another place the first time fast travel becomes possible (the wordless hint for "press Down"). Deferred.
- Map: a sink/surface animation and sound of its own for fast travel (today it reuses the rest sound and a fade). Deferred.
- Map: pins you place yourself. Deferred.

## Open questions

- **What does the final form look like** beyond mouth and eyes? It should feel earned, not spectacular.
- **What does the blob carry between worlds besides form?** Tone, memory, words?
- **Joy still point: pool or bathtub?** The demo uses a pool; the bathtub is funnier.
- **Does the Specter encounter change the nearest still point?** Maybe ambiently (palette, sound).
- **Fragment score:** how and where it's shown.
- Resting at still points: currently unlimited and bench-style (stand in the pool and press Up). Revisit during difficulty tuning.
