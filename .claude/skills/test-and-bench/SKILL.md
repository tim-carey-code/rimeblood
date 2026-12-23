---
name: test-and-bench
description: Rimeblood's headless tests (rules, every test scene), the CPU/GPU/M4a benches and spike probes, screenshots on a virtual display, and the tools/play.sh practice starts. Load before writing or running a test, a bench or a capture.
---

# Tests, benches and captures

The core rules (silent runs, no windows, the owner's save) are in `AGENTS.md`; this is the detail.

## Test rules
Tests extend `tools/tests/test_base.gd`, print `PASS`/`FAIL` lines and exit with the failure count.
They strip joypad events first (a controller on this PC would steer the test player), and the hero ignores every pad but
the tests' private one (`TEST_PAD`, 7; `Player.only_pad_device`): send test pad events on that device and write only
`user://test_*` files, which they delete. To press a button in a test use `Input.parse_input_event` with an
`InputEventAction` (`Input.action_press` does not reach `_unhandled_input`). A test that fails to parse never quits by itself: `run_tests.sh`
stops it as soon as Godot prints a parse or compile error, has a per-scene timeout (`TIMEOUT`, default 120 s; a test may raise its own with a `## timeout: N` line)
and each test has a watchdog.

- Test pad input with real joypad events on the private device (see `tools/tests/test_inventory.gd`), not one
  InputEventAction per action: a real button is one event.
- Under the dummy audio driver the game logs the drop sound it would play but does not play it (with `--fixed-fps` the
  dummy driver never frees a finished sound, which shows as a leak at exit).
- `tools/check_docs.py` fails if a `tools/tests/test_*.tscn` scene is missing from the list below: add a line for every
  new test.

## Test scenes
Each runs headless (`godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/<name>.tscn`):
- `tools/tests/test_movement.tscn`: input map (the Diablo IV layout, R3 lock, B cancels, no WASD), stick movement, click-and-hold movement, right-stick and mouse facing, click-to-move round a wall, the close view (V / L3: eases in, hero centred, menus own the button, the wheel)
- `tools/tests/test_click_move.tscn`: holding the left button to walk, with real mouse events in the world: a cursor held 1-5 m ahead walks on at full speed with no stops, the dead zone round the hero, letting go stops, a quick click walks to the point, a held walk crosses every open zone edge both ways with no step back
- `tools/tests/test_navmesh.tscn`: no navmesh islands on or inside obstacles, every polygon reachable, spawns reachable, clicks on obstacles stop on the near side
- `tools/tests/test_enemies.tscn`: enemies spawn on the navmesh, reach the player, the area burst removes them
- `tools/tests/test_crowd_modes.tscn`: every crowd preset switches at run time and does what it claims
- `tools/tests/test_bench.tscn`: the CPU bench prints its table; the GPU bench logic writes its summary
- `tools/tests/test_rules.tscn`: the plan's formulas and worked sums, skill points, belt and refill, death penalty, saving (round trip, backups, the v1 fixture)
- `tools/tests/test_combat.tscn`: each M1a mechanic on the strip (five abilities, dodge, lock, tells, collisions, potions, hit-stop, occluders, far-tier shadows)
- `tools/tests/test_playthrough.tscn`: a scripted hero goes from level 1 to 4 with every ability, kills the champions and the unique, dies, and its save round-trips
- `tools/tests/test_items.tscn`: every step of the drop roll, sockets and the Forging matcher, the Hearth-Pot, the grid, the filter presets, Brannoc, gear numbers, saves with items (and the v1 migration), the drop sounds differ
- `tools/tests/test_loot_stats.tscn`: the statistics test (large seeded samples against §6's weights; 4 standard errors, chi-square at p = 0.001)
- `tools/tests/test_inventory.tscn`: the grid on a gamepad by real joypad events (move, pick up, place, equip, socket, stash, sell, buy, stoke, drop, tabs) and with the mouse
- `tools/tests/test_sort.tscn`: the inventory's sort (InventoryGrid.arrange: grouped by kind and type, best rarity and larger first, packed tight, stacks merged, nothing lost over 300 random grids, a second sort moves nothing, refused untouched when it cannot fit) and its button: R3 (Back still folds the recipes), O, the Sort chips, the stash tab, never while holding, never the doll or the pot
- `tools/tests/test_loot_loop.tscn`: the M1b owner checks 1-7 on the strip with drops, the skill-slot screen, and a reload
- `tools/tests/test_feel.tscn`: the Leech Bolt feel pass (wisp per hit, pools under a long split hold, the F9 switch, each action's sound slot, a file overriding a slot, balance unmoved)
- `tools/tests/test_smoke.tscn`: the main scene as the game starts it, 900 frames through the real input actions
- `tools/tests/test_square.tscn` (M2): the look-test square as `tools/play.sh square` starts it: 20 Leeched, every one and the road's end reachable, no walking off the cliff, the dressing, 900 frames of play (walk, Leech Bolt, Open Vein, attack, dodge, F9, F10)
- `tools/tests/test_look.tscn` (M2): the night look and the §9 readability rules (eyes: the Leeched's baked mask lights both eyes and nothing else, the KayKit cell; rims, hero lights, the 6 m clearing, Whiteout outlines within 12 m, labels and beams above fog, blood fresh, steaming, gone at 30 s, the grade, the Whiteout and F9 switches)
- `tools/tests/test_open_vein.tscn` (M2): Open Vein's numbers, range, heal, cost, synergies and channel on the M1 strip
- `tools/tests/test_m2_bench.tscn` (M2): the M2 bench's logic headless (both legs walked and fought, the pass rule, its output file never the owner's)
- `tools/tests/test_world.tscn` (M4a): the zone data, every zone and cellar loaded, every place, edge and pack spawn reachable on the navmesh, §7 density, monster levels from the data and item level = monster level, the Rime-Caller's shard and shield, Iceskin and Heatless, the 4 cellars in and out, 900+ frames of play per zone
- `tools/tests/test_edge.tscn` (M4a): the Drift Road -> Blackpine Wood crossing loads in the background with no frame over 33 ms (headless proxy) and no fade, the road behind freed, the way back, the town gate, the fade when an edge is not ready, the closed pass
- `tools/tests/test_saves_world.tscn` (M4a): the stash tabs, stacks to 999, separate character and shared-stash files with backups, every save fixture (character v1, v2, v3; shared v1), quit and reload in each zone, the waypoint menu on the pad and the mouse, the map's explored ground (shown and saved), the stash screen
- `tools/tests/test_town_events.tscn` (M4a): Brannoc, Tova (healing, draughts, respec) and Old Hessa (gamble odds over a seeded sample, item level, prices); Keep the Cairn Lit and Free the Frozen
- `tools/tests/test_act1_loot.tscn` (C1): Act 1's other uniques, its two sets (roll, save, 2-piece and full bonuses) and the signature drops (seeded, level-gated, share over many rolls), then each unique and set effect on the strip and the Mitten by Saltwick's fire
- `tools/tests/test_event_templates.tscn` (C1): every event row names a template; the break template (inert targets, any damage counts, a wave body re-stakes a broken one, done and failed) and the hunt template (the quarry walks spot to spot, the map marker after its delay, killed or got away), on Drift Road with test rows swapped in
- `tools/tests/test_affixes.tscn` (C1): Kin-Called (3 summoned Leeched every 10 s while it fights, the cap, none in town or once dead) and Rime-Trail (cold patches while it moves slow the hero, then fade)
- `tools/tests/test_barks.tscn` (C1): the Leeched's bark lines exist; one bark on screen over the speaker for 2 s, 12 s per family, none in town, while a boss fights or beyond 16 m
- `tools/tests/test_road_bot.tscn` (M4a, about 1 minute): a new hero walks Saltwick -> Drift Road (both cellars, the cairn) -> Blackpine Wood's waypoint -> home, fighting; prints level and time per zone against §7 (a zone's clock runs from its first entry
  to its last exit; the bot steps back over the bridge once on purpose to check that)
- `tools/tests/act1_bot.tscn` (C1, about 110 minutes of game time for both journeys, 73.2 + 37.1 min on the 2026-12-22 probe; wall time varies with the CPU, the wrapper caps it at 5400 s; NOT `test_*` on purpose so the suite glob never picks it up — run it with `tools/act1_bot.sh`, which isolates the XDG homes and caps the run at 5400 s wall): a new hero walks ALL of Act 1 twice, the full clear (every spur, loop and cellar, the cairn, the Barrows' three floors and the Kept Thane, the Gnawing Hall and Skarrow, the Ice Mine and Mother Seamfast, the Mirewold edge) and, with a second hero, the main road only; the quests are done like a player (Tova's talks through the talk panel, the pot's stokes, the fire relit, the mill-head gate, which is the mill-to-Falls edge and only passes while The Drag Marks runs), and both journeys' totals print side by side (game minutes, level, kills, deaths, refills, dungeons, quests) against §7's level floors (lower bounds; the full clear over-delivers XP on purpose). It can die; boss numbers it records are bot measurements, never tuned from.
- `tools/tests/test_ai_assets.tscn` (M4a): the owner's AI files (assets/art/ai/) load and are keyed, the icon switch both ways, the mask texture and its switch, the wool on the mantle, the ward banner on the navmesh without blocking it
- `tools/tests/test_perf.tscn` (perf pass, `docs/PERF_RESULTS.md`): pines, rocks and road props merged per cell in each outdoor zone (all placed, none wider than a cell, no zone-wide MultiMesh, a drawable budget), spawns never mark a family's shared clips changed, the enemy shadow cull and the moon's fitted shadow (and both switches off); part 2: every `a_tree` spawn has its tree, a night-look body is one surface, the proposed leash (off by default), a 140-enemy crowd's CPU budget (judged on real hardware; on a virtual CPU, the
  x86 `hypervisor` flag, it prints `SKIP` with the numbers and fails only past 3 x the mean budget;
  `RIMEBLOOD_PERF=strict` judges it anywhere), the barrows' walls merged per cell
- `tools/tests/test_m4a_bench.tscn` (bench v3, `docs/PERF_RESULTS.md` "Bench v3", about 35 s): the M4a bench's realistic mode on a short road (the hero's kit, the awake crowd bounded by §7, the kill rate, a real death and the walk back, out of Saltwick's wall corner), stress mode (still a pile), the Falls Road route (the practice hero crosses the Mill Head gate into the Falls Road with no pause), and the per-frame trace's CSV (columns, each part on its own frame)
- `tools/tests/test_skills_m4b.tscn` (M4b): §5's data for the five M4b skills, gates and points, each skill's behaviour, the
  minion cap, all ten from a button, the Mixamo hero clips (real or stand-in)
- `tools/tests/test_mixamo.tscn`: no committed model holds a Mixamo clip; MixamoClips gives the hero and Skarrow every
  clip at its real length, the builder's own (`assets/local/mixamo/`) or CC0 stand-ins (prints `SKIP` for the real ones
  when they are not on the machine); the retarget leaves a clip on its own skeleton unchanged
- `tools/tests/test_minions.tscn` (M4b): §5's minion rules for Thralls and Wailers
- `tools/tests/test_slush_gorge.tscn`: Red Slush and Gorge (§5, gate 6): data, tree, the pool's slow, burn, stacking and
  end, the feast (claims, the eating clip, heal, +damage, called off when the corpse or Thrall goes), both from a button
- `tools/tests/test_paths.tscn` (M4b): the Drain, Wall and Choir paths at level 10 against §5's table and the bench rule
- `tools/tests/test_falls_road.tscn` (C1 S1): the Falls Road: levels 11-12, 200 trash, 4 champion packs and Old Windlass
  at the Haul Camp, the gorge drop, every door, place and cache on the ground, the Mill Head gate one line in both zones,
  shut (its bar holds the hero, the zone never loads, no fade) until quest 8 is active, then open and walked through;
  everything reachable from the gate; packs at 11-12; the Cutters' Yard waypoint found
- `tools/tests/test_debug_flags.tscn`: the test flags (`-- god nomobs unlock`, `DebugFlags`): parse and combine, any of
  them stops saving, unlock's level 30 hero (gear, waypoints, quests, gates), god (no Warmth spent, no death), nomobs (no
  packs, events cannot start, and F12 cancels an active event without paying rewards), the F11 / F12 toggles, and the
  strip and square starts (god mode, pack suppression and restoration, restock and no save)
