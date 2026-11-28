# M1b results: the loot loop

Date: 2026-11-28. Branch `m1b/loot-loop` (from `main` at e43a627). Godot 4.7.2-stable, Forward+, Jolt, typed
GDScript. Built and checked by an agent on the owner's PC, **headless or on a virtual display only**: no
gamepad in hand, no GPU numbers, no sound through speakers, no play feel. Those are the owner's checks
([PLAYTEST.md](PLAYTEST.md)). Scope: GAME_PLAN.md's "M1b: the loot loop", plus the skill-slot screen (owner
decision 2026-11-28).

## What M1b is

The M1a strip with the §6 loot loop on it:

- **The drop roll, every step** (`systems/items/loot.gd`, pure and seeded): picks on the source's row (trash,
  champion, unique monster; the unique's minions roll as trash), the item type by the eligible bases' weights,
  Frozen, the base from the level window, quality one check at a time with magic find and the source bonus,
  the failure rules (no unique for the base -> Rare, a failed Set -> Magic), affixes (equal-weight ranks with
  alvl <= ilvl, one per group; Magic 25 / 25 / 50, Rare 3-6 with at most 3 of a kind), then sockets (25 / 10 /
  5%, even from 1 to the lowest of base, quality and ilvl caps). Gold 4 x level ±50% (x2 champions, x3 the
  unique); potions (Small, 3% / 0.5% Fireside); Cinders by the ladder's weights at ilvl >= req - 2; Rough gems.
  ilvl = the monster's level (1-3 on the strip).
- **Items** (`data/items/items.json`, names in `strings/items_en.json`): the 13 bases (Gutting Lancet, Skinning
  Knife, Hatchet, Driftwood Staff, Clay Vessel, Hide Shield, Wool Hood, Quilted Coat, Mittens, Fur Boots, Rope
  Belt, ring, amulet); affixes #1-7, 14-21, 25-28 and 30 with all their ranks (only alvl <= 4 can roll on the
  strip); Worn, Plain, Fine, Magic and Rare; **The Last Wick** (F7 debug drop: Leech Bolt splits into 3 at
  60%, +1 Leechwright skills, +20 Warmth); Cinders Soot to Wick drop (the other five of the first playable's
  ten are in the data so Kindle Up can make them); the four Rough gems (Cut and Bright exist through Brighten).
- **Sockets and Banked Fire** (`systems/items/forging.gd`): hold a Cinder or gem over an item with an empty
  socket and it goes in, in order, for good. The five-part Forging rule is checked when the last socket fills;
  Banked Fire's +5-13% damage rolls then. A wrong order keeps only the Cinders' own bonuses.
- **The Hearth-Pot** (`systems/items/hearth_pot.gd`; a side panel of the inventory): 3 x 4 grid, Stoke, the
  recipe list. Kindle Up (3 of a common Cinder -> the next) and Brighten (3 gems -> the next grade); a Forging
  joins the list once made.
