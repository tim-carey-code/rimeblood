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

# Bench v3: a hero who plays, the pile as a stress test, every frame traced (2026-11-30)

Owner decision (2026-11-30): the main benchmark must play like a real player, with a hero who can die and who kills at
the planned rate; the worst-case pile stays as a separate stress test. Bench and tooling only: no rule, tuning default
or pixel of the game changed. Same road (Saltwick → Drift Road → Blackpine Wood's waypoint), same §10 pass rule.

Why: parts 1 and 2 measured a hero who could not die, stayed level 1-3, fought 2 s in every 3 and killed about 10 a
minute, so every pack he passed followed him: 85-110 awake on average, up to 170. GAME_PLAN §7 plans 30-45 on screen
at peak and about 30 kills a minute. And the "where the time goes" lines of `35f5901` paired a frame's wall time with
GPU times of a frame two or three earlier, kept only summaries and stopped before the blit and the present.

## The two modes

| | Realistic (default; the pass/fail run) | Stress (`--stress`) |
|---|---|---|
| Hero | can die; the game's own death rule | cannot die (god mode) |
| Kit | Drift Road: §4.1's new hero (level 1, the free Leech Bolt rank, the Plain Gutting Lancet, the starting belt), levels earned from his own kills. Blackpine Wood: at least level 5 | level 1, earns 2 levels |
| Fighting | walks on until a foe reaches him (3 m), has hurt him (under 75% life) or has been awake in sight for 2 s; then stands and fights until nothing awake is in sight (14 m) | fights 2 s in every 3 and walks on in the third |
| Output | `bench_m4a.txt`, `.json`, `.csv` | `bench_m4a_stress.*`, labelled STRESS |
| Judged | §10 pass rule, and against §7 (below) | not the pass/fail run |

Headless, the whole road (`--fixed-fps 60`, dummy renderer; the crowd and the kills are the game's own, the frame
times mean nothing):

| | Realistic, 48 runs (min-max, median) | Stress, one run |
|---|---|---|
| Drift Road: awake mean / p95 / max | 3.2-3.9 (3.4) / 10-13 (11) / 18 | 87 / 126 / 130 |
| Blackpine Wood: awake mean / p95 / max | 3.4-4.3 (3.8) / 12-20 (12) / 20-23 (20) | 110 / 161 / 169 |
| Enemies alive round him, most | 41 / 51 | 144 / 186 |
| Kills, deaths, level at the end | 276, 0, 6 | 59, 0, 3 |
| Drift Road: kills a minute while fighting / over the leg | 31.9-35.6 (33.8) / 20.7-23.1 | 11.8 / 11.5 |
| Blackpine Wood: the same | 79.7-103.2 (95.1) / 56.1-65.8 | 8.4 / 8.4 |
| Outdoors together, while fighting (the number judged) | 43.3-47.8 (45.5) | 10.7 |
| Game time on the road | 7.2-8.0 min + 1.7-2.0 min | 3.7 min + 1.9 min |
| Headless frame, Blackpine p50 / p95 (CPU only, one run each) | 0.84 / 1.31 ms | 3.78 / 5.65 ms |

All 48 realistic runs finished the road and were judged representative.

### The realistic hero (`tools/bench/bench_hero.gd`)
- **Kit.** Drift Road's band is 1-3: he is the game's new hero and earns his levels (he leaves at 5, as §7's XP sum
  and `test_road_bot` say). Blackpine's band is 4-7: if he arrived under level 5 he would be given the XP for 5 on
  entering the leg, and the summary would say so ("arrived at N, given §7's level 5"); in 48 runs it never happened.
  Each level: 3 Vitality and 2 Spirit (§4.1's reference character) and a skill point down a fixed plan (Leech Bolt
  ×3, Clot Shards, Heartburst at 6, then Open Vein), which is §7's level 6 row and leads to the fight tests' level 8
  Drain build. He drinks a Blood Draught under 45% life.
- **Fighting.** The road bot's fighting (`test_road_bot`): the nearest awake foe, Clot Shards on two or more, Heartburst
  with three on him, a step back when crowded, closing in when blows stop landing. Every blow, potion, level and
  death goes through the game's code.
- **Death.** The game's rule (§4.1): 10% of gold, 2 s, awake at the last waypoint touched, every hostile calmed. He
  touches Drift Road's waypoint on his way (a few steps off the road's centre line; the only change to the route),
  as a player does. Then he walks the road again from where he woke to where he had got to ("returning" in the
  trace), fighting what wakes, and carries on. The dead stay dead. The summary counts deaths, seconds dead and
  seconds walking back per leg.
