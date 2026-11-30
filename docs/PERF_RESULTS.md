# Perf pass: the M4a world against the §10 frame rule

Branch `perf/world-frames`, from `5e76510` (main, M4b merged). Goal: make the owner's run of
`tools/bench/run_m4a_bench.sh` pass GAME_PLAN §10 (95th-percentile frame under 16.6 ms, no frame over 33 ms) on his
RTX 2070 without changing the M2 look. The bench's route, legs and pass rule are unchanged, so its numbers compare
directly with the run below.

## The owner's run before (2026-11-29, RTX 2070, 1080p, V-Sync off, X11)

```
leg              frames fps avg  ms p50  ms p95  ms p99  ms max  >16.6   >33  draws  gpu ms pass
Saltwick Hold      2537   293.8    3.42    4.28    4.86    6.79      0     0    667    3.25 PASS
Drift Road        40231   179.3    4.35   12.99   16.24   37.82    320     7   1031    5.27 FAIL
Blackpine Wood     8530    79.0   12.34   18.17   22.76   41.27    879    16   1499   12.13 FAIL
edge (bridge)      5846    76.0   13.11   18.26   21.60   41.27    763    18   1550   12.56 FAIL
whole run         51298   150.5    4.77   15.06   18.29   41.27   1199    23                FAIL
```

## Causes found (with evidence)

### 1. The hitches: every spawn rebuilt every enemy's animation caches (CPU)
`Enemy.setup` set `loop_mode` on the family's walk and idle clips on every spawn. Those `Animation` resources are
shared by every enemy of the family, and setting `loop_mode`, even to the value it already has, emits `changed`.
That clears the caches of every AnimationPlayer using the clip, so on the next crowd pass each live enemy rebuilt its
cache.

Evidence from the spike probe (`tools/bench/spike_probe.tscn`, the bench's own walk, headless, with timing added for
the run):
- Every frame over 20 ms was a pack-spawn frame (+3 bodies). The bodies took only 2-3.5 ms to make. The crowd's
  animation pass took 13-16 ms on those frames and 0.3-0.6 ms on the frames either side. The same enemies were
  advanced in both cases: 92 enemies cost 15.1 ms, about 0.16 ms each, against about 0.006 ms normally.
- A scratch scene with 80 Hollowed: one `advance` pass took 0.7 ms. After one more `spawn_enemy` it took 18.7 ms,
  then 0.7 ms on the next pass. With the fix the spawn-frame pass took 0.69 ms.
- The cost grows with the crowd, so it was worst in Blackpine, where 160-180 enemies are alive (headless max 40.7 ms),
  and at the edge. This explains the owner's 38-41 ms frames while GPU time stayed near 5 ms.
- No pipeline compilations showed up on spike frames (`Performance.PIPELINE_COMPILATIONS_*`). Zone streaming steps
  were 1-9 ms each, and none of the spikes came from them.

### 2. Blackpine's GPU cost: zone-wide MultiMeshes, drawn into every pass
Blackpine's 1,270 pines (and Drift Road's 430, plus the rocks) were a MultiMesh per model per chunk of 150 trees. Each
MultiMesh's bounding box spanned the whole zone, so wherever the hero stood, every pine was drawn in the camera pass
and in each of the moon's four shadow splits: about 1.0-1.7 million primitives a frame in Blackpine, of which only a
few dozen pines are on screen.

Evidence from the draw probe (`tools/bench/zone_draws.tscn`, lavapipe, 1080p, at fixed points along the route, each
category hidden in turn): in Blackpine the pines alone cost 440-550 draws and 0.73-0.92 M primitives, and the moon's
shadow cost 640-800 draws and 0.86-1.35 M primitives. Sleeping enemies were most of the rest: 110-340 draws, mostly
shadow passes for packs off screen.

### 3. The moon's shadow reached 70 m; the camera sees about 23 m
With four splits over 70 m, the last split (35-70 m) covered ground the fixed camera never shows (about 23 m of floor
at the default zoom, 31 m zoomed out). That split drew pines and whole sleeping packs for nothing. Enemies were
shadow casters at any distance.

