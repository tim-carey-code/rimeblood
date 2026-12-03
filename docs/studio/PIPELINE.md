# The content pipeline

How a piece of content goes from an idea to done: one checklist per kind. Owner: the Producer, with the Technical
Artist (the art steps) and the World & Level Designer (the zone steps). Written under decision D7 of the content
roadmap (`docs/planning/CONTENT_ROADMAP.md` §9 and §10: PIPELINE.md before C0). Its §2 sign-off list,
including the two new rows (a feel playtest at each act's grey box, source images before Meshy), is the owner's
(2026-12-02: "yes to both"; recorded in `docs/planning/OWNER_BRIEF.md`).

It writes down what the repo already does (M3's art route, M4a-M4e's zones, the two bosses, the Meshy props) and adds
only the owner's sign-offs. Where a step is still unknown, it says so and names who settles it (§7). C0, the creature
spike, is the first run of the monster checklist and will correct it.

**How to use it.** A milestone brief lists the content it builds; each item copies its checklist into the PR (or the
brief) and ticks each step with its evidence: a commit, a test, a capture, or the owner's words with a date. A step that
is skipped says why. Detail lives where it already lives: the rules in `AGENTS.md`, the gates in
[STUDIO.md](STUDIO.md), the commands in the skills (`art-and-audio`, `world-and-bosses`, `test-and-bench`).

---

## 1. Two kinds of done

Content is built twice, an act apart (decision D5: grey box first, art and sound one act behind).

| | Grey-box done (in its act's C milestone) | Final done (in the A milestone after it) |
|---|---|---|
| Looks | Placeholder: a CC0 model with the family's tint (`EnemyDef.tint`), the existing kit and props | The real model, clips, props, icons and effects |
| Plays | **Fully:** real numbers, moves, tells, layout, density, loot, quests and placeholder text | Unchanged unless a playtest asks |
| Sounds | Existing slots reused, or silent | Its own sound slots filled; voice lines recorded |
| Tests | Every test in its checklist passes | The same, plus the art tests (`test_art`, the pipeline test) |
| The owner | Has played it and signed off its feel | Has seen the art and every clip by eye, and signed it off |

Nothing waits on art to be played, and no art is made for something the owner has not played.

---

## 2. The owner's sign-offs

These are the only steps that wait on Tim. Everything else agents decide (STUDIO.md, "Approval rules"). Each one is
asked once, with a recommendation, and recorded in `docs/planning/OWNER_BRIEF.md`.

| Sign-off | When | What Tim sees |
|---|---|---|
| **A new zone or region's shape** | Before the layout is built | The drawn layout (`docs/m4e/*.svg` style) and the zone's one-paragraph brief |
| **A boss's move list** | **Before any clip is made** (D6) | Its rule, 6+ moves with tells and damage against the §7 ladder, phases, the arena sketch |
| **Concept and source images** | Before anything goes into Meshy | The ChatGPT source image(s) or concept sheet, from the Art Director |
| **Meshy credits beyond the plan** | Before they are spent | The count and why (owner, 2026-12-02). Meshy runs on Tim's plan |
| **Feel, at grey box** | End of the act's C milestone | A playtest (`docs/PLAYTEST.md` steps and a `tools/play.sh` start) |
| **Every clip, by eye** | Before it ships | Review frames or a viewer scene, one per clip (GAME_PLAN §7) |
| **Every model, icon set and prop batch** | Before it ships | Captures at the game camera, at night, beside the hero |
| **Every shown name and the lore words** | Before the final text | Drafts in `strings/` marked as placeholders; Tim writes the final words |
| **Voice lines** | Per act (D8) | The act's lines; who voices whom is Tim's call |
| **Numbers outside `Tuning`** | Before merge | Changes to the plan's formulas, drop rates, boss numbers |

Tim also does a few things by hand that agents cannot: running Meshy on his plan, downloading Mixamo clips with his
Adobe ID (read in place from `~/Downloads/mixamo/<name>`, never committed raw), and recording voices.

---

## 3. A monster family

Lead: Game Director (the brief), then Gameplay Engineer (grey box), then Technical Artist (art). Reviews: Systems, Art,
Performance, QA. Kept variants and champion-style variants take only the starred steps.

**Idea and brief**
- [ ] One paragraph: role in a pack, how it pressures the hero, how to beat it, its act and band (from the story bible
      and the content roadmap §5). Its row in GAME_PLAN §7's family table (life, hit, interval, speed, XP, rig and
      clips). Number changes outside `Tuning` go to Tim.
- [ ] Shown name drafted in `strings/` (Narrative Lead; placeholder until Tim's word).

**Grey box (its act's C milestone)**
- [ ]* `data/enemies/<id>.tres` (`EnemyDef`): numbers, tell, range, a CC0 placeholder model and a tint. New behaviour
      goes in code read from data; no per-node `_process` (the Crowd ticks it).
- [ ]* Placed in zones through `data/world/zones.json` (families, density).
- [ ]* A family test in the pattern of `test_barrow_kin`: data against §7, the behaviour, and it fights in the Crowd's
      loop. Existing tests still pass (`test_world`, the road bot).
- [ ]* Engine check: `tools/bench/run_m4a_bench.sh --headless --quick` and `test_perf`.

**Source and model (the route C0 measured on Tim's Hollowed, `docs/C0_RESULTS.md`)**
- [ ] Art Director: the look brief and the ChatGPT prompt (`docs/planning/ART_DIRECTION.md`); Tim makes or approves the
      source image. **Sign-off.**
- [ ] Tim runs Meshy on his plan: image-to-3D, then Meshy's auto-rig, then the family's clips from Meshy's animation
      library (idle, a walk or run, an attack, a death, and its own), exported as one rigged .glb. A humanoid gets
      Meshy's Mixamo-named skeleton, so the rig and clips need no retarget. **Credits beyond the plan: sign-off first.**
      A creature Meshy cannot rig (four legs, wings) goes the M3 hound's way instead: a bone map onto a Quaternius
      animal and its clips (`tools/art/bonemaps/`, `build_hound.py`).
- [ ] The original goes to `~/.local/share/rimeblood-agents/ai-originals/` unchanged, and a copy to
      `~/.local/share/rimeblood-agents/downloads/meshy/`, where the pipeline reads it by sha256.
- [ ] A row in `tools/art/creatures.json` (`build_creature.py`): the source and its sha256, the triangle budget
      (**6,000 for a trash monster**, about 15,000 for a boss; C0's bench), the texture size (1024), objects to drop, and
      the clips: each game name (`idle`, `walk`, `run`, `attack`, `death`, plus the family's own) from a Meshy clip, with
      a trim window for one blow out of a long flurry (and for a death, to its fall: the game cuts a death at 1.6 s
      unless the EnemyDef sets `full_death_anim`, and bakes the corpse from that pose) and `in_place` for a clip that
      walks off. Sockets, if the family
      holds something, are added in the script (`artlib.add_socket`). A clip Meshy lacks (a hit react) comes from
      Mixamo (Tim downloads) through the rest-aware retarget, or the game's code-driven flinch.
- [ ] Review frames: `tools/art/render_creature.py` (every clip at a few times; Workbench, seconds).
- [ ] `tools/art/build.sh`, then `tools/art/test_pipeline.sh`; output in `assets/art/<id>/`, listed in the manifest.
      Nothing in the game or tests needs Blender.
- [ ] Rows in `assets/AI_ASSETS.md` and `assets/CREDITS.md` ("AI-generated"), with the prompt and the clean-up steps.

**Into the game**
- [ ] The `EnemyDef` points at the real model, clips and impact times (the tell must still match the blow).
- [ ] The far tier: set `vat_path` to `res://assets/vat/<model>.vat`, run `tools/bake_vat.gd` (writes that small
      descriptor: model, clips, the model's sha256), then `--import`: the `vat_import` plugin bakes it into
      `.godot/imported/`. Nothing baked is committed (C0). Godot's vertex count must stay under 16,384 (one texture
      column per vertex): about 12,000 triangles for a Meshy body; `test_creature` checks the descriptors.
- [ ]* Captures at the game camera on the virtual display: idle, walk, attack, death, the far tier, at night.
- [ ] Tim sees the model and every clip by eye. **Sign-off.**
- [ ] Sound slots in `systems/sound_bank.gd` and `docs/SOUNDS.md` (in step); combat slots 3 dB under the Rare drop.
- [ ] Gates: Art, Pipeline, Performance, QA. Record hours and credits in §8.

---

## 4. A boss

Lead: Game Director (the moves), then World & Level Designer (the arena) and Gameplay Engineer (the code); Technical
Artist for the model and clips. Reviews: the content milestone's set (Design, World, Numbers,
Narrative, Art, Performance, QA). A boss is a monster family plus everything below.

**Design**
- [ ] Its own rule (Skarrow's corpses, the hound's harness: content roadmap §4), 6+ moves, phases, each move's tell and
      damage against GAME_PLAN §7's damage ladder and telegraph rules, the time-to-kill target per path.
- [ ] The clip list, and for each clip its source: library, Mixamo, Meshy, hand-keyed, or a code-driven fallback (the
      §7 "Boss animation budget" table).
- [ ] **Tim signs off the move list before any clip is made** (D6).
- [ ] Signature drops (treasure class) and its numbers in `data/bosses/<id>.json`; boss numbers go to Tim.

**Grey box**
- [ ] The arena (World & Level Designer): a layout like `gnawing_hall_layout.gd`, fight room for every move, the
      rule's props (fire bowls, cover), no solids on the navmesh, a waypoint or way back.
- [ ] The fight script in `scripts/enemies/`, sharing `BossLeash` (`scripts/enemies/boss_leash.gd`): no reset when
      kited, leash only past 60 m and 8 s, full reset only on the hero's death. Placeholder body (a scaled CC0 or UBC
      model), real tells, decals and sound slots, code-driven fallbacks where clips are missing.
- [ ] A **fight test** (the pattern of `test_skarrow_fight`: the reference bot wins, every move used, damage in its
      band, tells at their minimum) and a **faint test** (`test_skarrow_faint`: the hero dies in every move, the boss
      resets clean, the save is valid). Add the boss to `test_boss_leash`. List each new test in the `test-and-bench`
      skill.
- [ ] A practice start in `tools/play.sh` and a test that covers it headless; captures of each tell.
- [ ] Tim plays it. **Sign-off of the feel.**

**Art (one act behind)**
- [ ] The monster family's source, model and clip steps (§3), at the boss's scale, with its sockets (hands, mouth, a
      prop) and any scaled-bone tells (Skarrow's belly).
- [ ] A clip viewer or review frames (`render_skarrow.py` pattern). **Tim sees every clip by eye.**
- [ ] The boss's sound slots and its voice lines if it speaks (§6).
- [ ] Gates: the content milestone's set (STUDIO.md). The fight and faint tests still pass on the real clips.

---

## 5. A zone

Lead: World & Level Designer. Reviews: Performance (bench), QA; Art Director for dressing. The checklist is for an outdoor
zone; the notes after it cover the other kinds.

**Idea and shape**
- [ ] A one-paragraph brief: where it sits in the act, its level band, its families and elites, its landmark, its
      quests, cellars and events, the ground it needs.
- [ ] A drawn layout (`tools/world/layout_map.gd`, as `docs/m4e/*.svg`). **Tim signs off the shape** of a new zone or a
      moved town or waypoint.

**Grey box**
- [ ] `scripts/world/zones/<id>_layout.gd` on the M4e engine (`paths`, `merge_paths()`, islands, `drops`, placed
      `elites`, trash stations) and its row in `data/world/zones.json` (levels, edges, families, density, events).
      Shown names in `strings/world_en.json`.
- [ ] `tools/build_zones.gd` (import first); commit the rebuilt `scenes/zones/` and `scenes/main/world.tscn`. An
      unchanged layout rebuilds byte-identical. Layouts are never mutated at run time.
- [ ] Dressing from the existing kit and props only (`zone_dressing.gd`, `ai_props`); every solid gets a collider and a
      navmesh cut.
- [ ] Tests: `test_world` (every place, edge and spawn reachable, §7 density and levels), `test_solids`,
      `test_corners`, `test_edge` extended (or a new test) for each new edge, `test_navmesh`; the road bot reaches it (extend its route).
      An existing zone whose layout changes also runs `test_saves_v6` (explored map and portals land right).
- [ ] Engine: `tools/bench/run_m4a_bench.sh --headless --quick`; the owner's bench only when the milestone asks.
- [ ] Captures of each place and edge; a `tools/play.sh` start if it helps the playtest. Tim plays it. **Sign-off.**

**Art (one act behind)**
- [ ] The act's kit: Art Director's prop list and prompts; Tim makes the source images and runs Meshy (credits beyond
      the plan go to Tim first); `build_ai_props.py` cleans each to budget (props 5,000 triangles, landmarks 15,000);
      AI_ASSETS and CREDITS rows. **Tim signs off the batch** (captures in place, as `capture_town.tscn`).
- [ ] A ground variant for the snow shader if the land needs one (bog, ash, ice: content roadmap §5).
- [ ] Ambient sound slots. Gates: World, Art, Performance, QA.

**Other kinds of place**
- *A generated dungeon:* a room set for the Barrows generator (a parameter from C1), still a pure function of its
  seed; `test_barrows`-style checks over 40+ seeds.
- *A cellar:* a door on its road's layout, in and out in `test_world`, a reward at its end.
- *A town:* at peace (`Player.in_town`; `test_town_peace`), its services placed, NPCs from §6.
- *A boss arena:* §4.

---

## 6. The smaller kinds

Each one is data on code that already exists; they ride with their act. Each still ends with its tests and Tim's
sign-off where §2 asks.

- **A named unique monster** (2-3 per act): a fixed name, spot and signature drop; 2-4 affixes per GAME_PLAN §7;
  placed in a layout's `elites`; the drop's treasure class keeps the roll pure (`test_loot_stats` passes).
- **A unique or set item:** a row in `data/items/items.json`, its name and text in `strings/items_en.json`, any effect
  hook in code with a test in `test_items`; Frozen ones sit on the bible's timeline and the Narrative Lead names them.
  At art time: an icon (pipeline, AI or the code fallback) and, for a worn piece, a gear model on its socket.
- **An event:** on the event templates once they exist (C1); until then `scripts/world/zone_events.gd`; a test in
  `test_town_events` style.
- **A quest, an NPC and their talk:** as `docs/planning/QUESTS_PLAN.md` says, on the talk panel and quest book M4f
  builds. Placeholder lines ship marked; Tim writes the final words. This section is filled in when M4f lands.
- **A voice line:** recorded per act after its words are final (D8); a slot per line, a CREDITS row if someone other
  than Tim records it.

---

## 7. Open questions (settled by C0)

| Question | Options | Settles it |
|---|---|---|
| What a family really costs in Tim's review time | | C0's credits are known (about 55-65 a family, §8); Tim's review time is filled in by the first new family |

C0 settled the other three (`docs/C0_RESULTS.md`, 2026-12-02): the far-tier files are **baked at import** by the
`vat_import` plugin (nothing committed; the owner sees it in C0's PR); a Meshy humanoid keeps **Meshy's own rig and
clips**; a trash monster's budget is **6,000 triangles and a 1024 px base colour** (a big or elite family up to 12,000, a
boss about 15,000; anything in the far tier stays under its 16,384-vertex ceiling). The checklists above carry the answers.

---

## 8. What each piece cost

Filled in as content is made, so the roadmap's sizes become measured ones.

| Content | Milestone | Agent hours | Meshy credits | Tim's hours | Triangles | VAT size | Notes |
|---|---|---|---|---|---|---|---|
| The Hollowed, Meshy body (`hollow_meshy`, a test monster) | C0 | about 1 (the pipeline, plugin and bench included; a second Meshy humanoid well under 1) | about 55-65 (35 to generate, 20-30 for Tim's custom animations; none in C0) | a playtest (the death bug, fixed) | 5,999 | 3.7 MB at import, not in git | Meshy rig and clips used as they are; 8 clips |
