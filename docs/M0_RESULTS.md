# M0 results: the engine spike

Date: 2026-11-28. Branch `m0/engine-spike`. Godot 4.7.2-stable, Forward+, Jolt physics, typed GDScript.
Machine: the owner's PC (Intel Core Ultra 7 270K Plus, 24 threads, RTX 2070), with other programs running
(load average 2 to 5 during the runs).

The question: **can Godot 3D hold a dense ARPG fight (150 animated enemies) on this machine, and can agents
work on the project with headless tests?**

## Verdict

**CPU: Godot holds.** 150 animated, 41-bone skeleton enemies chasing the player on a navmesh, with avoidance
and an area burst killing and respawning about 25 of them a second, cost **3.0 ms avg / 3.3 ms p95** of
main-thread CPU per frame with no crowd tricks at all, and 250 cost 5.3 ms p95. With the recommended crowd
setup (preset c) 150 cost 2.0 ms avg / 2.4 ms p95. That is well inside a 60 fps frame (16.6 ms).

**GPU: pending the owner's run** of `tools/bench/run_gpu_bench.sh`. The agent environment has no
representative GPU: it may not open a window on the owner's desktop, and the virtual display renders on the CPU
(llvmpipe), so its fps are meaningless.

**Agents: yes.** Import, four test scenes (65 checks), the benches and screenshots all run headless or on a
virtual display, silently, in about 5 seconds for the tests.

## What was measured

`tools/bench/bench.gd`, headless, `--fixed-fps 60` (one physics tick per frame, so the numbers are CPU time,
not waiting), 16:9 camera view, 480 warm-up frames then 600 measured frames. Enemy: the KayKit Skeleton
Minion (41 bones, 4,858 vertices, merged to one mesh). Enemies spawn 16 to 32 m away, path to the player
(re-path every 0.35 s, staggered), avoid each other (NavigationServer3D RVO), walk or attack with crossfaded
animations, and take hits from a 6 m burst every 0.6 s (4 hits to kill; the dead respawn at the ring, so the
count stays constant and a dense mob forms round the player). The player walks a slow circle.

Columns (ms per frame; avg / p95 / worst):
- **frame**: the whole main-thread frame (headless: no rendering work). frame = process + physics + navigation + other.
- **process**: every node's `_process`, including animation. **animation** is the part of process spent advancing the enemies' AnimationPlayers / AnimationTrees.
- **physics**: the scene's physics pass (AI decisions, path following, `move_and_slide`) and the Jolt step, minus navigation.
- **navigation**: path queries plus the navigation server's avoidance step.
- **other**: the rest of the frame, mainly the skeleton pose updates Godot defers to the end of the frame.

Presets (the crowd tricks from the 3D brief, section 7, as toggles; F2 cycles them in the game):
- **a**: one AnimationPlayer per enemy, every frame (trick a). **a_tree**: the same with one AnimationTree each.
- **b**: a + LOD (trick b): animation and AI run every frame within 14 m, every 2nd frame to 26 m, every 4th
  beyond, every 8th off-screen; enemies not in the near band move along their path without `move_and_slide`.
- **c**: b + the vertex-animation far tier (trick c): beyond 12 m an enemy's skeleton is hidden and not
  animated, and it is drawn by one MultiMesh with baked walk and attack clips (`assets/vat/`); off-screen far
  enemies are not drawn at all. **c_only**: a + the far tier without LOD. **off**: no animation (reference).

### CPU table, run 1 (raw: `docs/m0/cpu_run1.jsonl`)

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
1.96 vs 1.96; 250 a: 4.96 vs 4.93; 250 c: 3.13 vs 3.22).

### Comparisons at 150 enemies (`docs/m0/cpu_extra.jsonl`)

| Setup | frame avg / p95 | animation avg |
|---|---|---|
| a, KayKit minion (41 bones), parts merged into one mesh (default) | 3.00 / 3.26 | 0.96 |
| a, KayKit minion, 9 separate skinned parts (`merge=0`) | 3.12 / 3.38 | 0.97 |
| a, Kenney zombie (7 bones) | 1.80 / 1.99 | 0.21 |
| b, Kenney zombie | 1.31 / 1.50 | 0.20 |
| c, Kenney zombie | 1.35 / 1.58 | 0.18 |

### What the numbers mean

- **Animation is affordable on CPU.** A 41-bone enemy costs about 6.5 µs a frame to animate, plus about
  3 µs of deferred skeleton update ("other"): 150 enemies, 1.4 ms in total (a minus off). This is far less
  than the older reports in the brief (30 ms and up, Godot 4.2 to 4.3); 4.7 is clearly better, or those
  scenes differed. Bone count matters: the 7-bone rig animates about 4.5 times cheaper.
- **AnimationTree costs only 1 to 5% more than AnimationPlayer**, so it is fine for the player, bosses and
  champions. Trash can stay on AnimationPlayer.
- **LOD (b) cuts the frame by about a third** (150: 3.0 to 2.1 ms; 250: 4.9 to 3.4 ms). Half of that is
  animation, the other half is far enemies skipping `move_and_slide`.