Not causes: fog and volumetrics are one global environment, the same in every zone (Saltwick, with the same fog, ran at
3.25 ms GPU). Omni-light shadows are only the town fire's (Saltwick).

## Changes and measured effect

| Commit | Change | Effect |
|---|---|---|
| `eda41c0` | `Enemy.setup` sets `loop_mode` only when it differs | spawn-frame crowd pass 13-16 ms → under 1 ms; headless max frame 40.7 → 18.0 ms |
| `3fcd1ba` | pines, rocks, the sea's rock lip and the road's props are merged into one mesh per 24 m cell (a surface per material); built in ~1.5 ms steps; `Zone.step_dressing` no longer starts a step that would overrun its budget | Blackpine draws −50 to −55%; pine primitives −90% (identical render, below) |
| `0519fd9` | `Tuning.enemy_shadow_cull` (on): an enemy whose shadow cannot reach the screen casts none. `Tuning.moon_shadow_fit` (on): the moon's shadow reaches just past the farthest visible floor (36 m in Blackpine, 52 m on Drift Road with the sea ice, 70 m kept in Saltwick for the valley) and its first three splits still end at 7, 14 and 35 m | shadow draws −35 to −40% more |
| `78af9bb` | probes and `tools/tests/test_perf.tscn` (16 checks) | budgets kept in the suite |

### Draw calls per zone (lavapipe, 1080p, 30-frame average at each point; same points before and after)

| Zone (probe points) | Before draws | After draws | Before primitives | After primitives |
|---|---|---|---|---|
| Saltwick Hold (2) | 718, 603 | 581, 426 | 0.58 M | 0.21-0.36 M |
| Drift Road (4) | 731, 542, 479, 701 | 489, 356, 314, 431 | 0.51-1.05 M | 0.14-0.47 M |
| edge, bridge (2) | 855, 851 | 354, 302 | 1.15 M | 0.16 M |
| Blackpine Wood (5) | 967, 847, 882, 1076, 1045 | 459, 296, 330, 463, 426 | 1.06-1.70 M | 0.15-0.63 M |

The probe stands still with packs asleep. The owner's bench walks and fights, so its counts are higher (it read 667
Saltwick / 1,499 Blackpine against the probe's ~660 / ~960 before). The ratio is the useful number: Blackpine is now
at or under Saltwick's level (probe averages: Blackpine 395, Saltwick 504), and the edge dropped from 853 to 328.

### CPU spikes (headless, the bench's full route and fighting; `spike_probe.tscn`, which writes `user://bench_m4a_spikes.*`, never the owner's file)

| | before (5e76510) | after |
|---|---|---|
| whole run max frame | 40.69 ms | 14.05 ms |
| whole run p95 | 12.74 ms | 10.99 ms |
| frames > 33 ms | 5 | 0 |
| frames > 16.6 ms | 66 | 0 |
| Blackpine max / edge max | 40.69 / 39.82 ms | 12.38 / 12.15 ms |

The headless fixed-rate floor is about 6.9 ms a frame. The slowest frame left (14 ms) is a background dressing frame
of Blackpine, near the bridge. Its biggest step is the seeded tree scatter (`ZoneLayout.wide_trees`, 8.7 ms in one
step), which predates this pass and was left alone because the layout code is shared with M4c. It is the next thing
to move to a thread if the owner's run still shows a frame over 33 ms at the bridge. Headless frames carry no GPU
time; on the owner's PC this frame also pays for rendering. (Before the chunking in `3fcd1ba` was finished, the same
frame reached 18 ms: merged tree steps of 3.4 ms ran two to a frame.)

### The look
`tools/capture/perf_look.tscn -- ab=1` renders nine views (Saltwick fire and gate, Drift Road with the sea ice at 16
and 22 m zoom, mid-road, the bridge, Blackpine at three points) in one run with the world paused and particles hidden.
For each view it renders the same frame twice (control), the perf switches off against on, and M4a's dressing
(zone-wide MultiMeshes, kit nodes) against the merged cells:
- control: max 2/255 per channel, 0 pixels over 8/255;
- merged dressing against M4a's: 0-15 pixels per 1080p view over 8/255 (single edge pixels), so identical;
- switches off against on: 0.07-0.32% of pixels over 8/255, all one-pixel shifts along shadow edges (the moon's
  shadow maps are refitted). No shadow appears or disappears on screen.
