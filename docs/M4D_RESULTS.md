# M4d results: Frozen loot, Tinder and the Whiteout

Date: 2026-11-29. Branch `m4d/whiteout`, from `330d15f` (the M4c Skarrow fix; local, not merged). Godot 4.7.2-stable.
Built and checked by an agent on the owner's PC, **headless with dummy audio**. No gamepad was in hand, there are no GPU
numbers, no sound went through the speakers, and nobody has judged the feel. Those checks are the owner's
([PLAYTEST.md](PLAYTEST.md)).

Scope: sections 1 and 2 of the M4d brief (Frozen loot and Tinder; Blackpine's Whiteout). Section 3, the whole run from
Saltwick to Skarrow on the pad, is the owner's run and has not been done. No performance code was changed. **M4
performance is not signed off**: that needs the owner's 1080p RTX 2070 A/B, not a headless run.

## What was built

### 1. Frozen loot and Tinder: `13575dd`
- **Rates** (`Loot.frozen_rate`; numbers in `data/items/items.json` "frozen"): 4% per equipment roll from monsters and
  chests, 8% for monsters spawned in the Whiteout, 10% from bosses. Vendors, gambling and the Hearth-Pot build items
  without the Frozen step, so they never give a block. `Tuning.frozen_drops` (replacing `frozen_chance`) turns it off.
- **The block** (`Loot.make_frozen`, unchanged apart from a cap) stores the type, ilvl + 3 (at most 83), the magic find
  at the drop and the source. A save keeps the block as it is, and loading checks the type and fields again. Thawing
  rolls from that snapshot, never from the hero's gear at the time.
- **Thaw in the Hearth-Pot** (`systems/items/hearth_pot.gd`): one block and one Tinder stack in the pot, then Stoke (Y on
  the pad, a click on Stoke with the mouse; X moves blocks and Tinder into the pot). Exactly one Tinder burns and the
  rest of the stack stays. The block and the Tinder go only when the item is made and placed; otherwise the pot is left
  as it was. With no Tinder the pot says "The ice needs Tinder to thaw". With two blocks it says "The pot thaws one block
  at a time". The recipe list shows Thaw.
- **Can't wear, can't socket, can stash:** as before, now tested in the backpack, the personal stash and a shared tab,
  each through its save.
- **Beam and cue:** every filter preset shows a block with the cold-blue `frozen` beam and the `drop_frozen` crack (both
  already shipped in M1b). Now tested.
- **Forging end to end:** a Frozen lancet thaws into a 2-socket Fine lancet; Tallow then Soot form Banked Fire. The
  Forging code was not changed.

### 2. Blackpine Wood's Whiteout: `a9692bd`
- **Clock** (`systems/whiteout_clock.gd`; numbers in `data/world/zones.json` "whiteout"): 20 minutes on, 10 off, in play
  time. It moves only in the Overworld's `_process` and never while the tree is paused. It is saved with the hero: save
  **v5**, with a v4 -> v5 migration, the v4 fixture migrated and a new `tools/tests/fixtures/save_v5.json`. Nothing
  advances while the game is shut.
- **First cycle:** a new hero, or an older save once migrated, starts clear with the full 10 minutes to go. The first
  storm comes after 10 minutes of play wherever the hero is; after that, 20 on and 10 off.
- **Rules,** for packs that spawn in the wood while the storm is on:
  - monster level = hero + 2, never below the pack's own level, at most the tier cap + 2 (`Rules.whiteout_level`; 42 /
    64 / 72);
  - +30% density as extra members of each pack;
  - +25% XP;
  - x1.5 Cinders (`Loot.cinder_row`: the Cinder weight grows out of NoDrop, so the other picks keep their odds);
  - 8% Frozen.
  The storm's rules stay with the monsters that spawned under them.
- **Elite every 2 minutes** of storm with the hero in the wood. It is a unique-strength monster with two affixes from the
  storm's table, named "Storm-Led <family>", 18-28 m out on the navmesh and coming for the hero.
