# C0 results: the creature spike

Date: 2026-12-02. Branch `claude/project-thread-norc4k`. Godot 4.7.2-stable, Blender 5.3. The first run of the monster
checklist in [PIPELINE.md](studio/PIPELINE.md) §3, on Tim's existing rigged Meshy model
(`~/.local/share/rimeblood-agents/ai-originals/3d/hollow_rigged.glb`, copied, never moved). It is a **cost test**: the
creature may not fit the new story, so it stays behind a flag. The content roadmap's "one boss blockout" part of C0 was
not done here (it needs a boss move list first, D6).

## The answer in one paragraph

A Meshy humanoid goes into the game with **Meshy's own rig and clips**, no retarget: one JSON row and one Blender run
(about 2 s) turn the 22,484-triangle export into a 6,000-triangle game creature with eight named clips. At 6,000 triangles
it costs the same on the RTX 2070 as the KayKit minion it would replace, and half its animation CPU. The far tier's
vertex animation is now **baked at import** by a small Godot editor plugin, so nothing baked is in git (the two committed
VAT files, 3.4 MB, leave). The budget for a trash monster is **6,000 triangles and a 1024 px base colour**.

## Cost

| | |
|---|---|
| Agent time | About 1 hour of wall time, the pipeline script, the import plugin, the test and the bench included. A second Meshy humanoid now costs a JSON row, a `tools/art/build.sh`, an EnemyDef and a `bake_vat.gd` run: well under an hour of agent time |
| Meshy credits | **About 55-65 a family** (Tim, 2026-12-02): 35 to generate the model, about 20-30 for the custom animations he made. None spent in C0 itself (the model already existed) |
| Tim's time | Still to come: the by-eye sign-off (PLAYTEST.md, "C0", about 5 minutes) |
| Repo | +2.6 MB glb (base colour embedded) and its 1.3 MB extracted texture; -3.4 MB of VAT files (no longer committed) |

## Steps, as run

1. **Copy the original.** `hollow_rigged.glb` (sha256 `13fb04de...4dbe7`) and its source image `hollowed.png` copied to
   `~/.local/share/rimeblood-agents/downloads/meshy/` (and `SHA256SUMS.txt`); the originals were not touched.
