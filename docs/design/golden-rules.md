# Golden rules: how we judge a gameplay feature

Twelve rules for Formless, distilled from how the genre's best games were made (Hollow Knight, Silksong, Metroid Dread, Celeste, Ori) and from what their makers have said about it. Every new gameplay feature (a verb, an enemy, a boss, a room, a system) gets checked against them before it ships. The first scoring of what's already built lives in `golden-rules-scorecard.md`.

They're opinionated on purpose. A rule that can't fail a feature isn't a rule.

## How to use this

1. **Before building** a gameplay feature, read the rules it touches.
2. **In the PR**, add a short **"Golden rules check"**: each rule the feature touches, scored **pass / tension / fail**, with one line on why.
3. **A fail on rule 6 or 7 (feel, fairness) blocks the PR.** Those are what make a player put the controller down.
4. **Any other fail is allowed only on purpose**: name it under "Decisions made (confirm or change)" with the reason. Breaking a rule deliberately is design; breaking it by accident is a bug.
5. **When a rule and the vision clash, the vision wins** (`vision.md`, `DECISIONS.md`). Example: having no real jump before Legs is a deliberate weakness that breaks the letter of rule 6, and it stays, because the Legs moment is the point.

---

## The world and the map

### 1. A verb is a new way to play, not a key
Every ability must do at least two of these three: open new **routes**, change **combat**, say something about the **story**. A double jump that only reaches one ledge is a key, and keys are forgettable.

*Why:* The thrill of a metroidvania is the world getting bigger *because you changed*. If a power-up only opens one door, the player forgets it the moment they're through. Hollow Knight's Vengeful Spirit is a weapon, a way to pop switches from a distance, and (with its kickback) a way to reach ledges early. Josh Bycer puts it plainly: upgrades that only matter in one section are the genre's classic mistake.

*Check:* Name three places outside its home room where the verb matters. Can you?

### 2. The world remembers what you can do
Places you've already been should offer something new when you return stronger: a secret, a shortcut, an enemy you can now beat, a new reading of the place. Backtracking is a reward, never a tax.

*Why:* This is the core loop of the genre. "I saw that ledge an hour ago, and now I can reach it" is the feeling players come for. If the old world never changes, a metroidvania quietly becomes a linear platformer with a long hallway.

*Check:* After this feature ships, is there a reason to go back somewhere?

### 3. Show the lock before the key, and keep the key nearby
Let the player *see* what they can't reach yet (a ledge, a sealed wall, a glint) before they get the verb that reaches it. Put the first lock a new verb opens close to where it's learned.

*Why:* A visible, unreachable thing plants an itch, and the moment the verb arrives the player scratches it themselves. That's the "aha" without a tutorial. Metroid Dread keeps players oriented by putting most locks near their keys and by giving each new ability one obvious lock that moves you forward, so you never forget what the new power is *for* (Mark Brown, *Boss Keys*).

*Check:* Where does the player first see what this verb will open? Is it before they get it?

### 4. Lost is fine, stuck is not
Getting lost for a minute while exploring is part of the fun. Being stuck with no idea what to do next is a bug. Use landmarks, colour, light, sound and breadcrumbs (a pickup, a glimpse of an enemy) to pull the player along. If the world gets big enough, give them a map.

*Why:* Team Cherry say Hollow Knight asks the player for "a lot of faith" that wandering will pay off, and that only works because almost every wrong turn reveals something. Metroid Dread uses one-way drops and doors to keep you in a small section at a time, so "lost" never means "lost in the whole game".

*Check:* A new player stands at this spot. Within ten seconds, can they guess where to try next?

### 5. Short walk back, and rest before the storm
After a hard stretch, open a shortcut back to the last rest point. A rest point sits right before every boss. After death, the player should be back in the action in seconds, not minutes.

*Why:* Repetition you didn't choose is the cheapest way to make a player quit. A shortcut (a door that only opens from the far side, a lift that comes down) also turns a hard climb into something you *conquered*: the world itself acknowledges it. A rest point before a boss means every retry is spent learning the boss, not re-walking a corridor.

*Check:* How many seconds from death to the thing that killed you?

## Feel and fairness

### 6. Great to play from minute one, and quietly on the player's side
The controls feel good in the first room, before any upgrade. Then fudge every timing and position window a little in the player's favour: coyote time, jump buffering, corner correction, generous wall-jump distance, hurtboxes slightly smaller than the sprite.

*Why:* Maddy Thorson (Celeste) says all those hidden tricks are about "widening timing or positioning windows, so that everything is fudged a tiny bit in the player's favor," and that's why a very hard game can still feel kind. The player never notices forgiveness; they only notice its absence, as "that wasn't my fault".

