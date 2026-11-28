# M0 results: the engine spike

Date: 2026-11-28. Branch `m0/engine-spike`. Godot 4.7.2-stable, Forward+, Jolt physics, typed GDScript.
Machine: the owner's PC (Intel Core Ultra 7 270K Plus, 24 threads, NVIDIA GeForce RTX 2070 8 GB, Arch Linux).
Reviewed independently (CPU numbers reproduced within about 3%); this version includes the review's fixes.

The question: **can Godot 3D hold a dense ARPG fight (150 animated enemies) on this machine, and can agents
work on the project with headless tests?**

## Verdict

**Godot holds: CPU and GPU, on the owner's RTX 2070, with placeholder content.** The owner's engine decision
(Godot) stands.

- **GPU (the owner's run, 1080p, V-Sync off, fog, snow and a shadowed fire light):** 150 enemies at 276 to 288
  fps average, **1% low 164 to 177 fps, about 3.2 ms of GPU time**. 250 enemies at 173 to 190 fps (1% low 103
  to 118). The pass line (60 fps, frame under 16.6 ms, at 150) is met about 2.7 times over at the 1% low.
- **CPU (headless bench):** 150 animated 41-bone enemies in a dense fight cost **3.0 ms avg / 3.3 ms p95** of
  main-thread time per frame with no crowd tricks (preset a); that is the honest number for a packed fight.
- **Agents:** the import check and five test scenes (87 checks), the benches and screenshots all run headless or on a
  virtual display, silently, in about 6 seconds for the tests.

**What this does not prove.** M0's enemies are placeholders with minimal AI. Today the crowd costs about
**20 µs per enemy per frame** on the main thread (3.0 ms / 150). The suggested crowd budget of **6 ms p95 at
150** leaves about another 20 µs per enemy, roughly double today's cost, for everything a real fight adds:
- real AI: target choice, ability cooldowns, line-of-sight raycasts, ranged attacks and projectiles;
- abilities and status effects (damage-over-time ticks, slows);
- hit reactions (an extra animation blend, a flash parameter per instance);
- corpses and death animations (kills respawn instantly here; a real fight leaves 100+ corpses for the GPU
  and shadows), loot drops, damage numbers and UI;
- about 16 summoner minions (full-rate agents choosing targets among N enemies, and enemies retargeting them);
- bigger and more navmeshes (this arena is flat, 100 x 100 m, 218 polygons), trimesh level colliders;
- more lights with shadows, skill particles, audio.

Everything here runs in GDScript and scales with N, so these are re-measured against the same budget (see
"Pass lines for later milestones").

## CPU: what was measured

`tools/bench/bench.gd`, headless, `--fixed-fps 60` (one physics tick per frame, so the numbers are CPU time,
not waiting), 16:9 camera view, 480 warm-up frames then 600 measured frames. Enemy: the KayKit Skeleton
Minion (41 bones, 4,858 vertices, merged to one mesh). Enemies spawn 16 to 32 m away, path to the player
(re-path every 0.35 s, staggered), avoid each other (NavigationServer3D RVO), walk or attack with crossfaded
animations, and take hits from a 6 m burst every 0.6 s (4 hits to kill; about 25 die a second and respawn at
the ring, so the count stays constant). The player walks a slow circle.

**Caveat (from the review): this scenario flatters b and c.** Because kills respawn 16 to 32 m out, on
average 41% of the bench crowd is off screen and 57% is beyond 14 m; only about 39 enemies are inside the
burst and about 3 attack. **b and c save only when much of the crowd is far or off screen.** In a packed
fight the mob closes round the player, the far tier empties, and preset a's 3.0 ms is the number to plan with.

Columns (ms per frame; avg / p95 / worst):
- **frame**: the whole main-thread frame (headless: no rendering work). frame = process + physics + navigation + other.
- **process**: every node's `_process`, including animation. **animation** is the part of process spent advancing the enemies' AnimationPlayers / AnimationTrees.
- **physics**: the scene's physics pass (AI decisions, path following, `move_and_slide`) and the Jolt step, minus navigation.
- **navigation**: path queries plus the navigation server's avoidance step.
- **other**: the rest of the frame, mainly the skeleton pose updates Godot defers to the end of the frame.

Presets (the crowd tricks from the 3D brief, section 7, as toggles; F2 cycles them in the game):
- **a**: one AnimationPlayer per enemy, every frame (trick a). **a_tree**: the same with one AnimationTree each.
- **b** (the game's default): a + LOD (trick b): animation and AI run every frame within 14 m, every 2nd frame
  to 26 m, every 4th beyond, every 8th off-screen; enemies not in the near band move along their path without
  `move_and_slide`.
- **c** (in reserve): b + the vertex-animation far tier (trick c): beyond 12 m an enemy's skeleton is hidden
  and not animated, and it is drawn by one MultiMesh with baked walk and attack clips (`assets/vat/`), with a
  bounding box fitted to the drawn instances each frame; off-screen far enemies are not drawn.
  **c_only**: a + the far tier without LOD. **off**: no animation (reference).

### CPU table, run 1 (before the review fixes; raw: `docs/m0/cpu_run1.jsonl`)

CPU bench, skeleton_minion, Godot 4.7.2, Jolt physics, headless, 600 frames per run. Cells: avg / p95 / max ms
per frame.

| enemies | preset | frame | process | physics | navigation | other | animation | skinned / VAT |
|---:|---|---|---|---|---|---|---|---|
| 50 | a | 1.10 / 1.23 / 1.39 | 0.34 / 0.38 / 0.49 | 0.53 / 0.58 / 0.69 | 0.08 / 0.14 / 0.29 | 0.15 / 0.16 / 0.42 | 0.33 / 0.36 / 0.48 | 50 / 0 |
| 50 | a_tree | 1.13 / 1.25 / 1.68 | 0.35 / 0.39 / 0.87 | 0.54 / 0.60 / 0.84 | 0.08 / 0.14 / 0.29 | 0.15 / 0.16 / 0.42 | 0.34 / 0.37 / 0.86 | 50 / 0 |
| 50 | b | 0.81 / 0.93 / 1.16 | 0.25 / 0.30 / 0.34 | 0.39 / 0.44 / 0.62 | 0.06 / 0.09 / 0.19 | 0.11 / 0.12 / 0.33 | 0.24 / 0.29 / 0.33 | 50 / 0 |
| 50 | c | 0.77 / 0.91 / 1.66 | 0.23 / 0.28 / 0.99 | 0.39 / 0.45 / 0.77 | 0.06 / 0.09 / 0.19 | 0.09 / 0.12 / 0.21 | 0.19 / 0.24 / 0.95 | 23 / 27 |
| 50 | c_only | 0.88 / 1.02 / 1.84 | 0.20 / 0.26 / 0.96 | 0.51 / 0.56 / 0.78 | 0.07 / 0.13 / 0.30 | 0.09 / 0.14 / 0.24 | 0.17 / 0.22 / 0.91 | 22 / 28 |
| 50 | off | 0.63 / 0.72 / 1.22 | 0.02 / 0.03 / 0.05 | 0.51 / 0.56 / 0.98 | 0.07 / 0.12 / 0.31 | 0.03 / 0.04 / 0.06 | 0.01 / 0.01 / 0.01 | 50 / 0 |
| 100 | a | 2.02 / 2.20 / 2.46 | 0.66 / 0.70 / 0.78 | 0.91 / 1.00 / 1.18 | 0.14 / 0.25 / 0.56 | 0.30 / 0.32 / 0.56 | 0.64 / 0.68 / 0.76 | 100 / 0 |
| 100 | a_tree | 2.05 / 2.23 / 2.78 | 0.67 / 0.72 / 0.87 | 0.92 / 1.00 / 1.44 | 0.15 / 0.25 / 0.56 | 0.31 / 0.32 / 0.46 | 0.66 / 0.70 / 0.84 | 100 / 0 |
| 100 | b | 1.44 / 1.62 / 1.88 | 0.46 / 0.52 / 0.70 | 0.65 / 0.75 / 0.99 | 0.12 / 0.17 / 0.28 | 0.21 / 0.23 / 0.52 | 0.45 / 0.51 / 0.68 | 100 / 0 |
| 100 | c | 1.34 / 1.60 / 2.32 | 0.42 / 0.50 / 1.26 | 0.63 / 0.72 / 1.46 | 0.12 / 0.17 / 0.29 | 0.17 / 0.26 / 0.33 | 0.37 / 0.46 / 1.22 | 42 / 58 |
| 100 | c_only | 1.59 / 1.82 / 2.44 | 0.38 / 0.45 / 1.16 | 0.90 / 0.97 / 1.07 | 0.14 / 0.24 / 0.58 | 0.17 / 0.26 / 0.36 | 0.33 / 0.39 / 1.11 | 42 / 58 |
| 100 | off | 1.10 / 1.25 / 1.57 | 0.03 / 0.04 / 0.05 | 0.89 / 0.96 / 1.22 | 0.12 / 0.22 / 0.54 | 0.06 / 0.07 / 0.31 | 0.02 / 0.02 / 0.03 | 100 / 0 |
| 150 | a | 3.00 / 3.26 / 3.92 | 0.98 / 1.03 / 1.27 | 1.35 / 1.46 / 1.96 | 0.22 / 0.37 / 0.86 | 0.46 / 0.48 / 0.65 | 0.96 / 1.01 / 1.23 | 150 / 0 |
| 150 | a_tree | 3.04 / 3.30 / 3.73 | 1.01 / 1.07 / 1.22 | 1.35 / 1.48 / 1.75 | 0.22 / 0.38 / 0.86 | 0.46 / 0.48 / 0.68 | 0.99 / 1.04 / 1.19 | 150 / 0 |
| 150 | b | 2.08 / 2.35 / 2.71 | 0.69 / 0.79 / 0.89 | 0.91 / 1.05 / 1.24 | 0.16 / 0.23 / 0.38 | 0.31 / 0.35 / 0.54 | 0.67 / 0.77 / 0.87 | 150 / 0 |
| 150 | c | 1.96 / 2.39 / 3.00 | 0.64 / 0.75 / 1.42 | 0.90 / 1.06 / 1.29 | 0.16 / 0.24 / 0.43 | 0.26 / 0.35 / 0.47 | 0.56 / 0.67 / 1.34 | 65 / 85 |
| 150 | c_only | 2.34 / 2.78 / 3.35 | 0.58 / 0.68 / 1.42 | 1.30 / 1.42 / 1.73 | 0.20 / 0.35 / 0.82 | 0.26 / 0.35 / 0.43 | 0.50 / 0.59 / 1.32 | 65 / 85 |
| 150 | off | 1.60 / 1.80 / 2.59 | 0.04 / 0.05 / 0.09 | 1.28 / 1.39 / 2.32 | 0.18 / 0.33 / 1.11 | 0.09 / 0.10 / 0.37 | 0.02 / 0.03 / 0.04 | 150 / 0 |
| 250 | a | 4.93 / 5.31 / 6.26 | 1.65 / 1.73 / 2.04 | 2.17 / 2.39 / 3.12 | 0.33 / 0.55 / 1.49 | 0.79 / 0.84 / 1.03 | 1.62 / 1.70 / 2.00 | 250 / 0 |
| 250 | a_tree | 5.18 / 5.53 / 6.19 | 1.77 / 1.90 / 2.09 | 2.24 / 2.45 / 2.90 | 0.35 / 0.59 / 1.40 | 0.82 / 0.87 / 1.00 | 1.74 / 1.87 / 2.05 | 250 / 0 |
| 250 | b | 3.48 / 4.09 / 5.16 | 1.16 / 1.35 / 1.64 | 1.48 / 1.73 / 2.39 | 0.28 / 0.42 / 0.64 | 0.56 / 0.67 / 0.95 | 1.14 / 1.31 / 1.58 | 250 / 0 |
| 250 | c | 3.22 / 3.80 / 5.19 | 1.06 / 1.55 / 2.43 | 1.45 / 1.64 / 3.38 | 0.28 / 0.39 / 0.63 | 0.44 / 0.55 / 0.63 | 0.93 / 1.40 / 2.31 | 108 / 142 |
| 250 | c_only | 3.81 / 4.50 / 5.55 | 0.95 / 1.16 / 2.14 | 2.10 / 2.34 / 3.25 | 0.32 / 0.54 / 1.36 | 0.44 / 0.56 / 0.76 | 0.83 / 1.02 / 2.03 | 107 / 143 |
| 250 | off | 2.62 / 2.92 / 3.84 | 0.06 / 0.08 / 0.12 | 2.10 / 2.28 / 3.00 | 0.30 / 0.51 / 1.35 | 0.16 / 0.18 / 0.41 | 0.04 / 0.05 / 0.06 | 250 / 0 |

Run 2 (`docs/m0/cpu_run2.jsonl`) agrees within 3% on every frame average (150 a: 2.98 vs 3.00 ms; 150 c:
1.96 vs 1.96; 250 a: 4.96 vs 4.93; 250 c: 3.13 vs 3.22). The review's two re-runs agree within about 4%;
at 250, c's p95 was worse than b's in both.

### After the review fixes: no regression

The fixes (navmesh pruning, reachable spawns, the far tier's fitted bounding box) were checked with an
interleaved A/B at 150 enemies: the old commit (0b6eb1d) and the fixed branch, two runs each, alternating,
under the same machine load. The machine was about 17% busier than during runs 1 and 2, so compare the two
columns with each other, not with the table above.

| preset | before fixes, same load: avg / p95 | after fixes: avg / p95 |
|---|---|---|
| a | 3.53 / 4.14 | 3.52 / 4.18 |
| b | 2.40 / 3.06 | 2.42 / 3.15 |
| c | 2.25 / 3.18 | 2.22 / 3.21 |

(Means of two runs; raw: `docs/m0/cpu_before_review_same_load.jsonl`, `docs/m0/cpu_after_review.jsonl`.)
Differences are within run-to-run noise.

### Comparisons at 150 enemies (`docs/m0/cpu_extra.jsonl`)

| Setup | frame avg / p95 | animation avg |
|---|---|---|
| a, KayKit minion (41 bones), parts merged into one mesh (default) | 3.00 / 3.26 | 0.96 |
| a, KayKit minion, 9 separate skinned parts (`merge=0`) | 3.12 / 3.38 | 0.97 |
| a, Kenney zombie (7 bones) | 1.80 / 1.99 | 0.21 |
| b, Kenney zombie | 1.31 / 1.50 | 0.20 |
| c, Kenney zombie | 1.35 / 1.58 | 0.18 |

### What the CPU numbers mean

- **Animation is affordable.** A 41-bone enemy costs about 6.5 µs a frame to animate, plus about 3 µs of
  deferred skeleton update ("other"): 150 enemies, 1.4 ms in total (a minus off). That is far less than the
  older reports in the brief (30 ms and up, Godot 4.2 to 4.3). The 7-bone rig animates about 4.5 times cheaper.
- **AnimationTree costs only 1 to 5% more than AnimationPlayer**: fine for the player, bosses and champions.
- **Physics is the biggest single cost**: `move_and_slide` for 150 enemies is about 0.9 ms under preset a.
  Navigation is small: about 7 path queries a frame, avoidance about 0.2 ms.
- **LOD (b) cuts the frame by about a third here**, and **c adds little on CPU over b**, but only because of
  the far and off-screen share described in the caveat.
- **Rendering's own CPU work is not in this table** (headless renders nothing). The owner's GPU run measured it:
  0.4 to 0.6 ms at 150 enemies, about 1 ms at 250 ("rend cpu" below).

## GPU: the owner's run

Run by the owner on his desktop, 2026-11-28 14:04, from commit 0b6eb1d, with `tools/bench/run_gpu_bench.sh`
(1920x1080, V-Sync off, audio muted, fog, snow and the shadowed fire light on, 8 s per config after 2 s
warm-up). The full summary and JSON are in `docs/m0/gpu_owner_2026-11-28.txt` and
`docs/m0/gpu_owner_2026-11-28.json` (provenance: `docs/m0/README.md`). The header reads: NVIDIA GeForce RTX
2070, Vulkan API 1.4.357, forward_plus, 1920x1080, V-Sync off.

```
enemies preset  fps avg  1% low   ms avg   ms p99 rend cpu   gpu ms  draws skinned/VAT drawn
     50      a    398.5   234.5     2.51     4.03     0.31     2.35    523     50/0
     50      b    416.6   257.1     2.40     3.61     0.28     2.23    476     50/0
     50      c    423.4   276.1     2.36     3.41     0.25     2.21    353     25/9
    100      a    347.3   210.1     2.88     4.49     0.42     2.64    864    100/0
    100      b    328.3   197.4     3.05     4.84     0.46     2.86    898    100/0
    100      c    316.5   196.5     3.16     4.94     0.41     2.95    672     53/22
    150      a    276.2   163.8     3.62     5.81     0.56     3.16   1245    150/0
    150      b    288.1   177.3     3.47     5.49     0.53     3.16   1240    150/0
    150      c    278.3   165.3     3.59     5.74     0.44     3.31    869     80/21
    250      a    173.4   103.3     5.77     9.21     0.99     4.30   2128    250/0
    250      b    186.0   117.8     5.38     8.19     0.94     4.52   2146    250/0
    250      c    189.9   117.9     5.27     8.19     0.66     4.67   1454    141/46
```

"rend cpu" is Godot's CPU time to build the frame for the GPU; "gpu ms" is the GPU's time for the frame;
"skinned/VAT drawn" counts skeleton enemies and far-tier instances on screen.

What it shows:
- **The GPU is not the limit**: about 3.2 ms at 150 enemies and 4.3 to 4.7 ms at 250, against 16.6 ms.
- **All three presets are within a few percent.** At 150, b has the highest fps and the best 1% low.
- **c cuts draw calls by about 30%** (150: 1,240 to 869) **but does not raise fps**, and its GPU time is
  slightly higher (3.31 vs 3.16 ms at 150), with about 6% more primitives. The review traced the likely cause:
  the far-tier batch used a fixed 400 m bounding box that no view or shadow pass could cull. That box is now
  fitted to the drawn instances each frame (not yet re-measured on the RTX 2070).
- Not measured: the 1440p stretch goal (`run_gpu_bench.sh --1440`).

## Recommended crowd default: b

**One AnimationPlayer per enemy, with animation and AI update rates that drop with distance and off screen**
(`Arena.play_preset` is `b`). Why:
- it is the fastest preset at 150 in the owner's GPU run, and within noise of c everywhere;
- it keeps every enemy on a real skeleton (blending, hit reactions, attachments later) and needs no baking;
- c's extra CPU saving over b is small and appears only when much of the crowd is far or off screen.

**c stays in reserve** (F2 in the game; bench preset `c`) for later views with many more enemies far away
(zoomed-out camera, big trash packs across a field), or if real models make skinning expensive on the GPU.
Its bake is committed and tested.

## Pass lines for later milestones

Re-measure at M1a (the minion spike), M2 (the look test) and M4 (first playable), at 1920x1080 with the
summary reading V-Sync off, and no other heavy GPU load:

| Measure | Pass | M0 (placeholders, 150 enemies, preset b) |
|---|---|---|
| 1% low fps at 150 enemies | **at least 60 fps** (p99 frame at most 16.6 ms) | 177 fps (p99 5.5 ms) |
| GPU time at 150 enemies | **about 8 ms or less**, leaving room for M2's look | 3.2 ms |
| fps average at 250 enemies (headroom) | at least 60 fps | 186 fps |
| Crowd CPU (headless bench, dense fight) | **at most 6 ms p95 at 150**, including AI, abilities, status effects, hit reactions, corpses and minions | 3.3 ms p95 (preset a, minimal AI) |

## Open risks

1. **Real content costs more per enemy** (see the verdict). Everything scales with N.
2. **VAT limits (if c is ever used):** no blending (a far enemy's clip change pops), one bake per enemy type,
   texture size grows with vertices x frames (the minion's 2 clips: 3.2 MB), no per-instance tint or hit flash
   yet, attachments not baked.
3. **Far enemies without `move_and_slide`** (b and c) do not collide with the world. They follow navmesh
   paths, so this is safe on open ground, but avoidance can nudge them slightly off the mesh until they come near.
4. **Bench realism:** one flat arena and one enemy type, kills respawn far out (the caveat above). Real levels
   have bigger navmeshes, so path queries will cost more.
5. **Engine quirks found** (handled, and listed in `AGENTS.md`): the navigation map's first sync can come
   before the arena region joins it; baked navmesh sits 0.5 m above the floor; Recast finds "floor" on
   obstacle tops and inside hollow box colliders (pruned at build time); `Performance.TIME_*` monitors are
   once-a-second maxima, not per-frame values.
6. Godot 4.8 (in beta), 1440p and the Wayland display server were not tested.

## Carried into M1a

From the review's notes (not defects in M0; they need design decisions or belong with M1a's systems):
- **Enemy-enemy collision:** enemies do not collide with each other, only avoid (RVO). Decide whether packs
  should push.
- **Body-blocking:** the player collides with enemies, so a full mob can trap the player. Needs a design
  decision (e.g. pass-through, push, or a dodge that ignores enemies).
- **Mouse facing reset:** facing returns to the movement direction 1.5 s after the mouse stops
  (`Tuning.mouse_aim_hold`). Revisit when aimed skills exist.
- **Far-tier shadows:** off-screen far enemies culled from the VAT MultiMesh also lose their shadows on
  screen (only matters if c is used).
- **A realism row in the bench:** status ticks, hit reactions, 16 minions, corpses kept, kills not respawned
  at range; check it against the 6 ms crowd share.

## Placeholder assets

KayKit Skeleton Minion (enemy) and Kenney Mini Characters (player stand-in, 7-bone comparison enemy), both
CC0, fetched from the authors' own pages; details in `assets/CREDITS.md`. No procedural stand-in was needed.

## Reproduce

```
tools/run_tests.sh
tools/bench/run_cpu_bench.sh            # about 1.5 minutes; the run-1 table
COUNTS=150 PRESETS="a b c" tools/bench/run_cpu_bench.sh
COUNTS=150 PRESETS=a EXTRA="merge=0" tools/bench/run_cpu_bench.sh
COUNTS=150 PRESETS="a b c" EXTRA="enemy=zombie_light" tools/bench/run_cpu_bench.sh
tools/bench/run_gpu_bench.sh            # the owner, on his desktop
```