- `tools/tests/test_mill.tscn` (M4b): Frostgate Mill: the pass, reachability, 60 trash, the relight, the quest point, Edda
- `tools/tests/test_hound_fight.tscn` (M4b): the level 8 reference bot beats the Sledge-Hound, every move, bands, tells
- `tools/tests/test_hound_faint.tscn` (M4b): the hero dies in each of the hound's moves; it resets, the save is valid
- `tools/tests/test_barrows.tscn` (M4c): the generator (a pure function of its seed, 40 more seeds), every room, stair,
  waypoint and pack of each floor reachable on its baked navmesh, §7's density and levels, the sealed Barrow Door, the
  stairs down to the Gnawing Hall and back, the floor waypoints and a reload there, the `barrows`, `skarrow_fight` and `slush_gorge` starts
- `tools/tests/test_ice_mine.tscn` (C1): the mine's room set over 80 seeds (pure, one polygon, the store at the stair,
  the end prefab deepest), the furniture clear of walls and passages, both fixed floors as built, every room, stair,
  waypoint, chest and pack reachable, 80 trash and the named unique a floor (Splitmaul halfway down floor 1, Mother
  Seamfast at the Red Seam), level 12, the stairs (and the Falls Road's Mine Door once that zone exists), floor 2's
  waypoint and a reload there, the mine's look, the `ice_mine` start
- `tools/tests/test_world_events.tscn` (world events plan, 2026-12-03): The Sealed Cutters end to end: the `{use}` prompts
  (A, the PlayStation glyph, LMB / F, a rebind), the click on a block of ice picked on screen (never the start stone),
  the start stone, the thaw channel, the cutters fighting off the Thrall cap, downed and helped up, all down fails it
  (reason shown, back in the ice, the leader gone), the re-seal beam broken by a hit, the Rime-Warden, the bonus chest,
  the cutters walking off
- `tools/tests/test_barrow_kin.tscn` (M4c): the two families' data against §7, the shield's block by the shot's direction
  (front only; ground skills never), the Rimelice swarm check, both fight in the Crowd's loop
- `tools/tests/test_skarrow_fight.tscn` (M4c, about 30 s): the level 10 Drain reference bot beats Skarrow; every move and
  clip, bands, tells, caps, phases, the call, the belly, slows, the grab, feasts, the win. The fight's dice (the hero's
  damage rolls, loot, block) use a fixed seed, printed as `SEED`: `-- seed=N` replays one, `-- seed=random` rolls one.
  A run still varies a little (the bot's fight time about 190-265 s) because the navigation server's avoidance is
  threaded (`navigation/avoidance/thread_model`) and its map iterates asynchronously; with both off a seed replays
  frame for frame. To check the bot after a change to Skarrow, the Leeched or the hero, sweep it: about 100 runs with
  `-- seed=random`, none may fail (2026-12-02: 0 in 112; before the bot's fixes, 6 in 40 failed).
  Balance: `tools/balance/skarrow_sweep.sh N [knobs]` runs it over seeds 1..N, 4 at a time, and sums wins, time and the life
  each move took; knobs (`miss=P` a sloppier bot, `armour=N`, `cold=N`, `pre60`, `moves=id:x`, `set=id.key:v`, `blood=N`)
  in the test's "Balance sweeps" note; results of the 2026-12-04 pass in `docs/planning/SKARROW_BALANCE_PASS.md`.
- `tools/tests/test_skarrow_faint.tscn` (M4c): the hero dies in each of his ten moves and while held; he resets clean,
  the hero wakes at floor 3's waypoint, the save is valid
- `tools/tests/test_skarrow_feast.tscn` (M4c): the feast heals 4%; denied by Raise Thrall and Red Thaw (used up), by a
  fire bowl (burned), by 101 damage in the channel (Open Vein; he staggers), and not by 90
- `tools/tests/test_frozen.tscn` (M4d): Frozen loot and Tinder: the 4 / 8 / 10% rates per equipment roll (never vendors,
  gambling or the pot), seed determinism, every thaw's output space, the Thaw recipe (no Tinder, two blocks, exactly one
  burned), the stored roll through a save, blocks can't be worn or socketed but stash, beam and cue, the pot on the pad and
  the mouse, Banked Fire on a thawed lancet
- `tools/tests/test_whiteout.tscn` (M4d, C1): the Whiteout clock (20 on / 10 off in play time, the first cycle, pause and save, the v4 and v5
  fixtures, rotation through reached outdoor zones), the level rule and the Cinder row, a phase change that spawns
  and deletes nothing, storm packs (level + 2, +30%, XP, Cinders, Frozen), the look and outlines following the hero, the
  elite every 2 minutes with no duplicate after a zone change or a reload, the map's line, the `whiteout` practice start
- `tools/tests/test_ui_frame.tscn` (UI overhaul, `docs/planning/UI_OVERHAUL_SPEC.md` §13): S1 the frame shell (top bar, tabs
  wrap, hint bar from the live bindings and a remap, the 1920 x 1080 reference at 2560 x 1440, the Theme and its texture slots);
  vendor buyback (sell -> listed, buy back the very item for the same gold, 12 kept, refusals, cleared on reload);
  S2 the inventory's zones at 64 px cells, the D2 / PoE paper doll (and its figure), focus memory per zone;
  S3 the detail card (sockets, Forging banner, requirement, scrolling on RS and the wheel), socket pips by shape, §12's
  rarity frame patterns and letters, the socketing preview; S4 the compare toggle (L3 / Shift / the chip; the owner's
  C1-C5: the table, remembered, never flipped by the left stick, RS picks the ring and A equips into it, a staff's
  off-hand losses); S8 the Character sheet (zones, hold-A points pausing every 5 and stopping at 0, LT / RT columns);
  S9 the Skills trees (30 nodes, 20 later, rows by gate, LT / RT trees with memory, X then a slot's button, the list,
  refused in combat); S10 accessibility (text size by the pad, at 150% the compare table scrolls and no cell, hint or
  status cell overlaps; PlayStation glyphs change every hint; rarity letters off and on); S5 the shop in the frame (the stock under RT, the pot under Y, LT on the backpack, the other cursor
  as a dim outline, sell / buy / prices, Y to the pot and back)
- `tools/tests/test_solids.tscn` (owner bug 2026-11-30, "walks through buildings"): in every zone and M2's square no
  solid dressing stands on the navmesh and every layout prop's drawn footprint is off it (`tools/audit/audit_solids.tscn`
  lists offenders; it found 62 before the fix), every start, place, spawn, landing and the town portal's spot is still on
  it, click-to-move goes round a longhouse and a road pine, and a chasing Leeched goes round the pine
