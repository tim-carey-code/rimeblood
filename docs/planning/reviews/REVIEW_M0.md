> Archived 2026-12-01 from OpenClaw's folders, unchanged below this note. Paths under `~/.local/share/openclaw/` and `~/.cache/openclaw/` are historical: evidence is now in `~/.local/share/rimeblood-agents/evidence/`, concept sheets in `~/.local/share/rimeblood-agents/concepts/`, plans in `docs/planning/`, and agent scratch in `~/.cache/rimeblood-agents/scratch/`.

# Review: M0 engine spike (`m0/engine-spike` at 0b6eb1d)

Reviewer: independent review agent, 2026-11-28. Read-only worktree `~/.local/share/openclaw/rimeblood/wt-m0-review`
(detached at 0b6eb1d). Probes ran in a scratch copy (`~/.cache/openclaw/project-scratch/m0rev/`), never in the repo.
All runs were silent (`--audio-driver Dummy`). No window opened on the desktop: pictures came from Xvfb with llvmpipe.

## Verdict: merge after fixes

The CPU bench is honest and reproduces to within about 3%. The engine answer ("Godot 3D holds 150 animated
enemies") stands for this machine. Four things should change before this becomes M1's base:

1. The navmesh has hidden islands inside and on top of obstacles.
2. The recommended crowd default (c) is not supported by the data.
3. The GPU bench's agent check can overwrite the owner's real result.
4. `M0_RESULTS.md` should record the GPU result that now exists, and narrow its "room to spare" claim.

None of these overturns the engine decision.

## Re-run numbers (CPU bench, headless, 600 frames after 480 warm-up; load average 2 to 2.5)

Frame ms per frame (avg / p95); in the "re-run" columns, run 1 is first and run 2 second.

| enemies | preset | claimed (run 1) | re-run 1 | re-run 2 |
|---:|---|---|---|---|
| 150 | a | 3.00 / 3.26 | 2.96 / 3.20 | 2.99 / 3.23 |
| 150 | b | 2.08 / 2.35 | 2.10 / 2.38 | 2.10 / 2.42 |
| 150 | c | 1.96 / 2.39 | 1.94 / 2.38 | 1.94 / 2.33 |
| 250 | a | 4.93 / 5.31 | 5.16 / 5.48 | 5.14 / 5.82 |
| 250 | b | 3.48 / 4.09 | 3.54 / 3.91 | 3.45 / 3.88 |
| 250 | c | 3.22 / 3.80 | 3.23 / 4.04 | 3.28 / 4.21 |

Skinned / VAT averages matched the claims (150 c: 65 / 85; 250 c: 107 / 143). At 250, c's p95 was worse
than b's in both of my runs.

## Is the benchmark honest? Yes, with one caveat about what the scenario flatters

An instrumented copy (a probe sampling the live crowd every measured frame, 150 enemies) showed:

- **Nothing is idle or faked.** The headless viewport really is 1920x1080 (the frustum is the game's 16:9 view).
- **Skeletons pose every frame** under a and c (bone pose changed on 100% of sampled frames, and on 64% under b,
  which is LOD as designed).
- **No enemy is stuck:** at most about 0.1 chasing enemies had moved less than 0.2 m in the last second.
- **No stacking:** about 0.03 pairs closer than 0.5 m.
- **About 240 kills per 10 s.** Path queries run at about 7 per frame (a); avoidance is on.
- **The far tier is exercised in the bench:** 85 of 150 enemies are in it, about 25 of them on screen.
  `test_crowd_modes` checks both tiers and the on-screen culling.
- **The caveat: the scenario flatters LOD.** The bench respawns kills at 16 to 32 m (`tools/bench/bench.gd:104`).
  As a result, on average:
  - 62 of 150 enemies are off screen (41%);
  - 67 are beyond 14 m;
  - only 39 are inside the 6 m burst radius;
  - only about 3 are attacking.

  That is why b and c look a third cheaper. In a packed fight, the mob closes round the player and the far tier
  is empty. The capture tool shows exactly this: "150 skinned, 0 far" under c after 240 frames (reproduced;
  spawn ring 10 to 30 m, few kills). In that case b and c save almost nothing, and **preset a's 3.0 ms is the
  honest number for a dense fight**. The verdict paragraph does quote a's number; the "c is cheapest" text does not
  carry this caveat.

## GPU result found on disk (not run by me)

While I was reviewing, a finished GPU bench run appeared in the shared Godot user folder:
`~/.local/share/godot/app_userdata/Rimeblood/bench_gpu.txt` and its `.json`, written 2026-11-28 14:04:44, with
the matching log `~/.cache/rimeblood/gpu_bench.27OFl9.log`. It was run on the RTX 2070, Vulkan Forward+,
1920x1080, V-Sync off, 8 s per config, 122 s of wall time.

**I did not start it and cannot tell who did. Please confirm with the owner.** I kept a copy at
`~/.cache/openclaw/project-scratch/m0rev/found_bench_gpu.{txt,json}`. Its key rows:

| enemies | preset | fps avg | 1% low | ms p99 | GPU ms | render CPU ms | draws | skinned / VAT drawn |
|---:|---|---:|---:|---:|---:|---:|---:|---|
| 150 | a | 276 | 164 | 5.81 | 3.16 | 0.56 | 1245 | 150 / 0 |
| 150 | b | 288 | 177 | 5.49 | 3.16 | 0.53 | 1240 | 150 / 0 |
| 150 | c | 278 | 165 | 5.74 | 3.31 | 0.44 | 869 | 80 / 21 |
| 250 | a | 173 | 103 | 9.21 | 4.30 | 0.99 | 2128 | 250 / 0 |
| 250 | b | 186 | 118 | 8.19 | 4.52 | 0.94 | 2146 | 250 / 0 |
| 250 | c | 190 | 118 | 8.19 | 4.67 | 0.66 | 1454 | 141 / 46 |

If this is the owner's run, the pass line (60 fps at 1080p, frame under 16.6 ms, 150 enemies) is met about
2.7 times over at the 1% low (164 fps), and the GPU is at about 3.2 ms. **c is no faster than b on the GPU:**
- b has the higher fps at 150;
- c's GPU time is higher at both 150 and 250;
- c draws about 6% more primitives at 150 despite fewer draw calls.

## What the GPU run must show for the engine decision to stand

All at 1920x1080, with the summary line reading "V-Sync off" and the resolution reading 1920x1080:

- At 150 enemies under the chosen preset:
  - 1% low of at least 60 fps (p99 of at most 16.6 ms), not just the average;
  - GPU time of at most about 8 ms, so M2's look (more lights, post-processing, skill particles) has room.
- At 250, still at least 60 fps average as a headroom check.
- No other heavy GPU load during the run.

The found run meets all of these. The 1440p stretch goal is still unmeasured.

## Findings

### Blocker
None.

### Major

**M1. Hidden navmesh islands inside and on top of obstacles. Spawns land inside solid blocks, and clicks on
an obstacle route oddly.**
- *Where:* `tools/build_arena.gd:94-132` (bakes from hollow box colliders). `systems/crowd/crowd.gd:162-178`
  (`_spawn_point` accepts any closest point within 1 m horizontally). `scripts/player/player.gd:70-93`
  (`screen_to_nav_point` / `move_to`).
- *What happens:* the baked navmesh has 36 of 264 polygons on wall, block and pillar tops. It also has
  ground-level polygons inside every block taller than 2 m. Recast sees the floor-to-roof gap inside a hollow
  box as walkable. For example, `NavigationServer3D.map_get_closest_point` at (-28, 0, -24), the centre of
  Block04, returns (-28, 0.5, -24).
- *Evidence (probe):*
  - 35 of 3,240 spawn points (about 1.1%) land inside an obstacle collider, so enemies spawn inside rock.
  - A click on Block04's top paths to (-28, 0.5, -28.5), the far side of the block.
  - `test_enemies` checks only y < 0.05, so it passes.
- *Fix:* remove the islands at bake time. Either carve each obstacle with a `NavigationObstacle3D`
  (`affect_navigation_mesh = true`, `carve_navigation_mesh = true`), or prune polygons not connected to the
  player-start polygon after baking. Then:
  - validate spawn points by reachability (path end within 0.5 m of the point);
  - add tests: every navmesh polygon is reachable from the start; 1,000 spawn points never fall inside a
    collider; a click on an obstacle top resolves to the nearest reachable ground point on the player's side.

**M2. The recommended default "c" is not supported.**
- *Where:* `scripts/world/arena.gd:10` (`play_preset := "c"`); `docs/M0_RESULTS.md:125-131`.
- *What the data shows:*
  - On CPU, c is only about 0.1 to 0.15 ms cheaper than b on average at 150, with equal p95. At 250 its p95 was
    worse in both of my re-runs.
  - That small saving exists only because 41% of the bench crowd is off screen and 57% is beyond 14 m (see the
    caveat above).
  - The found GPU run shows c no faster than b. The doc's own rule (`M0_RESULTS.md:130`) says to fall back to b
    in that case.
- *Fix:* set `play_preset` to "b" and rewrite the recommendation. Keep c as an option for later, larger or
  zoomed-out views. If c is kept, give the VAT MultiMesh a tight per-frame AABB instead of the fixed
  400 x 40 x 400 m box (`systems/crowd/crowd.gd:296`). The fixed box is never culled from any shadow pass,
  which probably explains the extra primitives.

**M3. Agent checks can overwrite the owner's GPU result.**
- *Where:* `tools/bench/gpu_bench.gd:16` (`out_name := "bench_gpu"`) and `:91` (`set_quick()` keeps it);
  `AGENTS.md:59-60` tells agents to run `run_gpu_bench.sh --headless --quick`.
- *Why it matters:* every worktree and the owner's checkout share the same `user://` folder
  (`app_userdata/Rimeblood`). An agent following `AGENTS.md` overwrites `bench_gpu.txt` and `bench_gpu.json`. The
  real 14:04 result is in exactly that file now. I avoided this by passing `--out=review_m0_*`.
- *Fix:*
  - make `set_quick()` and `--headless` use `out_name = "bench_gpu_check"`, or timestamp every output name;
  - commit the owner's summary to `docs/m0/gpu_run1.txt` (and its JSON) once it is confirmed.

**M4. `M0_RESULTS.md` is stale and over-claims headroom.**
- *Where:* `docs/M0_RESULTS.md:10-20` and `:96-123`.
- *Stale:* the GPU section still says "pending" although a result exists (see above).
- *Over-claims:* "room to spare" holds for M0's minimal crowd, but the budget should be stated per enemy.
  - Today a costs about 20 µs of main-thread time per enemy per frame (3.0 ms / 150). A 6 ms p95 share at 150
    leaves about 20 µs more per enemy, which is roughly double today's cost.
  - Everything here runs in GDScript and scales with N.
- *What the CPU bench leaves out* (each adds per-enemy or per-event cost):
  - real AI: target choice, ability cooldowns, line-of-sight raycasts, ranged attacks and projectiles;
  - status effects (damage-over-time ticks, slows);
  - hit reactions (an extra animation blend; a flash parameter per instance);
  - damage numbers and UI;
  - death animations and corpses: kills respawn instantly here, while a real fight leaves 100+ corpses for the
    GPU and shadows;
  - loot drops;
  - about 16 summoner minions: full-rate agents with target selection among N enemies, plus enemies retargeting
    minions;
  - more and larger navmesh regions (this is a flat 100 x 100 m arena with 264 polygons);
  - trimesh level colliders;
  - audio (a dummy driver here);
  - shadowed lights beyond the two in the scene;
  - particles per skill (GPU, but they cost render CPU to submit).
- *Is 6 ms right?* Yes, if it is the budget for the whole crowd including all of the above, measured at p95 on
  this machine. It leaves about 10 ms for rendering CPU (0.5 to 1 ms measured), gameplay and UI.
- *Fix:* say this in the verdict. In M1, add a realism row to the bench: status ticks, hit reactions, 16 minions,
  corpses kept, kills not respawned at range. Re-check against the 6 ms share.

### Minor

- **m1. Broken table.** `docs/M0_RESULTS.md:48-50`: the run-1 table has no header or separator row, so it does not
  render as a table. Add the two header lines that `summarize_cpu.py` prints.
- **m2. Inconsistent run time.** `tools/bench/run_cpu_bench.sh:3` says "about 10 minutes"; `AGENTS.md:55` says about
  2 minutes. The real figure is about 45 s for 12 runs, so about 1.5 minutes for all 24. Fix the script header.
- **m3. Import step can be skipped or fail silently.** `tools/bench/run_gpu_bench.sh:37-41` imports only when the
  class cache is missing, and hides failures (`>/dev/null 2>&1 || true`). After a `git pull` with new assets and
  no editor open, the owner's bench would run on stale imports. Always run `--import` (about 2 s when up to date)
  and stop with a message if it fails.
- **m4. Misleading headless messages.** `tools/bench/run_gpu_bench.sh:44` prints "A window opens" and "1920x1080"
  in `--headless` mode. Headless `gpu_bench` also leaves the window at 64x64, so its LOD and VAT counts are not the
  16:9 view (fine for a logic check, but say so).
- **m5. Summary lacks display details.** The GPU summary does not record the display server (x11 or wayland), the
  NVIDIA driver version or the monitor refresh rate. Add `DisplayServer.get_name()`,
  `OS.get_video_adapter_driver_info()` and `DisplayServer.screen_get_refresh_rate()`. A Wayland V-Sync fallback
  would then be easy to diagnose. (The found run did report V-Sync off at about 280 fps, so it worked this time.)
- **m6. Parse errors fail slowly.** `tools/run_tests.sh:9`: a test with a parse error fails only after the full
  `TIMEOUT` (240 s) (checked: it times out and is reported as FAIL). Lower the default to about 60 s (the suite
  takes 5 s), or bail out early on "Parse Error" in the output.
- **m7. Gamepad UI cancel replaced.** `tools/setup_input.gd:50`: overriding `ui_cancel` with Escape and Start
  removes the built-in gamepad B for UI cancel. M1's inventory needs B for cancel and Start for pause. Reserve R3
  (`JOY_BUTTON_RIGHT_STICK`) for target lock (the owner's request).
- **m8. WASD bindings untested.** `tools/tests/test_movement.gd` drives actions with `Input.action_press`, so the
  WASD key bindings are never tested. (I checked that keyboard device 16 and mouse device 32 match Godot 4.7's
  `DEVICE_ID_KEYBOARD` and `DEVICE_ID_MOUSE`.) Add one `InputEventKey` via `Input.parse_input_event`.
- **m9. Credits row incomplete.** `assets/CREDITS.md:9`: the KayKit row lists only `Skeleton_Minion.glb`, but
  `Skeleton_Minion_skeleton_texture.png` (upstream `skeleton_texture.png`, renamed) is also committed. List it.
- **m10. Arena rebuilds churn IDs.** Re-running `tools/build_arena.gd` rewrites every node's `unique_id` in
  `arena.tscn` (no other diff). This makes noisy diffs; consider keeping the IDs stable.
- **m11. VAT files bloat history.** `assets/vat/skeleton_minion_vat.res` (3 MB) is generated and committed; every
  re-bake adds 3 MB to history. That is fine for now; consider baking on import or using LFS before many enemy
  types exist.
- **m12. Movement notes for M1 (not defects now):**
  - Enemies do not collide with each other (`scripts/enemies/enemy.gd:35-36`; RVO only).
  - The player collides with enemies (`scripts/player/player.gd:34`), so a full mob body-blocks the player (see
    the capture). That needs a design decision.
  - Mouse facing returns to the movement direction 1.5 s after the mouse stops (`Tuning.mouse_aim_hold`).
    Revisit it when aimed skills exist.
  - Far-LOD and off-screen enemies move without `move_and_slide` (documented risk 4).
  - Off-screen far enemies culled from the VAT MultiMesh also lose their shadows on screen.

### Checked and fine

- **Project settings:** Forward+ (the default renderer; features list "Forward Plus"), Jolt, physics interpolation
  on, 2x MSAA.
- **Interpolation:**
  - The camera follows the interpolated transform in `_process` with interpolation off on the rig.
  - Facing is set in `_physics_process` and interpolated by the scene tree.
  - The VAT instances use `get_global_transform_interpolated()`.
  - Input is read in `_physics_process` (`is_action_just_pressed` is valid there), and clicks are handled in
    `_unhandled_input`.
- **Navmesh agent radius:** 0.5 baked, which covers the enemy (0.45) and the player (0.4).
- **Input map:**
  - Every action has both gamepad and keyboard/mouse bindings, except aim, which uses the mouse in code.
  - F1 to F3, Back and Start map to the right codes.
- **Movement tests:** click-to-move round the z = -18 wall, stick, right-stick facing and mouse facing all pass.
- **Folder layout** matches `AGENTS.md`. `.gitignore` covers `.godot/`, builds and `art-samples`.
- **No downloaded archives in the repo.** The largest files are the 4.7 MB glb and the 3 MB VAT.
- **Licences:**
  - Committed assets are byte-identical to `~/.local/share/openclaw/rimeblood/downloads/`.
  - The Kenney zip sha256 matches the stated one (`add348e9…41bb7`).
  - Both licence files are CC0.
  - The KayKit official GitHub repo and the Kenney page both state CC0 (fetched 2026-11-28).
- **AGENTS.md commands:**
  - `--import`: rc 0.
  - `tools/run_tests.sh`: 65 checks, 0 failures, 4.7 s.
  - `tools/run_tests.sh <name>`: works.
  - `python3 tools/check_docs.py`: 0 problems.
  - `setup_input.gd`: `project.godot` unchanged.
  - `build_arena.gd`: only `unique_id` churn.
  - `bake_vat.gd`: byte-identical VAT files.
  - The bench one-liner, `run_cpu_bench.sh` and the capture recipe all worked.
- **Harness catches failures:** in a scratch copy, a test with a FAIL line, a runtime SCRIPT ERROR (with and without
  passing checks), a parse error (after the timeout) and a missing test name each made `run_tests.sh` exit 1.
- **GPU bench script:**
  - `--headless --quick` and Xvfb/llvmpipe `--quick` both ran end to end.
  - Both had 0 script errors and closed themselves; the Xvfb run reported V-Sync off at 1920x1080.
  - The audio is silent: a dummy driver plus a muted bus.
  - It works from any worktree (`cd "$(dirname "$0")/../.."`).
- **Far tier renders correctly:** a capture with `vat_distance=6` showed 135 VAT enemies looking the same as the
  skinned ones, with shadows.

## Not checked

- Real fps on the RTX 2070 myself. Agents may not open a window on the desktop. The found result's provenance is
  unverified.
- Interactive feel (F5 play), a real gamepad, and the camera angle: the owner's call.
- 1440p, Wayland versus X11 display server choice, and Godot 4.8.
- Long sessions (memory growth, leaked navigation agents beyond the test's 24).
