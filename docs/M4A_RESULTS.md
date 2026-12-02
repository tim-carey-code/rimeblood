# M4a results: the road out

Date: 2026-11-29. Branch `m4a/world`, from `main` at `ecc546d` (M3). Godot 4.7.2-stable. Built and checked by an agent
on the owner's PC, **headless or on a virtual display with software Vulkan**: no gamepad in hand, no GPU numbers, no
sound through speakers, no play feel. Those are the owner's checks ([PLAYTEST.md](PLAYTEST.md)). Scope: stage M4a of the
coordinator's M4 plan (GAME_PLAN.md §11 "M4": the world of the first playable up to Blackpine Wood); nothing from M4b-d.

## What was built

### 1. Three zones, hand-built, joined by edges

The world is `scenes/main/world.tscn` (`scripts/world/overworld.gd`): the hero, camera, crowd, HUD and menus, and a
`Zones` node the game loads zones into. Each zone is its own scene (`scenes/zones/`) with its own navmesh, built by
`tools/build_zones.gd` from a layout table (`scripts/world/zones/*_layout.gd`) and `data/world/zones.json`; what you
see is built at run time by `scripts/world/zone_dressing.gd` (Kenney Nature and Fantasy Town kits, CC0, under M2's
night look). Zones sit where they meet, so an edge is the same line in both.

| Zone | Levels (Tier I) | Road | What is there |
|---|---|---|---|
| **Saltwick Hold** (town) | none | M2's square and its cliff road, grown east into a market and a lane south to the gate | The great fire (rest: refill and area reset), the waypoint (a fire in a ring of standing stones), the stash, **Brannoc** (forge), **Tova the healer**, **Old Hessa the ice-cutter**, the start chest, M2's houses, pines, cliff and the glacier with its red wound |
| **Drift Road** | 1-3 | 469 m, a coast road with the sea ice and black rock below on one side | Wrecked sledges and rocks to walk round, snow drifts, 29 packs, the waypoint half way, 2 cellars, the cairn (**Keep the Cairn Lit**), a palisade gate at the town end and a plank bridge over a frozen stream at the far end |
| **Blackpine Wood** | 4-7 | 467 m, black pines close on both sides | Frozen streams across the road, 4 woodcutter huts, fallen logs and pines on the road, 37 packs, the waypoint, 2 cellars, three villagers frozen in ice (**Free the Frozen**), and the pass towards Frostgate Mill, choked with rocks and logs: **closed until M4b** |

- **Levels** are data (`data/world/zones.json`, "levels" per world tier): a pack takes the zone's level for its place
  along the road (Drift Road 1 near the town to 3 at the bridge; Blackpine 4 to 7). Item level = monster level (the
  §6 drop roll gets the monster's level). Tiers II and III hold §2's region-1 bands split along the road (placeholders
  for M5); only Tier I plays.
- **Blackpine Wood and the Whiteout (M4d):** the road is 18-24 m wide in its clearings so +30% packs fit; the zone has a
  `whiteout` note in the data and nothing else. The rule is not built.

**The night look per zone: on everywhere** (town, road, wood and cellars). Why: the look is the game's identity (M2),
and a zone without it would read as a different game at the edge; the town's backdrop (the glacier and the wound) is
M2's. **Cost:** M2's full look (volumetric fog, 4-split moon shadows over 70 m, SSAO, two snow layers, bloom, the grade)
plus, outdoors, far more geometry than the square: Drift Road about 260 pines and 150 rocks, Blackpine about 950 pines
(one MultiMesh per model and chunk), up to 45 enemies awake. Headless numbers mean nothing for the GPU; **the owner's
bench (below) measures it.** If it fails, the first knobs are M2's (`Tuning.look_snow_ratio`, SSAO, the moon's shadow
distance) and the tree count per zone (`tree_count` in each layout).

### 2. Edges that load ahead