- `tools/tests/test_boss_leash.tscn` (owner 2026-11-30): bosses (`BossLeash`, shared by the hound and Skarrow) do not
  reset when kited past their yard, leash only beyond 60 m with no hit for 8 s, walk home keeping their health, keep it
  across a zone change, and reset in full when the hero dies
- `tools/tests/test_play_log.tscn` (owner 2026-12-02): the play clock and run log (`PlayLog`): real seconds (hit-stop
  does not slow it; menu tabs count as menu time; the Options tab stops it), per zone, levels, first zone visits, kills, deaths, saved (an older save starts at 0, marked), and the
  report written next to the save
- `tools/tests/test_town_peace.tscn` (owner 2026-11-30): no attacks or skills in a town by real pad events (a quiet,
  rate-limited refusal; dodge and potions work; Thralls do not fight; a monster that follows him in gives up), all back
  outside, a relit mill is a town
- `tools/tests/test_portal.tscn` (owner 2026-11-30): the town portal by real pad events (hold d-pad up 2 s, to town, a
  save and reload with it open, back to the exact spot with A, both close, a new one replaces the old, letting go /
  the left stick / a hit cancel, a cellar and its way back down, refused in town, inside a boss's room (its leash) while
  it lives but not elsewhere in its zone, and in the practice starts; its sound slots)