- **Unstuck.** Walking but not 0.4 m further in 1.5 s, he steps another way for 0.6 s (the stick), then takes the
  road again; the summary counts it ("stepped out of a snag N times"). A road point not reached in 40 s of walking is
  given up on and the run is marked UNREPRESENTATIVE.

### Representative or not
The summary prints, per leg, awake enemies (mean, p95, max), enemies on screen (in the camera's frustum), kills a
minute while fighting (an enemy awake, the hero alive and not walking back) and over the leg, deaths, and the hero's
level in and out. The run is marked **UNREPRESENTATIVE**, with the reason, when:
- a zone's awake crowd peaks under 15 or over 90 (half and double §7's 30-45);
- the outdoor kill rate while fighting is under 15 or over 60 a minute (half and double §7's 30; §7 calls it an
  outdoor average, so Drift Road and Blackpine Wood are taken together);
- the hero was dead or walking back for more than 20% of a leg;
- a leg's road was not finished, or a road point was given up on.

### What the realistic numbers say (read these before trusting the label)
- **The awake crowd peaks at 18-23, not 30-45.** It counts as representative only by the half-to-double rule. An enemy
  wakes at 13 m and the camera shows about 23 m of floor, so everything on screen is awake (on screen and awake read
  the same). §7's 30-45 on screen needs three or four packs awake at once, and a level-appropriate hero who fights each
  pack where it meets him never has that many. A hero made to gather more died 5-11 times a run in trials. **For the
  owner:** if the pass/fail run should carry 30-45, that is a decision about the game or the plan (pack size, the
  Whiteout's +30% in M4d, or what "peak" means), not something the bench should fake.
- **The kill rate is on plan on Drift Road and three times it in Blackpine Wood.** 32-36 a minute while fighting on
  Drift Road; 80-103 in Blackpine, once he has Clot Shards at level 5 (why it is so much faster there was not looked
  into). The judged number is
  the outdoor average (43-48). Over the leg (walking included) it is 21-23 and 56-66.
- **He can die, and in these runs he does not.** `test_m4a_bench` kills him with a real blow and checks the rule and
  the walk back. Earlier versions of his rules died 0-3 times a run (see below).

### Two things found on the way (the game's, not fixed here)
- **A wall corner in Saltwick traps the hero.** At about (19.5, -8.5), where two of the zone's edge walls meet beside
  the gate road, a hero pressed into the corner cannot walk out along his path (he slides on both walls and stops).
  The bench hero got there by stepping back from a pack all the way into town, and stood still for the rest of the
  run (3 runs in about 130 before the unstick). Walking any other way frees him. It reproduces by placing the hero at
  (19.52, 0, -8.47) and clicking down the road.
- **Monsters follow into town**, and a hero who runs after a death can outrun what he calmed and build a train (one
  run in 48 reached 142 awake before the 2 s rule). `Tuning.hostile_leash_m` stays off and untouched.

## The per-frame trace (`tools/bench/frame_trace.gd`)
Both modes write `<out>.csv` beside the summary, one row per recorded frame.

A frame is one turn of Godot's main loop, from its first callback (a physics tick if the frame has one, else the
first node's `_process`) to the next frame's first callback. Its wall time splits exactly into three parts measured
on that same turn: **wall = game cpu + draw + after draw**.

| Column | What it is |
|---|---|
| `frame`, `t_ms` | the main loop's turn number; the frame's start, ms since the first recorded frame |
| `leg`, `edge` | `saltwick`, `drift_road`, `blackpine`; 1 within 60 m of the bridge |
| `wall_ms` | the frame, wall clock. The table and the pass rule are computed from this column |
| `game_cpu_ms` | first callback → the renderer starts: physics ticks with the navigation and physics steps, every `_process`, deferred calls |
| `draw_ms` | `RenderingServer.frame_pre_draw` → `frame_post_draw`: culling, the viewport's render commands, the blit and the present |
| `render_cpu_ms` | the viewport's render on the CPU (Godot's measure, `vp_begin` → `vp_end`); a part of `draw_ms` |
| `after_draw_ms` | `frame_post_draw` → the next frame's first callback: the OS event pump, audio, a frame-cap sleep |
| `gpu_viewport_ms` | the viewport's render on the GPU (`vp_begin` → `vp_end`) |
| `gpu_frame_ms` | this frame's GPU timestamp → `vp_end`: the viewport plus what comes before it (skinning, particles) |
| `gpu_interval_ms` | this frame's GPU timestamp → the next frame's: the GPU-side length of the frame, with the blit, the present and any wait for the next frame's commands |
| `unaccounted_ms` | `wall - max(game_cpu + render_cpu, gpu_frame)`: time nobody was measured working (present, blit, compositor, swapchain or pacing waits, the OS) |
| `awake`, `on_screen`, `alive` | hostiles hunting; hostiles in the camera's frustum; hostiles spawned |
| `draw_calls` | of this frame's draw (read after it) |
| `hero`, `hero_level` | `alive`, `dead`, `returning` (walking back after a death); his level |

