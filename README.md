# Rimeblood (working title)

A 3D action RPG in Godot 4.7.2. Nine winters ago the towns of the Skarn cut their fires out of the sun's heart. Now the dying sun drinks the warmth of everyone near it, and the drained come back for yours. The story: [STORY_SPINE.md](docs/story/STORY_SPINE.md).

**Status (2026-12-01):** milestones M0 to M4 are done and on `main`. M4, the first playable from Saltwick to Skarrow,
was signed off by the owner after the 1080p RTX 2070 bench passed. Next on the roadmap: the M4e dressing slices and the
Rimeblood art kit, then M5, the endgame ([docs/GAME_PLAN.md](docs/GAME_PLAN.md)).

## Milestones
Each milestone has a results doc: what was built, the checks run, and what was left to the owner.

| Milestone | What it delivered | Results |
|---|---|---|
| M0, the engine spike | crowds, navmesh and the night look on the owner's RTX 2070 | [M0_RESULTS.md](docs/M0_RESULTS.md) |
| M1a, combat feel | a grey-box road from level 1 to 4, the Leechwright's first skills, Thralls, potions, death and saves | [M1A_RESULTS.md](docs/M1A_RESULTS.md) |
| M1b, the loot loop | drops, the inventory and paper doll, Brannoc, the stash, the Hearth-Pot, the first Forging, recorded sounds | [M1B_RESULTS.md](docs/M1B_RESULTS.md), [SOUNDS.md](docs/SOUNDS.md) |
| M2, the look test | Saltwick's fire square at night: fog, snow, firelight, blood on snow, 20 Leeched, the Whiteout look | [M2_RESULTS.md](docs/M2_RESULTS.md) |
| M3, the art route | the headless Blender pipeline, the masked Leechwright on a CC0 rig, the Sledge-Hound's first clips | [M3_RESULTS.md](docs/M3_RESULTS.md) |
| M4a, the road out | Saltwick Hold, Drift Road and Blackpine Wood joined by edges, waypoints, the map, cellars, events | [M4A_RESULTS.md](docs/M4A_RESULTS.md) |
| M4b, the kit and the Mill | the rest of the first playable's skills, the minion rules, Frostgate Mill (the second town) and the full Sledge-Hound fight | [M4B_RESULTS.md](docs/M4B_RESULTS.md) |
| M4c, the Barrows and Skarrow | the generated Thaw Barrows, Skarrow, corpse denial | [M4C_RESULTS.md](docs/M4C_RESULTS.md) |
| M4d, Frozen loot and the Whiteout | Frozen drops, Tinder and the thaw, Blackpine's Whiteout clock | [M4D_RESULTS.md](docs/M4D_RESULTS.md) |
| M4e, Region 1 comes alive | the multi-path layout engine and save v6, Drift Road, Blackpine, the Mill climb and Saltwick laid out again, four cellars and caches, the whole-run bot | [M4E_RESULTS.md](docs/M4E_RESULTS.md) |

Also: the UI overhaul (spec in
[docs/planning/UI_OVERHAUL_SPEC.md](docs/planning/UI_OVERHAUL_SPEC.md), follow-up in [docs/INVENTORY_UX.md](docs/INVENTORY_UX.md)) and the world frame-time pass
([docs/PERF_RESULTS.md](docs/PERF_RESULTS.md)).

**What to run as a player:** [docs/PLAYTEST.md](docs/PLAYTEST.md), newest milestone first. Open the project in Godot
4.7.2 and press F5: every baked scene is committed, so a fresh checkout needs no build step.

## Planning
- **The plan: [docs/GAME_PLAN.md](docs/GAME_PLAN.md)** (its review: [docs/planning/REVIEW_GAME_PLAN.md](docs/planning/REVIEW_GAME_PLAN.md))
- What the owner asked for and decided: [docs/planning/OWNER_BRIEF.md](docs/planning/OWNER_BRIEF.md)
- Art direction: [docs/planning/ART_DIRECTION.md](docs/planning/ART_DIRECTION.md)
- Research: [ARPG systems](docs/planning/research/ARPG_SYSTEMS_BRIEF.md), [3D engine, art and scope](docs/planning/research/RIMEBLOOD_3D_BRIEF.md)
- The pitches (Rimeblood's world was chosen, with the Leechwright from The Red Tithe): [docs/planning/pitches/PITCHES.md](docs/planning/pitches/PITCHES.md)

## How work is done
- **Agents start at [AGENTS.md](AGENTS.md)**, the core rules (Claude Code reads it through `CLAUDE.md`). Detail that
  only some tasks need lives in four skills under `.claude/skills/`: `test-and-bench`, `art-and-audio`,
  `world-and-bosses` and `input-and-ui`.
- **Branches and pull requests.** Work happens on a branch and comes in as a pull request. The owner reviews and merges
  to `main` (merge commits). The old per-milestone branches (`m1a/combat-feel` to `m4a/world`) are history: their work
  is on `main`.
- **Worktrees.** The owner's checkout is `~/Projects/rimeblood`; agents work in git worktrees under
  `~/Projects/rimeblood-wt/`. Scratch goes in `~/.cache/rimeblood-agents/scratch/`, and files that must survive (the art
  build's source archives, the UI pass's originals) in `~/.local/share/rimeblood-agents/`.
- **Checks before a pull request:** `tools/run_tests.sh` (headless, silent) and `python3 tools/check_docs.py`.

## Licence
The source code is under the [PolyForm Noncommercial License 1.0.0](LICENSE): read it, build it, change it and share it
for any noncommercial purpose. The art, audio and story are all rights reserved, and the Mixamo animations are not in
the repository: see [ASSETS.md](ASSETS.md).

All names are working names. Everything in the game must be original: no names, text, item lists or art from other games.