- `tools/tests/test_options.tscn` (Options and the Settings autoload): the store (defaults, the file, never the owner's
  in a test), Video values on the renderer (frame caps, FSR and render scale, AA, shadows, brightness), the audio buses,
  mute in the background, text and HUD size, the page on a pad and with the mouse, window values staged until Apply (one keep box, the Apply / Discard box on leaving), key and pad
  rebinding (swap, cancel, reset), and the menu at 3440 x 1440.
- `tools/tests/test_auto_equip.tscn` (auto-equip on pickup, owner 2026-12-03): `CharacterState.auto_equip_slot` (empty
  slots only, first empty ring slot, level, no two-hander clash, never a swap), the pickup in the world and its "Equipped:"
  message, the Gameplay option (on by default; off sends gear to the backpack), and `tools/play.sh autoequip`'s start.
- `tools/tests/test_ui_check.tscn` (UI overhaul): `tools/play.sh ui`'s start: a new, never-saved level 11 hero between
  the stash and Brannoc with points unspent and the kit for every menu pad check; S6 the stash in the frame on the pad (the six
  tabs' order and fit, X to the open tab, material counts and the stored line); S7 the Hearth-Pot panel (the five
  recipes and Forgings, the lit recipe, "Stoke gives" for deterministic recipes only, "a random roll" for Thaw)