- **The inventory** (`scripts/ui/inventory_view.gd`): the paper doll (helm, amulet, body, main hand, off-hand,
  gloves, belt, boots, two rings), the 10 x 4 backpack with §3's sizes, and a side panel (Hearth-Pot, stash or
  Brannoc). One cursor model for the pad, the keys and the mouse (see "The grid on a gamepad" below). Placing
  over one item swaps it; equipping checks the slot and the required level (the base's, a Cinder's, a
  Forging's); a staff takes both hands. Tooltips show every stat, sockets, requirement and price.
- **Equipment that counts** (`CharacterState.gear_mods()`): weapon damage and enhanced % in the basic attack;
  "+% damage" and "+% Blood / physical" in the spell gear bracket (§4.2); Defence, block (shield), life,
  Warmth, the four stats, life and Warmth regeneration, life on hit, Warmth per kill, potion effect, cast speed,
  attackers take damage, "+% minion damage" on new Thralls, "+N Leechwright skills" (raises a rank, never
  unlocks). Resistances and light radius are shown on the sheet but nothing uses them yet (no elemental
  enemies, no light system). The Rope Belt adds a second belt row.
- **On the body** (`scripts/player/hero_gear.gd`): the main-hand weapon is a grey-box shape on a
  BoneAttachment3D at the hand end of the right arm bone (the Kenney rig has no hand bones); the off-hand
  (vessel or shield) on the left. A body armour tints the coat.
- **Gold, the chest, Brannoc, the stash** (`scripts/world/strip.gd`): gold and potions are picked up by walking
  over them; anything else with A (or a click on it or its label). The start square has an **old chest** that
  opens once per save (1 Tallow, 4 Soot, 3 Rough Amber), **Brannoc the smith** (a grey-box figure by an anvil:
  buys anything, sells Homespun gear, Tinder, and always one 2-socket Plain Gutting Lancet for 150 gold, which
  replaces itself when bought; the rest restocks after 5 minutes away) and the **personal stash** (10 x 10).
  New heroes start with no gold (M1a gave 200 because nothing dropped).
- **Labels, beams, sounds, the filter** (`scripts/world/ground_items.gd`, `systems/items/loot_filter.gd`,
  `data/items/filters.json`): every drop has a label in its quality's colour (Diablo II's convention); Rares,
  uniques, Cinders (and Frozen, sets later) get a beam; the filter picks the sound. Presets Show all, **Default**,
  Strict, Very strict, as data rules (first match wins). Labels toggle with View / Back; Alt shows them while
  off; they hide while the menu is open. At most 150 drops lie on the ground (the oldest vanish).
- **Drop sounds** (`tools/gen_sounds.py` -> `assets/sounds/drop_*.wav`, synthesised in code, deterministic):
  plain thud 0.22 s; socketed thud and ticks 0.25 s; magic two-note chime 0.56 s; **rare: a low whump then a
  bright four-note rising bell, 1.17 s**; unique: a low gong with shimmer, 2.0 s; Cinder crackle; gem ping;
  coin clinks; potion blip; Frozen cracks.
- **Item icons**: drawn in code (`scripts/ui/item_icons.gd`), one silhouette per base or kind, warm browns, bone,
  rust and iron; rarity only in the frame. No image files, no AI art.
- **The skill-slot screen** (owner decision 2026-11-28; top of the Skills tab): six slots, basic (A / left
  mouse), core (X / right mouse) and 1-4 (Y, RB, LT, RT / 1-4). Press a slot, pick any learned active skill
  (the basic attack counts; a skill on another slot swaps). Refused in combat (a blow given or taken in the last
  4 s, or an awake enemy within 15 m). Defaults to the M1a layout, saved, and the HUD bar follows. Left-click
  on an enemy uses whatever is on the basic slot.
- **Saves**: `save_version` 2 with equipment, backpack, stash, the pot, slots, the chest, the filter, labels,
  known Forgings. Version 1 (M1a) migrates: the stub lancet becomes a Plain Gutting Lancet in the main hand,
  everything else empty or default. Items that no longer fit go to the stash, never lost. The owner's own M1a
  save (level 6, 200 gold) was checked read-only: it migrates, and the file is untouched.

### Controls added (all InputMap actions in `tools/setup_input.gd`)

Start (pad) / Esc / I open the menu **on the inventory**, which does not pause (plan §4.1); Character, Skills
and Options still pause. LB / RB switch tabs (now actions, not raw buttons). In the inventory: d-pad or left
stick (and the arrow keys) move the cursor, A (Enter) select, X (Backspace) quick move, Y (Delete) use, B back,
LT / RT side panel; the mouse hovers, left and right clicks. Back toggles labels (plan §3; the crowd-mode debug
moved to F2 only), Alt shows them, Z cycles the filter, F7 / F8 debug drops. While the menu is open the hero
takes no input (a button that opens or closes a screen never also acts in the game).

### Built, stubbed, cut

Nothing on the plan's cut order was cut: **Brighten, the stash and all four filter presets are in.**

Stubbed or left for later, by design or by the plan:
- **Frozen drops are off in play** (`Tuning.frozen_chance = 0`): the roll step, the stored values and the thaw
  rules are built and unit-tested, but the Hearth-Pot's Thaw recipe is M4, so a Frozen block could not be used.
  Tinder is on sale (stackable to 20) with nothing to burn yet.