**How the lag was fixed.** Godot reads GPU timestamps back two or three frames late. Each frame now puts a GPU
timestamp named with its own frame number (`bf<frame>`) in front of its draw. When a set comes back, that name says
which frame it belongs to and that frame's row is filled in; nothing is paired by an assumed delay. The CPU parts
are taken on the frame itself, and the draw-call counter is read after the frame's draw. A frame whose set comes back
without its name keeps its GPU columns and `unaccounted_ms` empty: Godot flushes the GPU frame half way while a zone's
meshes go up, and the name goes with it.

**Checked** on a virtual display (lavapipe, 1280x720; relative, not GPU truth): 864 of 868 frames matched; on every
row wall = game cpu + draw + after draw to rounding; and a frame's `gpu_interval_ms` is 0.9 ms from its own `wall_ms`
on average, against 2.6 ms from the next frame's and 3.1 ms from the previous one's (562 frames of 50-66 ms), so the
GPU times sit on the right rows. Headless there is no draw and no GPU: those columns are empty and `unaccounted_ms`
(wall - game cpu) is the main loop's own sleep.

**In the summary**, per leg: p50 / p95 / max of the parts; the mean of every part on all frames and on the frames
over 33 ms; and a "slow frames" line built from the frames' start times. Slow frames less than 250 ms apart are one
burst.

| Pattern | Rule | It points at |
|---|---|---|
| PERIODIC | 5 or more bursts at even gaps (evenness ≤ 0.25; 0 is a metronome) | something on a timer: the compositor, another program, a beat against the screen's refresh (the bench never saves) |
| CLUSTERED | half or more in bursts of 3+, or half of them inside a tenth of the leg | one event: a zone loading, one big fight, another program waking |
| scattered | neither | load: read the parts |
| isolated | one or two | a single hitch |

### How to read a cluster of frames over 33 ms
Take the leg's "means, frames over 33 ms" line beside its "means, all frames" line:
1. **`game cpu` is most of the wall time:** the game's code. Look at `awake` on those rows; `spike_probe` names the part.
2. **`gpu frame` is most of the wall time:** the GPU really rendered that long. `gpu viewport` against `gpu frame` says
   whether it is the scene or the skinning before it; `awake`, `on_screen` and `draw_calls` say whether the crowd did it.