Each zone's navmesh is cut at its edge lines; a cap (an invisible wall) closes the road there and three short
navigation links cross the line. Within 70 m of an edge the next zone starts loading on a background thread
(`ResourceLoader.load_threaded_request`, and its monster families too), is added, and dresses itself at most about
4 ms a frame (the tree scatter, the MultiMeshes, the huts, and warming its enemy models and materials). When it is
dressed both caps open and the links join the meshes: you walk over without a pause. If you reach an edge first, a
short fade (0.25 s) covers the wait and lifts when it is in. A zone 90 m behind the edge you came over is freed (its
dead are remembered, below). Saltwick's gate works the same way as the bridge.
**Packs** spawn when you come within 55 m (3 bodies a frame: one pack of 12 at once cost a 34 ms frame), and sleeping
packs far away are put away; the zone memory keeps who is dead until the area resets (resting at the town fire, or a
reload: §8).

### 3. Waypoints

One per zone, found by walking up to it (its fire lights; "Waypoint found"). The last one touched is where you wake
after a quit or a death. **The travel menu** (A, F or a click at a waypoint): the three waypoints in road order, found
ones lit; d-pad or stick and A on the pad, a click with the mouse (arrows and Enter on the keyboard); B, Escape or a
click outside closes it. Travel is a fade.

### 4. Zone data (`data/world/zones.json`)

Per zone: kind, scene, layout, monster levels per tier, edges (with the closed pass marked `"closed": "m4b"`), the
waypoint, the families, the density, the cellars and the event, the night look. Also the pack rules (sizes per family,
spacing, champion and unique counts) and the events' numbers.

### 5. Monsters

| Family | Where | Model | Pack |
|---|---|---|---|
| **The Hollowed** | both zones, cellars | KayKit Skeleton Minion (CC0, M0) | 6-10 |
| **Frostjaw Hounds** | both zones, cellars | **placeholder**: Kenney's mini zombie at 1.7x, blue (M1a) | 4-6 |
| **Rime-Callers** (new) | Blackpine Wood (1-2 join each Hollowed pack), its cellars, Free the Frozen | KayKit **Skeleton Mage** (CC0, same rig and 95 clips as the minion; `Spellcast_Shoot` for the shard) | 1-2 |

The **Rime-Caller** (§7: life 0.8 x T, a 7% shard every 2.5 s after a 1.0 s tell, 3.0 m/s, XP x1.3) hangs back at
12 m, backs off from a foe within 5 m, winds up for 1.0 s with a pale blue line on the ground along the shard's path
(§7 telegraph rule 2: cold is pale blue), then throws the shard where you stood when the tell began (step aside or
dodge), and every 8 s puts an **ice shield** (30% of its life, 6 s) on the most hurt awake pack-mate within 9 m.
**Champions** (3, blue, 10% larger, 15% faster) and **uniques** (gold name, 2 affixes, 4-6 minions sharing one) per §7;
four of the nine affixes are built and used: **Swift**, **Shattering** (from M1a), **Iceskin** (-50% physical taken)
and **Heatless** (cannot be drained by Open Vein; +25% fire taken). **Density = §7's table:** Drift Road 150 trash, 3
champion packs, 1 unique (Gnawer Saltbrow); Blackpine Wood 250 trash, 5 champion packs, 2 uniques (Hask the Hollow
Woodsman, Mother Ninefrost).

### 6. Cellars and events (nothing cut)

- **4 cellars** (2 per outdoor zone; §8: one room, one pack, a chest): a door in a rock by the road; going down fades
  into a torch-lit stone room loaded as an instance (the road above stays loaded); one pack at the zone's level there;
  a chest (the `cellar` treasure class) once per area reset; the stair takes you back to the door.
- **Keep the Cairn Lit** (Drift Road): A at the cairn lights it; hold it 60 s against 4 waves of 5 Hollowed; stray more
  than 10 m for 6 s and it goes out (failed; try again). **Free the Frozen** (Blackpine Wood): three villagers frozen in
  ice; starting it wakes 3 Rime-Callers (and 4 Hollowed); stand by a villager 2 s to free them; every 9 s a living
  Rime-Caller refreezes a freed one after a 1 s glowing tell on its ice; done when all three are free and the callers
  dead (or no tell pending). Each pays XP (260 / 520) and two rolls of the cellar treasure class, once per area reset.

### 7. The full stash