- **The VAT far tier (c) adds little on CPU over b** (150: 2.08 to 1.96 ms), because LOD already makes far
  skeletons cheap. Its real purpose is the GPU: far enemies need no skinning and are drawn with one instanced
  draw per pass. In the virtual-display check, draw calls at 150 enemies fell from 1,230 (a) to 717 (c). That
  is a count, not a speed, and it still needs the owner's GPU run.
- **Merging each model's parts into one mesh** saves only about 4% CPU headless. It cuts 9 skinned instances to 1
  per enemy, so its effect on draw calls and GPU skinning will show in the GPU run.
- **Physics, not animation, is the biggest single cost**: `move_and_slide` for 150 enemies is about 0.9 ms
  under preset a. Navigation is small: about 7 path queries a frame, and avoidance at 0.2 ms.
- **Rendering's own CPU work is not in these numbers** (headless renders nothing). The GPU bench measures it
  ("rend cpu"). On the software renderer (only a hint, since driver costs differ) it was 1.3 ms at 150 (a) and
  0.8 ms (c).

### Budget

A 60 fps frame is 16.6 ms. Suggested CPU share: **the crowd (everything in this table) at most 6 ms p95 at
150 enemies.** That leaves about 10 ms for the renderer's CPU work, the rest of the game (skills,
projectiles, loot, UI, damage numbers) and headroom. Against that share:

| enemies | a | a_tree | b | c |
|---:|---|---|---|---|
| 50 | 1.23 within | 1.25 within | 0.93 within | 0.91 within |
| 100 | 2.20 within | 2.23 within | 1.62 within | 1.60 within |
| 150 | 3.26 within | 3.30 within | 2.35 within | 2.39 within |
| 250 | 5.31 within | 5.53 within | 4.09 within | 3.80 within |

(p95 frame ms, run 1.) Every preset is within the share, even at 250 enemies. The GPU run decides the rest.

## Recommended crowd default: c

**AnimationPlayer per enemy + LOD + the VAT far tier, with off-screen far enemies culled** (`Arena.play_preset`
is `c`). Why: it is the cheapest on CPU at 100 or more enemies, it keeps near enemies on full skeletons
(blending, hit reactions, attachments later), and it is the only setup that removes skinning and most draw
calls for the far crowd, which is where a GPU limit would show first. **Fall back to b** if the owner's GPU
run shows c no faster than b. b is simpler: no baking, and no clip pops at a distance.

## GPU side: what the owner runs

`tools/bench/run_gpu_bench.sh` (see `docs/PLAYTEST.md`): one window at 1920x1080, V-Sync off, dummy audio
driver (silent), fog, snow and the shadowed fire light on, 50/100/150/250 enemies under presets a, b and c,
8 s each after 2 s warm-up (about 3 minutes). It prints and saves a summary: fps average and 1% low, frame
time avg and p99, Godot's render CPU time and GPU time per frame, draw calls, skinned/VAT counts, the
renderer, the GPU and the CPU.

**Pass line (from the brief):** 60 fps at 1080p, frame time under 16.6 ms, at 150 enemies.

What was verified without the owner's GPU:
- The script and bench ran end to end headless (`--headless --quick`) and on a virtual X display with the
  software Vulkan driver (all 12 configs, 2 s each): it opened its window there, not on the desktop, counted
  draw calls, wrote JSON and text, and had 0 script errors. `tools/tests/test_bench.tscn` checks the logic
  on every test run.
- Not verified: real fps and GPU time on the RTX 2070; that the window opens and V-Sync turns off under the
  owner's desktop session and NVIDIA driver; the `--1440` option (same code at another resolution).

## Open risks

1. **GPU unknown** until the owner's run. Watch shadows: every shadowed light re-draws every enemy (skinned
   and VAT), and the VAT shader re-reads its textures in each pass.
2. **Per-enemy logic will grow** (abilities, hit reactions, status effects); everything here scales with N. The
   M0 AI is minimal.
3. **VAT limits:** no blending (a far enemy's clip change pops), one bake per enemy type, texture size grows
   with vertices x frames (the minion's 2 clips: 3 MB), no per-instance tint or hit flash yet, attachments not
   baked.
4. **Far enemies without `move_and_slide`** do not collide with the world. They follow navmesh paths, so this
   is safe on open ground, but avoidance can nudge them slightly off the mesh until they come near.
5. **Bench realism:** one flat 100 x 100 m arena and one enemy type. Real levels have bigger navmeshes, so path
   queries will cost more.
6. **Engine quirks found** (handled, and listed in `AGENTS.md`): the navigation map's first sync can come
   before the arena region joins it; baked navmesh sits 0.5 m above the floor; `Performance.TIME_*`
   monitors are once-a-second maxima, not per-frame values.
7. Godot 4.8 (in beta) was not tested.

## Placeholder assets

KayKit Skeleton Minion (enemy) and Kenney Mini Characters (player stand-in, 7-bone comparison enemy), both
CC0, fetched from the authors' own pages; details in `assets/CREDITS.md`. No procedural stand-in was needed.

## Reproduce

```
tools/run_tests.sh
tools/bench/run_cpu_bench.sh            # about 2 minutes; the table above
COUNTS=150 PRESETS=a EXTRA="merge=0" tools/bench/run_cpu_bench.sh
COUNTS=150 PRESETS="a b c" EXTRA="enemy=zombie_light" tools/bench/run_cpu_bench.sh
```
