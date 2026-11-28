# Rimeblood: agent guide

Rules for any AI agent or contributor working in this repo (Claude Code reads this via `CLAUDE.md`).

## What this is
A 3D action RPG (working title) in Godot 4.7.2: typed GDScript, Forward+ renderer, Jolt physics, Linux first,
gamepad first with keyboard and mouse. Read `docs/planning/OWNER_BRIEF.md` (owner decisions override
everything else) and `docs/planning/research/RIMEBLOOD_3D_BRIEF.md` before changing behaviour.
The plan is `docs/GAME_PLAN.md` (owner-approved for M1a). **M0, the engine spike, passed** on the owner's
RTX 2070 (`docs/M0_RESULTS.md`); its arena, crowd and benches are the base for M1a.
Names: the frozen people are **the Hollowed** (never "Hollowborn"), the fire class is the **Hearthkeeper**, the
combiner is the **Hearth-Pot**.

## Working rules
- Everything original: no names, text, item lists, lore or assets from other games. All names are working names.
- Every action must work on gamepad **and** keyboard/mouse. Input actions are written by
  `tools/setup_input.gd`; edit that and re-run it, never hand-edit `[input]` in `project.godot`.
  R3 is reserved for target lock; B cancels in menus, Start pauses.
- Placeholder numbers live in the `Tuning` autoload (`systems/tuning.gd`); enemy types are data
  (`data/enemies/*.tres`, class `EnemyDef`).
- Enemies have no per-node `_process`: the `Crowd` (`systems/crowd/crowd.gd`) ticks them in one loop. Keep it
  that way; the crowd tricks (LOD, VAT far tier) depend on it.
- Blender is not installed yet; nothing may depend on it.

## Layout
- `scenes/` scenes: `main/arena.tscn` (the grey-box arena, main scene), `player/`, `fx/`
- `scripts/` per-feature nodes: `player/`, `camera/` (fixed ARPG camera), `enemies/` (`Enemy`, `EnemyDef`),
  `skills/` (the M0 area burst), `world/` (`Arena`)
- `systems/` game-wide logic: `tuning.gd` (autoload), `crowd/` (Crowd, mesh merge, VAT baker, shader)
- `data/` resources that define content (`enemies/`)
- `assets/` files the game loads; third-party files only with a row in `assets/CREDITS.md`
- `tools/` setup, bake, tests, bench and capture scripts; `docs/` results and playtest notes

## Import, bake, test
```
godot --headless --audio-driver Dummy --path . --import          # import assets (run after pulling new assets)
tools/run_tests.sh                                                # import check + every test; fails on FAIL or SCRIPT ERROR
tools/run_tests.sh movement enemies                               # just these tests
python3 tools/check_docs.py                                       # doc links and referenced files exist
godot --headless --audio-driver Dummy --path . -s res://tools/setup_input.gd   # rewrite the input map
godot --headless --audio-driver Dummy --path . -s res://tools/build_arena.gd   # rebuild the arena and bake its navmesh
godot --headless --audio-driver Dummy --path . -s res://tools/bake_vat.gd      # re-bake the VAT far tier after a model change
```
Test scenes (each runs headless: `godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/<name>.tscn`):
- `tools/tests/test_movement.tscn`: input map (R3 free, B cancels), stick and WASD movement, right-stick and mouse facing, click-to-move round a wall
- `tools/tests/test_navmesh.tscn`: no navmesh islands on or inside obstacles, every polygon reachable, spawns reachable, clicks on obstacles stop on the near side
- `tools/tests/test_enemies.tscn`: enemies spawn on the navmesh, reach the player, the area burst removes them
- `tools/tests/test_crowd_modes.tscn`: every crowd preset switches at run time and does what it claims
- `tools/tests/test_bench.tscn`: the CPU bench prints its table; the GPU bench logic writes its summary

Test rules: tests extend `tools/tests/test_base.gd`, print `PASS`/`FAIL` lines and exit with the failure count.
They strip joypad events first (a controller on this PC would steer the test player) and write only
`user://test_*` files, which they delete. A test that fails to parse never quits by itself: `run_tests.sh`
stops it as soon as Godot prints a parse or compile error, has a per-scene timeout (`TIMEOUT`, default 120 s)
and each test has a watchdog.