3. **`game cpu` and `gpu frame` are ordinary (about what all frames show) and `unaccounted` is large:** nobody was
   working. The main thread waited inside the draw (`draw` ≈ wall) for the present or the swapchain. Then the pattern
   decides: PERIODIC is a timer or the display (compare the gap, and the slow frames' typical length, with the
   refresh interval: 5.56 ms at 180 Hz, so 33.3 ms is six refreshes); CLUSTERED is one event; scattered slow frames
   with ordinary `awake` are the machine.
4. **`after draw` is large:** outside the renderer: the OS event pump, a frame cap (the header prints it), audio.
5. **The GPU columns are empty on the slow rows:** Godot flushed the GPU frame there, which it does while a zone
   loads. Look at `leg`, `edge` and `game cpu`.

On the CSV itself (`f=~/.local/share/godot/app_userdata/Rimeblood/bench_m4a_v3_a.csv`):
```
# the slow frames, every column
awk -F, 'NR==1 || $5>33' "$f" | column -s, -t | less -S
# what they are made of, per leg
awk -F, 'NR>1 && $5>33 {n[$3]++; w[$3]+=$5; g[$3]+=$6; d[$3]+=$8; gf[$3]+=$11; u[$3]+=$13; a[$3]+=$14}
  END {for (l in n) printf "%s: %d slow; wall %.1f, game cpu %.1f, draw %.1f, gpu frame %.1f, unaccounted %.1f, awake %.0f\n",
  l, n[l], w[l]/n[l], g[l]/n[l], d[l]/n[l], gf[l]/n[l], u[l]/n[l], a[l]/n[l]}' "$f"
# the gap from each slow frame to the next, in seconds, commonest first: one value far ahead of the rest is a timer
awk -F, 'NR>1 && $5>33 {if (p) printf "%.1f\n", ($2-p)/1000; p=$2}' "$f" | sort -n | uniq -c | sort -rn | head
```

## The header
The resolution field now reads the real window size (it read the viewport's visible rect, which stays 1920x1080
whatever the window is). The "Real window size" line and its VALID / INVALID verdict are as before. New in the header:
the mode, deaths, the screen's refresh rate and the fps cap. The wrapper prints branch and commit as before.

## For the owner: the runs
In a quiet session: no agents running, no other program on the GPU, nothing else on screen. Back to back, from this
branch (`perf/world-frames`):
```
cd ~/.local/share/openclaw/rimeblood/wt-perf
tools/bench/run_m4a_bench.sh --out=bench_m4a_v3_a
tools/bench/run_m4a_bench.sh --out=bench_m4a_v3_b
tools/bench/run_m4a_bench.sh --stress --out=bench_m4a_v3_stress
tools/bench/run_m4a_bench.sh --tune=enemy_one_surface:0 --out=bench_m4a_v3_twosurf
```
Each opens one window, plays no sound and closes itself; paste the part between the "copy" lines of each. A realistic
run walks about 10 minutes of road and a stress run about 6, plus the import and the load: allow 15 minutes each.
The CSVs stay in `~/.local/share/godot/app_userdata/Rimeblood/` (path printed at the end).

A run counts only if its summary says "Real window size ... VALID", "script errors: 0", and, for the realistic runs,
"Representative".

| Run | Pass / fail | What it answers |
|---|---|---|
| 1 and 2, realistic | **§10: "Whole run: PASS" and the edge PASS.** This is the milestone's verdict | Does the game hold the frame rule with the crowd a player meets. The noise check: the two agree if each leg's p95 is within 10% (or 1 ms) and their counts over 33 ms are both 0, or of the same order with the same slow-frame pattern. If they disagree, the difference is the machine or the session, not the game: read the patterns |
| 3, stress | no verdict | The same pile as the 22:36 and 22:43 runs. If its frames over 33 ms come back, the "means, frames over 33 ms" line and the pattern say what they were: GPU load (`gpu frame` near the wall time, `awake` high), or a stall (`unaccounted` large, steps 3-5 above) |
| 4, realistic, two surfaces | §10 as runs 1 and 2 | Whether `enemy_one_surface` earns its keep: Blackpine's `draws` and its mean `gpu viewport` against runs 1 and 2. It counts as a gain only if the difference is larger than the difference between runs 1 and 2 |