- Brannoc: no gambling (Old Hessa), one stock page, placeholder prices (he pays a value, sells at 5x: the
  2-socket lancet is 150). Tova's potions and the mill trader are later.
- The filter editor, map icons, shared stash tabs and the material tab: M4. Sets, Smithed items, Pierce,
  Recast: later.
- Labels do not avoid each other when drops pile up (Diablo II stacks them); a busy pile overlaps.
- Drops left on the ground stay through a rest at the fire but not through a quit and reload.

## Verification (all by agent, headless or on a virtual display)

`tools/run_tests.sh`: the import check and **14 test scenes, 521 checks, 0 failures, 0 script errors, no engine
ERROR lines**, run twice on the final commit with the same result (about 35 s). New in M1b:

| Test | What it proves |
|---|---|
| `tools/tests/test_items.tscn` (125 checks) | Every roll step (picks, gold, the level window, rings at 0.5, Frozen and its stored values, thawing, the plan's exact quality shares, magic find, source bonus, the failure rules, affix pools and slots, alvl, groups, the Rare caps, socket caps by base, quality and ilvl, Worn and Fine numbers, Cinder ilvl gates, Fireside odds); **the Forging matcher** (right order, wrong order, wrong type, Magic and Worn bases, socket count, a gem first, a full item); Kindle Up and Brighten (and what is not a recipe); the grid (sizes, overlap, edges, swap, two-item refusal, Tinder stacks, round trip); every filter preset; Brannoc (the 150-gold lancet, its replacement, Tinder price, selling, the 5-minute restock, no Frozen); gear (1.05 -> 1.20, level 4 for Banked Fire, Defence, two hands, rings, the belt's second row, +skills never unlock); **saves with items** (a full round trip; the M1a v1 fixture migrates); the drop sounds differ |
| `tools/tests/test_loot_stats.tscn` (14 checks) | **The statistics test** (table below) |
| `tools/tests/test_inventory.tscn` (45 checks) | **The grid on a gamepad**, by real joypad events: Start opens it; the d-pad moves cell by cell (skipping across an item), up into the paper doll and right into the side panel; A picks up, places, takes off; B puts back on; A sockets Tallow then Soot into a lancet (Banked Fire forms); X equips; X moves Cinders into the pot, Y stokes; X stashes, A moves inside the stash, LT / RT switch panels; X sells, A buys (and the smith restocks the lancet), a held item put on his stock sells; X drops a held item; LB / RB switch tabs; **no A, X or B pressed in the menu attacked, cast or dodged**. Then the mouse: hover, left click to pick up and place, right click to equip, click the side panel's name, I to open and close |
| `tools/tests/test_loot_loop.tscn` (53 checks) | **The seven owner checks at the rules level**, on the strip with drops on (details below), the skill-slot screen through the pad (and its refusal in combat), and a reload |

Also changed: `test_smoke` (Start opens the inventory, which does not pause; RB to the character sheet, which
does; every kill in the 900 frames rolled the drop table), `test_playthrough` (the death check carries 200 gold,
since a new hero now has none), `test_base` (`make_strip(..., loot)`: drops off for the M1a mechanic tests).

**The game runs headless:** `godot --headless --audio-driver Dummy --fixed-fps 60 --path . --quit-after 1200 -- save=off`
ran the main scene for 1,200 frames, exit 0, no errors or warnings.

### The owner checks, scripted (`test_loot_loop`)

1. **Labels and rarity.** A Rare's label is yellow with its name and base ("Bleak Knell / Wool Hood" on the
   seed), Magic blue, Plain white, socketed whites grey; each plays its own sound id (rare, magic, plain,
   socketed) and the Rare gets a beam. Back hides labels, Alt shows them, Back again. In `test_items` the Rare
   WAV differs from every other in length (>= 0.25 s) or brightness (zero crossings) and rings 0.6 s longer
   than Magic.
2. **The Default filter** hides the Worn boots (no label, no sound) and keeps the socketed lancet, the Fine coat
   and the plain hood; Z goes to Strict (the plain hood hides) and round to Default.
