# M4e results: Region 1 comes alive (the layouts)

Date: 2026-12-01. Merged to `main` as PRs #1 to #5 (merge commits, in order), ending at `00a0ba7`; built from
`m4e/base` at `0d41068`. Godot 4.7.2-stable. Built and checked by agents, **headless with dummy audio**: no gamepad in
hand, no GPU numbers, no sound through the speakers. The owner's 1080p RTX 2070 bench on `main` failed on one frame over
33 ms while Blackpine Wood loaded; with the fix in PR #11 it passes (2026-12-01), which signs off M4. The figures are in
[The owner's bench](#the-owners-bench).

Scope: the layout slices of the M4e roadmap ("Region 1 comes alive"): S1 the layout engine, S2 Drift Road, S4 Blackpine
Wood, S6 the Frostgate Mill climb, S7 Saltwick's structure, S8 the cellars and caches, S9 the whole run, plus one fix from
the owner's playtest. Everything new stands in the grey M4a (Kenney) placeholders. The dressing slices (S3 Drift Road,
S5 Blackpine, the town's lanterns and smoke) and K1 (the Rimeblood art kit) were not built here.

**The roadmap.** Every M4e PR and code comment cites `roadmap/M4E_REGION1_PLAN.md` (its §3, §5 and decisions D6, D7,
D10, D11). It is in the repo at `docs/planning/roadmap/M4E_REGION1_PLAN.md` (added 2026-12-01, with its plan maps in
`docs/planning/roadmap/m4e-maps/`), so the section numbers quoted below and in the code can be checked against it.

## What was built

### 1. The layout engine (S1, PR #1): `30dd965`
- **Several paths per zone.** A `ZoneLayout` (`scripts/world/zones/zone_layout.gd`) that sets `paths` now holds a main
  road plus side paths (spurs and loops) and round clearings. `merge_paths()` merges them into one walkable shape and
  rounds every inward corner (`corner_round`).
- **Islands.** The middle of each loop becomes a solid island, with walls round it in the builder.
- **Drops.** `drops` mark where the ground falls away: no snow or trees, a rock lip, and sea ice or a river below.
- **Placement.** Elites are hand-placed. Trash stands at stations along each path: each side path takes its own `trash`
  share and the main road takes the rest, and every pack keeps fight room.
- **Baked ground.** `ZoneLayout.bake_ground()` bakes the trodden-path distance and the rock, needles and ice into the
  zone scene's meta. The snow shader reads it, which removes the old 16-segment road limit.
- **Opt-in.** A layout without `paths` builds exactly as in M4a: at S1 every existing scene rebuilt byte-identical.
- **Save v6.** Explored map bits now record the grid they lie on (`CharacterState.explored_grid`). A v5 save takes its
  grids from `data/world/map_grids_v5.json`, written once by `tools/world/freeze_map_grids.gd` and frozen. `WorldMap`
  moves explored cells to a zone's current grid by world position when a layout changes.
- **Town portals.** A saved portal is snapped onto its zone's current navmesh (`TownPortal.snap_spot`). A cellar portal
  returns to the cellar's door where the layout has it now.
- **Built maps.** `tools/world/layout_map.gd` draws a layout as built: `docs/m4e/drift_road.svg`,
  `docs/m4e/blackpine.svg`, `docs/m4e/frostgate_mill.svg`.

Found on the way (S2 and S4):
- Layouts and their scatters (trees, rocks) are built once per game (`Zone.layout_for`; `Overworld.warm_layouts()` at
  start, about 0.2 s). Before this, building the layout cost about 62 ms in the frame a zone joined at an edge, and one
  load step reached 22 ms against the 16 ms budget (both caught by `test_edge`).
- No road pine or road prop stands within `ZoneLayout.CORNER_CLEAR` (6 m) of a corner: the corner sweep found two
  pockets.

### 2. Drift Road laid out again (S2, PR #1): `777c5a2`, `5f8f2d7`
- **Main road**, about 487 m, with bends up to 35°. The Gate road is 14-16 m wide, with a champion at its first bend.
  The Drifts narrow to a 14 m choke with a champion.
- **Side paths:**
  - the Salting Shed spur (cellar 1);
  - the Wreck Fork shore loop round a black-rock bluff (an island), with a hound champion;
  - Cairn Head, a dead end on a headland over the sea, with Keep the Cairn Lit;
  - the Drovers' Camp, with the unique and cellar 2.
- **The Whale Strand** clearing holds the waypoint, moved about 30 m to (12, -226).
- **Edges unchanged.**
- **Trash:** 105 main road, 25 shore, 12 Drovers, 8 Salting Shed: 150, with 3 champion packs and 1 unique.
- `test_m4a_bench`'s road cuts follow the new road (realistic 10 points, about 145 m; death 7; stress 16).

### 3. Blackpine Wood laid out again (S4, PR #2): `d982a66`, `5f3521e`
- **Main road**, about 478 m, with bends up to 39°, and two bends and a champion before the pass.
- **Side paths:**
  - the Stream walk loop round a pine stand: 45 trash, a champion and (from S8) a cache;
  - the Root Cellar spur: unique 1 and cellar 1;
  - the Hollow Pine loop round a second pine stand, to a clearing on the lip of the Blackwater Ravine: Free the Frozen
    moves here, with 20 trash and a champion on the way back;
  - the Charcoal Pit spur: unique 2 and cellar 2.
- **The Blackwater Ravine** is a drop, with a frozen river 40 m down. The river does not join NightLook's `shadow_floor`
  group, or Blackpine would keep the full 70 m moon shadow everywhere (`test_perf` caught it at `d982a66`).
- **Unchanged:** the waypoint (-62, -676) and the edges.
- **Trash:** 160 / 45 / 20 / 15 / 10 = 250, with 5 champions and 2 uniques, all hand-placed.
- **Whiteout wayfinding:** guide-rope posts every 24 m just outside the main road, and warm unshadowed lanterns at the
  six junctions. Both are grey placeholders and stand off the walk, so they need no colliders.

### 4. The Frostgate Mill climb (S6, PR #3): `f3a53e2`
- The straight 110 m climb from the pass becomes a **switchback round a rock rib**: two bends, none over 39°, the last
  one turning to face the yard and its wheel. Pass to fire is about 199 m.
- **The Millrace gorge** on the left is a drop, with a frozen river 30 m down.
- **The Sluice spur** (31 m) ends on a ledge over the gorge and carries 10 of the climb's 60 trash.
- Lanterns at the two junctions.
- **The yard is unchanged:** the road from (-95, -1034) on, the fire, the buildings, the stash, Edda, the waypoint, the
  Barrow Door, and the hound's 30 m yard and leash. Only the yard's entrance point moved 3 m, outside the hound's circle.
  The water wheel is 1.5x its size, in the same place.

### 5. Saltwick Hold, the structural part (S7, PR #3): `9e7c047`
- **Lane corners chamfered** by 1.5 m at (19, -9) and (27, -9), where the gate lane meets the market. That was the bench
  hero's old stuck spot. The corner sweep presses into both.
- **The Watch Ledge**, about 16 x 10 m on the cliff's shelf, with a cold, unlit signal beacon (a collider; grey
  placeholder). Two decorative rocks moved off it.
