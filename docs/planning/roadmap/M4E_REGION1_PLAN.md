# M4e: Region 1 comes alive

**APPROVED by the owner 2026-11-30 (19:06): "go with the recommendations", i.e. D1–D11 as recommended.** Written by the writer on 2026-11-30.
Layouts, numbers and slices are the approved starting point; slices may refine them with evidence. Gate (D10): layout slices start after the building-collision fix; dressing slices (S3, S5 and later dressing) wait for a bench run that PASSES on the owner's PC.

> **OWNER OVERRIDE of D5 (2026-11-30 19:09):** no Kenney look in the shipped game. Rimeblood gets **its own environment kit, built in Blender** (the headless pipeline in `tools/art/`, by script like `build_banner.py`, `build_hound.py`), to the concept sheets and ART_DIRECTION, with Gemini for surface textures and prop reference sheets. Kenney stays only as a **grey placeholder during the layout slices** (S1, S2, S4, S6, S7 layout work) and is removed zone by zone as the kit lands. New slice **K (the Rimeblood kit)** goes before the first dressing slice: **K1** = a small sample set (a longhouse, a palisade run, a frozen pine and 3 rocks, a ruin wall), captured at the game camera next to sheet 03 for an owner art review; only after the owner approves the style does **K2** build the full set (houses, fences, carts and sledges, logs, rocks, pines, ruins, the landmarks). The bench budget and the per-cell merge still apply. S10 (the alternative-kit spike) is dropped.

> **OWNER DECISION (2026-11-30 19:21): Tripo3D approved** as the image-to-3D tool (a sign-up tool; the owner uses his own account). Workflow: Gemini image of one object, front-on, flat even lighting, plain background → Tripo → GLB in `~/.local/share/rimeblood-agents/ai-originals/3d/` with its source image → the Blender pipeline cleans it (decimate, scale, pivot, palette, game material, collision) → `assets/AI_ASSETS.md` row naming Tripo and the plan tier. **Licence:** Tripo's help page says commercial use needs a paid plan and that Tripo keeps rights to free-plan outputs; free-plan models are placeholders only and must be regenerated on a paid plan (owner's spending call) before anything ships. To add to AGENTS.md / AI_ASSETS.md after the perf merge lands.


**Inputs (read-only):** the `wt-ui-overhaul` worktree at `79326c5`: `AGENTS.md`, `docs/GAME_PLAN.md` (cited as §n),
`docs/planning/ART_DIRECTION.md` (**AD**), `docs/planning/OWNER_BRIEF.md` (**OB**), `docs/planning/research/RIMEBLOOD_3D_BRIEF.md`
(**3D §n**), `docs/M2`–`M4C_RESULTS.md`, `docs/PLAYTEST.md`, `data/world/zones.json`, `scripts/world/` (zone, dressing, events,
overworld, square layout and dressing, every `zones/*_layout.gd`), `assets/CREDITS.md`, `assets/AI_ASSETS.md`. Also: the concept
sheets in `~/.local/share/rimeblood-agents/concepts/` (01–13; `docs/planning/ART_DIRECTION.md` has the sheet 13 update), the locked UI concept
`ui-overhaul/concepts/ui_LOCKED_combined.jpg`, `roadmap/POST_M5_ROADMAP.md`, the owner's bench results in `owner-results/`, and
`wt-perf/docs/PERF_RESULTS.md` (the perf branch, not yet merged).

**Labels.** **Shipped** (`file`): the code or data says so today. **Plan**: GAME_PLAN or another plan says so (section cited).
**PROPOSED**: my call, with a reason. **Inferred**: my reading, not stated in any source. **Estimate**: a guess, not a promise.

**Maps** (one per zone, top-down, the current walkable ground in grey under the proposal; SVG plus a PNG beside each):
[Saltwick Hold](m4e-maps/saltwick_hold.png) · [Drift Road](m4e-maps/drift_road.png) · [Blackpine Wood](m4e-maps/blackpine_wood.png) ·
[Frostgate Mill](m4e-maps/frostgate_mill.png). There is no Barrows map: the Barrows layout does not change (§3.6).

---

## In short

- **The problem is real, and it is in the data.** Each outdoor zone is one road along one centre line, and nothing else. Every
  pack, cellar door, event and waypoint sits on that road. Drift Road and Blackpine Wood are each about 470 m long and 22 m wide,
  and both run within 2–3% of a dead straight line. No bend is sharper than 26°, so on screen you always walk the same way, up and
  to the right. The ground is one flat sheet with one snow material. The props are scattered at random from a few Kenney models.
  No zone has a landmark of its own. (Shipped: `scripts/world/zones/*_layout.gd`, `zone_layout.gd`, `zone_dressing.gd`.)
- **The camera explains why it feels empty.** At the fixed 55° camera you see about 11 m ahead of the hero and about 24 m across.
  A 22 m road fills the screen edge to edge, so the trees and rocks along its sides sit at or past the frame. You can only see far
  by looking down over a drop, as Saltwick does over the glacier valley. So a landmark "visible from afar" must sit below a drop on
  the upper-left side of the screen, or announce itself with light in the fog and an icon on the map. (Inferred: worked out from
  `systems/tuning.gd`'s camera numbers; it matches PERF_RESULTS' "about 23 m of floor".)
- **The fix (PROPOSED):** keep every zone edge, id and the mill yard where they are, and rebuild the ground between them:
  - **Drift Road:** a winding main road with a **shore loop**, three short **dead ends that pay** (two cellars, the cairn event on a
    headland, a unique guarding a camp), and a landmark: **the Whale Strand**, a beached whale skeleton seen down on the sea ice.
  - **Blackpine Wood:** **two ways through** the first half (a logging track or a stream walk), a **loop to the Hollow Pine** (the
    landmark, where Free the Frozen moves), two rewarding dead ends, and **guide-rope posts** to find the way in the Whiteout.
  - **Frostgate Mill:** the straight climb becomes a **switchback** above a frozen millrace gorge, with a small spur to the sluice.
    The yard does not move.
  - **Saltwick Hold:** small changes: fix the corner the bench hero got stuck in, add a **whale-rib gate** and a **Watch Ledge**
    looking out at the wound, reserve the **Bore's plot** for M5, and add lanterns, smoke and coast props.
  - **Cellars:** four themed rooms instead of one shared room.
- **Same fights, better roads.** §7's monster totals per zone stay exactly the same. About 30% of them move onto side paths.
  - A player who sticks to the main road is about 4–5 minutes faster over the whole run.
  - A full clear takes about 2–3 minutes longer, which keeps the 60–75 minute Saltwick → Skarrow target. (Estimate.)
- **Art in M4e: textures and landmarks, one style family.**
  - **Gemini (you):** ground and material textures, plus mood concepts of the three landmarks. Not maps: image models can't draw
    an accurate layout to scale, so the layouts are the SVGs here.
  - **Kenney CC0 (already in the game):** stays the base kit for the environment. Quaternius and KayKit are in use only for
    characters. Correcting the brief: no Quaternius or KayKit *environment* kit is in the repo.
  - **Blender pipeline (headless):** builds the landmarks and new props.
  - A prioritised list of 14 Gemini prompts is in §4.4.