- one view (Blackpine far) had the game menu open in one of its shots, so it does not count.
Cross-run comparisons are useless here: the volumetric fog and the glow differ by about 50% of pixels between two
runs of the same commit.

Nothing changes the night look, fog, snow or blood. The two shadow changes are switches in `Tuning` (both on). With
them off the game is as M4a shipped. **For the owner:** if a shadow ever pops at the screen edge, turn off
`enemy_shadow_cull`; if a far shadow looks wrong, turn off `moon_shadow_fit`. (They are `Tuning` values; neither has
an options-menu entry.)

## What only the owner's GPU can judge
- The real GPU time in Blackpine and at the edge. The cuts are big (primitives −60 to −90%, draws −50 to −60%), but
  the fixed costs (volumetric fog, SSAO, glow, 1080p) stay. Saltwick's 3.25 ms with the same post-processing suggests
  Blackpine lands somewhere around 5-8 ms. That is an estimate, not a measurement.
- Whether the shadow-edge pixel shifts are visible in motion (they should not be).
- Whether any spike over 33 ms is left from first-time shader compilation on NVIDIA (lavapipe and headless show none
  on spike frames, but the driver's pipeline cache differs).

## Likely merge conflicts with M4c (`m4c/barrows`)
- `scripts/world/zone_dressing.gd` (most likely): the outdoor steps list, `_trees`/`_rocks` replaced by merged cells,
  `_obstacles` now queues plain props for `_merged_obstacles`. If M4c adds a zone with its own dressing steps or new
  prop kinds, merge by hand. New obstacle models need nothing special: any model in `zl.obstacles` that isn't
  `sledge`/`pillar` is merged.
- `scripts/world/zone.gd` (small): `step_dressing`'s loop.
- `scripts/enemies/enemy.gd` (3 lines in `setup`), `systems/crowd/crowd.gd` (one call in `_process` and a function
  appended at the end), `systems/look/night_look.gd` (one call in `_process`, a block after it, one line in
  `apply()`), `systems/tuning.gd` (two values appended at the end), `scripts/world/square_dressing.gd` (one line
  adding the valley to a group).
- A new zone seen far below the playable ground (a cliff or a pit in view) should put that surface in the
  `shadow_floor` group, so the moon's shadow reaches it.

## Tools added
```
tools/run_tests.sh perf                                                     # the budgets (16 checks)
env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1920x1080x24" \
  godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 --path . res://tools/bench/zone_draws.tscn -- breakdown=1
godot --headless --audio-driver Dummy --disable-vsync --path . res://tools/bench/spike_probe.tscn -- spike=12
env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1920x1080x24" \
  godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 --fixed-fps 60 --path . \
  res://tools/capture/perf_look.tscn -- out=$HOME/.cache/openclaw/project-scratch/rimeblood-look ab=1
```

## For the owner: rerun the bench
From a checkout of `perf/world-frames` (for example this worktree, or `git switch perf/world-frames` in yours), on your
desktop:
```
tools/bench/run_m4a_bench.sh
```
It takes about 15 minutes, opens one window and plays no sound. Paste the part between the "copy" lines back.

## Suite
Full headless suite (`tools/run_tests.sh`, dummy audio), after all commits: **1,329 checks passed; 0 of 33 steps
failed**. That is the base's 1,313 checks in 32 steps plus `test_perf` (16 checks). The `test_perf` clip check fails
against `5e76510`'s `enemy.gd` (10 `changed` signals), so it does catch the bug.

`python3 tools/check_docs.py` reports 6 problems that were already there at `5e76510`: AGENTS.md does not list the M4b
tests (`test_hound_faint`, `test_hound_fight`, `test_mill`, `test_minions`, `test_paths`, `test_skills_m4b`). This
pass adds none and leaves those alone (M4b and M4c edit that list).

# Part 2: the fighting crowd (2026-11-29/30)

Part 1's owner A/B (2026-11-29, RTX 2070, 1080p, V-Sync off; both windows a true 1920x1080) still failed in Drift
Road and Blackpine Wood:

| leg | p50 | p95 | p99 | max | frames over 33 ms | GPU ms avg | draws |
|---|---|---|---|---|---|---|---|
| Perf (`a5ecc24`), Blackpine | 12.35 | 34.79 | 38.35 | 43.66 | 644 of 7930 | 13.31 | 976 |
| Perf, Drift Road | 8.79 | 15.96 | 35.31 | 71.56 | 806 | 9.29 | 812 |
| Base (`5e76510` + probe), Blackpine | 12.81 | 37.75 | 42.26 | 58.78 | 915 | 14.24 | 1507 |

The stationary draw probe (hero still, packs asleep) reads about 3.2-3.6 ms of GPU in Blackpine on both branches, so
about 10 ms of GPU comes from awake, fighting enemies and their effects.

## Steps
0. **Merge.** `origin/main` (`330d15f`, M4c) merged into this branch (`ae79098`). Local `main` (`70d3234`) was
   behind `origin/main`, so the merge used `origin/main`. One conflict, AGENTS.md's test list: both lists kept. The
   barrows follow part 1's conventions (`3cd9bcd`): each floor's wall boxes and pillars (one node each in M4c, 188 on
   floor 3) are merged per 24 m cell (29 cells; the floor's drawables 227 → 68). The floors and the Gnawing Hall are
   flat with nothing seen below, so no `shadow_floor` is needed (the moon's fitted shadow reaches 36 m there). Same
   pixels: `capture_m4c` barrows_1, barrows_2 and hall before and after differ only where the Rimelice moved.
1. **The `a_tree` bug** (`f7e1de6`). `eda41c0` had put AnimationTree creation inside the attack clip's `loop_mode`
   test, so under preset `a_tree` only a family's first enemy got a tree. `Crowd._rebuild_animator` still set
   `loop_mode` on every enemy, which cleared every player's caches on a preset switch. `Enemy.set_loop_once` writes
   only on a real change; the tree no longer depends on it. A new check fails on the old code (0 of 6 spawns had a
   tree; 47 `changed` signals) and passes now (6 of 6; 0).
2. **The bench's labels** (`042a64e`). The table was aligned by position, but "fps avg", "ms p50" and the rest held
   spaces, so a reader splitting on spaces saw each label one column left. Now `fps_avg p50_ms p95_ms p99_ms max_ms
   gpu_ms` (the M2 bench too); the numbers and layout are unchanged.

## What a frame's time goes to (evidence)

**The game's CPU is not the slow frames.** `spike_probe` gained `uncap=1`: headless, the main loop otherwise sleeps
out 6.9 ms every frame (no window can draw), which hides any work shorter than that. On the owner's CPU (Core Ultra 7
270K Plus), the bench's full route, fighting:

| leg (headless, uncapped) | mean frame | slowest 5%: frame | of it physics (crowd move) | awake enemies (slowest 5%) | worst frame |
|---|---|---|---|---|---|
| Drift Road | 1.18 ms | 3.61 ms | 1.61 (1.26) | 103 | 12.93 ms (Blackpine loading behind the bridge) |
| Blackpine Wood | 1.68 ms | 4.94 ms | 2.51 (1.97) | 135 | 8.97 ms |
| Barrows, 3 floors (`barrows=1`) | 0.81 ms | 1.64 ms | 0.31 | 17 | 4.00 ms |

**Nor is the render CPU.** On a virtual display (lavapipe, 1280x720) Godot's measured render CPU is 0.8-1.05 ms a
frame and scene setup 0.4-0.5 ms, at 958 draws in Blackpine. Even a frame with two physics ticks and the worst
streaming step stays well under 33 ms of CPU. On the owner's PC the CPU and GPU work in parallel, so CPU work hides
under a 12-13 ms GPU frame.

**The cost is the size of the fighting crowd.** Woken hostiles chase the hero anywhere; nothing sends them home. The
bench's hero cannot die and walks on, so he gathers every pack he passes: 103 awake enemies on average in Blackpine,
135 on its slowest frames, up to 191 alive (GAME_PLAN §7: 30-45 on screen at peak). They pile round him, on screen,
skinned every frame and casting shadows. On lavapipe (relative, not GPU truth; the same route) a 40 m leash halves
the render:

| lavapipe 1280x720 | no leash (M4c) | leash 40 m |
|---|---|---|
| Blackpine: awake (mean) / draws / GPU ms | 111 / 958 / 154 | 24 / 480 / 81 |
| Drift Road: awake / draws / GPU ms | 80 / 842 / 134 | 16 / 441 / 67 |
| Saltwick (no enemies; control): draws / GPU ms | 499 / 47.5 | 497 / 47.3 |

That is about 5.5 draws per awake enemy (two surfaces, each in the depth, colour and shadow passes).

**Not causes:** pipeline compilations (none on slow frames, on lavapipe or headless), spawn churn (a frame's node
count changes by under one node on average, even on the slowest frames), corpses and loot (no GPU readback
per spawn or death: a family's merged mesh is built once), the sleeping packs in the 55-95 m bubble (off screen they
are culled and cast no shadow: part 1), the barrows' crowds (17 awake at most on the bench walk, 1.6 ms frames).

**Open question, for the owner's GPU only.** Why the slow frames are bimodal (frames sit at about 12 ms or at 33 ms
and up, few between) cannot be seen from here. The viewport's GPU time that the bench averaged leaves out the work
Godot does before the viewport (skinning, particles). The bench now measures each frame (below), so the next run says
whether the frames over 33 ms are GPU (with which part) or a stall.

## Changes

| Commit | Change | Effect |
|---|---|---|
| `35f5901` | The bench prints, under its unchanged table, each leg's game CPU, render CPU, viewport GPU and whole-frame GPU (a timestamp at the head of the frame; includes skinning and particles), p50/p95/max, and their means on the frames over 33 ms. `spike_probe`: `uncap=1`, `fps=N`, `barrows=1`, each slow frame split into process, physics (crowd ai/move/nav), the rest, node churn, awake enemies; a PROFILE table | the owner's next run says where the slow frames go |
| `4c66e76` | `Tuning.hostile_leash_m` (**PROPOSED, off**): above 0, a woken pack monster that far from where it stood gives up and walks home (a hit wakes it again). `run_m4a_bench.sh --tune=<name>:<value>` sets Tuning values for an A/B run and prints them with the results | at 40 m: awake 103 → 23 (Blackpine mean), the slowest 5% of CPU frames 4.94 → 1.78 ms, lavapipe draws and GPU about halved (table above); same route, 60 kills against 53, level 3 both |
| `0be2b6e` | `Tuning.enemy_one_surface` (on): a body drawn with one override material (the night look; corpses) is one surface. Its second surface was a second draw in every pass for the same pixels | draws −11 to −24% in three crowded Blackpine views (576 → 436, 417 → 371, 555 → 431); primitives identical |

The look: `perf_look.tscn -- enemies=1` stands 15 sleeping enemies of five families in front of the hero in three
Blackpine views (90-190 bodies in the frame), pauses the world and renders the bodies with one surface and then with
one per material, in place (same skeleton, same pose). Max 2/255 and no pixel over 8/255, the same as the control
pair of the same frame twice. The leash changes no pixel of any one enemy, but it changes how many follow you.

## For the owner: decide
- **`hostile_leash_m`** (`systems/tuning.gd`; 0 = off). With it on, a train of followers ends: a monster woken more
  than N m from where it stood turns back and walks home, and fights again when hit or approached. 40 m keeps a
  fight's crowd near §7's 30-45 on screen. It changes what the player meets, so it stays off until you say so.
  Monsters that chase anywhere are what let the god-mode bench gather 100+, and a real player who runs
  past packs gets the same train.

## Headless CPU, before and after (the bench's route; `spike_probe`)

| | before (`a5ecc24` + M4c) | after, defaults | after, leash 40 m |
|---|---|---|---|
| 6.9 ms floor (`spike=12`): whole run p95 / max | 10.50 / 15.52 ms | 10.26 / 13.72 ms | — |
| frames over 16.6 / 33 ms | 0 / 0 | 0 / 0 | 0 / 0 |
| uncapped: Blackpine mean / slowest 5% / worst | 1.68 / 4.94 / 8.97 ms | 1.72 / 5.16 / 7.74 ms | 0.77 / 1.78 / 5.62 ms |
| uncapped: Drift Road worst (the bridge stream) | 12.93 ms | 13.09 ms | 10.18 ms |
| uncapped: barrows mean / slowest 5% / worst | 0.81 / 1.64 / 4.00 ms | 0.83 / 1.67 / 8.28 ms (a stair's load frame) | — |

The default changes are GPU-side (draws), so the headless CPU is the same within noise, as expected. The headless
frames carry no GPU time.

## What only the owner's GPU can judge
- Whether the frames over 33 ms are GPU or a stall: the next bench run prints it per leg.
- How much `enemy_one_surface` saves on NVIDIA. Draws fall 11-24% in crowded views; the triangles do not change.
- The leash's real effect (`--tune=hostile_leash_m:40`): on lavapipe it halves Blackpine's GPU work.

## Rerun
```
tools/bench/run_m4a_bench.sh                                                  # this branch's defaults, with the new "where the time goes" lines
tools/bench/run_m4a_bench.sh --tune=hostile_leash_m:40 --out=bench_m4a_leash40     # the leash, A/B
tools/bench/run_m4a_bench.sh --tune=enemy_one_surface:0 --out=bench_m4a_twosurf    # one-surface off, A/B
```
A fair A/B against the pre-perf base should now use a base at `330d15f` (M4c), not `perf/base-probe` (`5e76510` + probe):
this branch carries M4c. The bench's route never enters M4c's ground, but M4c changed the enemy, crowd and corpse
code, and the base should carry this branch's bench diagnostics (`35f5901`, `042a64e`) so both runs print the same
lines.

## Tools added (part 2)
```
godot --headless --audio-driver Dummy --path . res://tools/bench/spike_probe.tscn -- uncap=1 spike=8 [barrows=1] [fps=80] [tune=hostile_leash_m:40]
env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" \
  godot --display-driver x11 --audio-driver Dummy --resolution 1280x720 --disable-vsync --path . res://tools/bench/spike_probe.tscn -- spike=400 expect=1280x720
env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1920x1080x24" \
  godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 --fixed-fps 60 --path . \
  res://tools/capture/perf_look.tscn -- out=$HOME/.cache/openclaw/project-scratch/rimeblood-look enemies=1 only=blackpine
```

## Likely merge conflicts with M4d (`m4d/whiteout`, read from its branch, not its worktree)
- `tools/bench/m4a_bench.gd`: M4d adds a Whiteout line just before the table header and a field in `info`; this
  branch renamed the header's labels and added `tuned` and the diagnostics. Keep both.
- `tools/bench/run_m4a_bench.sh`: both add an option (`--whiteout`, `--tune=`) and a comment line in the same places.
  Keep both.
- `AGENTS.md`: both edit the test list and the bench lines.
- `scripts/world/overworld.gd`: M4d adds about 160 lines (Blackpine's Whiteout spawns, frozen drops) and calls
  `warm_family`, which now warms both merges. No overlapping lines are expected, but M4d's Whiteout adds 30%
  density to Blackpine (§7): a bigger fighting crowd, which is exactly what this part measures. Run
  `run_m4a_bench.sh --whiteout` after the merge.
- `systems/tuning.gd`: different lines (M4d changes `frozen_chance` in the Loot block; this branch appends at the end).
- No M4d change touches `enemy.gd`, `crowd.gd`, `model_prep.gd`, `corpses.gd` or `zone_dressing.gd`.

## Suite (part 2)
Full headless suite (`tools/run_tests.sh`, dummy audio): after the merge 1,541 checks in 38 steps (M4c's 1,525 plus
part 1's 16); after the `a_tree` fix 1,547; at the end **1,555 checks passed, 0 of 38 steps failed** (`test_perf` 29
checks, `test_look` 71). `python3 tools/check_docs.py`: 0 problems.
