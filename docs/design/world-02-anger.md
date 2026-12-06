# World 02 — Anger (as built, PR #6)

Volatile terrain, reactive environment. Anger teaches commitment: Slam is the verb, the Furnace gives Strike + Arms.

## Abilities in play
- Arriving with: Swipe, Legs (jump 113px, charged ~225px, ledge mantle), Joy glyphs if found.
- **Slam** (Charger lesson, room A2): dash ~110px with i-frames; one air dash per jump; jump out of a dash keeps 400px/s (momentum carry); Down + Slam in the air = dive-stomp. Breaks brittle rock, presses plates, staggers.
- **Strike + Arms** (Furnace reward): melee with hitstop, held heavy swing (breaks reinforced rock), Down + Strike pogo; wall cling + wall jump.

## Rooms
| Room | Content | Notes |
|---|---|---|
| A1 Kiln Gate | Lava gap (Legs run-jump), 3 Embers, brittle-rock cache (medium fragment) | Cache needs Slam: come back from A2 |
| A2 Corridor | **The Charger** (teacher): jump three charges → Slam. Gate opens, then a brittle wall to Slam through | Flag `charger_taught` |
| A3 Vents | Tall climb, 3 fire vents, 2 Spitters, Slam plate opens the upper gate, REST still point at the foot | Flag `a3_plate_1` |
| A4 Doorway | **The Slag-king**: Slam 3 crust plates (top one needs a jump-dash), then the core twice within 7 s; lava waves roll along the floor; floor vents keep firing | Flag `slag_king_defeated`; it cools into the floor |
| A5 Ash Run | 260px lava pit (dash-jump only), wandering Chargers, Embers, Spitter, **Magma walk** glyph atop a pillar (charged jump + mantle) | |
| A6 Approach | Narrowing hall, big heal, the door | |
| Arena | **The Furnace**: Chain Lash (low = jump, high = stay down), Ember Spit 3/5/7 (+1 aimed in phase 3), Vent Roar (phase 3, fire fills the upper arena). After every attack it inhales: Slam the core. 3 hits | Reward: Strike + Arms; WORLD_END still point → Sadness |

## Enemies
- **Ember** (renamed from the doc's "Cinder" to fix the glyph name clash): 1 HP, skitters, contact damage.
- **Charger**: paw telegraph 0.6s, charge 520px/s until a wall, 1s stagger. Wandering ones can run off ledges.
- **Spitter**: wall-mounted, swells 0.6s, lobs an aimed glob; hitting it mid-swell bursts it.

## Decisions made while building
- Slam is press-to-dash (Hornet), not hold-and-release: snappier, and the hold slot stays free for later.
- Inputs: C / pad B = Slam, Z / pad Y = Strike.
- Furnace damage is Slam into the inhaling core only (spec: Slam on exposed core). The core sits at floor height so a grounded dash reaches it.
- Enemies never physically collide with the blob (collision exception); only damage areas hurt.
- Deferred to backlog: Counter, Hot blood and Cinder glyphs; Furnace limb-anchors; reactive deaths.