At the stash in Saltwick's market: **the personal 10 x 10 tab** (the character's, as in M1b), **the material tab**
(one slot each for the 10 Cinders, the 12 gems, Tinder and Ice Cores, each up to **999**; A or a click puts a material
in or takes one out, X or a right click takes one to the backpack; equipment is refused), and **3 shared 10 x 10 tabs**.
LT / RT (or a click on the tab names) switch tabs. **Characters and the shared stash are separate files**
(`user://saves/character.json` and `user://saves/shared_stash.json`), each versioned, written through a temporary file
and renamed, keeping 3 backups (§10). Ice Cores have their slot and no drop yet (M5).

### 8. The map

A **corner map** (top right, always shown except in menus and the full map) and a **full map** (View / Back on the
pad, a tap opens and closes it, since the owner's playtest (it was a 0.4 s hold, which read as "no map on the pad"); Tab on
the keyboard; B, Escape or a click also close it; the corner map shows the button). Item labels moved to L and the Options tab. Both are turned to match the
camera and show only explored ground: everything within 18 m of where the hero has been, in 4 m cells, per zone, kept
in his save. Icons: the hero (an arrow), the waypoint (lit when found), cellar doors, the event, the town's people, and
each edge with the name of the zone beyond ("closed" on the pass). The full map shows the zone name and how much of it
is explored.

### 9. Saves across zones

