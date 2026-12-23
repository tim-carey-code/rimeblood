# Rimeblood: agent guide

Rules for any AI agent or contributor working in this repo. Claude Code reads it through `CLAUDE.md`; opencode reads it
directly. Detail that only some tasks need lives in skills under `.claude/skills/` (listed at the end): load one when the
task touches its area.

For any game-development task, load the `router` skill first and follow the skill it points to.

## What this is
A 3D action RPG (working title) in Godot 4.7.2: typed GDScript, Forward+ renderer, Jolt physics, Linux first, gamepad
first with keyboard and mouse. Read `docs/planning/OWNER_BRIEF.md` (owner decisions override everything else) and
`docs/planning/research/RIMEBLOOD_3D_BRIEF.md` before changing behaviour. The plan is `docs/GAME_PLAN.md`
(owner-approved for M1a). Art direction (text only; the concept images are not in the repo):
`docs/planning/ART_DIRECTION.md`.

Milestones so far, each with a results doc (`docs/M*_RESULTS.md`): M0 the engine spike (passed on the owner's RTX 2070,
`docs/M0_RESULTS.md`), M1a combat feel, M1b the loot loop, M2 the look test, M3 the art route, M4a the road out, M4b the
kit and the Mill, M4c the Barrows and Skarrow, M4d Frozen loot and the Whiteout, M4f quests, the talk panel and the Journal (Act 1's
quests 1-7, save v7); C0 the creature spike (`docs/C0_RESULTS.md`: a Meshy creature end to end, the far tier baked at import). What to run as a player:
`docs/PLAYTEST.md`.

Story: the owner's signed-off spine, `docs/story/STORY_SPINE.md` (2026-12-02), and the story bible built on it in
`docs/story/`. The old premise (Mother Rime froze or stole the sun) is gone. Shown story text comes from those files and
the owner writes the final lore words: where a line needs detail they don't give, leave a placeholder and ask.