- **Blockers first.**
  - The **collision fix** (walking through buildings) must land before the layout slices.
  - The **bench does not pass today on your RTX 2070.** All four of your runs (2026-11-29) fail in Drift Road and Blackpine Wood.
    The perf branch's fixes are unmerged. M4e's dressing slices should wait for a passing baseline run, and must not regress it.
- **Size (Estimate):** about 30–45 agent hours in 10 small slices; about 6–8 hours of your time (two Gemini sessions, four art
  reviews, six short pad checks and one full run).
- **Your decisions:** eleven, listed in §6. Each has a recommendation.

---

## 1. Diagnosis: each zone today, from the code

### 1.1 What every outdoor zone shares (the root causes)

| # | Cause | Evidence |
|---|---|---|
| 1 | **One centre line per zone.** A zone's walkable ground is that line widened (`ZoneShape.corridor`). It has no branches, no holes, no second path | Shipped: `scripts/world/zones/zone_shape.gd` `corridor()`; `zone_layout.gd` `centre`, `walk` |
| 2 | **Packs are laid out in one dimension.** Stations every 15–20 m along the centre line, pushed sideways by 30–40% of the half width. Champions and uniques are spaced evenly by station index, not placed with intent | Shipped: `zone_layout.gd` `packs()`; `data/world/zones.json` `packs.spacing` |
| 3 | **Everything else sits on the road too.** Cellar doors stand at the road's edge, events on a widening of it, the waypoint in the middle of it. A player never chooses to leave the road | Shipped: `drift_road_layout.gd`, `blackpine_layout.gd` (`cellar_doors`, `event`, `waypoint`) |
| 4 | **Flat ground, one material.** The ground is one flat polygon with the snow shader. The trodden path follows at most 16 segments of the centre line. No height, no ground variety, no textures (the shader has no texture sampler) | Shipped: `zone_dressing.gd` `_outdoor_ground()`; `systems/look/snow_ground.gdshader` |
| 5 | **The walk's edge is an invisible wall in open snow.** The snow and trees carry on 24–30 m past the walkable edge (`shoulder`), and no tree stands closer than 2.5 m to it. So the boundary you can't cross often looks like more snow. Click there and the hero stops | Shipped: `zone_layout.gd` `TREE_CLEAR`, `shoulder = corridor(centre, 26–30)`; AGENTS.md "clicks on obstacles stop on the near side" |
| 6 | **Random props from a few models.** Seeded scatter of 6 Kenney pine models and 5 rocks; on the road, sledges, rocks, logs and "road pines" placed at random spots. Nothing is composed (no camp, no wreck site, no shrine corner) | Shipped: `zone_layout.gd` `trees()`, `rocks()`, `add_road_pines()`; `ZoneShape.inside()` |
| 7 | **No landmark per zone.** §9 asks for "one tall landmark each" (the mill wheel, a whale skeleton, the falls). Only the mill has one (its wheel), and only in its yard | Plan §9; Shipped: `zone_dressing.gd` `_mill()` |
| 8 | **The camera sees a small patch.** Pitch 55°, distance 16 m, field of view 45° (16:9). At the default zoom the ground on screen runs from about 6 m behind the hero to 11 m ahead. It is about 18 m wide at the bottom of the screen, 24 m at the hero and 33 m at the top. At the widest zoom (22 m) it is about 9 m behind to 16 m ahead, and 25–46 m across | Inferred (calculation from `systems/tuning.gd` `camera_*`); PERF_RESULTS: "the camera sees about 23 m" |

**What #8 means for a road 22 m wide:** the road fills the screen from side to side. The M4a playtest's "the zones read empty" came from
this. M4a fixed it with "road pines" and a near band of trees, not a redesign. M4A_RESULTS lists **"A less linear layout (deferred, not
built)"**, with the four steps this plan builds on (several centre lines, clearings, one loop per zone, dead ends that pay).

### 1.2 Zone by zone

Numbers are from the layout scripts. Lengths and areas are computed from the centre lines with the same corridor rule
(**Inferred** to ±2%). "Straightness" is the straight-line distance from end to end divided by the road's length: 1.00 means a ruler.

| | Saltwick Hold | Drift Road | Blackpine Wood | Frostgate Mill |
|---|---|---|---|---|
| Kind, levels (Tier I) | Town, no monsters | Outdoor, 1–3 | Outdoor, 4–7; the Whiteout zone | Stronghold, 7 |
| Road length | Fire to gate ~45 m; overlook road ~55 m | **469 m** | **467 m** | **~185 m** (climb ~110 m, then the yard) |
| Walkable width | Square 18 × 18 m, market 22 × 18 m, lane 8 m, overlook road 7–9 m | 8–36 m, **mostly 22–24 m** (36 m only at the cairn) | 8–36 m, **mostly 22–24 m** (36 m only at the event) | Climb 12–20 m; yard ~42 m |
| Walkable area | ~1,400 m² (Inferred) | ~10,300 m² | ~10,100 m² | ~4,300 m² |
| Straightness / sharpest bend | n/a | **0.99** / 19° | **0.98** / 26° | **1.00** / 10° |
| Branches, loops, dead ends | Overlook road is a cul-de-sac with nothing at its end | **None** | **None** | **None** |
| Monsters | — | 150 trash, 3 champion packs, 1 unique (Shipped: `zones.json`) | 250 trash, 5 champion packs, 2 uniques; +30% in the storm | 60 trash on the climb; the Sledge-Hound in the yard |
| Cellars, event, waypoint | Waypoint at (20, 1) | 2 cellars on the road's edge (25, −80), (−8, −318); Keep the Cairn Lit on the road (2, −238); waypoint mid-road (10, −196) | 2 cellars on the road's edge; Free the Frozen on a widening (−48, −620); waypoint (−62, −676) | Waypoint, stash, Edda, the great fire, the Barrow Door, all in the yard |
| Props (as the script requests them) | 8 houses, 17 props, 2 ward banners, ~120 grove pines, the cliff and the glacier backdrop | ~26 road spots (sledges, rocks, drifts), 30 more drifts, 36 road pines, 430 pines, 150 rocks, the sea ice | ~22 road spots (logs, pines), 16 drifts, 70 road pines, 1,270 pines, 90 rocks, 4 huts, 3 frozen streams across the road | ≤ 10 logs and rocks on the climb, 10 drifts, 580 pines, 50 rocks, 3 buildings, 1 frozen millrace |
| Landmark | The great fire; the glacier's red wound from the overlook (sheet 09) | None | None | The water wheel (in the yard only) |
| Known bugs | **A wall corner at (19.5, −8.5) by the gate lane traps the hero** (PERF_RESULTS, "Two things found on the way"). Buildings can be walked through (owner, 2026-11-30; separate fix) | — | — | — |

**Saltwick Hold** works as a town. The stash, Brannoc, Tova and Hessa are all within about 10 m of the waypoint, with the great fire 20 m away (Shipped: `saltwick_layout.gd` `places`).
It is M2's look-test square, held to sheet 03. It is plain mostly because its overlook road leads to nothing, and because it has
one warm light and no life (no smoke, no townsfolk, no coast props though §2 calls it a coast town of whale ribs and salt-crusted
boats).

**Drift Road** is a 470 m strip of identical width with the sea on its left. The sea ice and black rock lip are the only
variety (Shipped: `zone_dressing.gd` `_sea()`). Both cellars and the cairn are things you walk past, not places you go to.