- **Phase changes spawn nothing and delete nothing.** Engaged enemies, including an elite, stay when the storm lifts. A
  pack whose own members are dead gets no storm reinforcements.
- **No duplication:** an elite belongs to no pack, so nothing respawns it. It goes with its zone, a rest or a reload, and
  the saved timer decides when the next one comes. A reload resets the area as before (§8), so no reward can be taken
  twice.
- **Look:** M2's Whiteout (sight -40%, enemy outlines within 12 m, labels and beams above the fog, readable tells)
  follows the hero in and out of the storm. It does not apply in the wood's cellars or on the road. F10 still flips the
  look by hand, and the storm resets it only when the hero crosses into or out of it.
- **Map:** both the full and the corner map show "Whiteout over Blackpine Wood: 12:34 left" or "Blackpine Wood is clear:
  the Whiteout comes in 5:12".
- **QA:**
  - `-- whiteout=on|off`, `whiteout_left=S` and `whiteout_speed=N` (clock speed) work with any `world.tscn` start;
  - `tools/play.sh whiteout` starts a new, unsaved level 6 hero at Blackpine's waypoint with the storm just begun.

### 3. The M4a bench with the storm: `35493e1`
- `tools/bench/run_m4a_bench.sh --whiteout` runs the owner's road bench with the storm on for the whole run. The summary
  prints the storm's state. No game or performance code was changed.

## Checks run (all headless, `--audio-driver Dummy`)
| Run | Result |
|---|---|
| `tools/run_tests.sh` at `330d15f` (baseline, from an exported copy) | 1525 checks, 0 of 37 steps failed |
| `tools/run_tests.sh` with section 1 | 1597 checks, 0 of 38 steps failed |
| `tools/run_tests.sh` with sections 1 and 2 | 1651 checks, 0 of 39 steps failed |
| `tools/tests/test_frozen.tscn` | 72 checks pass |
| `tools/tests/test_whiteout.tscn` | 54 checks pass |
| `tools/bench/run_m4a_bench.sh --headless --quick --whiteout` | the logic runs and the bridge is crossed with no fade; numbers meaningless |
| `python3 tools/check_docs.py` | 0 problems |

The full runs include both boss fight and faint tests, the zone edge, the save migrations (`test_saves_world`,
`test_items`) and the level 1-12 path bench (`test_paths`).

## Not done (the owner's)
- **The pad run** (section 3): Saltwick to Skarrow in 60-75 minutes, about level 10 at Skarrow. Farm Blackpine in both
  phases, thaw with Tinder, finish a Forging, see both bosses' moves and the three corpse denials. Log time, level, gear,
  retries and Skarrow's kill time.
- **The 1080p RTX 2070 A/B**: the bridge and Blackpine on the combined candidate, including the active Whiteout
  (`tools/bench/run_m4a_bench.sh` and `--whiteout`). M4 sign-off needs p95 under 16.6 ms and no frame over 33 ms on that
  machine.
- Nobody has judged the feel of the storm's level or density, or the thaw.

## Deviations and open decisions
1. **Thawed Fine results also take the white socket rule.** Before, only a Plain result became Fine with a socket roll
   in the top half. A result that rolled Fine directly kept the normal 1-to-cap roll, so thawed whites at ilvl 13+ could
   have 1-2 sockets, against §6 rule 5. Now both do.
2. **No boss first-kill guaranteed Rare exists in the game,** so there was nothing to exclude. It was not added.
3. **Chests do not drop Tinder** (§6 says 1-3). Tinder comes from Brannoc, as before. Not added; the owner can ask for it.
4. **Density +30% is extra members in each pack,** not new packs. Unique packs are not enlarged; the elites take their
   place.
5. **Event monsters** (Free the Frozen's Rime-Callers) are not storm-levelled. An event's reward rolls the storm's
   Frozen chance when the hero is in the storm. Event XP gets no +25%.
6. **An elite alive at a reload or a zone change is lost,** not refunded. The timer carries on from the save.
7. **The clock counts everywhere,** in town too, because it is play time. The elite timer counts only in the wood.