3. **The lancet on the hand.** The main hand is a BoneAttachment3D on `arm-right` under the skeleton, holding
   `Item_gutting_lancet`; it sits on the bone's pose and moves 0.40 m when the hero swings. (Seen on the virtual
   display too: a grey blade forward from the right hand.)
4. **Banked Fire.** After two farmed clears (90 drop rolls, 20 drops a clear, 107 and 59 gold picked up by
   walking: 166, so "about two clears" holds on this seed) the hero opens the chest with A (8 things; A
   picks each up; a second A finds it empty), opens Brannoc with A, buys the 2-socket lancet for 150 with A, and
   a second one (he restocks it). Tallow then Soot through the screen: Banked Fire. Soot then Tallow (from F8)
   in the second: nothing forms.
5. **The Hearth-Pot.** X moves 3 Soot in, Y stokes: one Peat. 3 Rough Amber: one Cut Amber.
6. **Leech Bolt's sheet damage** reads gear x1.05 with the plain lancet, then x1.11 + the Forging roll with
   Banked Fire (the roll is random, as in play: x1.16 to x1.24; x1.21 on the last run); with the average +9% it reads **x1.20**. The character sheet shows it.
7. **The stash.** A next to the stash opens it, X stashes the wrong-order lancet; after a reload of the strip
   it is there with its Cinders, and so are Banked Fire in hand, the chest's state and the slots.

**Skill slots:** K opens the Skills tab; A on the core slot opens the list; the d-pad and A choose Clot Shards
(Leech Bolt swaps to slot 1); afterwards the skill_1 action (X / right mouse) casts Clot Shards and not Leech
Bolt, skill_2 (Y / 1) casts Leech Bolt, the HUD bar shows it; with an awake Hollowed beside the hero the screen
refuses; after a reload the layout is the same and X still casts Clot Shards. A left click on an item's label
walks there and picks it up.

### The statistics test (`test_loot_stats`, seeded)

Tolerance: each share within 4 standard errors of its expectation; each distribution passes chi-square at
p = 0.001. Raw output in the agent's evidence folder.

| sample | N | observed | expected | tolerance | |
|---|---:|---:|---:|---:|---|
| trash pick: no drop / gold / potion / equipment / Cinder / gem | 200,000 | 0.6588 / 0.1518 / 0.0599 / 0.1199 / 0.0059 / 0.0038 | 0.66 / 0.15 / 0.06 / 0.12 / 0.006 / 0.004 | ±0.0042 ... ±0.0006 | ok; chi2 6.3 < 20.5 |
| champion pick: equipment / no drop | 200,000 | 0.3195 / 0.3495 | 0.32 / 0.35 | ±0.0042 | ok |
| quality, trash, 0 MF: Unique / Set / Rare / Magic / Fine / Worn / Plain | 200,000 | 0.0025 / 0.0051 / 0.0592 / 0.2806 / 0.0652 / 0.0353 / 0.5521 | 0.0025 / 0.0050 / 0.0596 / 0.2799 / 0.0653 / 0.0353 / 0.5525 | ±0.0004 ... ±0.0044 | ok; chi2 1.7 < 22.5 |
| Rare from a champion / unique monster | 100,000 each | 0.0896 / 0.1475 | 0.0890 / 0.1472 | ±0.0036 / ±0.0045 | ok |
| 100% magic find: Magic / Rare | 100,000 | 0.5310 / 0.1066 | 0.5283 / 0.1066 | ±0.0063 / ±0.0039 | ok |
| after the failure rules (coat, no unique): Rare / Magic | 100,000 | 0.0619 / 0.2849 | 0.0621 / 0.2849 | ±0.0031 / ±0.0057 | ok |
| item type at ilvl 3 (12 x 1/12 ... rings 1/24) | 120,000 | ring 0.0410 | 0.0417 | ±0.0023 | ok; chi2 8.3 < 32.9 |
| Magic affix shape (both / prefix / suffix) | 60,000 | | 25 / 25 / 50% | | ok; chi2 2.7 < 13.8 |
| Magic prefix ranks (17) / suffix ranks (12), each equally likely | 29,979 / 44,869 | | uniform | | ok; chi2 26.7 < 39.2, 10.0 < 31.3 |
| Rare affix count 3 / 4 / 5 / 6 | 40,000 | | 40 / 35 / 18 / 7% | | ok; chi2 1.6 < 16.3 |
| Cinders at ilvl 4 (1000 / 800 / 640 / 512 / 410) | 60,000 | Soot 0.2942 | 0.2974 | ±0.0075 | ok; chi2 5.1 < 18.5 |
| sockets: Plain chance; count at ilvl 15 (1-4 even) | 40,000 / 10,036 | 0.2509 | 0.25 | ±0.0087 | ok; chi2 1.9 < 16.3 |
| end to end, 840 trash kills x 20 (ilvl 3) | 16,800 | equipment 0.1237 / kill, Cinders 0.0063 | 0.12 / 0.006 | ±0.010 / ±0.0024 | ok |