## Bench
```
godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/bench/bench.tscn -- count=150 preset=c
tools/bench/run_cpu_bench.sh                                      # every count x preset, markdown table (about 1.5 min)
tools/bench/run_gpu_bench.sh                                      # OWNER ONLY: opens a window on his desktop
```
Presets: `a` AnimationPlayer per enemy, `a_tree` AnimationTree per enemy, `b` = a + LOD (**the game's
default**), `c` = b + VAT far tier (in reserve), `c_only` = a + VAT, `off` no animation. Agents never run
`run_gpu_bench.sh` on the owner's desktop; to check its logic use `--headless --quick`, or a virtual display
(below) with `--quick`. Agent checks write `user://bench_gpu_check.*`; `user://bench_gpu.*` is the owner's
result and must never be overwritten (the confirmed 2026-11-28 run is kept in `docs/m0/`).

## Baked files
- `scenes/main/arena.tscn` is generated by `tools/build_arena.gd` (layout, navmesh bake, island pruning,
  stable node IDs: a rebuild of an unchanged layout is byte-identical). Commit it: the owner opens the project
  and presses F5 without running tools.
- `assets/vat/*.res` (far-tier vertex animation, 3.2 MB for the minion) is generated by `tools/bake_vat.gd`
  and **committed**, for the same reason: the game and the tests must run from a fresh checkout without a
  bake step, and the bake is deterministic (re-baking an unchanged model gives a byte-identical file, so it
  adds nothing to history). Re-bake and commit only when a model or its clips change. Revisit (Git LFS or a
  bake-on-import plugin) when more than about three enemy types have bakes.

## Silence, screens and storage
- All automated runs are silent: always `--audio-driver Dummy`. Never play sound through the owner's speakers.
- Never open a window on the owner's desktop. For pictures, render on a virtual display with software Vulkan
  and write frames outside the repo:
  ```
  env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
    xvfb-run -a -s "-screen 0 1280x720x24" godot --display-driver x11 --audio-driver Dummy --resolution 1280x720 \
    --path . res://tools/capture/capture.tscn -- out=$HOME/.cache/openclaw/project-scratch/rimeblood-capture count=150 preset=c
  ```
  Software rendering is fine for looking, useless for GPU numbers.
- Never put project files, worktrees, builds or scratch under `/tmp`. Work in a git worktree under
  `~/.local/share/openclaw/` (the owner opens `~/Projects/rimeblood` in Godot; don't work in it directly).
  Throwaway files go in `~/.cache/openclaw/project-scratch/` (cleared after 7 days); downloaded source archives
  in `~/.local/share/openclaw/rimeblood/downloads/`, never in the repo.

## Git and licensing
- Private repo github.com/tim-carey-code/rimeblood. Commit with the repo's configured GitHub noreply identity
  (`git config user.email`); never commit secrets or personal data. Work on a branch; the owner merges to `main`.
- Assets: CC0 only until the owner approves otherwise, fetched over plain HTTP from the author's official
  page (no sign-ups, no purchases, no paid services). Every third-party file needs a row in
  `assets/CREDITS.md` (name, author, URL, licence, date) in the same commit, with its licence file beside it.
- No `sudo` installs. Spending: none approved.

## Gotchas (Godot 4.7.2)
- Scripts run with `-s` cannot name autoloads (`Tuning`) or classes that use them at compile time; load those
  at run time (see `tools/bake_vat.gd`).
- New `class_name` scripts are unknown to `-s` tools until an `--import` has refreshed the class cache.
- The navigation map's first iteration can come before the arena's region joins it: wait for
  `Arena.navigation_ready()` before spawning or querying paths.
- Baked navmesh polygons sit about 0.5 m above the floor; snap spawn points to the ground (`Crowd._ground`).
- `Performance.TIME_PROCESS`, `TIME_PHYSICS_PROCESS` and `TIME_NAVIGATION_PROCESS` are the maximum over the
  last second, not per-frame values. The bench uses its own clocks.
