# Rimeblood: agent guide

Rules for any AI agent or contributor working in this repo (Claude Code reads this via `CLAUDE.md`).

## What this is
A 3D action RPG (working title) in Godot 4.7.2: typed GDScript, Forward+ renderer, Jolt physics, Linux first,
gamepad first with keyboard and mouse. Read `docs/planning/OWNER_BRIEF.md` (owner decisions override
everything else) and `docs/planning/research/RIMEBLOOD_3D_BRIEF.md` before changing behaviour.
The plan is `docs/GAME_PLAN.md` (owner-approved for M1a). **M0, the engine spike, passed** on the owner's
RTX 2070 (`docs/M0_RESULTS.md`). **M1a, combat feel**, is the grey-box strip (`docs/M1A_RESULTS.md`): the
Leechwright's first skills, two enemy families, Thralls, corpses, potions, death and saves. Art direction
(text only; the concept images are not in the repo): `docs/planning/ART_DIRECTION.md`. The Leechwright is
**masked** (cracked porcelain, no facial animation; owner, 2026-11-28).
Names: the frozen people are **the Hollowed** (never "Hollowborn"), the fire class is the **Hearthkeeper**, the
combiner is the **Hearth-Pot**.

## Working rules
- Everything original: no names, text, item lists, lore or assets from other games. All names are working names.
- Every action must work on gamepad **and** keyboard/mouse. Input actions are written by
  `tools/setup_input.gd`; edit that and re-run it, never hand-edit `[input]` in `project.godot`. The layout
  is Diablo IV's (owner, 2026-11-28): click-to-move, no WASD. R3 / middle mouse is target lock; B dodges in
  play and cancels in menus; Start pauses. Code reads actions, never raw keys, and the HUD shows bindings
  through `Bindings.label()` (`systems/bindings.gd`), so a rebind screen only has to edit the InputMap.
- Placeholder numbers live in the `Tuning` autoload (`systems/tuning.gd`); the plan's formulas in `Rules`
  (`systems/rules.gd`, pure, unit-tested); skill numbers in `data/skills/leechwright.json`; enemy families
  are data (`data/enemies/*.tres`, class `EnemyDef`); every shown name lives in `strings/en.json` (IDs are
  snake_case).
- Enemies and Thralls have no per-node `_process`: the `Crowd` (`systems/crowd/crowd.gd`) ticks them in one
  loop. Keep it that way; the crowd tricks (LOD, VAT far tier) and the bench depend on it.
- Agent runs never touch the owner's save (`user://saves/`): tests use `make_strip()` with a `user://test_*`
  path or none; a direct run of the game takes `-- save=off`.
- Blender 5.3 is installed (Flatpak; `blender` runs headless), but nothing in the game or tests may depend on it.

## Layout
- `scenes/` scenes: `main/strip.tscn` (the M1a strip, **main scene**), `main/arena.tscn` (the M0 arena: bench
  and tests), `player/`, `fx/`
- `scripts/` per-feature nodes: `player/` (`Player`, `LeechwrightSkills`), `camera/` (fixed ARPG camera),
  `enemies/` (`Enemy`, `EnemyDef`), `skills/` (the M0 area burst, bench only), `world/` (`GameWorld` and its
  `Strip` and `Arena`), `ui/` (`GameHud`, `GameMenu`)
- `systems/` game-wide logic: `tuning.gd` (autoload), `rules.gd`, `character_state.gd` (the saved hero),
  `game_data.gd` (JSON tables), `combat/` (projectiles, hit feedback), `crowd/` (Crowd, corpses, mesh merge,
  VAT baker, shader)
- `data/` content (`enemies/`, `skills/`); `strings/` shown text
- `assets/` files the game loads; third-party files only with a row in `assets/CREDITS.md`
- `tools/` setup, bake, tests, bench and capture scripts; `docs/` results and playtest notes

## Import, bake, test
```
godot --headless --audio-driver Dummy --path . --import          # import assets (run after pulling new assets)
tools/run_tests.sh                                                # import check + every test; fails on FAIL or SCRIPT ERROR
tools/run_tests.sh movement enemies                               # just these tests
python3 tools/check_docs.py                                       # doc links and referenced files exist
godot --headless --audio-driver Dummy --path . -s res://tools/setup_input.gd   # rewrite the input map
godot --headless --audio-driver Dummy --path . -s res://tools/build_strip.gd   # rebuild the strip (main scene) and bake its navmesh
godot --headless --audio-driver Dummy --path . -s res://tools/build_arena.gd   # rebuild the M0 arena and bake its navmesh
godot --headless --audio-driver Dummy --path . -s res://tools/check_scripts.gd # quick: every script compiles
godot --headless --audio-driver Dummy --path . -s res://tools/bake_vat.gd      # re-bake the VAT far tier after a model change
```
Test scenes (each runs headless: `godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/<name>.tscn`):
- `tools/tests/test_movement.tscn`: input map (the Diablo IV layout, R3 lock, B cancels, no WASD), stick movement, click-and-hold movement, right-stick and mouse facing, click-to-move round a wall
- `tools/tests/test_navmesh.tscn`: no navmesh islands on or inside obstacles, every polygon reachable, spawns reachable, clicks on obstacles stop on the near side
- `tools/tests/test_enemies.tscn`: enemies spawn on the navmesh, reach the player, the area burst removes them
- `tools/tests/test_crowd_modes.tscn`: every crowd preset switches at run time and does what it claims
- `tools/tests/test_bench.tscn`: the CPU bench prints its table; the GPU bench logic writes its summary
- `tools/tests/test_rules.tscn`: the plan's formulas and worked sums, skill points, belt and refill, death penalty, saving (round trip, backups, the v1 fixture)
- `tools/tests/test_combat.tscn`: each M1a mechanic on the strip (five abilities, dodge, lock, tells, collisions, potions, hit-stop, occluders, far-tier shadows)
- `tools/tests/test_playthrough.tscn`: a scripted hero goes from level 1 to 4 with every ability, kills the champions and the unique, dies, and its save round-trips
- `tools/tests/test_smoke.tscn`: the main scene as the game starts it, 900 frames through the real input actions

Test rules: tests extend `tools/tests/test_base.gd`, print `PASS`/`FAIL` lines and exit with the failure count.
They strip joypad events first (a controller on this PC would steer the test player) and write only
`user://test_*` files, which they delete. To press a button in a test use `Input.parse_input_event` with an
`InputEventAction` (`Input.action_press` does not reach `_unhandled_input`). A test that fails to parse never quits by itself: `run_tests.sh`
stops it as soon as Godot prints a parse or compile error, has a per-scene timeout (`TIMEOUT`, default 120 s)
and each test has a watchdog.

## Bench
```
godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/bench/bench.tscn -- count=150 preset=c
tools/bench/run_cpu_bench.sh                                      # every count x preset, markdown table (about 1.5 min)
tools/bench/run_m1a_bench.sh                                      # M1a rows: ring, dense, summoner (about 2 min)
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
- `MeshInstance3D.bake_mesh_from_current_skeleton_pose` fails headless (the dummy renderer registers no
  skins); corpses are skinned on the CPU (`Corpses.bake_pose`).
- A MultiMesh's unwritten instances hold garbage transforms that blow up its bounding box (it then fails to
  draw): size it to exactly the instances written, or set a custom AABB.
- Hit-stop works through `Engine.time_scale`; its once-a-second limit counts wall-clock time, because frame
  deltas summed under `--fixed-fps` (tests) went wrong while time was slowed.