- `tools/tests/test_layout_paths.tscn` (M4e S1): the layout engine on `tools/tests/fixtures/paths_layout.gd`: main road
  and side paths merged into one walk with inward corners rounded, a loop's middle a solid island, packs at stations on
  each path with fight room, exact density, the placed elites, drops keep snow and trees off, the baked ground, the M4a
  layouts untouched
- `tools/tests/test_corners.tscn` (M4e): the corner walk-out sweep: in every zone laid out by the M4e engine the hero is
  pushed by the stick into each corner of the walkable ground and must walk straight out of it (no snag corners)
- `tools/tests/test_saves_v6.tscn` (M4e): save version 6: a v5 hero keeps his explored map (the frozen v5 grids moved to
  each zone's current grid), a saved town portal snapped onto the navmesh, a cellar portal back to the cellar's door where
  the road's layout has it now
- `tools/tests/test_quests.tscn` (M4f): the quest book, pure: Act 1's data (the bible's locked titles, every step's tracker
  line, every conversation and line, all lines DRAFT), each event kind, the rules (a later step completes the ones before
  it, a talk is never skipped and counts only when current, flags caught up, once per character), what quests give and
  pay (a full backpack spills), the points and the XP carved from the events line, Brannoc giving the lancet, save v7's round trip
- `tools/tests/test_cutters.tscn` (C1 §4.3): the Ice Mine's side quest, The Cutters (working title): the data (all
  lines DRAFT), the steps (also when Mother Seamfast died first), the save, Hessa's talk and the kill in the mine.
