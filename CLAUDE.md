# Formless — instructions for Claude

Formless is a 2D metroidvania in **Godot 4 (GDScript)**. A formless blob (a dream trying to become real) crosses four emotional worlds — **Joy, Anger, Sadness, Fear**. Each world boss *is* the emotion, and beating it adds a body part: Legs → Arms/Hands → Head → Mouth/Eyes (Voice). Internal file names sometimes say "MetriodDreamia" — same project.

Owner: **Bart** (Netherlands). SaaS engineer (Java/React), first game.

Read these before starting any task:
1. `docs/STATUS.md` — where things stand and what's next
2. `docs/DECISIONS.md` — locked calls and hard-won lessons. Don't re-open them unless Bart asks
3. The design doc for the area you're touching (`docs/design/`)

---

## How we work now (Dec 2026 onward)

**Bart no longer writes or edits code.** Claude does all implementation. Bart is the **director and play-tester**: he sets direction, makes taste calls, plays builds, and merges PRs.

What that means for every thread:

- **Do the whole job.** Write the code, the scenes, the tests. Never ask Bart to paste files, edit scripts, or wire nodes in the editor. If something truly can only be done in the Godot editor, say exactly why and give the shortest click-path.
- **Prove it before handing it over.** Run the headless tests (below) and add tests for new behaviour. A PR isn't ready until tests pass.
- **Hand Bart something to play, not something to read.** End every piece of work with a short **"How to play-test this"** list: what to load, what to do, what he should see. 3–8 steps, plain language, no code.
- **Report in plain language.** What changed for the *player*, then (briefly) how. Bart wants to learn, so add one or two sentences on the *why* when there's a genuinely useful game-dev idea behind a choice (e.g. "coyote time = a few frames of grace after leaving a ledge, so jumps feel fair"). Teach, don't lecture.
- **Decide small things yourself.** Bart gives wide latitude on design ("you decide, surprise me"). Make the call, list it under "Decisions made (confirm or change)" in the PR. Only stop and ask for things that are expensive to undo or change the game's tone/story.
- **Decisions first, then build.** For anything design-heavy: state the decision and reasoning in a few lines, then implement.
- **Judge every gameplay feature against the golden rules** (`docs/design/golden-rules.md`). Feature PRs include a short "Golden rules check" (pass / tension / fail per rule touched). A fail on feel or fairness (rules 6–7) blocks the PR; any other fail must be a deliberate, listed decision.
- **Defer explicitly.** Polish that isn't needed now goes into `docs/design/backlog.md` with one line — "deferred", not "forgotten".
- **Keep docs true.** Docs describe what's *shipped*, not what's planned. Update `docs/STATUS.md` (and the relevant design doc) in the same PR as the change. Move resolved questions into the body text instead of leaving them as open questions.

## Where work happens

- Repo: `BCAvZ/Formless`. One thread = one branch = one PR.
- Branch names: `claude/<short-topic>`. Branch from `main` unless the task says to stack on another branch.
- **Never merge, force-push, or rewrite `main` without Bart's go-ahead.** Bart merges.
- The full game currently lives in **10 stacked PRs (#1–#10)** that must be merged in order. See `docs/STATUS.md` before branching — if those aren't merged yet, new game work probably needs to stack on the top branch (`claude/audio-polish`), not `main`.

## Running and testing

```
# all tests, headless
godot --headless --fixed-fps 60 res://tests/test_runner.tscn
# only tests whose name contains "boss"
godot --headless --fixed-fps 60 res://tests/test_runner.tscn -- boss
```
Tests live in `tests/suites/` (route bots, fight bots). With screenshots: drop `--headless` and run under `xvfb-run`.

Room/art/audio generators live in `tools/` (Python). **Re-running a scene generator overwrites those `.tscn` files** — once a room has been hand-tuned, edit the scene, don't regenerate it. See `tools/README.md`.

## Code conventions

- Beginner-readable: simple, well-commented GDScript. Clear over clever.
- Composition: the Player is a tree of small component nodes (one per verb); `player.gd` is a thin coordinator.
- Scene tree node names are **Capitalised** (`Swipe`, `Hop`, `PlayerModel`, `LegsModel`).
- Scene references via `@export` (PackedScene, or `@export_file` where scenes reference each other both ways) — **no hard-coded `preload()` paths**.
- Cross-scene state lives in autoloads (AbilityManager, Health, WorldState, SaveGame, Transition).
- Files grouped by feature (`player/`, `enemies/<name>/`, `worlds/<world>/`), not by type.
- Moving/renaming files: do it so Godot references stay intact (update every `res://` path and `.uid`), and run the tests after.

## Design north star

- **Show, don't explain.** Story through environment, behaviour and sound. One short line of text at most per story beat. Silence is valid.
- **Feel:** the weight of Hollow Knight, the responsiveness of Celeste, the verticality of Silksong.
- **Tone:** melancholy that's earned, not imposed (Expedition 33). Each world readable within five seconds by colour and behaviour alone.
- **Bosses** = the emotion itself. Three HP, three phases, three attacks. Role-names for world bosses (the Reveler, the Furnace, the Drowning One, the Unspoken); plain behavioural names for mid-bosses (Hugger, Charger, Mirror…).
- **Teaching pattern:** a creature's behaviour teaches each new verb; the player learns by imitation, not tutorial text.

Full vision: `docs/design/vision.md`.

## Docs map

| Doc | What's in it |
|---|---|
| `docs/STATUS.md` | Current state, PR stack, next steps |
| `docs/DECISIONS.md` | Locked decisions + technical lessons |
| `docs/design/golden-rules.md` | The 12 rules every gameplay feature is judged against, with the why |
| `docs/design/golden-rules-scorecard.md` | First scoring of the built game against those rules (Dec 2026) |
| `docs/design/vision.md` | Premise, transformation arc, inspirations, design principles |
| `docs/design/bosses.md` | All bosses and mid-bosses: concept, feel, attacks, defeat geometry |
| `docs/design/world-02-anger.md`, `world-03-sadness.md`, `world-04-fear.md` | Each world as built |
| `docs/design/spec-build-s8-s10.md` | Joy world / Reveler / Legs build notes + play-test checklist |
| `docs/design/art-style.md` | Art rules and palettes |
| `docs/design/roadmap.md` | The 10-PR roadmap and the Silksong movement mapping |
| `docs/design/backlog.md` | Everything deferred, open questions |
| `README.md`, `ASSETS.md`, `tools/README.md` | Player-facing overview, asset provenance, generators |