End to end that is 104 equipment drops, 5.3 Cinders and 3.5 gems per 840 trash kills (plan: 100.8, 5.04, 3.36).

### Screenshots (virtual display, software Vulkan; `tools/capture/capture_m1b.tscn`; kept outside the repo)

The start square (chest, Brannoc, stash), drops with labels and beams, Banked Fire in the hand from the side
(still and mid-swing), the inventory with a Rare's tooltip, Brannoc's stock, the Hearth-Pot, the skill-slot
chooser, the character sheet. Looked at: labels are legible and coloured, the lancet reads as held, the screens
lay out without overlap at 1280 x 720.

## The Leech Bolt feel pass (follow-up, 2026-11-28)

The owner played `b181021`: checks 1-4 passed; his one complaint was "Leech Bolt might feel flat". This pass
changes only what a bolt looks and sounds like. **Balance did not move**: 6-10 Blood, 2 casts a second, 22 m,
free, +2 Warmth at the hit, level 1 trash in 3-4 bolts (`test_combat`, unchanged, passes). Hit-stop is unchanged;
there is no camera shake.

**Play it:**
```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m1b/loot-loop && tools/play.sh
```
(The branch is checked out in the agent's worktree, so a plain `git checkout m1b/loot-loop` fails in the owner's
folder.)

**One switch:** `Tuning.combat_feel` (on by default), F9, or Options, "Combat feel". Off turns every piece below
off at once, including on bolts already in flight, and the bolt goes back to M1a's round 26 m/s sphere from the
body. Drop sounds are not part of it.

What each item became (`systems/combat/combat_feel.gd`, one pooled node; `systems/sound_bank.gd`):
1. **Sound.** Every sound is a named slot ([SOUNDS.md](SOUNDS.md)): a file named for the slot in
   `assets/sounds/` wins; else the slot's recorded takes (one at random per play); else a code-made stand-in.
   Volume, base pitch and per-play pitch variation per slot live in one table. **Recorded files from the owner's
   three Kenney packs** (CC0; 35 files committed, each with a `CREDITS.md` row and the pack's `License.txt`
   beside it): Leech Bolt hit `impactSoft_medium` (5 takes), kill `impactSoft_heavy` (5), basic attack swing
   `drawKnife` (3) and hit `knifeSlice` (2), Clot Shards hit `impactGlass_light` (5), dodge `cloth` (4), enemy
   death `dropLeather` pitched x0.85, hero hit `impactPunch_heavy` (5), footsteps `footstep_snow` (5, every
   1.6 m). **Still code-made** (nothing fitted): the Leech Bolt cast, the wisp, the Clot Shards throw, Raise
   Thrall, Red Mist. Every combat slot peaks at least 3 dB under the Rare drop (tested). The drop sounds are
   unchanged. Under the Dummy driver (every test, bench and capture) sounds are logged, never played.
2. **The leech.** Each Leech Bolt hit sends a red ember from the enemy back to the hero on a small arc in
   `Tuning.wisp_time` (0.3 s); when it lands the Warmth bar glows for 0.18 s and the `wisp` slot plays. Warmth is
   still granted at the hit.