- `tools/tests/test_drag_marks.tscn` (C1 S3): quest 8, The Drag Marks, and Act 1's act card: the data (locked title,
  steps and markers, DRAFT talk, reward: 150 XP, act 2, the card), running as soon as Skarrow's Table is done (the Mill
  Head gate opens on it), the talk never skipped, the hero's step line, the act only moving on, town talk keeping Act 1's
  lines in act 2, the save; in the world Tova's rune and give, the marker, "near" steps found by a Places marker's kind or
  name and an edge marker's id, the card (paused, buttons held, A and a click turn the line, B skips, nothing under it
  acts, marked seen) and the Journal's Cards page (A replays it over the Journal; B ends it, the menu stays)
- `tools/tests/test_saves_v7.tscn` (M4f): save version 7: the v6 fixtures (`save_v6_*.json`, one per Shipped flag case)
  infer Act 1's progress and pay only points; the old chest marks its kit (the wreck's coals, Brannoc's amber) given; the world loads a migrated hero
  with his tracker and saves v7
- `tools/tests/test_talk.tscn` (M4f): the talk panel on the pad and the mouse: the quest conversation first (name, words,
  pages, DRAFT tag, the hero's lines), the menu (greeting, Talk with Act 1's view, the service, Leave), the voice slot
  (silence without a file, a file plays), B closes without a dodge, the A that chooses Trade buys nothing, the ember mark
  and the tracker
- `tools/tests/test_journal.tscn` (M4f Q-5): the ember rune over whoever has a quest talk waiting (and its slot), the map
  marker (the step's place here, nothing for a step done in a screen, the way out towards another zone, both maps),
  `next_zone` over edges and stairs, the Journal (J opens and closes it, the steps reached but never the ones ahead, A
  pins and unpins and the tracker follows, the pin saved, the done fold, Recipes, Lore, a click on a page, and on the
  pad: RB to the tab, the d-pad, A, B)
- `tools/tests/test_act1.tscn` (M4f, about 30 s): Act 1's seven quests from a new hero to Skarrow's Table through the
  world's own hooks (the panel, the pot, the shop, sockets, a pick-up, the sledges, a waypoint, a portal, the mill, the
  floors, the Kept Thane, Skarrow; foes fall at once), each paid once, no start chest
- `tools/tests/test_creature.tscn` (C0): the owner's Meshy Hollowed as a game creature (one skinned body inside the 6,000
  triangle budget, under the far tier's 16,384 vertices, Meshy's Mixamo-named rig, every clip moving it, the trimmed
  attack, the in-place shamble), its EnemyDef on the Hollowed's numbers, every far-tier descriptor current and imported
  with each family's walk and attack clips (nothing baked committed), the `swap=` flag, and four of them fighting on the
  strip in the Crowd's loop (strikes, deaths, corpses, the far tier)
- `tools/tests/test_leeched.tscn`: the Leeched shamble like zombies (owner 2026-12-02): slow next to the hero, a lurch
  not a sprint, short sight (`EnemyDef.sight`), late to react once woken (`wake_delay`, each body its own draw), the
  walk clip timed so the feet match the ground speed, the owner's Meshy body as the default (its shamble, its night eyes)