2. **Look at it** (Blender, headless). One skinned mesh, 22,484 triangles, a 2048 px PBR set (base colour, normal,
   metal-rough), a stray `Icosphere`, and **a 28-bone Mixamo-named skeleton** (`mixamorig:Hips` ... plus Meshy's
   `headfront`), facing -Y like our models. Nine clips: `zombie_idle`, `Walking` and `Running` (in place),
   `zombie_slow_walk` (walks off 2.4 m: root motion), `ZOMBIE_CLAW_ATTACK` (a 4 s flurry), `Charged_Upward_Slash`,
   `Dead`, `zombie_crouching_eating_a_corpse`, `Regular_Jump`. No hit-react clip (the game's flinch is code-driven).
3. **Clean it**: `tools/art/build_creature.py` with its row in `tools/art/creatures.json` (part of `tools/art/build.sh`;
   `tools/art/test_pipeline.sh` checks it). Drop the Icosphere, merge seam vertices, decimate to 6,000 triangles (the
   collapse keeps the skin weights), one material slot with the base colour downsized to 1024 px, clips renamed `idle`,
   `walk`, `run`, `shamble`, `attack`, `slash`, `death`, `feast` (`Regular_Jump` dropped), the claw trimmed to one
   swipe (frames 14-50, 1.2 s, the blow 0.5 s in), the death trimmed to its fall (frames 30-89, 2.0 s), the slow walk
   kept in place. It writes each cycle's ground speed
   (run 2.64 m/s at scale 1) for `walk_anim_speed`. Review frames: `tools/art/render_creature.py`
   ([the sheet](c0/hollow_meshy_clips.png): rows idle, walk, run, shamble, attack, slash, death, feast).
4. **Into the game**: `data/enemies/hollowed_meshy.tres`, the Hollowed's numbers, name and tint on the Meshy body
   (`model_scale` 1.05, 1.74 m like the minion; walks on `run` at 1.27x for 3.5 m/s). **The flag:** `swap=hollowed:hollowed_meshy`
   makes every Hollowed spawn in the Meshy body (`GameData.enemy_def`), for any start: `tools/play.sh creature` is the
   M1 strip with it, `tools/play.sh road -- swap=hollowed:hollowed_meshy` the road. Nothing else changes.
5. **The far tier**: `tools/bake_vat.gd` writes `assets/vat/hollow_meshy.vat`; `--import` bakes it (113 ms).
6. **Test**: `tools/tests/test_creature.tscn` (below). Captures: [the strip](c0/strip_champions.png) (blue champions)
   and [Drift Road at night](c0/drift_road_night.png) (the tell glow on the swipe).

Gotchas found: Godot renames `mixamorig:Hips` to `mixamorig_Hips`; Blender 5's actions keep F-curves in slot channel bags
(`build_creature.fcurves`); the full-detail model is 17,494 vertices once Godot splits the seams, **over the far tier's
16,384-column texture limit**, so decimation is not optional for a monster. Two engine oddities: the very first `--import` of the new worktree
segfaulted once in the filesystem scan and ran clean on the retry (a fresh clone imported clean first time, so it is not
the plugin); and the strip loading its Hollowed at run time instead of `preload` made `test_perf` abort at exit with heap
corruption, so the strip keeps its preload and swaps in `_ready` only when the flag is given.

## The three open questions (PIPELINE.md §7), settled

### Where the far-tier animation files live: baked at import, nothing in git
`addons/vat_import/` is an `EditorImportPlugin` (enabled in `project.godot`). A family's `vat_path` now names a small
committed JSON descriptor, `assets/vat/<model>.vat` (model, clips, fps, the model's sha256), written by
`tools/bake_vat.gd`. On every `--import` (the editor, `tools/play.sh`, `tools/run_tests.sh`) the plugin runs after the
scenes, poses the model and bakes the `VatData` into `.godot/imported/`; `load(vat_path)` returns it, so the Crowd did not
change. Checked: a fresh clone imports once and bakes all three (about 0.4 s in all), byte-identical to the worktree's
bake; `test_creature` fails if a descriptor is stale (Godot only reimports a `.vat` when it changes, so the descriptor
carries the model's hash). Git LFS was not needed.

Found on the way: Barrow-Kin and Rimelice share the minion's bake but walk on `Walking_B` and `Walking_D_Skeletons`,
which the old one-def-per-file bake never held, so in the far tier they played a missing clip (row 0 for one frame). The
descriptor now holds every walk and attack clip of the families that share a model, so they animate. The minion's bake
grew from 3.2 MB to 9.1 MB of import cache (188 frames instead of about 65); it is no longer in git.

### How a Meshy creature gets its rig and clips: Meshy's own
Meshy's auto-rig gives a humanoid a Mixamo-named skeleton and its library's clips play on it directly; nothing had to be
retargeted, re-skinned or bone-mapped. What a family still needs from us: trimming (Meshy's attacks are long flurries; the
game wants one blow with a readable 0.5 s lead), in-place for root-motion clips, and a speed for the walk. A clip Meshy
lacks can come from Mixamo through the existing rest-aware retarget (the same bone names). Untested and left to the first
non-humanoid family: four legs or wings, which Meshy does not rig; for those the M3 hound route (a Quaternius animal and
a bone map) stands.

### The triangle budget: 6,000 for a trash monster
The RTX 2070 on a virtual display (`gpu_bench.tscn`, the M0 arena with fog, snow and the fire light at 1080p; each
family in turn at each count and preset, twice). GPU ms per frame, the mean of the two runs (`gpu frame` includes the
skinning pass):

| Body | Triangles | 150 (b) | 150 (c) | 250 (b) | 250 (c) | Draw calls at 250 (b) |
|---|---|---|---|---|---|---|
| KayKit minion (today's Hollowed) | 5,368 | 9.4 | 12.1 | 9.8 | 10.0 | 1,960 |
| Meshy Hollowed, 3,000 | 2,999 | 13.7 | 10.9 | 10.6 | 9.2 | 1,275 |
| **Meshy Hollowed, 6,000 (the build)** | 5,999 | 12.8 | 12.3 | 10.2 | 9.1 | 1,100 |
| Meshy Hollowed, 12,000 | 11,999 | 15.7 | 12.5 | 12.2 | 12.4 | 1,073 |
| Meshy Hollowed, full (no decimation) | 22,462 | 12.5 | 11.0 | 14.0 | 16.6 | 1,275 |

On Xvfb the GPU idles between frames (each frame pays about 17 ms to copy out to the virtual display), so it sits at
about 1 GHz (P5) and single cells wander by 3 ms between the two runs. Read the trend, not the cells: at 250 enemies
3,000 and 6,000 cost the same as the minion, 12,000 adds about 2 ms and the full model about 4-7 ms (and its far tier
cannot bake honestly: 17,494 vertices). The Meshy body draws with one material where the minion uses two, so it makes
about 45% fewer draw calls. Tim's own `run_gpu_bench.sh` would give the real-clock numbers; it was not run.

CPU, headless (`bench.tscn`, 150 enemies, dense, preset b, two runs each): animation 0.53 ms against the minion's
1.25 ms (28 bones against 41), frame 2.6 ms against 3.9 ms. (Fewer were alive at once, 95 against 120, as the Meshy
death clip runs its full 1.6 s cap; per enemy animation still costs about half.)

**Budgets:** a trash monster 6,000 triangles; a big or elite family up to 12,000; a boss about 15,000 (one on screen; it
never uses the far tier). The far tier needs Godot's vertex count under 16,384 (about 12,000 triangles for a Meshy
body; `test_creature` checks it). Textures: one 1024 px base colour; the normal and metal-rough maps add nothing at the
game camera at night and are dropped.

## Tests

- `test_creature` (new, 21 checks): the model as imported (budget, vertices under the far tier's limit, Mixamo rig,
  every clip moves, the trimmed swipe, the in-place shamble), the EnemyDef, every descriptor current and every family's
  far tier imported with its clips, nothing baked committed, the swap flag, and four Meshy Hollowed fighting on the strip
  in the Crowd's loop (strikes at the Hollowed's 5% of R(3), death clips and corpses, the far tier past 12 m).
- `tools/art/test_pipeline.sh`: the rebuild matches, with the creature's triangles, bones, clips and walk speeds.
- The full run (`tools/run_tests.sh`): 2,219 checks, 0 of 51 steps failed. `test_perf` and `test_road_bot` pass on `main`
  and here; the first full run here failed both, from the strip-preload crash above (the road bot only after it).

## For Tim

- **See it**: `tools/play.sh creature` (PLAYTEST.md, "C0"). The by-eye sign-off is yours before any Meshy monster ships.
- **Credits**: how many did the image, the rig and the nine animations take? That number is the per-family credit cost
  the roadmap needs.
- **Your call when the new families come**: Meshy's `run` as the Hollowed's walk (fast and frantic) or its slower
  `walk` or `shamble`.
  **Decided (owner, 2026-12-02):** the Leeched shamble like Diablo II's zombies: 1.6 m/s, sight 9 m, 0.5-1.5 s to react
  once woken, a 3 m/s lurch instead of the 8 m/s lunge (`tools/tests/test_leeched.tscn`). The Meshy body walks on
  `shamble` (3.07x, feet matched). **The Meshy body is the Leeched's default** (owner's call, same day):
  `data/enemies/hollowed.tres` wears it, `hollowed_meshy` stays as the identical `swap=` family. The night look's eyes,
  a texture cell on the KayKit minion, are a baked mask on it (`tools/bake_eye_mask.gd`, `EnemyDef.eye_mask`).

## Owner playtest fix (2026-12-02)

Tim played `tools/play.sh creature`: **the dead stayed standing, hunched.** The game cuts a death clip at 1.6 s unless the
family sets `full_death_anim`, and Meshy's `Dead` staggers for over a second and only hits the ground at about 2.1 s; the
corpse is baked once per family from the pose at the cut, so every corpse stood. Fixed in data: the clip is trimmed to
the fall (frames 30-89, 2.0 s, the stagger's last half kept) and `hollowed_meshy.tres` sets `full_death_anim`, so the
corpse is baked lying ([the strip after the fix](c0/strip_corpses.png)). `test_creature` now checks the whole clip plays
and the baked corpse's top is under 0.8 m (0.42 m). Lesson for the checklist: a Meshy death clip needs a trim and
`full_death_anim`. Tim's Meshy cost for the family: 35 credits to generate and about 20-30 for the animations.


After the fix the full run was 2,218 checks with one step failed: `test_road_bot` ("Drift Road took 0.7 min"). It passed
alone and in a `perf playthrough portal road_bot` run twice each here (and on `main`); it has failed 2 of 8 runs on this
branch and only inside full runs. Its report restarts a zone's clock each time the bot re-enters it (`_enter` from
`_track`), so a bot that steps back over the Drift Road / Blackpine edge reads as a 0.7 min clear. Nothing in this PR
touches the road, its families or the bot; a follow-up should make the report keep the first entry.