**Character save version 3** adds where the hero wakes (the zone of the last waypoint touched, else the town), the
waypoints found and the explored map. Migrations: **v1 (M1a) and v2 (M1b-M3) both migrate** (the hero wakes in
Saltwick Hold, its waypoint found, nothing explored, everything carried kept; a v2 hero's Cinders, gems and Tinder stay
in his personal tab: a character migration never writes the shared file). **Shared stash version 1.** Fixtures:
`tools/tests/fixtures/save_v1.json`, `save_v2.json`, `save_v3.json`, `shared_stash_v1.json`. Quitting anywhere (the
window's close saves; an autosave every 30 s and at every waypoint, rest and travel) and loading puts you at the last
waypoint touched with the inventory intact.

### Also

- **Tova the healer** heals you for free when you talk to her, sells Blood and Warmth Draughts (her stock never runs
  out; a bought draught goes to the belt) and gives a free respec until level 15 (§4.1; the free Leech Bolt rank stays).
- **Old Hessa the ice-cutter** gambles (§6): one ice block per base; buying one rolls Magic 88% / Rare 11.5% / Set 0.3% /
  Unique 0.2% at item level = your level -4 to +3, no magic find, for 300 + 150 x level (x1.5 for jewellery). With no
  sets in the data yet, a Set roll fails to Magic, and a Unique with no unique for its base fails to Rare (the drop
  roll's rules, `Loot.resolve_quality`).
- Brannoc, Tova and Hessa use Kenney's mini character in three colours (placeholders, as Brannoc was).
- **`tools/play.sh road`**: M4a in its own save slot (`user://saves/m4a/`, so your M1-M3 hero is untouched); `-- fresh`
  starts the slot over. `tools/play.sh world` uses your main save (migrated).

## The owner's AI images (added during the run; a separate commit)

The owner made the five images the M3 run asked for, in Google Gemini (Hydrogen max, as he reports), and allowed them
in (plan question #28: textures, icons and one test prop). The originals were JPEGs named .png in `~/.local/share/rimeblood-agents/ai-originals/`,
copied out and never modified; they stay out of the repo. Every processed file is in `assets/art/ai/`, logged in
[assets/AI_ASSETS.md](../assets/AI_ASSETS.md) (tool, prompt, date, every edit) and in [assets/CREDITS.md](../assets/CREDITS.md)
as AI-generated.

| Image | Verdict | What was done |
|---|---|---|
| **Icons** (weapons and helm; armour) | **Used, on by default** | White keyed to alpha, each object cut out, its edge eroded so no white fringe shows on the dark grid, the blades stood upright, each fitted to its inventory cell (the pipeline's sizes). **One switch** between the sets: `Tuning.ai_icons`, also in Options ("Painted item icons"). The pipeline's icons stay as the fallback. They read clearly better at inventory size: `ai_icons_side_by_side.png`, `m4a_11_inventory_icons.png` and `..._noai.png` |
| **Mask** | **Wired, off by default** | The pipeline now gives the mask mesh a front-projected UVMap (`tools/art/build_hero.py`) and the game lays the face on the porcelain (its faint self-light follows the texture, so the eye holes stay dark). At the game camera (`m4a_9b_mask_crop.png` against `..._noai.png`, 3x) **the textured mask reads worse**: from the high camera the oval is mostly brow, and the painted eyes and crack blur into a uniform bright blob, where M3's mesh eyes and crack stay as distinct dark marks. So M3's look stays (`Tuning.hero_mask_ai = false`). One switch turns it on |
| **Cloth** (second generation: leather left, wool right, one seam) | **Wool used; leather made, not used** | Two 512 px swatches cropped well away from the seam, high-passed (the light and shade made the repeat show) and made to tile by offset-and-blend, checked over a 3 x 3 repeat. The **wool** tiles without an obvious repeat and is on the **mantle** as a low-contrast detail (mean 0.86, tiny spread; `Tuning.hero_cloth_ai`); at the game camera it is barely visible, and it changes nothing else (tints and the near-black inner hood tested). The **leather**'s creases repeat visibly over 3 x 3, so it is out (it would have gone on the coat and hood). The first cloth image (a checkerboard of panels) was superseded |
| **Ward banner** (the one AI test prop) | **Used** | A pipeline mesh (`tools/art/build_banner.py`: a pole, a cross-bar, a gently waved cloth sheet; `assets/art/props/ward_banner.glb`) with the AI canvas laid on, alpha-cut so the torn hem stays torn. Two stand in Saltwick Hold: one by the fire, one at the gate lane. **Does it hold up next to the Kenney pieces under the night look?** Mostly: by the fire it reads as a ragged banner with the red eye ward (`m4a_10_ward_banner.png`); from the high camera it is foreshortened and small, and away from the fire it goes dark like everything else. It is more detailed than the flat-coloured kit pieces round it, which shows when you look for it |

Tests: `tools/tests/test_ai_assets.tscn` (21 checks): every AI file loads at the size the game uses and is keyed;
the wool tiles; the leather is not in the repo; **the icon switch works both ways** (and falls back to the pipeline's
icon, then the drawn shape); the mask's texture, UVs, unlit eyes and the dark inner hood; the wool on the mantle with
the coat tint still working; **both banners stand on the navmesh, walkable all round, with no collider**, and the hero
walks past one. `tools/art/test_pipeline.sh` passes (the manifest gains the banner); `test_art` unchanged (101).

## The owner's playtest fixes (2026-11-29)

The owner played M4a on his GPU with an Xbox pad. Fine: the bridge (no pause), cellars, stash and material tab, saves,
respawn at the last waypoint or town, levelling, waypoints, the minimap. Four fixes, one commit each on `m4a/world`:

1. **The full map on the pad.** Cause: it opened only on a 0.4 s *hold* of View; a tap toggled item labels (with a
   message), and no hint said "hold", so on the pad it read as no map. View / Back is now the map's own binding: a tap
   opens and closes it, in town, zones and cellars, never over another screen; the corner map shows "Back: map" (or
   "Tab: map"). Item labels moved to the Options tab (pad) and L (keyboard). `test_saves_world` presses the shipped
   binding, read back from `project.godot`, as one real joypad button in Saltwick, Drift Road and a cellar.
2. **Dropping on the pad.** R3 in the inventory (free there: A, X, Y, B, the d-pad, LB / RB, LT / RT, Start and View are
   taken; R3 is the lock only in play, and menus own the buttons while open). The first press asks ("R3 again: drop
   ..."), the second within 3 s on the same item drops it; moving the cursor cancels. It drops the held item or the one
   under the cursor (backpack, paper doll, stash tabs; never the shop's stock or the material tab) at the hero's feet,
   on the navmesh. G twice on the keyboard. A drop by hand can no longer be lost: the ground's cap (150) fades the
   oldest *other* drop, and the loot filter never hides it. `test_inventory`: R3 with the menu closed does nothing, the
   question, the cancel, the drop from the backpack and from the hand, on the navmesh at the feet, shown under Very
   strict, kept past 200 more drops, picked up again with A. Known: like all loot, items on the ground are not saved
   when you quit.
3. **The waypoint is not the town fire.** Every zone's waypoint is now a **ward flame**: cold blue-white (light
   `#9eccff`, blue-white particles) on a carved octagonal stone with two rune bands that glow when it is found, in the
   ring of standing stones; the campfire stones and the orange light are gone. The town's great fire stays the only
   warm flame. On both maps the waypoint is a blue-white flame on a small stone (grey until found) and the town fire an
   orange disc; the legend says so. `test_saves_world` checks the cold light, the stone and no campfire in Saltwick,
   Drift Road and Blackpine, and the two map colours. Before / after (Saltwick, the fire top left, the waypoint bottom
   right; and the full map): `~/.local/share/rimeblood-agents/evidence/m4a/fixes/m4a_12_saltwick_fire_and_waypoint_{before,after}.png`,
   `m4a_12b_saltwick_full_map_{before,after}.png` (`tools/capture/capture_m4a.tscn`, `shots=saltwick_waypoint`).
4. **The zones read less empty.** The road's walkable ground is 16-24 m wide, so trees kept 2.5 m beyond its edge sat at
   the frame's edge or off it. Two changes, no layout redesign: (a) **road pines**, pines standing on the road's own
   ground just inside its edges where it is wide (`ZoneLayout.add_road_pines`): 36 on Drift Road (land side only; the
   sea side stays open) and 70 in Blackpine, each an obstacle with a 1.2 m collider like the sledges, the navmesh
   re-baked round them (`tools/build_zones.gd`; only the two zone scenes changed), each with at least 2.5 m of walkable
   ground to the edge and to any other obstacle, 5 m or more off the centre line, clear of edges, the waypoint, doors,
   the event, huts and streams; (b) a **near band** of pines 2.5-10 m beyond the edge (`ZoneShape.band`): trees within
   10 m of the road's edge went from 72 to 204 on Drift Road and from 286 to 414 in Blackpine; the 2.5 m clearance holds
   (nearest 2.51 m). The needles have a faint cold rim (`Tuning.pine_rim` 0.35, a fresnel emission in
   `systems/look/prop.gdshader`, under the enemies' 0.6 so monsters still read first). The tree scatter and the
   obstacles are dressed in smaller steps so the background load keeps its 16 ms per-step limit (edge test: worst step
   13.0 ms, worst frame 14.5 ms headless). `test_world` +8 checks (both zones: counts, clearances, the navmesh round
   every road pine, the rim); the road bot still walks the whole road. Before / after (software render):
   `m4a_2_drift_road_fight_{before,after}.png`, `m4a_3_blackpine_wood_{before,after}.png` in the same folder.

**Checks after the four fixes.** Full suite twice (`tools/run_tests.sh`): **1,088 checks, 0 failures, 26 of 26 scenes**
both runs (logs: `fixes/tests_fixes_run1.txt`, `tests_fixes_run2.txt`); +32 checks over 1da6750. The bench's logic
headless (`tools/bench/run_m4a_bench.sh --headless --quick`, `fixes/bench_m4a_headless_check_fixes.txt`): Saltwick p95
7.59 ms, Drift Road 7.80 (max 13.73), Blackpine 8.34 (max 11.36), the bridge edge 7.80 (max 13.73), no frame over 16.6
or 33 ms, no fade: **PASS** per zone and for the edge (before the fixes: one frame of 18.3 ms on Drift Road). Headless has
no GPU, so draws and GPU time are not measured: the 106 road pines are separate meshes (about 2 draw calls each where
in view) and the near band adds about 30% more MultiMesh pines, so **the owner should rerun `tools/bench/run_m4a_bench.sh`**
on his RTX 2070. If Blackpine misses the rule, lower `near_tree_count` / the `add_road_pines` count or merge the road
pines into MultiMeshes.

**A less linear layout (deferred, not built).** Each zone is one corridor along a centre line. To branch it: (1) let a
layout hold several centre lines, a main road plus side paths, each its own corridor joined to the walk polygon (the
builder bakes any polygon; the map and the explored grid already work on cells); (2) clearings as wide nodes on the
road with a camp or a chest; (3) one loop per zone that rejoins the road (two paths round a frozen lake or a hut
cluster); (4) dead ends that pay: a cellar door, a champion pack or a chest at the end of a side path, so leaving the
road is a choice. §7's density table would then count packs per path, and the road bot would need a route per branch.

## Verification (all by agent)

- **`tools/run_tests.sh`, twice on the world work (commit `432eb61`): the import check and 24 test scenes, 1,031 checks,
  0 failures, 0 script errors, both runs the same; twice on the final commit (with the AI files): 25 scenes, 1,052
  checks, 0 failures, 0 script errors.** Every existing test keeps its count (849 on `main`; 182 new in the world work,
  21 for the AI files).
- **After review: an intermittent failure, found and fixed.** The suite was run in a loop (logs in scratch) until it
  failed: `test_world`, "cellar_blackpine_1: the chest gives its hoard once (-1 drops)". **Cause (the test, not the
  game):** loot was still on from the level checks, so the cellar pack's drops scattered round the room; when one landed
  within 1.8 m of the hero standing at the chest, A picked up that item first (the game's rule: the nearest thing) and the
  test counted it as the chest's drops. Unseeded, so it happened about one run in five. **Fix (test-only):** the pack's
  drops are cleared before the chest check, and a new check per cellar asserts that A next to the chest opens the chest
  (+4 checks: `test_world` 74). **A second cause found in the same loop:** an Xbox controller was switched on on this PC
  during the runs; the tests strip pad bindings but the hero still reads raw pad events to know which device you use, so
  a stray stick or button turned him to pad mode and failed `test_movement`'s cursor-facing check (3 of 12 runs).
  **Fix (harness):** `Player.only_pad_device` (default -1: the game is unchanged) makes the hero ignore every pad but the
  tests' private one, set to 7 in `tools/tests/test_base.gd`; `test_movement`'s own pad event now uses that id (a setup
  line; the check is unchanged). `test_playthrough`'s "Leech Bolt kills trash in about 3-4 hits" failed once in that
  loop (it had only 2 samples, it needs 3); not reproduced since. **Result: 12 full runs in a row, 1,056 checks each,
  0 failures, 0 script errors, with the controller still connected.**
- **New tests (5 scenes):**

| Test | Checks | What it proves |
|---|---|---|
| `tools/tests/test_world.tscn` | 70 | The zone data; every zone loads (by waypoint travel); **every place, both sides of every edge and every pack spawn reachable on the navmesh**; each road 400-500 m (469 and 467 m) and walkable end to end; §7 density exactly; **every monster's level is the data's** and rises along the road; **item level = monster level** on every drop; the Rime-Caller's 1.0 s tell, its aimed shard hitting, its shield soaking; Iceskin and Heatless; **all 4 cellars**: door reachable, down, one pack at the cellar's level, chest once, stair back to the door, the road above kept; **900+ frames of play in each zone** (walk, Leech Bolt, attack, dodge through the real input actions) |
| `tools/tests/test_edge.tscn` | 15 | **The Drift Road -> Blackpine Wood crossing**: the hero walks from Drift Road's waypoint fighting, over the bridge; Blackpine loads on a thread and dresses over several frames; it opens before he gets there; **no frame over 33 ms (headless proxy: worst 17.6 ms over 5,409 frames; no load step over 16 ms)**; no fade; Drift Road freed once well behind; the way back the same; Saltwick's gate; the fade when an edge is reached before the zone is in, and it lifting; the pass closed |
| `tools/tests/test_saves_world.tscn` | 64 | **Every save fixture** loads and migrates (v1, v2, v3, shared v1); a later version refused; the stash tabs, **999** and the 1,000th refused, Tinder stacks, equipment refused; **separate character and shared files**, each with 3 backups and no temp file left; **save, quit and reload in each zone** (wakes at the last waypoint, inventory, gear, gold and shared stash intact; a road whose waypoint was never touched wakes you in town); **waypoints** found by walking up, lit, the menu by **real joypad events** (d-pad, A, B) and **the mouse** (a row travels, outside closes); **the map** shows walked ground and not the far road, more as you walk, Tab and the shipped View binding (a real joypad button) open and close it in town, a zone and a cellar, the corner-map hint, the explored ground saved; the stash screen by its real handlers; a second hero sees the shared tabs |
| `tools/tests/test_town_events.tscn` | 27 | Gamble prices (1,800 / 2,700 at level 10), **gamble odds over 200,000 seeded rolls** within 4 standard errors, item level -4 to +3; Brannoc, Tova, Hessa, the stash and the fire reachable; Tova heals, sells into the belt, respecs below 15 only; a gamble bought; **Keep the Cairn Lit** done in 60 s against waves, once per reset, failing when you leave; **Free the Frozen**: 3 callers, a villager freed in 2 s, refrozen after a 1 s tell, done |
| `tools/tests/test_road_bot.tscn` | 6 | The road bot (below) |

- **Changed checks:** `test_items` three lines that named save version 2 now read the current version ("loads into
  version 3", "saves as the current version (3)", "an unknown version (current + 1) is refused"), the same checks and
  count. No other existing check changed. Every existing test keeps its count (849 on `main`).
- `godot --headless ... res://scenes/main/world.tscn --quit-after 1200 -- new`: 1,200 frames, exit 0, no errors.
- `tools/build_zones.gd` run twice: byte-identical scenes.

### The road bot against §7's XP plan

A new level 1 hero walks on foot (click-to-move along the road), fighting with Leech Bolt, Clot Shards, the basic attack
and (from 6) Open Vein, drinking when hurt, stepping out of crowds, killing a pack's followers before its elite, placing
points as a player might. Game time, headless:

| Zone | Time | Level | Kills |
|---|---|---|---|
| Saltwick Hold (fire to gate) | 0.1 min | 1 | 0 |
| Drift Road (whole road, both cellars, the cairn) | **4.9-5.0 min** | **1 -> 5** | 192 |
| Blackpine Wood (bridge to its waypoint, about 190 m) | 1.9 min | **5 -> 6** | 110 |
| Home by the waypoint menu | | 6 (about 4,650 XP) | 1 death on the way |

**Against the plan:** §7 says "level 6 early in Blackpine Wood" and a 5-6 minute Drift Road clear: **both hold** (the bot
also did both cellars and the cairn on Drift Road). Two notes for balance work: the bot died once, to Blackpine's first
unique with its minions (a player who dodges would not); and enemies near the town gate follow the hero into the town
square (nothing stops a chase at an edge).

## Evidence (`~/.local/share/rimeblood-agents/evidence/m4a/`)

Software-rendered on a virtual display (lavapipe): fine for looking, useless for GPU numbers.

| File | What it shows |
|---|---|
| `m4a_1_saltwick_market.png` | Saltwick Hold from the game camera: the market by the fire, the corner map |
| `m4a_2_drift_road_fight.png` | Drift Road at night, a fight with a Frostjaw champion pack |
| `m4a_3_blackpine_wood.png` | Blackpine Wood at night, a fight with a unique and Rime-Callers |
| `m4a_4_edge_bridge_crossing.png` | The bridge from Drift Road into Blackpine Wood, with Blackpine loaded ahead |
| `m4a_5_waypoint_menu.png` | The waypoint menu |
| `m4a_6_stash_material_tab.png`, `m4a_6b_stash_shared_tab.png` | The stash: the material tab, a shared tab |
| `m4a_7_full_map.png`, `m4a_7b_corner_map.png` | The full map and the corner map after walking part of Drift Road |
| `m4a_8_cellar.png` | A cellar |
| `m4a_9_mask.png`, `m4a_9b_mask_crop.png` (and `_noai`) | The hero by the fire with the AI mask texture on, and M3's plain mask (`_noai`); 3x crops of the face |
| `m4a_10_ward_banner.png` (and `_noai`) | The AI ward banner by Saltwick's fire under the night look |
| `m4a_11_inventory_icons.png` (and `_noai`) | The inventory with the AI icons, and with the pipeline's |
| `ai_icons_side_by_side.png` | The two icon sets side by side at inventory size (2x) |
| `tests_run1.txt`, `tests_run2.txt` | The two full test runs on the world work; `tests_ai_run1.txt`, `tests_ai_run2.txt` on the final commit |
| `bench_m4a_headless_check.txt` | The benchmark's logic run headless (`--headless --quick`; numbers meaningless) |

Re-make them: `tools/capture/capture_m4a.tscn` (command in its header).

## The owner's benchmark

```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m4a/world && tools/bench/run_m4a_bench.sh
```
One window, about 15 minutes, no sound, your saves untouched: a hero who cannot die walks Saltwick Hold to the gate,
the whole of Drift Road fighting, over the bridge into Blackpine Wood while it loads, and on to its waypoint. It prints
frame times per zone and for the 60 m either side of the bridge, and the §10 pass rule (95th-percentile frame under
16.6 ms, no frame over 33 ms) for the whole run and for the edge.

## What was cut or stubbed

- **Cut: nothing** from M4a's scope (the events and cellars are both built).
- **Stubbed / placeholders:** Frostjaw Hounds on Kenney's mini zombie (below); Tova, Hessa and the frozen villagers on
  Kenney's mini character; houses, huts, sledges, the cairn and the bridge from Kenney kits and boxes; 4 of §7's 9
  affixes (Hungering, Snow-Wrapped, Rime-Trail, Kin-Called and Cold Heart are not built); the "more stash tabs for
  gold" (§6) are not built; the Whiteout rule (M4d); the pass to Frostgate Mill is closed.
- **The cellar treasure class** is used for cellar chests and event rewards (the data has one; the plan gives no
  separate event table).

## Where the plan disagreed with itself or with this brief (reported, not redesigned)

- **Blackpine Wood's density vs its spacing.** §7 asks 250 trash with a pack every 15-20 m on a 400-500 m zone and packs
  of 6-10 (plus 1-2 Rime-Callers). With the stretches kept quiet (edges, the waypoint, cellar doors and the event's
  clearing) that needs packs about every 12.6 m on average; Drift Road comes out at 16.2 m. The totals follow the table.
- **"Region 1" levels per tier:** §2 gives the whole Saltwick Coast as 38-44 (Tier II) and 60-63 (Tier III), not per
  zone; the data splits them along the road as placeholders (Tier II and III are M5).
- **The edge test** asks "no frame over 33 ms", a GPU-inclusive number; the headless test is a CPU-side proxy, and
  only the owner's bench measures the real thing.

## Checks I could not run

- **Real GPU frame times** (the bench above) and whether the night look in the big zones holds §10's pass rule.
- **Sound by ear** (the new zones add no sound slots; the fire and wind ambience play as in M2).
- **Feel:** whether levelling 1 -> 6 feels right, whether the packs are too dense, how the Rime-Callers' shards read in a
  real fight, the gamepad feel of the waypoint menu and the map.
- Pink squares round a Clot Shards fight at night in the software-rendered shots: they look like blood steam or the
  shard splash drawn without its texture under lavapipe; to look at on the GPU.

## For M4b

- **Frostgate Mill:** add a row to `data/world/zones.json` (kind `stronghold`, level 7) and a layout under
  `scripts/world/zones/`, then remove `"closed": "m4b"` from Blackpine Wood's `frostgate_pass` edge (the pass is at
  (-99, -915), leaving along -z). `tools/build_zones.gd` builds the cap and links for it. The mill trader's stash can
  reuse the stash place kind; a relit mill becomes a waypoint by adding it to `WaypointMenu.ORDER` and a `Waypoint`
  place in its layout.
- **Families and models:** the Frostjaw Hounds still use the M1a placeholder; Quaternius' Ultimate Animated Animals (on
  disk, CC0: Wolf, Husky, Fox) can make a trash hound through the M3 pipeline (`build_hound.py` as a template), kept
  smaller and different from the Sledge-Hound. The trash Hollowed is the KayKit skeleton, not ART_DIRECTION's
  rag-wrapped corpse (sheet 05). The Rime-Caller is the KayKit Skeleton Mage, unretargeted.
- **Minions and corpses:** Thralls (allies) survive zone travel (`Crowd.clear_hostiles` keeps them) and teleport to
  the hero beyond `Tuning.thrall_teleport`; corpses belong to the crowd, not the zone, so a corpse can stay in a zone
  that was freed until the 40-corpse cap removes it. A minion AI that walks across an edge uses the same navigation
  links. Hungering (eating corpses) and Kin-Called are not built yet.
- Enemies have zone memory by pack and index (`Overworld.memory`); a boss needs its own entry (not reset by resting, if
  first-kill rewards should stay).