**Blackpine Wood** is the same strip in pines. It is also where players farm the Whiteout for 20 minutes at a time (Plan §8), so it
gets walked more than any other zone. Its four huts and three frozen streams are the only features. The streams are 4.5 m stripes
of ice straight across the road at fixed distances (Shipped: `blackpine_layout.gd`).

**Frostgate Mill** has the region's one landmark (the wheel, sheet 03) and a good boss yard. But its climb is a dead-straight 110 m
corridor holding all 60 of its trash (Shipped: `frostgate_mill_layout.gd`).

**The cellars** are one shared 24 × 18 m room with a short stair, 2–4 random pillars, 3 torches, one pack and a chest. Only the
seed differs between the four (Shipped: `cellar_layout.gd`).

---

## 2. Level-design rules for this game (PROPOSED)

These are the rules every proposal in §3 follows. Each is meant to be checked by a test or by your pad.

### 2.1 Camera and controls
1. **Design for the 18 × 24 m patch.** Something worth seeing (a pack, a prop group, a light, a turn in the road) should come into
   view every 4–6 s of walking (6.5 m/s: about every 25–40 m). (Inferred from `Tuning.player_speed` and the footprint.)
2. **Vistas only up and to the left.** The camera looks along world −x −z. To see far, look down a drop on that side: sea ice,
   a ravine, a gorge, the valley. At the default zoom, something *D* m beyond the hero shows at the top of the screen only if it lies
   at least about 0.64 × (*D* + 9) − 13 m below the road. That is about 12 m below at 30 m away, 25 m below at 50 m, 57 m below at
   100 m. (Inferred: the frustum's top edge is 32.5° below level.) Saltwick's glacier (300 m below) and Drift Road's sea ice
   already use this.
3. **Every invisible wall must look like a wall.** Each walkable edge gets a visible lip within about 1.5 m: a rock line, a drift
   bank, a fence, a pine row, or a cliff edge. The drifts and snow banks stay low, so they never hide enemies. Snow that looks
   walkable must be walkable. (Fixes root cause #5.)
4. **No snag corners.** Round or chamfer every inward-pointing corner of the walkable ground by at least 1.5 m. Keep at least 2.5 m
   between any two colliders (the current rule). Click-to-move and the stick both slide along gentle angles. A builder pass can round
   corners automatically by growing the walkable shape then shrinking it back with round joins (Inferred technique). A test drives
   the hero into every corner and checks he can walk out (§5.4).
5. **Turn the road on screen.** Main roads bend up to about 40°, so stretches run screen-up, up-right and right. Bends stay wider
   than 8 m, so the stick never has to zig-zag. (Today's 26° maximum means you always push the stick the same way.)
6. **Fight room.** Every pack stands on ground at least 12 m wide, with no collider within about 6 m of its centre. That leaves room
   to dodge, kite, place a Spine Wall (6 m) and gather Thralls. Side paths are at least 9–10 m wide wherever a pack stands, and main
   roads 14–28 m.

### 2.2 Pacing (ARPG feel, Plan §7 and §0)
7. **Keep §7's totals per zone.** Drift Road 150 trash, 3 champion packs and 1 unique. Blackpine 250, 5 and 2. The mill 60 and the
   hound. `test_world` checks these exactly.
   - The main road carries about **70%** of the trash. Side paths carry about **30%**, plus every unique, about half the champions,
     the cellars and the events.
8. **A detour must pay.** At least one pack per 25 m of side path, and a reward you can see or guess at the end: a cellar door's
   glow, a chest, the event's stone, a unique's name.
   - Dead ends are at most about 60 m deep, so going in and back out costs under 20 s of walking.
   - There are no empty dead ends anywhere.
9. **No maze.** Each outdoor zone gets at most 2 loops, 3–4 spurs and 1 fork. Forks rejoin within about 150 m.
   - At every junction the main road is the wider, more trodden one, with a warm lantern.
   - The side path is narrower and less trodden.
   - The corner map and the full map always show the main road.
10. **Time per zone (Estimate, at §7's 30 kills a minute):**

| Zone | §7 full clear today | PROPOSED: main road only | PROPOSED: full clear |
|---|---|---|---|
| Drift Road | 5–6 min | about 4–4.5 min | about 6–7 min |
| Blackpine Wood | 9–10 min | about 6.5–7 min | about 10.5–11 min |
| Frostgate Mill | 4 min (with the hound) | about 4 min | about 4.5 min |
| Thaw Barrows | 10 min | unchanged | unchanged |
| **Whole run** | **60–75 min** (Plan §0) | **about 4–5 min shorter** | **about 2–3 min longer** |

   A main-road-only hero skips about 3,500–4,500 of the roughly 20,800 XP before Skarrow, so he arrives about a level lower
   (Inferred, from §7's XP sum). That is the same bargain Diablo II makes. The road bot gets a route per style to measure it (§5).
   Note: the M4a bench hero kills three times faster in Blackpine than §7 assumes (PERF_RESULTS), so real times may run shorter.

### 2.3 Readability at night and in the Whiteout (Plan §9)
11. **The palette rule holds (AD).** About 80% cold blue-grey. Warm orange only for fire: lanterns, windows, the great fires, one
    cellar. One red accent.
    - Ground textures enter the game greyscale, low in contrast and tinted by the shader, so they can't break the palette.
    - **No cyan in the world.** The Hollowed's eyes own cyan `#5fe1ff` (Plan §9). Ice gets pale white-blue or deep blue, never
      cyan, never glowing.
    - **Red stays for blood and the wound.** The Hollow Pine's core (§3.3) is the one exception. It is dim, small and off the
      fighting ground, and it is checked in the art review.
12. **Clutter never competes with enemies or loot.**
    - Decals and ground textures stay low in contrast where packs stand.
    - No bright or rim-lit props inside fight circles.
    - Labels and beams still draw above fog, and the 6 m clearing round the hero stays (Shipped: `test_look`).
13. **Wayfinding survives the Whiteout.** Sight drops 40% and enemy outlines show only within 12 m (Plan §8). Four things carry you
    through it:
    - **the trodden main road**, drawn only on the main road;
    - **warm lanterns at junctions**, which read through fog as warm dots;
    - in Blackpine, **guide-rope posts** every ~24 m along the main road (in the woodcutters' world, they strung them for exactly this
      weather);
    - the map's line.
14. **One landmark per zone, found three ways:** seen down a drop (rule 2), as its light in the fog when it is off screen, and as an
    icon on both maps in the locked UI's bone-white line style.

---

## 3. Per-zone proposals (PROPOSED)

**Fixed for all zones:**
- every **edge line** (the gate at (23, −36), the bridge at (−34, −480), the pass at (−99, −915)), so neighbouring zones and
  `test_edge` need no change;
- every **id**: zones, edges, waypoints, cellars, events and quests;
- **Frostgate Mill's yard**: the fire, wheel, buildings, stash, Edda, the waypoint, the Barrow Door, and the hound's 30 m yard and
  leash;
- §7's monster totals.

**Engineering basis** (from M4A_RESULTS' deferred notes):
- A layout holds **several centre lines**: a main road plus side paths, merged into one walkable polygon. The builder already bakes
  any polygon.
- **Loops are made with a solid island** (a rock bluff or a pine stand, as colliders) inside wide ground, not a hole in the polygon.
- Packs get **stations per path** and **hand-placed elite spots**.
- The trodden path becomes a **baked path mask** per zone, replacing the shader's 16-segment limit.
- The ground gets a **baked splat map** (road / snow / rock / needles / ice), driven by the layout, so it can take the new textures.
- Drift Road's "sea side" becomes an explicit **drop polygon** (the old trick used the corridor's halves, which won't exist with
  several paths).

### 3.1 Saltwick Hold: small and safe ([map](m4e-maps/saltwick_hold.png))
- **Fix the snag (never cut).** Chamfer the two corners where the gate lane meets the market, at (19, −9) and (27, −9). Add the
  walk-out test. This is the corner the bench hero got stuck in (PERF_RESULTS).
- **Whale-rib gate (landmark at the gate).** Two huge whale ribs lashed into an arch over the lane at (23, −28), facing Drift Road.
  §2 gives the coast "whale ribs, salt-crusted boats"; this says "coast town" on your first step out.
- **The Watch Ledge.** The overlook road ends in nothing today. Widen its end a little into a ledge, add a **cold, unlit signal
  beacon** and a lore post, and frame the glacier's red wound (sheet 09). It costs almost nothing and gives the town's dead end
  a reason. The beacon stays unlit because the great fire must stay the town's only open flame (Shipped: M4a playtest fix 3).
- **The Bore's plot (for M5).** Plan §8: "the Bore: a drill rig at Saltwick". Fence a 14 × 20 m plot east of the gate lane
  (x 30–44, z −34 to −14), snowed over, with a half-built scaffold and an ice-cutter's sledge. **Not walkable in M4e**, so no tests
  change. M5 opens it without redesigning the town.
- **Life (sheet 03).** Amber windows already glow. Add:
  - chimney smoke (particles);
  - **small warm lanterns** at the square's corners and along the lane, kept dimmer than the great fire;
  - fish-drying racks, an upturned boat used as a shed roof, ice blocks by Hessa's shed (exists), and snow-laden roofs (sheet 03).
  - Optional, cut early: two or three still townsfolk by the fire.
- **Unchanged:** the square (M2's locked look), every service's place, the town portal's spot, no attacks in town.

### 3.2 Drift Road: the coast road ([map](m4e-maps/drift_road.png))
Concept anchors: §2's coast (grey sea ice, black rock, whale ribs, salt-crusted boats); **sheet 09** (the ruined longhouses in the
fog: "the villages that died, keep them in any version"); **sheet 13** (the storm, ruins on the heights, a lone camp and fire).

| Part | What (PROPOSED) | Trash (of 150) |
|---|---|---|
| **Gate road** (z −44 to −140) | Narrowed to 14–16 m between black rock and pines. A champion pack at the first bend | Main |
| **Salting Shed spur** (dead end, right) | 26 m to a fisher's salting shed; **cellar 1's door** inside it; a small cache | ~8 |
| **Wreck Fork** (z −140) | **Upper road** (main, land side, wrecked sledge convoy) or **Shore path** (loop, 118 m, down by the sea ice past drowned longhouse ruins, a hound champion pack, a cache). They rejoin at the Whale Strand | Shore ~25 |
| **The Whale Strand** (z −220 to −250) | A wide clearing (~28 m) with the **waypoint** (moved ~30 m, to (12, −226)). **Landmark: a beached whale skeleton** on the sea ice ~40 m out and below. It is on the upper-left, so it shows at the top of the screen from the clearing. Lore: the whalers' marker | Main |
| **Cairn Head** (dead end, left) | **Keep the Cairn Lit** moves off the road onto a headland over the sea (a ~24 m clearing). When the cairn is lit, its warm light is a beacon over the ice | Event waves |
| **The Drifts** (z −320 to −360) | The road narrows to 14 m between snow banks: a choke point with a champion pack | Main |
| **Drovers' Camp** (dead end, right) | A ring of overturned sledges round a dead campfire and a torn lean-to (sheet 13), **the unique** in the middle, **cellar 2's door** in an ice-house behind. Lore: the drovers' tally board | ~12 + the unique |
| **To the bridge** | Two more bends, then the bridge (unchanged) | Main ~105 in all |

- **Size:** main road ~490 m (today 469 m), now turning up to 38°. Side ground ~215 m. Walkable area +3%.
- **Lighting:** warm lanterns at the four junctions; the cairn when lit; cellar doors keep their glow. The sea's cold mist
  continues, and the whale gets a faint cold moonlit rim.

### 3.3 Blackpine Wood: two ways through, and the Hollow Pine ([map](m4e-maps/blackpine_wood.png))
Concept anchors: **sheet 03**'s left side (dense, snow-laden black pines); **sheet 13** (the frozen storm); **sheet 08**'s red vein
motif (the Hollow Pine's core); **sheet 02**'s Hollowed (the villagers in ice).

| Part | What (PROPOSED) | Trash (of 250) |
|---|---|---|
| **Stream gate** (bridge to z −545) | 14–16 m between pines; the first frozen-stream crossing | Main |
| **Fork** (z −545) | **Logging track** (main, wide: a logging camp with 2 huts and a sawpit, lumber stacks, a champion) or **Stream walk** (136 m, narrow, along a frozen stream with reeds in ice, a champion, a cache). A pine stand and a frozen pond between them. They rejoin at the waypoint | Stream ~45 |
| **Root cellar spur** (dead end, left of the camp) | 31 m; **unique 1** guards **cellar 1's door** (a root cellar hatch) | ~10 + the unique |
| **Waypoint clearing** | Unchanged, at (−62, −676) | Main |
| **The Hollow Pine** (loop, left) | Out 58 m, back 63 m round a pine stand, to a ~30 m clearing on the lip of the **Blackwater Ravine**. **Landmark: the Hollow Pine**, a dead pine three times the height of the others, split by frost, with a **dim red glow** deep in the split (sheet 08's veins). **Free the Frozen moves here**: the three villagers in ice stand round its roots. Lore post. A champion on the way back | ~20 + the event |
| **Charcoal Pit spur** (dead end, right) | 34 m to a charcoal burners' clearing; **unique 2** guards **cellar 2's door** (the kiln) | ~15 + the unique |
| **To the pass** | Two bends and a champion before the narrowing pass (unchanged) | Main ~160 in all |

- **The vista:** the ravine (a frozen river 40–60 m below, on the upper-left side) shows from the Hollow Pine's clearing and the
  loop. The Hollow Pine's red-tinged light spill in the fog hints at it from the main road.
- **The Whiteout (rule 13):**
  - guide-rope posts every ~24 m along the main road only;
  - warm lanterns at the five junctions;
  - the trodden path only on the main road.
  - The storm's +30% packs fall on every path (Shipped: the whiteout block in `zones.json`). Side paths are 9–14 m wide where packs
    stand, so the bigger packs still have room. Storm elites spawn 18–28 m from the hero (Shipped), and a test checks they land on
    walkable ground on the narrow paths.
- **Size:** main road ~485 m (today 467 m). Side ground ~320 m. Walkable area +19% (cost: §5.3).

### 3.4 Frostgate Mill: a climb, not a corridor ([map](m4e-maps/frostgate_mill.png))
Concept anchor: **sheet 03**'s right half is this place: the great wheel locked in ice, the stone and timber mill house, the cracked
river ice.

- **Switchback climb.** The straight 110 m climb becomes two bends round a rock rib. The climb is about 130 m and the pass to the
  fire about 200 m (today about 185 m). The last bend faces the yard, so **the wheel** comes into view as you turn.
- **The wheel, bigger.** About 1.5× its size today, with icicles and a frozen spill below it. It stays where it is.
- **Millrace gorge (the vista).** A drop on the upper-left of the climb, with the frozen river and millpond below.
- **Sluice spur (dead end).** 31 m to a ledge over the gorge: the broken sluice gate, a cache and the miller's ledger (lore).
  About 10 of the 60 trash.
- **Unchanged:** the yard and everything in it. The boss tests, the leash, the Barrow Door and the relit-town rules stay valid. No
  elites (the data has none).

### 3.5 The cellars: four rooms, not one
Keep the ids, origins, one pack and one chest each (Plan §8: "one room, 30–60 s"). Give each its own shape, reusing the Barrows'
prefab shapes (Shipped: `barrow_layout.gd` `PREFABS`), and its own props:

| Cellar | Shape | Look |
|---|---|---|
| Drift 1, the **Salting Shed** | Gallery, 24 × 12 m | Barrels, salt sacks, hanging fish, a cold sea draught |
| Drift 2, the **Ice-House** | Round, 20 m | Ice blocks on straw, meat hooks, **one shaft of cold light from a roof hatch** (sheet 04's structure) |
| Blackpine 1, the **Root Cellar** | Crypt, 18 × 14 m | Shelves, roots through the ceiling, packed earth |
| Blackpine 2, the **Charcoal Kiln** | Vault, 14 × 14 m | The one warm cellar: an ember glow, soot, sacks |

### 3.6 The Thaw Barrows and the Gnawing Hall: no change in M4e
The generator already makes a tree of rooms with dead ends (Shipped: `barrow_layout.gd`). Its seeds are pinned by `test_barrows`. It
already varies. Its art (sheet 04's ice cave is also M5's Bore cave) belongs to M7 and M5. No map is drawn for it.

### 3.7 What M4e does not do
- No new monsters, classes or regions. Weeping Falls and the Ice Mine stay "Later" (Plan §2).
- No real terrain height (decision D3).
- No paid kit or tool.
- No final-quality art (that is M7).
- No new systems except **caches** (chests in the open, reusing the cellar chest) and **lore props** (one line of text). Shrines are
  out.

---

## 4. Art route

### 4.1 One style family (3D §3: "Do not mix styles")
**Shipped today:** the environment is **Kenney** CC0 (Fantasy Town Kit 2.0 and Nature Kit 2.1), re-tinted at run time by
`systems/look/prop.gdshader`. **KayKit** (skeletons) and **Quaternius** (the hero's and Skarrow's rig, the hound) are characters
only (Shipped: `assets/CREDITS.md`).

| Source | M4e uses it for (PROPOSED) |
|---|---|
| **Kenney** (in the repo) | Still the base: houses, fences, carts, logs, rocks, pines. More of what is already there: the Nature Kit has 22 models in the repo, and four are unused by any script today (`tree_pineRoundA`, `tree_pineSmallA`/`B`, `cliff_large_rock`): use them for variety (Shipped: grep of `scripts/`) |
| **Blender pipeline** (M3, headless, `tools/art/`) | The landmarks and new props, built by script like `build_banner.py`, in Kenney's chunky low-poly style: whale skeleton, whale-rib arch, Hollow Pine, the bigger wheel, upturned boat, guide-rope post and rope, cairn, sawpit, charcoal kiln, root-cellar hatch, sluice gate. Colour from the prop shader; Gemini textures where a surface needs it |
| **Gemini** (you, free app) | Ground and material **textures**, and **mood concepts** of each landmark (used as reference, not shipped). **Not layouts.** |
| Other CC0 kits | **Not in M4e.** An optional capture-only spike of one alternative free kit, as an input to M7's kit decision (D5). Nothing from it is committed |

**Concept → model.** You review the Gemini concept. The agent builds a low-poly version by script and renders it at the game
camera. You approve or send it back. An agent can build shapes but "cannot judge whether a model looks good" (3D §3), so your eye is
the gate.

### 4.2 What moves forward from M7 into M4e, and what stays in M7
(M7 is in `POST_M5_ROADMAP.md`, "art pass on region 1".)

| Moves into M4e | Stays in M7 |
|---|---|
| Region 1's **layouts** (M7 assumed them done) | Monsters to the sheets: trash Hollowed (05), elite Hollowed (02), hound, Rime-Caller, Barrow-Kin, Rimelice, reduced Skarrow |
| **Ground and material textures** for Saltwick, Drift Road, Blackpine and the mill | The hero (sheet 13 is now the appearance target) and gear trims |
| **Landmarks** and region props, at placeholder-plus quality | Final finish of every place, the Barrows and the Gnawing Hall |
| Saltwick's coast props and lanterns (partly sheet 03) | Icons for every base, the town portal's art (backlog) |
| The four cellar rooms | A paid or swapped kit (D5) and the final style family |
| | Sound (M8), including the landmarks' ambience |

M7's vertical-slice gate ("compare 5 screenshots with sheets 03, 05, 09 and 12") is not M4e's bar. M4e's bar is "alive, readable,
in one style".

### 4.3 How Gemini images become game files (lessons from M4a and the UI pass)
- Gemini gives JPEG data named `.png`, often 2048 × 2048 or 2752 × 1536 (Shipped: `assets/AI_ASSETS.md`). The originals stay in
  `~/.local/share/rimeblood-agents/ai-originals/`, are never modified, and are hashed. Processed files go to `assets/art/ai/`.
  - Every shipped file gets a row in `AI_ASSETS.md` and a CREDITS row marked "AI-generated".
  - Concept images that don't ship are logged as "not in the repo".
- **Textures** are cropped, high-passed (to remove the light and shade that shows the repeat), made to tile by offset-and-blend,
  turned greyscale and levelled, as was done for the wool. The shader tints them, so the palette stays the game's. Expect some to
  fail the 3 × 3 repeat check (the leather did).
- **Prop and decal sheets** go on a pure green screen, keyed with despill as the UI pieces were.
- Each processing step is a deterministic script, like `tools/art/process_ui_textures.py`.

### 4.4 Gemini prompts, in priority order
Run them in the free Gemini app. Save each as named in `~/.local/share/rimeblood-agents/ai-originals/`. **Session A** is the first six (everything the
ground needs). **Session B** is the rest. If Gemini adds text, a frame or a border, re-run it.

**Session A: textures**

1. **Ground: wind-packed snow (the base layer everywhere)**, square, PNG. Save as `env_snow_wind.png`.
   "Seamless tileable texture, flat top-down orthographic view looking straight down, even soft overcast light with no cast
   shadows: wind-packed snow on open ground, shallow wind ripples and small crusted ridges running diagonally, a few tiny ice
   crystals, very low contrast, pale blue-grey and white only, about 4 by 4 metres of ground in frame. No footprints, no objects,
   no plants, no text, no border."
2. **Ground: the trodden road**, square, PNG. Save as `env_road_ruts.png`.
   "Seamless tileable texture, flat top-down orthographic view looking straight down, even soft overcast light with no cast
   shadows: a packed-snow cart road with two parallel sledge-runner ruts running straight from the top to the bottom of the frame,
   churned grey slush, scattered dark frozen mud showing through, a few boot prints, grey-brown and blue-grey, low contrast, about
   4 by 4 metres of ground. No objects, no text, no border."
3. **Ground: the pine-wood floor**, square, PNG. Save as `env_pine_floor.png`.
   "Seamless tileable texture, flat top-down orthographic view looking straight down, even soft light with no cast shadows: forest
   floor under black pines in deep winter, patchy thin snow over dark fallen needles, small cones, bark flakes and twigs, the dark
   patches near-black brown, the snow pale blue-grey, low contrast, about 4 by 4 metres of ground. No plants standing up, no text,
   no border."
4. **Ground: black rock with frost**, square, PNG. Save as `env_black_rock.png`.
   "Seamless tileable texture, flat top-down orthographic view, even soft light with no cast shadows: dark basalt-like black rock
   cracked into blocky plates, rime frost and thin snow settled in the cracks, dark grey with cold blue-grey highlights, low
   contrast, about 3 by 3 metres. No text, no border."
5. **Ground: sea ice**, square, PNG. Save as `env_sea_ice.png`.
   "Seamless tileable texture, flat top-down orthographic view looking straight down, even soft light with no cast shadows: grey-green
   frozen sea ice, large cracked plates with darker refrozen seams, faint pressure-ridge lines, patches of thin blown snow, cold
   and dull, low contrast, about 8 by 8 metres. No text, no border."
6. **Ground: stream and millrace ice**, square, PNG. Save as `env_stream_ice.png`.
   "Seamless tileable texture, flat top-down orthographic view looking straight down, even soft light with no cast shadows: thick
   dark clear river ice with black water deep below, streaks of trapped white air bubbles, a few frozen pine needles and leaves inside
   the ice, fine white cracks, dark blue-black and grey, no cyan, low contrast. No text, no border."

**Session B: landmarks first, then materials and sheets**

7. **Landmark concept: the Whale Strand**, wide 16:9, PNG. Save as `concept_whale_strand.png`.
   "Dark fantasy action RPG environment concept art at night, seen from high above at a steep angle like an isometric action RPG
   camera looking down at about 55 degrees: a snowy cliff-top coast road with a few wrecked wooden cargo sledges on the right of the
   picture; below the cliff on the left, on grey cracked sea ice far below, the enormous bleached skeleton of a beached whale, its
   ribs arching up out of drifted snow, half frozen into the ice, old ropes and harpoons hanging from it, ruined longhouses half
   buried in mist further out. Cold blue-grey palette, one small warm orange lantern on the road, the sky not visible, no
   characters, no text, painterly."
8. **Landmark concept: the Hollow Pine**, wide 16:9, PNG. Save as `concept_hollow_pine.png`.
   "Dark fantasy action RPG environment concept art at night, seen from high above at a steep angle like an isometric action RPG
   camera: a clearing in a dense forest of black snow-laden pines on the edge of a deep ravine; in the middle stands one colossal
   dead pine three times taller than the others, split open down its trunk by frost, a faint small deep-red glow far inside the
   split like veins of embers; three villagers frozen inside blocks of ice stand around its roots; torn ward banners and ropes tied
   to its lower branches. Cold blue-grey palette, the red glow small and dim, no moving characters, no text, painterly."
9. **Landmark concept: Frostgate Mill from the climb**, wide 16:9, PNG. Save as `concept_frostgate_mill.png`.
   "Dark fantasy action RPG environment concept art at night, seen from high above at a steep angle like an isometric action RPG
   camera: a switchback track climbing through black pines to a frozen watermill; a huge wooden water wheel locked in ice against a
   stone and timber mill house; a frozen millrace crossing a snowy yard; a large cold stone fire pit in the middle of the yard; a
   frozen millpond in a gorge below on the left, with a broken sluice gate. Cold blue-grey palette, no fire lit, no characters, no
   text, painterly."
10. **Material: weathered wood**, square, PNG. Save as `env_wood_weathered.png`.
   "Seamless tileable texture, flat front view, even soft light with no cast shadows: old grey salt-bleached wooden planks, split
   grain, iron nail heads, frost in the gaps between boards, grey-brown, low contrast. No text, no border."
11. **Prop sheet: the coast**, wide 16:9, PNG. Save as `props_coast_sheet.png`.
   "Concept sheet of six separate props for a dark fantasy action RPG, each isolated with wide empty gaps on a flat pure green
   (#00FF00) background, three-quarter view from above, even light, simple chunky shapes, labelled A to F: (A) an arch of two huge
   whale ribs over a road, lashed together with rope at the top; (B) an upturned salt-crusted wooden boat used as a shed roof;
   (C) a fish-drying rack of poles with frozen fish; (D) a wrecked cargo sledge on its side with spilled crates; (E) a guide-rope
   post with a small iron lantern and a sagging rope; (F) a stone cairn with an iron fire bowl on top. Weathered grey wood, grey
   stone, bone and rope; no text other than the letters."
12. **Prop sheet: the woodcutters**, wide 16:9, PNG. Save as `props_wood_sheet.png`.
   The same opening sentence, then: "(A) a woodcutter's sawpit with a log on trestles; (B) a snow-covered stack of cut logs;
   (C) a charcoal kiln, a low earth-covered dome with a small dark door; (D) a root-cellar hatch in a small timber frame set in
   the ground; (E) a broken sluice gate of planks and iron; (F) a small post hung with frozen ward rags."
13. **Ground decals**, wide 16:9, PNG. Save as `decals_ground.png`.
   "Six separate flat ground decals seen from straight above, each isolated with wide gaps on a flat pure green (#00FF00)
   background, soft edges, labelled A to F: (A) the black ring of an old dead campfire with ash; (B) scattered broken planks half
   under snow; (C) a frozen puddle with white cracks; (D) scattered old bones and torn cloth half under snow; (E) the edge of a
   wind-blown snow drift; (F) curving sledge-runner tracks. Cold grey palette, no red, no text other than the letters."
14. **Cellar wall**, square, PNG. Save as `env_cellar_wall.png`.
   "Seamless tileable texture, flat front view, even soft light with no cast shadows: a cellar wall of rough fieldstone set in packed
   earth between dark timber posts, frost creeping from the joints, dark and damp, low contrast. No text, no border."

If time is short, run 1–3 and 7–8 first. Those five change the most on screen.

---

## 5. Build slices, dependencies, performance and saves

### 5.1 Dependencies
1. **The collision fix (in progress, separate).** M4e adds huts, sheds, landmarks and props with colliders, and its corner test
   relies on the same collider rules.
   - The layout slices (S1 onward) start after the fix merges.
   - Two branches must not edit `tools/build_zones.gd` at the same time.
2. **The perf work** (`perf/world-frames`, unmerged). It merges pines and props into one mesh per 24 m cell, fits the moon's shadow,
   culls far enemy shadows, adds bench v3, and fixes spawn-frame hitches (PERF_RESULTS).
   - M4e's dressing builds on its cell merge.
   - **Your latest bench runs fail** (2026-11-29 22:36 and 22:43: Drift Road and Blackpine have 600–900 frames over 33 ms;
     Blackpine's p95 is about 35 ms). So **"the bench must still pass" has no passing baseline yet.**
   - PROPOSED (D10): the layout slices may start before a passing run, because they add no GPU cost. The dressing slices (S3, S5
     onward) wait for a realistic bench-v3 run that passes on your PC. That run becomes M4e's baseline.
3. **Base branch.** Build from `main` once the UI overhaul, M4d, perf and the collision fix are merged. Don't base it on an older
   local `main` (the M4D plan's warning).

### 5.2 Slices
Each slice is one branch checkpoint, kept local until you approve it. Every slice runs the full suite (`tools/run_tests.sh`), and
rebuilds of unchanged layouts stay byte-identical (AGENTS.md "Baked files"). The pad checks are on your Xbox pad, 10–20 minutes each.

| # | Slice | What changes | Tests (added or extended) | Your pad check |
|---|---|---|---|---|
| **S1** | Layout engine | Several centre lines per layout; islands; per-path pack stations and hand-placed elite spots; the baked path mask and splat map; drop polygons; automatic corner rounding; the save v6 migration (§5.4); portal snapping. No zone changes yet | Every existing zone rebuilds byte-identical; `test_world` and `test_saves_world` unchanged and passing; new `test_layout_paths` (on a test layout: two paths merge, an island makes a real loop, stations per path, density exact) | None needed (nothing visible changes). Optional: play Drift Road for 2 minutes and check that the map still shows your explored ground |
| **S2** | Drift Road layout | §3.2's ground, paths, island, spurs, moved doors, event and waypoint. Current Kenney dressing only, grey but playable | `test_world` (every path, spur, island side, door, event and pack reachable; §7 totals exact); the corner walk-out sweep; `test_road_bot` with two routes (main only, full clear: time and level); `test_town_events` (the cairn on its headland) | Walk the main road only and note the time. Then take the shore loop, find both cellars and the cairn. Did the hero stick anywhere? Did any click stop on snow that looked walkable? |
| **S3** | Drift Road dressing | Ground textures (prompts 1, 2, 4, 5), the whale and its light, coast props (boats, racks, wrecks), lanterns, lore lines, edge lips | `test_look` (palette, eyes, the 6 m clearing); `test_perf` budgets; `test_ai_assets` (new files keyed and logged); the edge test | **Art review:** 4 screenshots (gate road, Wreck Fork, the Whale Strand, Cairn Head lit), then a 5-minute fight. Can you read every enemy and drop? |
| **S4** | Blackpine layout | §3.3's paths, islands, spurs, the Hollow Pine clearing and event, guide-rope posts, lanterns | As S2, plus `test_whiteout` (storm packs and elites land on walkable ground on narrow paths; no duplicates) | Run `tools/play.sh whiteout`. In the storm, take both halves of the fork and the loop. Did you ever lose the way? |
| **S5** | Blackpine dressing | Pine floor and stream ice textures, the Hollow Pine (with its red core), the ravine, the logging camp, the charcoal pit | As S3 | **Art review** at night and in the storm. Does the red core read as blood or loot? (If so, it goes cold) |
| **S6** | Frostgate Mill | The switchback climb, the rock rib, the gorge, the sluice spur, the bigger wheel. The yard is untouched | `test_mill`, `test_hound_fight`, `test_hound_faint`, `test_boss_leash`, `test_portal` (refused in the yard) unchanged and passing; `test_world` | Climb to the hound. Does the wheel come into view on the last bend? Then fight him: does the fight feel the same as before? |
| **S7** | Saltwick Hold | The corner chamfers, whale-rib gate, Watch Ledge, the fenced Bore plot, lanterns, smoke, coast props | `test_town_peace`, `test_town_events`, `test_portal` (the town portal's spot); the corner sweep (the bench's stuck point) | Do your errands: fire, stash, Brannoc, Tova, the gate. Under a minute? Press into the lane corners: do you slide out? |
| **S8** | Cellars, caches, lore | Four cellar rooms; caches at dead ends (the cellar chest at 1 pick); lore lines | `test_world` (each cellar in and out, the chest once, each cache once per area reset); `test_saves_world` | Visit all four cellars. Does each feel like a different place? |
| **S9** | Whole run | Bench routes updated (main road plus one loop per zone); the road bot's two styles end to end | Full suite twice; the realistic bench headless; `test_edge` | **Full run** with a new hero, Saltwick to Skarrow (75–90 min). Note time, level at the hound and at Skarrow, deaths. Then **run the bench** (`tools/bench/run_m4a_bench.sh`, realistic) and paste the summary |
| **S10** | Optional kit spike | One alternative free CC0 environment kit, re-tinted, captured beside Kenney at the game camera. Not committed | None | Look at the side-by-side. Is it worth a change in M7? |

Order: S1 → S2 → S3 → S4 → S5 → S6 → S8 → S9. S7 can go any time after S1 (it's independent). Your Gemini session A should come
before S3, and session B before S5.

### 5.3 Performance budget (PROPOSED)
The rule is §10's: the 95th-percentile frame under 16.6 ms and no frame over 33 ms, on your RTX 2070 at 1080p. Each M4e slice,
compared with the baseline run from §5.1:

| Item | Budget |
|---|---|
| Draw calls per zone leg | Baseline +10% at most |
| GPU ms (p95 per leg) | Baseline +1.0 ms at most |
| Frames over 33 ms | No more than the baseline (target 0) |
| Background load step | ≤ 16 ms per step, ≤ 4 ms of dressing a frame (Shipped: `Overworld.DRESS_BUDGET_US`); `test_edge` holds |
| New lights | No new shadow-casting lights (only the town fire casts, Shipped); at most 3 new lights on screen at once; landmark lights unshadowed |
| Landmark meshes | ≤ 15k triangles each; merged into the 24 m cells like the pines; inside the moon-shadow fit |
| Trees and rocks | **Same counts per zone as today, redistributed** to edge the new paths. Blackpine's extra 19% of ground must not add pines |
| Textures | ≤ 8 new 1024 × 1024 layers, VRAM-compressed with mipmaps: about +10 MB (Estimate) of the 2070's 8 GB |
| Monsters | Unchanged totals. Packs spawn by distance from the hero (Shipped: `SPAWN_M` 55 m), so more ground does not mean more awake enemies |

If a zone misses its budget, cut in the §5.5 order: decals first, then lore props and cellar dressing, then textures beyond
prompts 1–3.

### 5.4 Saves: existing heroes and waypoints keep working
Today's save is v5 (Shipped: `systems/character_state.gd` `SAVE_VERSION`).

| Saved field | Risk from M4e | PROPOSED handling |
|---|---|---|
| `location` (a zone id), `waypoints` (ids), quests | None: ids unchanged. Drift Road's waypoint moves ~30 m, so you wake ~30 m from where you did | Nothing to migrate |
| `explored` (the map's fog, one bit per 4 m cell over the walk's bounding box) | **The box changes, so old bits land on the wrong cells.** Shipped: `world_map.gd` `_bits()` resizes the bytes and copies them across, which scrambles the map | **v6 migration (D7):** rebuild the old grid from a frozen copy of the v5 bounds, then move each explored cell to the new grid by its world position. If that fails, clear that zone's map. Fixtures: a v5 save with all three zones explored |
| `portal` (`zone`, `pos`; in a cellar, `parent` and `door`) | The saved spot may now be inside the black-rock bluff or off the ground. A cellar's door may have moved | On load, snap the portal to the nearest navmesh point. For a cellar portal, use that cellar's current door from the layout, not the saved one. Fixture: a v5 portal on today's Drift Road at a spot that becomes the bluff |
| Monsters killed, chests opened | Not saved: areas reset on reload (Plan §8). Pack names can change freely | Nothing (Inferred: `Overworld.memory` is run-time only; I found it in no save code) |
| The Whiteout clock | Unchanged | Nothing |

### 5.5 Cut order, and what is never cut
**Cut order (first to go first):**
1. lore props and lines;
2. Saltwick's townsfolk, smoke and the Bore plot's dressing (keep the fence);
3. ground decals;
4. the four cellar rooms (keep one shared room, add props only);
5. the mill's sluice spur;
6. textures beyond prompts 1–3;
7. Blackpine's ravine vista;
8. Blackpine's second way through the fork (keep the loop to the Hollow Pine);
9. Drift Road's shore loop (keep the spurs).

**Never cut:**
- in every outdoor zone, **at least one choice** (a fork or a loop) and **at least two dead ends that pay**;
- **one landmark per zone**, with its map icon;
- the **corner fix and its test**;
- §7's **monster totals** and **§9's readability**;
- the **bench passing** (no regression from the baseline);
- **save compatibility** (no lost waypoint, portal or quest);
- the **edges** and the **mill yard** staying where they are.

---

## 6. Your decisions

| # | Decision | Recommendation |
|---|---|---|
| **D1** | Make **M4e** a milestone before M5, with this scope: Saltwick, Drift Road, Blackpine, the mill, the cellars; the Barrows untouched | **Yes.** It fixes what you saw in play, it is mostly agent work, and M5's Whiteout rotation and Tier II farming will happen on these same roads |
| **D2** | The time rule: keep §7's totals; the main road carries about 70% of the trash; a full clear may grow by up to about 3 minutes over the run; a main-road run gets about 5 minutes shorter | **Yes.** It keeps 60–75 minutes and makes exploring a choice, as in Diablo II |
| **D3** | Real terrain height (slopes, raised ground) in M4e? | **No.** Read height through cliffs, rock ribs and drops. Real slopes touch the ground, navmesh, edges and camera at once. Try them later on Weeping Falls ("a climbing layout", Plan §2) |
| **D4** | The landmarks: the Whale Strand, the Hollow Pine with a **dim red core**, the wheel at 1.5× above a gorge, the whale-rib gate and the Watch Ledge | **Approve.** Keep the red core only if the S5 art review says it doesn't read as blood or loot; otherwise make it cold |
| **D5** | The art route for M4e: stay with Kenney plus pipeline-built props; Gemini for textures and concepts only; no other kit in M4e (an optional capture-only spike, S10) | **Yes.** One style family (3D §3). The kit question is M7's D5, and the spike gives it evidence for free |
| **D6** | Dead-end rewards: **caches** reusing the cellar chest at 1 pick (a cellar gives 2); no shrines in M4e | **Yes.** No new loot rule, so the statistics test is unaffected. Shrines are a new system: later, if you want them |
| **D7** | Old saves' explored map: **remap** it (an agent hour) or **clear** it for the three changed zones | **Remap.** Fall back to clearing only if the remap fails its test |
| **D8** | Reserve the Bore's plot in Saltwick now (fenced, not walkable) | **Yes.** M5 needs it, and it costs one fence now instead of a town redesign later |
| **D9** | Whiteout wayfinding in Blackpine: guide-rope posts, junction lanterns, the trodden main road | **Yes.** The storm stays harsh (sight, outlines, packs unchanged); you just don't get lost in a wood with a fork in it. Say if you'd rather the storm be disorienting |
| **D10** | Order with the perf work: layout slices start after the collision fix; dressing slices wait for a bench run that passes on your PC | **Yes.** Otherwise a failing bench can't tell us what M4e cost |
| **D11** | Lore: one line of text on about 6 props; the agent drafts, you approve the words | **Yes, but first to cut.** No quotes or lore are invented without your sign-off |

---

## 7. Size (Estimate)

**Agent time:** about **30–45 hours**. At the M4 pace that is about 4–6 working days, over 1–3 calendar weeks depending on your
turnaround.

| Slice | Agent hours |
|---|---|
| S1 layout engine, save v6, portal snapping | 5–7 |
| S2 + S3 Drift Road | 8–11 |
| S4 + S5 Blackpine Wood | 8–12 |
| S6 Frostgate Mill | 3–4 |
| S7 Saltwick Hold | 3–4 |
| S8 cellars, caches, lore | 3–5 |
| S9 whole run, bench routes, docs | 2–3 |
| S10 kit spike (optional) | 1–2 |

**Your time:** about **6–8 hours**.

| What | Time |
|---|---|
| 2 Gemini sessions (A: 6 textures; B: 8 concepts, materials and sheets, with re-rolls) | 45–60 min each |
| 4 art reviews (Drift Road, Blackpine, the mill and town, the landmark models) | 15–20 min each |
| 6 short pad checks (S2, S4, S6, S7, S8, plus S1's optional one) | 10–20 min each |
| 1 full run (S9) | 75–90 min |
| 2 bench runs (the baseline, then S9) | about 15 min each |

---

## 8. Uncertainty: what I could not determine

- **Exact prop counts.** The scatter is seeded inside Godot. The §1 table gives the counts the scripts *ask for*; the placed counts
  can be lower where the rules reject spots.
- **The camera footprint** is my own calculation from the Tuning values (55°, 16 m, 45°, 16:9). It agrees with PERF_RESULTS' "about
  23 m of floor", but I did not render a frame. The vista rule in §2 follows from the same numbers.
- **Times and levels** in §2.2 use §7's 30 kills a minute. PERF_RESULTS measured three times that in Blackpine with Clot Shards, so
  real times may be shorter. The level cost of skipping side content is inferred from §7's XP sum, not run.
- **The collision fix's design** isn't in this worktree. If it changes how colliders or the navmesh are built, S1's corner rounding
  and the hut colliders must follow it.
- **The bench baseline.** No passing run on your PC exists yet. Whether the perf branch gets one is open (PERF_RESULTS lists what
  only your GPU can tell).
- **Event fit.** I did not read where Keep the Cairn Lit's waves spawn relative to the cairn. The Cairn Head clearing (~24 m) may
  need to grow to ~28 m so every wave spawns on walkable ground. S2's test settles it.
- **Gemini tiling.** Some textures may not tile cleanly (the leather didn't). Budget a re-roll per texture.
- **Other CC0 environment kits** (Quaternius' and KayKit's nature or village packs) were not checked in this run: not their
  names, licences or Godot imports. That is S10's job, if you want it.
- **Repo docs lag the art folder.** The repo's `ART_DIRECTION.md` has no row for sheet 13 (the frozen storm, now the Leechwright's
  appearance target per the art folder's copy). This plan uses 13 for mood only.
- **The maps are diagrams, not layouts to build from.** Positions are good to a few metres. S2, S4 and S6 will move points to pass
  the reachability, corner and density tests.

---

**Files:**
- `docs/planning/roadmap/M4E_REGION1_PLAN.md` (this plan)
- `docs/planning/roadmap/m4e-maps/{saltwick_hold,drift_road,blackpine_wood,frostgate_mill}.{svg,png}` (the
  maps; the PNGs were rendered with `rsvg-convert`)
- The maps' generator is a throwaway script in agent scratch (`m4e/maps.py`) (not in the repo; cleared after
  7 days).
