---
name: world-and-bosses
description: Rimeblood's world and gameplay code - zones, edges, cellars and events, the Thaw Barrows generator, the Whiteout clock, the bosses (Sledge-Hound, Skarrow), towns and their NPCs, items, loot, Frozen blocks and the Hearth-Pot, and where the player, combat, crowd and night-look code lives. Load before changing zones, bosses, items or gameplay.
---

# World, bosses and items

The rules that break silently (the Crowd loop, seeded generators, Frozen rates, town peace, the boss leash, no solids on
the navmesh) are one line each in `AGENTS.md`; this is the detail and the code map.

## Scenes
- `scenes/main/strip.tscn`: the M1a strip, **the main scene**. `scenes/main/arena.tscn`: the M0 arena (bench and tests).
- `scenes/main/square.tscn`: M2's look-test square.
- `scenes/main/world.tscn` (M4a): the hero, camera and crowd; zones load into it. `scenes/zones/*.tscn`: one per zone,
  cellar and Barrows floor. How each is generated: "Baked files" in `AGENTS.md`.

## Zones (M4a)
- `scripts/world/overworld.gd`: the world (zone loading, edges, packs, waypoints, cellars, saves); its town portal is
  `scripts/world/town_portal.gd`.
- `scripts/world/zone.gd` (one loaded zone), `scripts/world/zone_dressing.gd` (what you see, built in steps),
  `scripts/world/zone_events.gd` (the events: one routine per template, defend, rescue, break, hunt, its fields in the
  header; a row in `zones.json` "events" names its template; break targets are inert bodies, `EnemyDef.inert`: hit like
  hostiles, no AI, no XP, loot, kill or corpse). The world events framework (`docs/planning/WORLD_EVENTS_PLAN.md`,
  owner-approved 2026-12-03) sits on it: `objectives()` feeds the HUD box (`scripts/ui/event_tracker.gd`) and the
  tests, `usables()` makes the start stone, targets and downed allies things to use (picked on screen,
  `Overworld.pick_on_screen`), channels, the re-seal beam and markers (`scripts/world/event_markers.gd`), event allies
  (`Enemy.guest`, kept out of `Crowd.thrall_count()`), fail reasons, the bonus and the tiered chest; shown prompts use
  `{use}` tokens (`systems/prompt.gd`), `scripts/world/zones/*_layout.gd` (each zone's road, edges, places and
  packs: one table for the builder and the dressing).
- Data: `data/world/zones.json` (zones, one level band and a `chapter` each, edges, families, density, events); shown text in
  `strings/world_en.json`.