- `tools/tests/test_art.tscn` (M3): the pipeline's hero and hound as Godot imports them against `assets/art/manifest.json`, sockets, every clip moving the skeleton, the 3 weapons and the helm on and off through the inventory, tints on their slots only, the icons, the hound viewer's keys and the chain lash


## Benches
```
godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/bench/bench.tscn -- count=150 preset=c
tools/bench/run_cpu_bench.sh                                      # every count x preset, markdown table (about 1.5 min)
tools/bench/run_m1a_bench.sh                                      # M1a rows: ring, dense, summoner (about 2 min)
tools/bench/run_m1b_bench.sh                                      # M1b: the same rows with and without drops (about 2 min)
tools/bench/run_gpu_bench.sh                                      # OWNER ONLY: opens a window on his desktop
tools/bench/run_m2_bench.sh                                       # OWNER ONLY: M2's pass rule with full lighting (the square, about 2 min)
tools/bench/run_m2_bench.sh --headless --quick                    # agent check of its logic (writes user://bench_m2_check.*)
tools/bench/run_m4a_bench.sh                                      # OWNER ONLY: M4a's pass rule over the three zones and the bridge edge, realistic mode: a hero who can die and fights as a player does (about 15 min; bench v3)
tools/bench/run_m4a_bench.sh --stress                             # OWNER ONLY: the worst-case pile (a hero who cannot die drags 100+); not the pass/fail run; writes bench_m4a_stress.*
tools/bench/run_m4a_bench.sh --falls                              # OWNER ONLY: the Falls Road route: the practice hero (level 11, the Mill Head gate open) from the Mill to the Mirewold edge; writes bench_falls.*
tools/bench/run_m4a_bench.sh --headless --quick                   # agent check of its logic (writes user://bench_m4a_check.*; with --stress bench_m4a_stress_check.*)
tools/bench/run_m4a_bench.sh --headless --quick --falls           # agent check of the Falls Road route (writes user://bench_falls_check.*)
godot --headless --audio-driver Dummy --fixed-fps 60 --disable-vsync --path . res://tools/bench/m4a_bench.tscn -- out=bench_m4a_dev [mode=stress]   # the whole road headless in about 30 s: the crowd, the kills, the trace's shape
godot --headless --audio-driver Dummy --disable-vsync --path . res://tools/bench/spike_probe.tscn -- spike=12   # perf: the M4a walk, every slow frame with its cause
godot --headless --audio-driver Dummy --path . res://tools/bench/spike_probe.tscn -- uncap=1 spike=8 barrows=1   # perf part 2: no 6.9 ms headless sleep, the barrows too, a PROFILE table
tools/bench/run_m4a_bench.sh --tune=hostile_leash_m:40 --out=bench_m4a_leash40   # OWNER ONLY: an A/B run with Tuning values set (printed with the results)
# perf: draw calls per zone need a renderer: tools/bench/zone_draws.tscn and tools/capture/perf_look.tscn (ab=1, a same-run look A/B) on the virtual display below
```
C0: `gpu_bench.tscn` takes `enemy=a,b,...` (families from `data/enemies/`, run in turn at each count and preset so an
A/B shares the GPU's clocks) and `repeat=N`, and prints `gpu frame` (the GPU from the frame's start, so with the skinning
pass) beside `gpu ms` (the viewport only). Agents run it on the RTX 2070 on a virtual display with `out=c0_*` (never the
owner's file): `env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/nvidia_icd.json xvfb-run -a -s "-screen 0
1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 --path . res://tools/bench/gpu_bench.tscn
-- enemy=skeleton_minion,hollowed_meshy out=c0_gpu_ab`. On Xvfb the GPU idles between frames (P5, about 1 GHz), so read
its times as an A/B, not as the owner's numbers.
Presets: `a` AnimationPlayer per enemy, `a_tree` AnimationTree per enemy, `b` = a + LOD (**the game's
default**), `c` = b + VAT far tier (in reserve), `c_only` = a + VAT, `off` no animation. Agents never run
`run_gpu_bench.sh` on the owner's desktop; to check its logic use `--headless --quick`, or a virtual display
(below) with `--quick`. The M4a bench (v3) has two modes and writes a per-frame CSV beside its summary
(`tools/bench/frame_trace.gd`); its realistic hero is `tools/bench/bench_hero.gd`. `bench_m4a.*` and
`bench_m4a_stress.*` are the owner's. Agent checks write `user://bench_gpu_check.*`; `user://bench_gpu.*` is the owner's
result and must never be overwritten (the confirmed 2026-11-28 run is kept in `docs/m0/`).
The CPU, M1a and M1b bench scripts write their raw output (`OUT`) under `~/.cache/rimeblood-agents/scratch/rimeblood-bench/`
by default.

## Captures (pictures)
Never open a window on the owner's desktop. Render on a virtual display with software Vulkan and write frames outside the
repo:
```
env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
  xvfb-run -a -s "-screen 0 1280x720x24" godot --display-driver x11 --audio-driver Dummy --resolution 1280x720 \
  --path . res://tools/capture/capture.tscn -- out=$HOME/.cache/rimeblood-agents/scratch/rimeblood-capture count=150 preset=c
```
`tools/capture/capture_strip.tscn` (M1a), `tools/capture/capture_m1b.tscn` (loot, inventory, slots) and
`tools/capture/capture_feel.tscn` (a bolt in flight, an impact with the wisp; add `--fixed-fps 60`), `tools/capture/capture_slush_gorge.tscn` (a Red Slush pool, Thralls eating under Gorge; `--fixed-fps 60`) take the same
arguments; `tools/capture/capture_m2.tscn` takes the M2 owner's five screenshots (`shots=` to pick);
`tools/capture/capture_zoom.tscn` the close view (normal, halfway and close, in Saltwick and on Drift Road; 1920x1080),
`tools/capture/capture_m4a.tscn` M4a's (each zone, the edge, the waypoint menu, the stash, the map, a cellar),
`tools/capture/capture_m4c.tscn` M4c's (the Barrow Door, each floor, the hall, each of Skarrow's tells, a burning corpse),
`tools/capture/capture_ice_mine.tscn` C1's Ice Mine (floor 1's stair, a cutting, Splitmaul, a hall, floor 2's waypoint, the Red Seam; `--fixed-fps 60`),
`tools/capture/capture_ui.tscn` the UI overhaul's menu screens (run it at 1920x1080), `tools/capture/capture_notice_dot.tscn`
the notice dot (the pulsing ember on tabs with unspent points: stills, look variants, one pulse's frames; 1920x1080), `tools/capture/capture_m3.tscn` M3's
(the hero at night bare and in gear, the inventory's icons, a frame per hound clip; `shots=face` the mask up close,
two frames half a breath apart), `tools/capture/capture_m4f.tscn` M4f's (the ember rune over Brannoc, both maps' quest
marker, the Journal's pages and 150% text), `tools/capture/capture_falls_road.tscn` C1's Falls Road (the Mill Head gate
shut and open, each part of the road, the full map; 1920x1080, `--fixed-fps 60`), `tools/capture/capture_town.tscn` M4e's
town dressing (the Meshy props in Saltwick, on Drift Road and in the mill, cold and relit; `b1_*` the TRELLIS stones and rocks of prop plan batch 1; `shots=` to pick, `probe` lists
what stands between the camera and the hero), `tools/capture/capture_snow.tscn` the snow pass (the same five spots: Saltwick, Drift Road, its close view, Blackpine and its Whiteout; `shots=`, `hide=drift,near,flakes` to look at one part alone; `--fixed-fps 60`), `tools/capture/capture_scale.tscn` the scale pass (the hero beside the
townsfolk and among the common monsters; ART_DIRECTION "Scale"). Software rendering is fine for
looking, useless for GPU numbers. Pass `out=` under `~/.cache/rimeblood-agents/scratch/`; the UI pass's shots and slot
templates (`capture_ui.gd`, `tools/export_ui_slots.gd`) go under `~/.local/share/rimeblood-agents/ui-overhaul/`.

## Practice starts (`tools/play.sh`)
`tools/play.sh` is the owner's launcher: it opens a window, so agents never run it. Its header lists each start (the
strip, `square`, `gear`, `hound`, `road`, `quests` (M4f, its own slot), `world`, `mill`, `hound_fight`, `barrows`, `skarrow_fight`, `slush_gorge`, `whiteout`,
`ui`, `autoequip`, `creature`, `ice_mine`, `falls_road` (C1: a level 11 hero after Skarrow by the mill's fire, the Mill Head gate open)); `test_ice_mine`, `test_barrows`, `test_whiteout`, `test_ui_check`, `test_auto_equip`, `test_falls_road` (the falls_road start) and `test_creature` (its swap) cover the starts headless.
Any start also takes the test flags `god`, `nomobs` and `unlock` after `--` (debug builds only, never saved; F11 / F12 flip god and nomobs in play; `test_debug_flags`).
