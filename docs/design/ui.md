# UI and HUD design

_Design direction, written 2026-12-12. This is a **spec**: it says how the UI should look and behave. What's built today is described under "Audit". When a part of this spec ships, move it into the "Built" column of the table at the end and update `docs/STATUS.md`._

Mockups are in `docs/design/ui/`. They are drawn on the real 320x180 art grid over real game screenshots. The font in them is a stand-in (Pixelify Sans); the game uses the art thread's own 5x7 bitmap font.

---

## 1. Principles

These five rules decide every UI question. If a new screen or prompt breaks one, it needs a good reason.

1. **The body is the HUD.** What the blob *is* (its form, what it can do) is shown by the blob itself, not by icons. That's why there's no form indicator or ability bar on screen. *Why:* a HUD element is a second place the eye must check. Diegetic feedback (feedback that lives inside the game world, like Dead Space's health bar on the suit's spine) keeps the eye on the action.
2. **Quiet by default, loud when it matters.** Only health and the minimap stay on screen, and the minimap hides when the drama starts. Everything else (saving, fragments, prompts) appears for a moment and leaves.
3. **One pixel grid.** All UI is drawn on the same 320x180 art grid as the world, scaled as a whole. No smooth vector UI on top of pixel art. *Why:* mixing pixel sizes ("mixels") is the most common reason pixel games look cheap; the eye notices instantly when a 1-pixel line in the HUD is finer than a 1-pixel line in the world.
4. **Readable on every world.** Every UI element has a dark rim (`#1C1630`) so it reads on Joy's bright amber *and* Fear's near-black. Test every new element on both.
5. **Never lose the player's progress by surprise.** Anything that destroys a save asks first, with the safe choice selected.

And from the vision doc, still true for UI: show, don't explain. No tutorial text. At most one short line per story beat.

---

## 2. Audit: what's there now (PRs #1–#17)

| Area | What exists | Problem | Severity |
|---|---|---|---|
| Health | 3 SVG pips top-left, empty = 20% alpha | Smooth vector on pixel art; empty pips vanish on Joy's bright sky | Medium (art thread is fixing the drawing) |
| Health feedback | Pip alpha changes, nothing else | A hit, the last-HP state and a full heal all look the same on the HUD. **Unmake drains HP over time and the HUD can't show it** | High |
| Title | Press any key / Continue + New game | **New game deletes the save instantly, no confirmation.** No settings, no quit | High |
| Pause | Resume, Restart room, Quit to title, music, sound, fullscreen, plus play-test tuning sliders | Default Godot look; debug sliders in a player menu; no **quit game** anywhere in the game (PC players need it); no controls reference; no back button handling (only the pause key closes it) | High |
| Controls | Arrows + Z X C V A F E; pad A B X Y, LB, RB, L3 | No way to see or change controls in-game. **Voice is on L3** (pressing the left stick in), which is easy to hit by accident and awkward to press on purpose. Strike and `ui_select` share pad Y | Medium |
| Prompts | None. Rest pools need "press Up" and nothing says so | A player who never presses Up never finds out they can heal and save | Medium |
| Speech | Godot default font, size 14, outline 6 | Doesn't match the pixel art | Low (art thread) |
| Saving | Happens silently at rest pools | Players don't know when it's safe to quit | Medium |
| Fragments | Counted in `WorldState`, never shown | Collecting them has no payoff on screen (an open backlog question) | Low |
| Map | None, across 29 rooms | Backtracking is hard to plan | High (Bart chose map + minimap) |
| Bosses | No health bars, phases shown on the boss | Correct, locked in DECISIONS.md. Keep it | — |

What already works well, and the spec keeps: the blob's body as the progress display, wordless creature speech, the boss phase rule, pause being blocked during transitions, the title's colour drift through the four worlds.

---

## 3. Visual language

