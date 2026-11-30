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