- M4e town dressing: the owner's Meshy props stand where a layout's `ai_props` puts them ({id, at, rot, scale, solid};
  `ZoneLayout.edge_prop()` sets one just off the walk's edge). `scripts/world/ai_props.gd` is their one home: the builder
  gives each solid one its manifest collider (box or cylinder), the dressing draws its glb textured, and
  `tools/audit/audit_solids.gd` checks each is off the navmesh. The waypoint's carved stone is the ward stone and the mill's
  great fire the great hearth (both in `zone_dressing.gd`). Saltwick also has lanterns (its `lanterns`, dimmer in town) and
  chimney smoke. No zone's trees or rocks stand past the town gate (`ZoneLayout._own_side`): the town dresses its own
  ground.
  Shots: `tools/capture/capture_town.tscn`.
- C1's Falls Road (`falls_road_layout.gd`, levels 11-12): the Mill Head gate in the mill's yard is an edge with
  `opens: <quest id>` (quest 8, `the_drag_marks`): `Overworld.edge_passable()` keeps it shut (no load, no links, a `Bar_`
  collider across the line that `Zone.set_edge_open` lifts with the cap) until that quest is active or done. Its
  places: `windlass` (Windlass Head, quest 8's step) and `mine_door` (the Ice Mine's adit). The Mirewold edge is closed (C2).
- Towns and NPCs: A on a town person opens the talk panel (`scripts/ui/talk_panel.gd`), whose service option calls
  `Overworld.open_keeper` (tests that want the shop at once call that); `systems/items/shared_stash.gd`, `systems/items/healer.gd` (Tova), `systems/items/gambler.gd`
  (Old Hessa); Brannoc is the smith (`systems/items/vendor.gd`).

## Quests and talk (M4f)
- The plan is `docs/planning/QUESTS_PLAN.md`; the story is `docs/story/STORY_BIBLE.md` (it wins). Act 1's quests are data,
  `data/quests/act_1.json` (one file per act); `QuestBook` (`systems/quests/quest_book.gd`) is pure: `handle(state, kind,
  tags)` moves the hero's quests on and pays rewards, `refresh(state)` starts and catches up. The event kinds and their
  tags are listed at the top of that file; the Overworld raises them where it already handles the thing
  (`Overworld.quest_event`): talk (the panel), reach (`_set_current`), near (Drift Road's wrecked sledges), waypoint,
  portal, kill (a unique's title id), pickup and buy (`QuestBook.item_tags`), stoke, forge, open_panel (the inventory),
  event_done, and one flag event per Shipped flag (`sledge_hound_slain`, `frostgate_relit`, `skarrow_slain`).
- Rules: a later step's event completes the steps before it, a talk step is never skipped and counts only when it is the
  current step, a flag step is done if its flag was set before the quest began, and a done quest never starts again
  (once per character). Rewards never give a Frozen block or a drop roll. The relight's skill point stays in
  `zones.json`.
- Who says what: `data/quests/talk.json` (conversations, each town person's greeting, service and per-act view, and the
  `final` list of lines Tim has signed off); the words are `strings/talk_en.json`, a line's speaker is its id's first
  word. Every line is a DRAFT placeholder until Tim writes it: never present one as final.
- Save v7 (`CharacterState`): `quest_steps`, `chapter`, `act`, `story_items`, `lore_found`, `cards_seen`,
  `events_done`, `ui_folds`; v6 saves infer Act 1 from the flags (`QuestBook.infer_v6`).
- Act 1 opens with The Relief Sledge (owner 2026-12-02: the road first); a new hero gets the start chest's kit from the
  relief sledge's wreck and Brannoc's Quay Pot talk instead of the chest (`hero_is_new` sets
  `chest_opened`); the M1 strip keeps its chest.
- Quest marks and map markers: a person with a quest conversation waiting has the ember rune over their head
  (`Overworld._update_npc_marks`, a `QuestRune` Sprite3D). A step's `where` in the act file is its map marker
  (`QuestBook.where`): a zone, and in it a place (a Places marker's name or kind), an obstacle model (the nearest) or a
  unique's title id. `Overworld.quest_marker()` resolves the tracked quest's step in the zone the hero is in, or the
  edge or stair that leads towards the step's zone (`Overworld.next_zone`, breadth first over every layout's edges and
  places with a `to`); `WorldMap.quest_mark` draws it on both maps (on the corner map's rim when far). Steps done in a
  screen (the pot, sockets, a portal) have no `where`.

## The Thaw Barrows and Skarrow (M4c)
- `scripts/world/zones/barrow_layout.gd` is the generator (`generate(seed, count, at, room_set)`); one floor per instance.
  C1: the room set is a parameter (prefabs, big, start, end; a floor row may set `end_prefab`, `mood`, `families`,
  `unique_affixes`): another dungeon extends the script and calls `super(floor_id, ITS_FLOORS, ITS_SET)`.
  `scripts/world/zones/gnawing_hall_layout.gd` is the boss room.
- C1's Ice Mine: `scripts/world/zones/ice_mine_layout.gd` extends the generator with the mine's room set (`ICE_SET`)
  and floors (`ICE_FLOORS`, fixed seeds 9101 and 9202, level 12); floor 1 is entered by the Falls Road's `mine_door`
  place, floor 2 ends in the Red Seam (its chest is a cache, `Cache_red_seam`) and has the waypoint. Its look is the
  "mine" mood in `zone_dressing.gd` (`_mine_floor`, `_mine_walls`, `_mine_props`). Floor 1's event, The Sealed Cutters
  (rescue template, freed cutters fight, the Rime-Warden at the end), stands in its deepest dead end with its start stone
  at the layout's `event.start`; its row's `reward_chest` makes the reward a chest
  (`Overworld.place_event_chest`, opened by `open_cache`) instead of drops on the ground.
- Skarrow's fight is `scripts/enemies/skarrow.gd`, its numbers `data/bosses/skarrow.json`. The Overworld keeps the
  hound's brain in `boss_brain` and Skarrow's in `skarrow_brain`.
- Families: `data/enemies/barrow_kin.tres`, `data/enemies/rimelice.tres`, `data/enemies/skarrow.tres`. Skarrow's model
  is `tools/art/build_skarrow.py` (`tools/art/skarrow.json`).
- The Sledge-Hound's chain lash is code-driven: `scripts/enemies/chain_lash.gd`.
- Both bosses share `scripts/enemies/boss_leash.gd` (`BossLeash`).

## The Whiteout and Frozen loot (M4d)
- The Whiteout clock is `systems/whiteout_clock.gd`, saved with the hero. Its timing and rotation order are in
  `data/world/zones.json` "whiteout". The Overworld supplies the reached outdoor zones in the hero's chapter.
  The clock selects and saves one target at storm onset. The map previews the next eligible target while clear.
- Frozen rates live in `Loot.frozen_rate` (switch `Tuning.frozen_drops`); the Hearth-Pot's Thaw is in
  `systems/items/hearth_pot.gd`.

## Items
- Items are data: bases, affixes, Cinders, gems, uniques, Forgings, treasure classes and quality odds in
  `data/items/items.json`; filter presets in `data/items/filters.json`; shown names in `strings/items_en.json`.
- `systems/items/` holds Item, Loot, Forging, HearthPot, InventoryGrid, LootFilter and Vendor (the drop roll and the
  Forging matcher stay seeded: see `AGENTS.md`).
- Sets (C1): `"sets"` (pieces, `bonus_2`, `bonus_full`) and `"set_items"` in `items.json`; a Set roll keeps "set" only
  when a piece exists for that base at that ilvl (`Loot.set_items_for`), else Magic. `Item.set_id` saves as "set";
  `CharacterState.gear_mods()` adds `Item.set_bonus()` for the pieces worn. Unique and set effects are stat keys read
  where they act (`no_chill`, `fire_regen`, `kill_heal`, `mist_trail`, `block_slow`, `dodge_charge`, `thrall_burst`,
  `light_vuln`, `skills_<tab>`...; numbers in `Tuning`).
- Signature drops (C1): `"signature_drops"` in `items.json` maps a named unique's title id (or a boss's EnemyDef id) to a
  unique id or `set:<id>`; `GameWorld.drop_loot` adds `Loot.roll_signature()` (same seeded rng; chances PLACEHOLDER).
- Drops on the ground (labels, beams, sounds): `scripts/world/ground_items.gd`.
- `systems/character_state.gd` is the saved hero (gear, backpack, stash, pot, skill slots); `systems/game_data.gd` loads
  the JSON tables.

## The rest of the gameplay code
- `scripts/player/`: `Player` and `LeechwrightSkills`; `scripts/camera/`: the fixed ARPG camera; `scripts/enemies/`:
  `Enemy` and `EnemyDef`; `scripts/skills/`: the M0 area burst (bench only); `scripts/world/`: `GameWorld` and its
  `Strip` and `Arena`.
- `systems/combat/`: projectiles, hit feedback, Open Vein's beam. `systems/crowd/`: Crowd, corpses, mesh merge, the VAT
  baker and its shader.
- `systems/look/`: M2's night look (`NightLook`, its shaders, footprints, ambience; values in `Tuning`).