## What only the owner's GPU can tell
- Every GPU number, and whether a realistic run has any frame over 33 ms at all. Headless it has none, and its CPU
  frame is about a quarter of the stress run's (Blackpine p95 1.3 against 5.7 ms).
- If slow frames remain: whether they are the GPU, the game, or time nobody worked (present, pacing), and whether they
  are periodic. The 915 and 644 frames of the last pair of runs are still unexplained; run 3 is the one that can
  repeat them with the trace on.
- Whether the display paces the present with V-Sync off. The header prints the screen's refresh rate (about 180 Hz
  on the owner's monitor, not 60), so compare the slow frames' length and gaps with 5.56 ms steps.
- Whether the frame names survive on NVIDIA as they do on lavapipe: the last summary line gives "GPU times matched
  to their frame on N" of the rows.
- `enemy_one_surface` on NVIDIA (run 4).

## Uncertainty
- The realistic crowd peaks at 18-23 awake, under §7's 30-45. If the game should be benchmarked at 30-45, the stress
  run overshoots (130-170) and nothing in between exists yet.
- Where `frame_post_draw` falls relative to the present is read from Godot's source and from lavapipe (there `draw`
  holds nearly the whole GPU time, as it must if the present is inside it). Not verified on NVIDIA. If the present
  returned early there, a present wait would show under `after draw` or the next frame's `draw` instead; `unaccounted`
  would still catch it.
- `unaccounted` assumes the CPU and GPU overlap fully (the larger of the two is the measured part). When they do not,
  it under-reads.
- The trace's own cost (a loop over the enemies each frame for `awake` and `on_screen`, one row appended) is inside
  `game cpu`. It was not measured separately; the whole headless frame is 0.7 ms.
- No agent ran this bench on a real GPU. Realistic mode has only run headless and on lavapipe.
- The headless runs are close to deterministic (276 kills every time). The owner's windowed runs have real frame
  pacing, so the hero's fights will differ more.
- The realistic route has one more point than the stress route (Drift Road's waypoint), so their route counts read
  20 and 19.

## Likely merge conflicts with M4d
`tools/bench/m4a_bench.gd` is largely rewritten here (modes, the trace, `_finish`); M4d's Whiteout line and `info`
field go in by hand beside the "Mode:" line. `run_m4a_bench.sh`: both add options (`--whiteout`; `--stress`). The
Whiteout adds 30% density to Blackpine, which should move the realistic crowd toward §7's peak: rerun runs 1 and 2
with `--whiteout` after the merge.

## Tools and tests (bench v3)
```
tools/bench/run_m4a_bench.sh [--stress] [--tune=...] [--out=...]            # OWNER ONLY
tools/bench/run_m4a_bench.sh --headless --quick [--stress]                  # agent check: bench_m4a_check.* / bench_m4a_stress_check.*
godot --headless --audio-driver Dummy --fixed-fps 60 --disable-vsync --path . res://tools/bench/m4a_bench.tscn -- out=bench_m4a_dev [mode=stress]   # the whole road in about 30 s
tools/run_tests.sh m4a_bench                                                 # 51 checks, about 25 s
```
`tools/tests/test_m4a_bench.tscn` (51 checks): the realistic hero on a short road (the kit, the awake crowd bounded by
the plan's peak, 15-60 kills a minute, the summary and the verdict); a real blow kills him at 1 life (the gold
penalty, awake at Saltwick's fire, the walk back, the road finished, the trace's `dead` and `returning` rows); out of
Saltwick's wall corner; stress on the same road (god mode, level 1-3, a pile over the plan's peak and at least twice
the realistic one, its own file name and label); the trace in both modes (columns, whole rows, frames in order, wall
= game cpu + draw + after draw on every row, each frame starting where the last ended, the table's frame counts equal
to the rows); the slow-frame patterns and the judge on made-up data.

Full headless suite (`tools/run_tests.sh`, dummy audio): **1,606 checks passed, 0 of 39 steps failed** (part 2's 1,555
in 38 steps plus `test_m4a_bench`'s 51).