- **The Bore's plot** (x 30-44, z -34 to -14) is fenced and clear of pines. It is not walkable: M5 opens it.
- **A whale-rib arch** over the gate lane, its feet just outside the lane (grey bone placeholder).
- Held back for the dressing slices: lanterns, chimney smoke, coast props, townsfolk. Held back for the owner's wording
  (D11): the beacon's lore line.

### 6. Four cellars and the caches (S8, PR #4): `af767cb`
- **Each cellar is its own Barrows prefab.** Each keeps its id, origin, one pack and one chest. The lights cast no
  shadows; the props wait for the Rimeblood kit.

  | Cellar | Room | Light |
  |---|---|---|
  | Salting Shed | gallery, 24 x 12 | a sea-grey draught |
  | Ice-House | round, 20 m | one cold shaft from a roof hatch |
  | Root Cellar | crypt, 18 x 14 | dim earth |
  | Charcoal Kiln | vault, 14 x 14 | an ember glow, the one warm cellar |

- **Four caches (D6)**, each a chest in the open at a dead end: the Salting Shed and the drowned longhouses on Drift
  Road's shore path, Blackpine's Stream walk, and the Mill's Sluice ledge. The new `cache` treasure row is the cellar
  chest's row at 1 pick, so there is no new loot rule. A cache opens once per area reset (`Overworld.memory.caches`), and
  trash keeps 5 m clear of it.