*Check:* Did the player ever press the right button and not get the move? Then it's our bug.

### 7. Every hit is readable
Every attack has a tell (a wind-up, a sound, a colour flash) that's longer than the player's reaction time, and a hit always shows *why* it landed. Damage sources look dangerous; safe things look safe. Same rule, every time.

*Why:* A player who knows why they died tries again. A player who doesn't, quits. The tell is the contract: "watch me and you'll be fine". Breaking it once (an attack with no tell, a decoration that hurts) makes the player distrust everything after it.

*Check:* Show a clip of the hit to someone who's never played. Can they say what to do differently?

### 8. A boss is an exam on what you just learned
A boss tests the verbs the player has, especially the newest one. Its patterns are learnable: the boss decides what it does, telegraphs it, then commits. Each death should teach one thing.

*Why:* The best bosses feel like the summary of the area before them. Team Cherry reworked Silksong's bosses so that they "decide what they want to do and then move into the correct position to do it," instead of reacting to wherever the player is. That makes them more readable *and* more aggressive. Formless's 3 HP / 3 phases / 3 attacks rhythm already fits this: three attacks is a pattern a player can learn in a few tries.

*Check:* After three deaths, can the player name the boss's three attacks and an answer to each?

## Learning and pacing

### 9. Teach, test, twist
Introduce each new thing safely (where failing costs nothing), then test it with a little pressure, then twist it (combine it with something old, or flip it). Never explain what you can show.

*Why:* This is Nintendo's classic four-step level structure, and it's how Formless already teaches verbs: the Hugger *shows* Swipe by holding you. Players remember what they figured out far better than what they were told, and the twist is what keeps a mechanic interesting after the first use.

*Check:* Where is this thing introduced, tested and twisted? Is any of that done with text?

### 10. Contrast, and cut what doesn't earn its place
Alternate tension and release: a hard room, then a quiet one; a fight, then a view. Every room needs a reason to exist (a lesson, a secret, a story beat or a breather). Anything that doesn't have one gets cut or merged.

*Why:* Intensity only reads as intense next to calm. Team Cherry cut a whole area (the Bone Forest) partly because "the game's already quite overwhelming for some players." Less, but every piece deliberate, is what a first game can actually finish and polish.

*Check:* In one sentence, why is this room here?

### 11. Curiosity always pays, and clever players get to cheat
Every off-path detour ends in something worth it: a glyph, a heal, a story beat, a view. And if a player finds an unintended skip, leave it in unless it soft-locks the game.

*Why:* If curiosity sometimes ends in an empty dead end, players stop being curious, and exploration dies. William Pellen's policy on Hollow Knight's sequence breaks was "leave it in, unless there's a specific reason not to": the few players who find them feel brilliant, and nobody else is harmed.

*Check:* What does a player get for going here? Would *you* turn back for it?

## Formless's own rule

### 12. The mechanic *is* the emotion
Every verb, enemy and boss should feel like its world's emotion in the hands, not just look like it. Joy overwhelms by smothering, Anger demands commitment, Sadness pushes back and slows you, Fear punishes being seen.

*Why:* This is what makes Formless *Formless* rather than a generic metroidvania. Celeste's chapters work because the climb *is* the anxiety; the mechanics carry the story, so the text doesn't have to. It's also the most powerful form of "show, don't tell" we have.

*Check:* With the art turned off, could you guess which world this feature belongs to?

---

## Sources

- Mark Brown, *Game Maker's Toolkit / Boss Keys* (YouTube): "Why You Didn't Get Lost in Metroid Dread" and "The World Design of Hollow Knight"
- PC Gamer, [How to design a great Metroidvania map](https://www.pcgamer.com/how-to-design-a-great-metroidvania-map/) (Ari Gibson and William Pellen of Team Cherry)
- Game Developer, [How the Hollow Knight devs mapped out their metroidvania](https://www.gamedeveloper.com/design/how-the-i-hollow-knight-i-devs-mapped-out-their-metroidvania-)
- GamesRadar, [Silksong reworked how bosses pick their attacks](https://www.gamesradar.com/games/platformer/compared-to-hollow-knight-silksong-reworked-how-the-bosses-pick-their-attacks-and-suddenly-i-realize-why-i-got-crushed-so-often) (William Pellen)
- Maddy Thorson, [Celeste & Forgiveness](https://maddymakesgames.com/articles/celeste_and_forgiveness/)
- Josh Bycer, [The Foundation of Metroidvania Design](https://www.gamedeveloper.com/design/the-foundation-of-metroidvania-design) (Game Developer)