Baseline from the art thread (`claude/pixel-ui`, PR #21): 320x180 grid, `ui/pixel_theme.tres`, the "Formless" bitmap font (5x7 capitals, 10 px line; sizes 10 / 20 / 30 only), 9-slice panels 12x12 with a 1 px dark border, pixel slider and toggle. This spec builds on that.

**Colours** (all UI, every world):

| Name | Hex | Use |
|---|---|---|
| Ink | `#FBF8FF` | focused text, the title |
| Soft | `#D9CCF7` | normal text, values |
| Dim | `#8570C4` | unfocused menu items, rims on dark |
| Lilac | `#A896E8` | health drops, focus lines, the cursor blob |
| Deep | `#1C1630` | every outline and panel fill |
| World accents | Joy `#FFE49A`, Anger `#FF8C5A`, Sadness `#8CBEF0`, Fear `#BE96FF` | world names, map rooms, glyph sockets. Never for buttons |

**Text** is lowercase everywhere except the word *Formless*. It reads softer and matches the existing "paused". Menus are words, not sentences.

**The cursor is a small blob** (7x5) that sits left of the focused item and bobs 1 px. Focus = ink text + blob; unfocused = dim text. No highlight boxes. *Why:* in a game about a blob becoming someone, the thing that "chooses" in menus should be the blob too. It also means the cursor can later take the player's current form.

**Panels** are used only when text sits on top of busy art (the self page, the confirm dialog). Menus otherwise float on a dimmed world: the paused game darkened to about 70% with Deep.

---

## 4. HUD

![HUD before and after](ui/01_hud_before_after.png)

- **Health:** three 9x9 drops, top-left, 8 px from the edges, 2 px apart. Full = lilac with a white shine. Empty = dark glass (`#3A305C`) with a 1 px dim rim. Both have the Deep outline.
- **Minimap** top-right (section 7). Nothing else is permanent: no form icon, no ability bar, no boss bar.
- **Hide the HUD** (fade 0.3 s) during the boss reward sequence, the Specter's taking, the ending, and any locked cinematic. Show it again when control returns.
- **Don't cover the player:** if the blob is inside the HUD's corner (top-left 48x24), fade the HUD to 40%.

### Health feedback

![Health feedback states](ui/02_health_feedback.png)

| Moment | HUD does | Why |
|---|---|---|
| Hit | Lost drop flashes white for 2 frames, then pops into 5 specks; the HUD shakes 1 px for 0.15 s | The flash is what the eye catches; the specks say "gone" |
| Last drop | The remaining drop pulses slowly (1.2 s) with a faint dim halo | A warning you feel, not one you read |
| Unmake | The drop being drained empties from the top down like a liquid, in step with the 2.5 s/HP drain | Without this, Unmake's cost is invisible until a drop vanishes |
| Rest / heal | Drops refill left to right, 0.15 s apart, each with a rising chime | Makes the rest pool feel like a reward, not a menu |
| Heal pickup | The refilled drop does one 2-frame white flash | Same language as a hit, opposite meaning |

### Saving and fragments

- **Saving:** when a rest pool saves, a small drop with three trailing dots appears bottom-right for 1.5 s. No word. Players learn it means "safe to quit" after seeing it twice.
- **Fragments** (resolves the backlog question "how and where is the fragment score shown"): picking one up shows a tiny shard icon and the total under the health drops for 2 s, then it fades. The total also sits on the self page. Nothing permanent.

---

## 5. In-world prompts and text

![Prompts and speech](ui/05_prompts_speech.png)

- **Prompts are a single input glyph, never a sentence.** The only prompt in the game today is the rest pool: after standing in a pool for 1 s without pressing anything, an Up glyph (keycap or d-pad, matching the last device used) floats above the blob. After the player has rested twice, it never appears again. *Why:* this is "just-in-time" teaching. It appears only when the player is already in the right place and hesitating, and it retires itself once learned.
- **New verbs get no prompt.** They're taught by creatures, as now. If play-testing shows a verb isn't found, fix the teaching creature first; add a glyph prompt only as a last resort.
- **Creature speech** stays wordless-box style: the outlined pixel font (`font_outline.fnt`), no name, no box, one line, centred above the speaker, snapped to the art grid so it doesn't shimmer while the camera moves.

---

## 6. Menus

Menu rules that apply everywhere:

- **Navigation:** Up/Down moves, wraps from bottom to top. Left/Right changes sliders and switches tabs. Confirm = Enter/Space/pad A. **Back = Esc/Backspace/pad B on every screen** (closes the pause menu from its top level).
- **Focus** is always on something when a menu opens (first item, or the last tab you used). Mouse hover moves focus; clicking confirms.
- **Hints bar** bottom-right shows the two or three actions that work on this screen, as glyphs of the **last device used** (keyboard caps or pad buttons). It switches the moment the player touches the other device.
- **Sounds:** `ui_move` on focus change, `ui_select` on confirm, a new soft `ui_back` on back.
- **No play-test tuning in player menus.** The zoom/Unmake sliders (PR #18) move to a debug overlay on F1, only in debug builds.

### Title

![Title and confirm](ui/04_title_confirm.png)

- No save: the blob, *Formless*, "press any key" (as now).
- With a save: **continue · new dream · settings · quit**. "new dream" over an existing save opens the confirm: *let this dream go? / your old one will be forgotten.* with **keep it** selected and **let go** to the right. This is the only confirm dialog in the game.
- Keep the background drifting through the four world colours. Add a soft dark fade toward the bottom so the menu text stays readable over amber.

### Pause

![Pause menu](ui/03_pause.png)

Three tabs across the top: **self · map · settings**. Switch with Left/Right (or LB/RB, Q/E). Opens on **self**.

- **self** (left: the actions; right: who you are)
  - Actions: **resume · restart room · quit to title · quit game**. When "quit to title" or "quit game" is focused, one dim line underneath says *you'll wake at the last rest pool.* No confirm needed, because nothing is lost that the player didn't expect.
  - Panel: the current world's name in its colour; every form the blob has earned, drawn with the real player sprites; the **next** form as a faint outline (a promise, not a spoiler); later forms not shown at all. Under the line: one glyph socket per world the player has reached, lit in the world colour when found; the fragment total.
- **map**: see section 7.
- **settings**: music, sound, **screen shake** (0–100%, scales every `room_camera.shake` call), fullscreen, **minimap** on/off, **controls ›**.
- **controls** (opened from settings): one row per verb the player **has earned**, with the pad button and the key side by side. Unearned verbs don't appear, so the list never spoils what's coming. Phase 2: confirm on a row to rebind it.

---

## 7. Map and minimap

**Bart's call (2026-12-12): a pause-screen map _plus_ a minimap in the HUD.** This section covers how both look and behave. What the map *contains* (how the worlds connect, fast travel at still points, locks shown on the map) belongs to the "Connect the four worlds into one map" design; follow that for data and rules.

### Pause map

- One world per page. LB/RB (Q/E) flips between worlds you've visited; it opens on the current one.
- A room appears only after you've entered it: dark fill in the world colour, 1 px bright rim, 1 px gaps where doors are.
- Symbols are kept to a minimum: **you** (the cursor blob) and **rest pools** (a small warm glow), plus whatever the connected-world design adds (seen locks, fast-travel points), each drawn as one tiny glyph. No legend.
- **Page order** follows the world order: Joy, Anger, Fear, Sadness (Bart's reorder, 2026-12-12).
- **Seams** (doorways that cross into another world): once walked, a 3 px arrow in the neighbour world's colour on the room edge, pointing off the page. Pressing LB/RB toward it lands on that page.
- **Seen locks:** a 3x3 mark, Dim until you own the verb that opens it, then softly glowing (slow 1.5 s pulse) in the world colour. No icon per verb: the player remembers what the lock looked like.
- **Fast travel** reuses this page as a picker when opened from a rest pool: rested pools are selectable (cursor blob jumps between them), LB/RB still flips worlds, confirm travels, back cancels.
- *Why:* in a metroidvania the map is a memory aid, not a guide. Drawing only where you've been rewards exploring, keeps secrets secret, and fits a dream that is remembering itself.

### Minimap

![Minimap](ui/06_minimap.png)

- **Top-right**, 56x32 art px, 8 px from the edges, so it mirrors the health corner. Dark rounded backing (Deep at ~80%) with a 1 px Dim rim, so it reads on every world.
- Shows the **current room and its direct neighbours**, drawn exactly like the pause map (same colours, same rim), at a scale where the current room fills about a third of the window. The current room gets an Ink rim; you are the cursor blob, at your real position in the room.
- Only rooms you've visited, same as the pause map. A doorway to an unvisited room shows as a 1 px gap, nothing more.
- **Fades to 40%** while the blob is under it (top-right 72x48). **Hides** (0.3 s fade) during boss fights, the reward sequence, the Specter, the ending and any locked cinematic: these are moments the screen belongs to the emotion.
- A **minimap on/off** toggle in settings, default on.
- *Why top-right and small:* the eye reads a screen from the top-left, where health is; the minimap is a glance-only aid, so it sits in the other corner and stays smaller than a single room on screen. Hollow Knight shipped without one; Silksong and Ori show that a quiet one doesn't hurt the mood if it disappears when the drama starts.

### Build notes

`WorldState` keeps a saved set of visited room paths. Each world gets a hand-placed layout resource (room scene path → rectangle on a map grid), because rooms are separate scenes with no shared coordinates. The pause map and the minimap draw from the **same** resource and the same drawing code; the minimap is just a clipped, offset view of it.

---

## 8. Controls

Proposed default layout (Phase 1 changes only the pad):

| Verb | Keyboard (unchanged) | Pad now | Pad proposed |
|---|---|---|---|
| Move / aim | Arrows | Left stick / d-pad | same |
| Hop | A | A | A |
| Swipe | X | X | X |
| Slam | C | B | B |
| Strike | Z | Y | Y |
| Linger | V | RB | RB |
| Unmake | F | LB | LB |
| Voice | E | **L3** (+ RT in PR #18) | **RT only** |
| Pause | Esc | Start | Start |
| Back (menus) | Esc / Backspace | — | **B** |

PR #18 (play-test tuning) already adds RT for Voice next to L3. The spec goes one step further and drops L3, which takes Voice off a button you press by accident while steering. Triggers are analog axes in Godot, so the input map uses a joypad *motion* event on the right-trigger axis instead of a button event.

Phase 2 (backlog): rebinding from the controls page, saved alongside audio settings.

---

## 9. For the implementer (Godot notes)

- Build menus as scenes on top of the art thread's `ui/pixel_theme.tres`, so every Button/Label/Slider gets the look for free. Don't override fonts or colours per node.
- One `InputGlyphs` helper (autoload or static class) tracks the last device used (`InputEventKey`/`MouseButton` vs `InputEventJoypadButton`/`Motion`) and returns the right glyph texture for an action. The hints bar, the controls page and the rest-pool prompt all ask it.
- Health drops: one small scene with a `level` property (0.0–1.0) so Unmake can set fractional values. `Health` needs a signal for partial drain, or the HUD polls Unmake's timer.
- Use `ui_cancel` for back, and give the pause menu `focus_neighbor` wrap or a small script that wraps focus top↔bottom.
- Tests: add a headless test that opens pause, moves focus, switches tabs, presses back, and checks the tree is unpaused; and one that "new dream" with a save does **not** delete it until "let go" is confirmed.

---

## 10. Status of this spec

| Part | State |
|---|---|
| Pixel font, panels, slider, toggle, 9x9 drops (dark-glass empty, 0..1 fill via `HUD.set_pip_fill`), blob cursor | Built in PR #21 (`claude/pixel-ui`). Menu labels there are still capitalised; switching to lowercase is part of this spec |
| Health feedback states, save indicator, fragment flash | Spec |
| Title menu + new-dream confirm, quit game | Spec |
| Pause tabs, self page, settings (screen shake), controls page | Spec |
| Rest-pool prompt, input glyphs | Spec |
| Voice on RT | Added next to L3 in PR #18; dropping L3 is spec |
| Back on B | Spec |
| Pause map + minimap | Spec (Bart chose both, 2026-12-12). Map contents come from the connected-world design |
| Rebinding, debug F1 overlay | Backlog |