3. **The projectile.** The logical shot is unchanged (same start, height, radius and walls), but it is *drawn*
   from the hand (the gear view's right-arm attachment) and eases onto the flight line in 0.12 s; it is a capsule
   stretched along its flight (`bolt_stretch` 2.2), with a fading cone trail (`bolt_trail_length` 2.4 m) and a
   small red OmniLight (`bolt_light_energy` 1.6, range 3.5 m). Speed with the feel on: `bolt_speed_feel` 33 m/s
   (off: `projectile_speed` 26). Clot Shards share the trail (shorter).
4. **The cast.** A red additive flash and a light pulse at the hand (0.09 s), and the hero's model (never the
   body) kicks back `recoil_distance` 0.12 m over `recoil_time` 0.12 s. The bolt still leaves on the press.
5. **The impact.** The enemy's *model* flinches along the bolt (`flinch_distance` 0.18 m, `flinch_time` 0.16 s;
   the body, its AI and its attack are untouched); a blood splash decal, long along the bolt, goes down (own pool,
   fades in 8 s); a 0.08 s light flash. On a kill: two blood bursts, a brighter flash, a bigger splash, and the
   body turns to fall back along the bolt and slides up to `kill_slide` 0.6 m that way while the death clip plays
   (dying bodies are out of the AI and collision; walls stop the slide). Clot Shards share the flinch and the fall.

**Pools** (made once, nothing per cast or hit): 16 trails, 8 bolt lights, 6 flash lights, 4 hand flashes, 16
wisps, 12 splashes, 24 flinch and 12 fall slots, 8 sound players. A bolt that finds every light busy flies without
one (counted; zero in the 10 s split test).

**Tuning** (all visual or sound; no rule reads them): `combat_feel` true, `bolt_speed_feel` 33.0, `bolt_stretch` 2.2,
`bolt_trail_length` 2.4, `bolt_light_energy` 1.6, `recoil_distance` 0.12, `recoil_time` 0.12, `flinch_distance`
0.18, `flinch_time` 0.16, `kill_slide` 0.6, `wisp_time` 0.3, `footstep_every` 1.6.

**Tests:** `tools/tests/test_feel.tscn` (65 checks): the bolt drawn from the hand while the logical shot is
unchanged, its trail, light and stretch, the flash and recoil (body unmoved), **one wisp per hit**, Warmth at the
hit, the pulse about 0.3 s later, the flinch and its settling, the splash, the hit still 6-10 x 1.05, the kill
fall (slide and facing), **each action's sound slot under the Dummy driver** (basic swing and hit, bolt cast, hit,
kill, wisp, shards throw and hit, raise, mist, dodge, death, hero hit, footsteps), **the pools under a 10 s hold
with The Last Wick's split** (60 bolts: no pool grows, every bolt lit, everything back in its pool after),
**the F9 switch** (everything off at once, in flight too; 26 m/s, no wisp, flash, flinch, splash or sound; back on;
the Options switch), and the sound slots (every table file exists, is credited and has its licence beside it;
takes picked at random; **a file named for the slot, written by the test to a `user://` folder, is chosen over
the table**; volume and pitch apply to it; drops unchanged; every combat slot at least 3 dB under the Rare).
Every earlier test passes unchanged.