- Lore lines (D11) are not added: the drovers' tally board, the miller's ledger and the Hollow Pine's post wait for the
  owner's words.

### 7. The whole run (S9, PR #4): `4b15013`, `2127e28`
- `ZoneLayout.route(style)` is the walk the bots take: `main`; `loop` (each loop taken at its fork); `full` (as `loop`,
  plus every spur out and back with its cellar or event).
- **The M4a bench walks `loop`:** the main road plus Drift Road's shore path and Blackpine's Stream walk. At `2127e28`
  the bench reads the shared, warmed layouts. Before that it built a fresh layout (about 70 ms) at each leg's start,
  which showed as single frames of 124 ms in Saltwick and 76 ms at the bridge in the headless bench.
- **The road bot runs both styles end to end**, Saltwick through Drift Road to Blackpine's waypoint (headless, game
  time). The bots are not player simulators, so nothing was rebalanced on these numbers.

  | Style | Drift Road | Level leaving Drift Road | Level at Blackpine's waypoint |
  |---|---|---|---|
  | Full clear | 5.6 min | 1 -> 5 | 6 |
  | Main road only | 2.7 min | 4 | 5 |

### 8. Owner playtest fix: the Mill's yard is peaceful, the climb fights (PR #5): `fd15453`
- **The bug:** relighting Frostgate Mill made the whole zone a town. The yard and the climb share one zone, so after the
  relight the climb had no combat (no attacks or skills, monsters ignored the hero) and the town portal was refused there.
- **The fix:** `Overworld.in_town_at(zone, pos)`. A town zone is peaceful everywhere except Frostgate Mill, where peace
  covers only a 35 m circle round the yard's `Boss` place (Edda, the stash, the fire, the Barrow Door) and stops before
  the climb's packs. Cellars are never towns. The Overworld now notes the town state every edge tick, so walking between
  the yard and the climb switches combat off and on without a zone crossing. `TownPortal.refusal()` uses the same rule.