Names: the people the sun has drained are **the Leeched** (never "the Hollowed" or "Hollowborn"; the internal ID
`hollowed`, as in `enemy_hollowed` and `data/enemies/hollowed.tres`, stays so saves and tests keep working), the
hearth-witch who banked the sun is **the Widow of Varrow** (never "Mother Rime"), the fire class is the
**Hearthkeeper**, the combiner is the **Hearth-Pot**. People speak: a talk panel and a recorded voice, no lip-sync (owner,
2026-12-02). The Leechwright is **masked**, no facial animation (owner, 2026-11-28). The mask is sheet 13's long beaked, round-eyed mechanical mask, **not** cracked porcelain (owner, 2026-12-01); the in-game hero is the owner's whole Meshy model, hood and mask included (`tools/art/build_hero_meshy.py`, 2026-12-02, 2.25 m to the hood's peak), with the breathing-coal glowing on the beak.

## Rules
- Everything original: no names, text, item lists, lore or assets from other games. All names are working names.
- Every action works on gamepad **and** keyboard/mouse, in Diablo IV's layout (owner, 2026-11-28): click-to-move, no
  WASD. Input actions are written by `tools/setup_input.gd`: edit it and re-run it, never hand-edit `[input]` in
  `project.godot`. Code reads actions, never raw keys. Detail: the `input-and-ui` skill.
- Menus own the buttons while open (`Player.input_locked`): a press that opens or closes a screen must never also act in
  the game or in the new screen.
- Numbers and text have one home each: placeholder numbers in the `Tuning` autoload (`systems/tuning.gd`), the plan's
  formulas in `Rules` (`systems/rules.gd`, pure, unit-tested), skill numbers in `data/skills/leechwright.json`, enemy
  families as data (`data/enemies/*.tres`, class `EnemyDef`), items as data (`data/items/`), quests as data
  (`data/quests/act_<n>.json`, read by the pure `QuestBook`), every shown name in `strings/*.json` (IDs are snake_case).
- Dialogue lines (`strings/talk_en.json`) are DRAFT placeholders until Tim writes them; a line he signs off goes into
  `data/quests/talk.json` "final". Never present an agent's line as final.
- Enemies and Thralls have no per-node `_process`: the `Crowd` (`systems/crowd/crowd.gd`) ticks them in one loop (the
  LOD, the VAT far tier and the bench depend on it).
- The combat feel (`systems/combat/combat_feel.gd`) is visual and sound only, pooled, behind one switch
  (`Tuning.combat_feel`, F9). Nothing in it may change a rule: flinches move the model, never the body.
- The drop roll (`systems/items/loot.gd`), the Forging matcher and the Barrows generator
  (`scripts/world/zones/barrow_layout.gd`, `generate(seed)`) are pure functions of their seed: keep them that way (the
  statistics test and the Barrows test depend on it).
- Frozen drops are 4% per equipment roll from monsters and chests, 8% in the Whiteout, 10% from bosses, and never from
  vendors, gambling or the Hearth-Pot (numbers in `data/items/items.json` "frozen").
- Towns are at peace: no attacks or skills in a town (`Player.in_town`, set by the Overworld; a relit stronghold
  counts); dodge and potions still work.
- Bosses (`scripts/enemies/boss_leash.gd`) do not reset when kited: they leash only beyond 60 m with no hit either way
  for 8 s, walk home keeping their health, and reset in full only when the hero dies.
- No solid dressing stands on the navmesh: anything that looks solid gets a collider and a navmesh cut
  (`test_solids` checks every zone).
- Player settings (video, audio, interface, gameplay, controls and rebinds) live in the `Settings` autoload
  (`systems/settings.gd`, `user://settings.cfg`, apart from the saves); the Options tab is `scripts/ui/options_view.gd`.
  Sounds pick a bus by kind: `SFX`, `Ambience`, `Voice` (recorded NPC lines), `Music`; never `Master`.
- Agent runs never touch the owner's save (`user://saves/`): tests use `make_strip()` with a `user://test_*` path or
  none and write only `user://test_*` files, and a direct run of the game takes `-- save=off` (which also keeps
  `user://settings.cfg` untouched, as do headless runs and scenes under `res://tools/`).
- Nothing in the game or the tests may depend on Blender; only the art pipeline uses it (the `art-and-audio` skill).

## Commands
```
godot --headless --audio-driver Dummy --path . --import          # import assets (run after pulling new assets)
tools/run_tests.sh                                                # import check + every test; fails on FAIL or SCRIPT ERROR
tools/run_tests.sh movement enemies                               # just these tests
GODOT=/path/to/godot tools/run_tests.sh                           # another engine build (also play.sh, setup_mixamo.sh)
godot --headless --audio-driver Dummy --path . -s res://tools/check_scripts.gd # quick: every script compiles
python3 tools/check_docs.py                                       # doc links and referenced files exist
```
The test catalogue, test rules, benches, captures and practice starts: the `test-and-bench` skill.

## Baked files
Generated files are committed so the owner can open the project and press F5 without running tools (the main scene is
`scenes/main/world.tscn`: F5 starts the Overworld with the owner's main save; the M1 strip is `scenes/main/strip.tscn`,
still rebuilt by `build_strip.gd`), and the game and tests run from a fresh checkout with no bake step. Rebuild and
commit them when their source changes:
```
godot --headless --audio-driver Dummy --path . -s res://tools/build_strip.gd   # the strip and its navmesh
godot --headless --audio-driver Dummy --path . -s res://tools/build_arena.gd   # the M0 arena and its navmesh
godot --headless --audio-driver Dummy --path . -s res://tools/build_square.gd  # M2's square (colliders, navmesh)
godot --headless --audio-driver Dummy --path . -s res://tools/build_zones.gd   # scenes/zones/ and world.tscn (import first)
godot --headless --audio-driver Dummy --path . -s res://tools/bake_vat.gd      # the VAT far tier's descriptors, after a model change (then --import)
```
- `scenes/main/arena.tscn` comes from `tools/build_arena.gd` (layout, navmesh bake, island pruning, stable node IDs).
- `scenes/main/square.tscn` comes from `tools/build_square.gd` and `scripts/world/square_layout.gd` (colliders and the
  navmesh; what you see is built at run time by `square_dressing.gd`).
- `scenes/zones/*.tscn` and `scenes/main/world.tscn` come from `tools/build_zones.gd`, the `scripts/world/zones/*_layout.gd`
  files and `data/world/zones.json` (colliders, the navmesh cut at each edge line, edge caps and navigation links,
  markers); what you see is built at run time by `zone_dressing.gd`.
- A rebuild of an unchanged arena or zone layout is byte-identical.
- M4e layouts (a layout that sets `paths`; roadmap `docs/planning/roadmap/M4E_REGION1_PLAN.md` §3 "Engineering basis"): the main road, side
  paths and clearings merge into one walk (`merge_paths()`: inward corners rounded by `corner_round`), each loop's middle
  becomes a solid island (walls round it), `drops` mark where the ground falls away (no snow or trees; the rock lip),
  `elites` are hand-placed, and trash stands at stations on each path (each side path's `trash`, the main road the rest).
  The builder also bakes the zone's ground (`ZoneLayout.bake_ground()`: trodden-path distance and rock, needles, ice) into
  the zone scene's meta for the snow shader. A layout without `paths` builds exactly as M4a's. Tests:
  `test_layout_paths` (the engine, on `tools/tests/fixtures/paths_layout.gd`), `test_corners` (the corner walk-out sweep
  in every M4e zone). Layouts are built once per game (`Zone.layout_for`; `Overworld.warm_layouts()` at start works out
  the M4e scatters, about 0.2 s), so never mutate a zone's `layout` at run time. No road pine or road prop stands within
  `ZoneLayout.CORNER_CLEAR` of a corner; junction `lanterns` and Blackpine's `guide_rope` posts stand just outside the walk
  (no colliders). `tools/world/layout_map.gd` draws a layout as built (`docs/m4e/*.svg`). `ZoneLayout.route(style)`
  ("main", "loop", "full") is the walk the road bot (main and full) and the M4a bench ("loop") take.
- `data/world/map_grids_v5.json` is FROZEN (written once by `tools/world/freeze_map_grids.gd` on the M4a-M4d layouts):
  the map grid a version 5 save's explored bits lie on. Save v6 records each zone's grid with its bits
  (`CharacterState.explored_grid`), and `WorldMap` moves explored cells to a zone's current grid by world position when a
  layout changes. Never re-run the freeze tool. A saved town portal is snapped onto its zone's navmesh when the zone is in
  (`TownPortal.snap_spot`); a cellar portal returns to the cellar's door where the road's layout has it now.
  `test_saves_v6` (fixtures `save_v5_m4e*.json`).
- `assets/art/` comes from `tools/art/build.sh` (see the `art-and-audio` skill); Meshy creatures from
  `tools/art/build_creature.py` (`creatures.json`; C0).
- `assets/art/creatures/<id>_eyes.png` (the night look's eye mask for a creature with painted eyes) comes from
  `tools/bake_eye_mask.gd` and `"eyes"` in `tools/art/creatures.json`; re-run it, then `--import`, when either changes.
- The far tier's vertex animation is **not** committed (C0, `docs/C0_RESULTS.md`): `assets/vat/*.vat` are small JSON
  descriptors (model, clips, the model's sha256) written by `tools/bake_vat.gd`, and the `vat_import` editor plugin
  (`addons/vat_import/`, enabled in `project.godot`) bakes each one into `.godot/imported/` on `--import`; `load(vat_path)`
  returns the VatData. Re-run `bake_vat.gd` when a model, its clips or a family's `vat_path` change (`test_creature`
  fails on a stale descriptor). A model's Godot vertex count must stay under 16,384 (one texture column per vertex).

## Machine, silence and storage
- All automated runs are silent: always `--audio-driver Dummy`. Never play sound through the owner's speakers.
- Never open a window on the owner's desktop. Pictures render on a virtual display (the `test-and-bench` skill). Never
  run the owner-only benches (`run_gpu_bench.sh`, `run_m2_bench.sh`, `run_m4a_bench.sh`) except as an agent check
  (`--headless --quick`, or `--quick` on a virtual display), and never overwrite the owner's bench results.
- The owner opens `~/Projects/rimeblood` in Godot: don't work in it directly. Work in a git worktree under
  `~/Projects/rimeblood-wt/`.
- Never put project files, worktrees, builds or scratch under `/tmp`, and nothing below goes in the repo.
- Throwaway files go in `~/.cache/rimeblood-agents/scratch/` (a cache: it may be wiped).
- Files that must survive go in `~/.local/share/rimeblood-agents/`: downloaded source archives in `downloads/` (the art
  build's only copy), the UI pass's originals and shots in `ui-overhaul/`, and the owner's
  AI images and models, never modified, in `ai-originals/`.
- No `sudo` installs. Spending: none approved.

## Git and licensing
- Private repo github.com/tim-carey-code/rimeblood. Commit with the repo's configured GitHub noreply identity
  (`git config user.email`); never commit secrets or personal data. Work on a branch; the owner merges to `main`.
- Mixamo clips are never committed, raw or retargeted (2026-12-09: the repository is to go public): the pipeline splits
  them into the git-ignored `assets/local/mixamo/`, the game adds them or CC0 stand-ins of the same length
  (`MixamoClips`, `assets/art/mixamo.json`), and `tools/setup_mixamo.sh` builds a builder's own. Never commit
  `assets/local/`.
- Assets: CC0 only until the owner approves otherwise, fetched over plain HTTP from the author's official page (no
  sign-ups, no purchases, no paid services). Every third-party file needs a row in `assets/CREDITS.md` (name, author,
  URL, licence, date) in the same commit, with its licence file beside it.
- AI art is allowed for any game asset (owner, 2026-11-30). Every AI-made file needs a row in `assets/AI_ASSETS.md`
  (it feeds the Steam AI disclosure) and a CREDITS row marked "AI-generated". Use no paid or sign-up AI tool without
  the owner's approval.

## Gotchas (Godot 4.7.2)
- Scripts run with `-s` cannot name autoloads (`Tuning`) or classes that use them at compile time; load those at run
  time (see `tools/bake_vat.gd`).
- New `class_name` scripts are unknown to `-s` tools until an `--import` has refreshed the class cache.
- The navigation map's first iteration can come before the arena's region joins it: wait for
  `Arena.navigation_ready()` before spawning or querying paths.
- Baked navmesh polygons sit about 0.5 m above the floor; snap spawn points to the ground (`Crowd._ground`).
- `Performance.TIME_PROCESS`, `TIME_PHYSICS_PROCESS` and `TIME_NAVIGATION_PROCESS` are the maximum over the last
  second, not per-frame values. The bench uses its own clocks.
- `MeshInstance3D.bake_mesh_from_current_skeleton_pose` fails headless (the dummy renderer registers no skins); corpses
  are skinned on the CPU (`Corpses.bake_pose`).
- A MultiMesh's unwritten instances hold garbage transforms that blow up its bounding box (it then fails to draw): size
  it to exactly the instances written, or set a custom AABB.
- Hit-stop works through `Engine.time_scale`; its once-a-second limit counts wall-clock time, because frame deltas
  summed under `--fixed-fps` (tests) went wrong while time was slowed.

## Skills (load when the task needs them)
- `.claude/skills/test-and-bench/SKILL.md`: the test rules and every test scene, the benches, captures on a virtual
  display, the `tools/play.sh` practice starts.
- `.claude/skills/art-and-audio/SKILL.md`: the Blender pipeline, the hero's sockets, gear and tints, icons, the AI asset
  switches, the sound bank and drop sounds.
- `.claude/skills/world-and-bosses/SKILL.md`: zones, edges and cellars, the Barrows, the Whiteout, bosses, towns and
  NPCs, items, loot and the Hearth-Pot.
- `.claude/skills/input-and-ui/SKILL.md`: the input layout and bindings, testing pad input, the menu frame and its
  screens.
- How a monster, boss or zone goes from idea to done: `docs/studio/PIPELINE.md`.
- Studio roles, approvals and review gates: `docs/studio/STUDIO.md` (roles in `docs/studio/roles/`; procedures in the `review-gate`, `results-doc` and `playtest-triage` skills).