**Bench** (dense fight, 150 enemies, preset b, the hero holding Leech Bolt into the mob, 2 bolts a second, every
bolt hitting; `tools/bench/bench.tscn -- scenario=dense ... shards=0 bolts=1 feel=1|0`; three runs each,
interleaved; raw in the agent's evidence):

| feel | frame avg (runs) | frame p95 (runs) |
|---|---|---|
| on | 3.64 / 3.66 / 3.67 | 4.42 / 4.39 / 4.40 |
| off | 3.64 / 3.63 / 3.67 | 4.26 / 4.29 / 4.36 |

**The pass costs about 0.02 ms on average and about 0.1 ms at p95** (CPU, headless). Its GPU cost (lights, trails,
decals) is not measured: headless renders nothing.

**Screenshots** (virtual display): a bolt in flight (stretched, trail, red light on the snow) and an impact with
the wisp on its way back, in the agent's evidence folder.

**Inventory and menu sounds** (second commit, not behind F9): gold, picking up, placing, equipping, socketing,
stoking, the chest and stash opening and closing, the menu opening and closing, tab and panel switches, selects
and refusals, all from the RPG and Interface packs through the same slots (33 more files; list in
[SOUNDS.md](SOUNDS.md)). `test_inventory` checks each one fires on its controller action (12 new checks).

**Could not judge:** whether any of it *feels* better, how the sounds sound (none was heard; recorded files were
chosen by name, length and measured level), whether the volumes sit well together on real speakers, the lights'
and trails' GPU cost and look on the RTX 2070 (software rendering only), and whether the wisp reads in a dense
pack.

## Bench: do drops cost frame time?

`tools/bench/run_m1b_bench.sh` (headless, `--fixed-fps 60`, 480 warm-up + 600 measured frames, two runs per row,
interleaved; `drops=1` rolls the drop table on every kill and puts drops on the ground with labels and beams).
ms of main-thread CPU per frame, preset b, 150 enemies:

| scenario | drops | frame avg | frame p95 (runs) | process avg | physics avg | kills / s | drops / s | on the ground / labels (end) |
|---|---|---:|---|---:|---:|---:|---:|---|
| ring | no | 2.88 | 4.38 (4.43 / 4.34) | 1.03 | 1.12 | 24 | - | - |
| ring | yes | 2.89 | 4.33 (4.34 / 4.33) | 1.02 | 1.13 | 24 | 4.6 | 84 / 83 |
| dense | no | 4.67 | 5.99 (5.96 / 6.02) | 1.60 | 2.12 | 66 | - | - |
| dense | yes | 4.76 | 6.25 (6.28 / 6.23) | 1.61 | 2.17 | 65 | 11.8 | 150 / 149 |
| dense, life 960 | no | 5.06 | 6.02 (6.02 / 6.02) | 1.44 | 2.64 | 4 | - | - |
| dense, life 960 | yes | 5.16 | 6.10 (5.98 / 6.22) | 1.46 | 2.70 | 3 | 0.7 | 12 / 12 |
| summoner (16 Thralls, 40 corpses) | no | 4.75 | 5.92 (5.90 / 5.94) | 1.76 | 1.99 | 45 | - | - |
| summoner | yes | 4.81 | 6.31 (6.15 / 6.48) | 1.79 | 2.01 | 44 | 8.4 | 147 / 146 |

- **Drops cost about 0.1 ms on average and 0.1-0.4 ms at p95**, at drop rates 10-20x real play (the dense row
  makes 12 drops a second and keeps the 150-drop cap full). At a realistic kill rate (life 960: 0.7 drops a
  second) the difference is inside the run-to-run noise.
- **The absolute numbers are higher than M1a's table** (dense b 4.67 / 5.99 against 3.91 / 4.66) because the PC
  was busy during this run (load average about 8: Telegram, browsers). A same-session A/B against `main`
  (e43a627) without drops gave dense 4.61-4.83 ms (main) and 4.75-4.92 ms (M1b), ring 2.86-2.97 and
  3.01-3.08: **the M1b code without drops is within noise of M1a**, about +0.1 ms.
- Not measured: the GPU and render-thread cost of up to 150 Label3D labels and additive beams (headless renders
  nothing), and audio mixing (the dummy driver; drop sounds are not played under it, see below).

## Where the plan disagreed with itself or with this brief (reported, not redesigned)

1. **Frozen vs. M1b's Hearth-Pot.** M1b asks for "the full drop roll (§6)", whose step 3 is Frozen, but its
   Hearth-Pot has only Kindle Up and Brighten (Thaw is not listed; Frozen drops are an M4 "never cut"). Built
   the step and the thaw rules and tested them; set the in-game chance to 0 so nothing drops that cannot be
   used. Tinder is sold, as the brief asks, with nothing to burn yet.
2. **Check 4's wrong order needs a second Tallow.** The seeded chest has 1 Tallow and 4 Soot: one Soot and the
   Tallow make Banked Fire, three Soot make the Peat of check 5. The wrong-order test in a second lancet needs
   one more Tallow and Soot from drops (on the strip Tallow is about 1 Cinder in 4, and a trash kill drops a Cinder about 1 time in 170). Added F8
   (a Tallow and a Soot) as a debug drop, and the playtest sheet says so.
3. **"Brannoc restocks one" vs. "restocks after 5 minutes away".** The guaranteed 2-socket lancet replaces itself
   the moment it is bought; the rest of his stock follows the 5-minute rule.
4. **Banked Fire's "+5-13% damage"** is treated as "+% damage" (it reaches spells), because the plan's own sum
   (+16-24% to Blood spells) needs that; §4.2 also lists Forgings in the attack bracket's "enhanced weapon
   damage". For the basic attack it counts once, as "+% damage".
5. **Labels: View / Back vs. M1a's Back = crowd-mode debug.** Followed the plan; crowd mode stays on F2.
6. **The inventory on a gamepad**: the plan's pad table has no inventory button. Start opens the menu on the
   inventory (Diablo IV's pad does the same); the inventory does not pause (§4.1, PROPOSED), the other tabs do.
   Keyboard: I (the brief's "I or Tab"; §3 keeps Tab for the map).
7. **Unstated, chosen as placeholders**: ring and amulet base level 1; rings and amulets drop at least Magic (as
   in Diablo II: a Plain ring would have no stats); a Fine Clay Vessel becomes Plain (nothing to enhance); Blood
   and Warmth potions drop evenly; a Fireside Draught fits any belt column; required level = the base's, its
   Cinders' and its Forging's (no stat requirements: the plan gives none); prices (value = (6 + 4 x base level) x
   quality + 10 a socket + 6 an affix; Brannoc sells at 5x); unarmed basic attack 1-2; "in combat" = a blow
   in the last 4 s or an awake hostile within 15 m; at most 150 drops on the ground; gem grades by ilvl
   (Rough 55 / Cut 30 / Bright 15% from 30, Rough 70 / Cut 30% from 12).
8. **A new hero starts with the Plain Gutting Lancet**, so Leech Bolt is x1.05 from level 1 (§4.2's reference
   gear says 0% at level 1, but check 6 starts from a plain lancet). Leech Bolt still kills level 1 trash in 3-4
   bolts every time (`test_combat`).

## Not checked (needs the owner)

- **A real gamepad**: every press in the tests is a real joypad event, but on a private device id with no
  controller in hand. Unchecked: stick-repeat speed in the grid, LT / RT as panel switches (trigger threshold),
  whether A on an item near an enemy feels right.
- **Real fps and GPU time** with labels and beams (up to 150 Label3D and additive beams in the fog).
- **Sound through speakers**: whether a Rare is recognisable by ear, and the volumes. (Under the dummy driver the
  game logs the sound a drop would play but does not play it: with `--fixed-fps` the dummy driver never frees a
  finished sound, which showed as a leak at exit.)
- **Feel**: is loot exciting, is the inventory comfortable on a pad, is the skill swap clear, Leech Bolt.
- The 1600 x 900 window and 1440p (seen at 1280 x 720 on the virtual display only); Wayland.

## Risks that could change M2

1. **Attachments need hand bones.** The Kenney rig has none, so the weapon sits on the arm bone with an offset.
   M2 / M3 models should come with hand sockets (or the pipeline adds them), or every weapon will need hand-tuned
   offsets per rig.
2. **Labels and beams in M2's night, fog and Whiteout**: Label3D draws over everything and the beams are additive
   cylinders; both untested on the RTX 2070 and against the new lighting. Readability of white labels on snow
   is the first thing to look at.
3. **Crowd headroom**: dense p95 sat near 6 ms in this (loaded) session; drops add 0.1-0.4 ms at p95 at worst.
   M2's look adds GPU, not this CPU, but the margin for AI work stays small (M1a risk 2).
4. The inventory screen is drawn with Godot's fallback font in one Control; M2's look test may want a themed UI,
   which is a rewrite of the drawing only (the cursor logic is separate and tested).