### 9. Town dressing: the owner's Meshy props placed (draft PR, branch `claude/project-thread-mo6nbn`)
- **Where they stand** (the owner's eight Meshy props, PR #10, textured):
  - Saltwick Hold: the stash chest on the stash's spot (the grey box goes), Brannoc's anvil before the forge, the
    Hearth-Pot beside the stash (the market, so M2's locked square is untouched), an upturned boat roofing a lean-to
    against the forge (§3.1's boat shed), whale bones by the whale-rib gate's feet and the boat.
  - Drift Road: two boats on the Shore path's sea side by the drowned longhouses, one by the Salting Shed, whale bones
    on the Whale Strand round the waypoint.
  - Frostgate Mill: the great fire is the great hearth; the stash chest stands between two frozen braziers, which take
    flame with the great fire. The mill house's door faces away from the camera, so nothing stands there.
  - Every waypoint: the ward stone is its carved stone, the ward flame in its cup.
- **Saltwick's life (§3.1):** eight small warm lanterns (the market's corners, the gate lane, the overlook road), dimmer
  than the great fire, and a thin plume of smoke from every chimney. No townsfolk.
- **How:** `scripts/world/ai_props.gd`, one table per layout (`ai_props`). Each solid prop gets its manifest collider and
  a navmesh cut; `audit_solids` finds 0 offenders in every zone; `test_ai_assets` checks every prop stands somewhere
  with its collider.
- **Bug found on the way (on `main` too):** Drift Road's pines and rocks stood inside Saltwick's market (the road's
  shoulder reaches past the town gate), and a tall one hid the stash. Trees and rocks now keep to their side of a town
  gate; the bridge and the pass keep both zones' trees (`test_layout_paths`).
- **Budget** (`tools/bench/zone_draws.tscn`, lavapipe at 1080p, the same points on `main` and on the branch): draw
  calls -7% to +6% at every point (Saltwick -3% to -7%, because the market lost Drift Road's trees; Drift Road's
  Salting Shed +6%; the mill +0% to +4%). Primitives rise up to about 25% in Saltwick and the mill (the props are
  2,500-10,000 triangles each, and they cast shadows). Every prop is inside its budget (landmarks 15k: the great hearth
  10k, the boat 6k).
- **Shots** for the art review: `tools/capture/capture_town.tscn`; the set is in
  `~/.local/share/rimeblood-agents/evidence/town-dressing/`.

## Tests
New: `test_layout_paths` (the engine on `tools/tests/fixtures/paths_layout.gd`, plus Saltwick's chamfers, ledge, plot
and arch, and the four cellar rooms), `test_corners` (the corner walk-out sweep: 46 corners on Drift Road, 18 on the
Mill, and Blackpine and Saltwick), `test_saves_v6` (fixtures `save_v5_m4e*.json`: the map remaps, the bluff is not drawn,
portals snap). Grown: `test_world` (every path end to end, both sides of each island, fight room, trash per path, every
cache), `test_road_bot` (two styles), `test_town_events`, `test_whiteout` (storm packs and elites on the side paths),
`test_mill`, `test_town_peace` (the yard and the climb), `test_solids` and `audit_solids`.

| Head | Run | Result |
|---|---|---|
| `30dd965` (S1) | `tools/run_tests.sh` | 2092 checks, 0 of 49 steps failed |
| `5f8f2d7` (S2) | `tools/run_tests.sh`, twice | 2106 checks, 0 of 50 steps failed, both runs |
| `5f3521e` (S4) | `tools/run_tests.sh` | 2117 checks, 0 of 50 steps failed (`d982a66` had failed `test_perf`) |
| `f3a53e2` (S6) | `tools/run_tests.sh` | 2122 checks, 0 of 50 steps failed |
| `9e7c047` (S7) | `tools/run_tests.sh` | 2127 checks, 0 of 50 steps failed |
| `af767cb` (S8) | `tools/run_tests.sh` | 2133 checks, 0 of 50 steps failed |
| `4b15013` (S9) | `tools/run_tests.sh` | 2134 checks, 0 of 50 steps failed |
| `2127e28` (S9 bench fix) | `tools/run_tests.sh`, twice | 2134 checks, 0 of 50 steps failed, both runs |
| `2127e28` | `tools/bench/run_m4a_bench.sh --headless --quick` (realistic) | passes; worst frame 11.7 ms (CPU only, frame numbers not meaningful) |
| `fd15453` (PR #5) | `test_town_peace` only | passes; the full suite was not run at this head |
| `2d8bab5` (`main` at `de407f2` with PR #9 merged in: docs and 3 `.import` files only) | `tools/run_tests.sh`, four times on 2026-12-01 | last run 2141 checks, 0 of 50 steps failed. Two earlier runs failed one check, `test_m4a_bench` "stress: it still makes the pile" (44 awake against a bar of 45, three times the realistic run's 15); that test passed alone four times and in a 23-test run, so the bar sits on a flaky edge. The first run's cold `--import` aborted (a Godot thread error) and failed every step; a re-import fixed it |

The headless bench at `2127e28` saw an awake crowd of at most 15 on Drift Road (139 kills, level 1 -> 4) and 20 in
Blackpine (level 5 -> 6).

## The owner's bench
`tools/bench/run_m4a_bench.sh` (realistic, the `loop` route), 1080p, RTX 2070, V-Sync off, Ollama off. The pass rule is
p95 under 16.6 ms and no frame over 33 ms. On `main` it failed on one frame over 33 ms while Blackpine Wood loaded; with
the fix in PR #11 it passes (2026-12-01), which makes that run M4e's baseline (D10) and signs off M4. Files in
`~/.local/share/godot/app_userdata/Rimeblood/` (`bench_m4a_<name>.txt`, `.json`, `.csv`).

| Run (`<name>`) | Code (the header) | p95 frame | Worst frame | Over 16.6 ms | Over 33 ms | Result |
|---|---|---|---|---|---|---|
| `fans_fixed_133721` (2026-11-30, before M4e) | `main` before the M4e merges | 4.13 ms | 50.97 ms | 40 | 2 | FAIL |
| `fans_fixed_no_ollama` (2026-11-30, before M4e) | the same | 3.81 ms | 22.16 ms | 13 | 0 | PASS |
| `m4e_2026-12-01` | `main` @ `af6f57b` (+ 3 `.import` files the editor rewrote) | 3.69 ms | 41.40 ms | 16 | 1 | FAIL |
| `fix_2026-12-01` | the same `main` (the fix was not in this run) | 3.69 ms | 41.80 ms | 15 | 1 | FAIL |
| `fix_2026-12-01b` | `claude/project-thread-xwji3h` @ `96ffeb9` (PR #11) | 4.12 ms | 21.45 ms | 1 | 0 | **PASS** |

**The frame over 33 ms (PR #11).** About 10 s before the Drift Road -> Blackpine bridge, Blackpine Wood dresses itself in
the background. Merging its pines, rocks and island pine stands used `SurfaceTool.append_from()`, and with a real
renderer each call read the kit mesh back from the GPU (the dummy renderer keeps meshes on the CPU, so headless runs
never showed it). Each pine step took 16-20 ms on the owner's PC, and the island stands, built in one step, about 40 ms:
the 40 ms of game CPU in the failing runs. The Nov 30 runs show the same burst on Drift Road (peaks of 22 and 27 ms).
PR #11 reads each kit mesh back once (`scripts/world/cpu_mesh.gd`) and merges from that copy; the merged meshes are the
same (`test_perf` checks it). In `fix_2026-12-01b` the worst frame in the 20 s before the bridge is 11.6 ms of game CPU,
against 40 ms before. Its one frame over 16.6 ms (21.45 ms, 19.4 ms of game CPU, at 115 s on Drift Road with 2 awake)
is not the zone loading; the earlier runs had a similar lone frame at about 100 s.

In `fix_2026-12-01b` the crowd is representative: Blackpine's awake crowd peaks at 23 (12 in the two failing runs, which
flagged them UNREPRESENTATIVE), Drift Road's at 15; 235 kills, 45.5 a minute while fighting outdoors.

## Not done
- **The dressing slices**: S3 (Drift Road), S5 (Blackpine: the Hollow Pine landmark and its red core, textures) and the
  town's townsfolk (the lanterns, chimney smoke and the Meshy coast props are in, section 9). The bench gate on them is now passed; they still need the
  Rimeblood kit.
- **K1, the Rimeblood art kit**: a first, not review-ready pass is on branch `m4e/k1-kit` (`597955a`). It needs the
  owner's art inputs.
- **Lore lines (D11)**: the beacon, the drovers' tally board, the miller's ledger and the Hollow Pine's post.
- **The owner's pad checks** in [PLAYTEST.md](PLAYTEST.md) (M4e S1-S9): whether the hero sticks anywhere, whether the
  main road reads as the way on (also in the storm), whether side paths and caches are worth the walk, and the full run
  from Saltwick to Skarrow with time, levels and deaths. Their answers are not recorded here.
- **The roadmap file** (see the top).

## Deviations and open decisions
1. **Road pines.** `test_world` asks for at least 20 road pines in an M4e layout, down from 30. The 14-24 m roads plus
   the corner rule leave room for 30 on Drift Road, but only just. The near band (at least 150 within 10 m) is unchanged.
2. **Walk area is +17% on Drift Road, not the plan's +3%.** The clearings and 215 m of side paths account for it. Tree
   and rock counts are unchanged.
3. **Game start takes about 0.2 s more**, to warm the M4e layouts.
4. **The bots kill faster than the plan assumes:** a full clear of Drift Road took 5.6-6.1 min against the plan's 6-7,
   and main road only 2.6-2.7 min against 4-4.5. Nothing was rebalanced on bot numbers.
5. **The yard's 35 m peace radius is a literal** in `scripts/world/overworld.gd`, not a `Tuning` value or data. Open:
   whether it should move.
6. **The town state is noted every edge tick,** not only on a zone change.
