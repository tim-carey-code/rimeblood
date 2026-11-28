# M1a results: combat feel

Date: 2026-11-28. Branch `m1a/combat-feel` (from `m0/engine-spike` at f8f226a). Godot 4.7.2-stable,
Forward+, Jolt physics, typed GDScript. Built and measured by an agent on the owner's PC (Intel Core Ultra 7
270K Plus, 24 threads), **headless or on a virtual display only**: no GPU numbers, no gamepad, no play feel.
Those are the owner's checks ([PLAYTEST.md](PLAYTEST.md)).

## What M1a is

A grey-box combat strip you can play from level 1 to 4 in a few minutes:

- **The strip** (`scenes/main/strip.tscn`, built by `tools/build_strip.gd`, now the main scene): a 40 x 120 m
  road. A fire at the start (rest: life, Warmth and the potions by the fire come back, every pack respawns,
  the game saves). Three packs of 6 Hollowed (level 1), two of 7 (level 2), 5 Frostjaw Hounds (level 2), a
  champion pack of 3 Hollowed (level 3), and **Oskel Coldmouth**, a unique Hollowed (level 3, Swift and
  Shattering) with 4 Swift minions. 45 enemies in all. Wrecked sledges, drifts, rocks, a broken wall with a
  14 m gap, and a far end. Packs wait until you come within 13 m, then wake together.
- **The Leechwright** (GAME_PLAN §4-§5): Life, Warmth (2% a second), XP and levels with the plan's
  formulas; 5 stat points and 1 skill point a level, placed by hand (character sheet and skill tree, all
  three tabs shown, only the M1a skills take points); the basic attack (a stub Gutting Lancet, 2-5, +1
  Warmth a hit); **Leech Bolt** (free rank), **Clot Shards**, **Raise Thrall**, **Red Mist**; the **dodge
  roll** (4 m in 0.35 s, invulnerable for the first 0.2 s, 2 charges back 2.5 s after use); **R3 lock** (best
  target in a 60° cone within 20 m, unique over champion over normal within 1.5x the nearest's distance;
  a right-stick flick switches; R3 again or 25 m releases; on a kill it jumps to the next enemy within 8 m).
  Aimed skills and Thralls go to the lock; Red Mist and the dodge follow the left stick, never the lock.
- **Potions:** a 1-row belt (2 Blood, 2 Warmth columns), Small draughts heal over 2 s, a second adds to the
  pool, not the rate; every 25 kills puts one Small draught in an empty column (boss-summoned monsters
  would count for nothing; there are none yet). Four potions wait by the fire; walking over one picks it up.
- **Enemies:** the Hollowed (rag-wrapped melee, 5% of R(L) every 1.8 s, 3.5 m/s, a lunge at a hero standing
  still), Frostjaw Hounds (3.5% every 1.0 s, 7 m/s), champions (x3 life, x1.7 damage, blue, 10% larger, 15%
  faster), the unique (x6 life, x2 damage, gold, name and life bar at the top of the screen). Each blow has a
  **readable tell**: the attack clip winds up for 0.5 s (hounds 0.3 s) while the body glows cold cyan; the
  blow lands only if the target is still in reach, so stepping out or rolling avoids it. Hits flash the
  body. The dead play their death clip, then become **static corpses** (cap 40, the oldest goes first).
- **Thralls:** Raise Thrall wakes a corpse within 10 m (2 Thralls at rank 1, 40% of R(L) life, 5-9 every
  1.2 s). They attack your locked target within 15 m, else the nearest enemy that hit you or them, else
  follow within 6 m; past 20 m they come back, past 30 m they teleport to you. **F4** (or Options) is the
  minion spike: Raise Thrall fills the hard cap of 16.
- **Death:** you lose 10% of carried gold (Tier I: no XP; Tiers II and III would take 4% or 8% of the next
  level's XP, never a level), the enemies forget you and walk home, the unique heals, and you come back at
  the fire after 2 s with full life and Warmth and everything else kept. There are no drops in M1a, so the
  hero starts with 200 gold to have something to lose.
- **Saving:** one slot, JSON with `save_version` 1, written to a temporary file then renamed, 3 backups, a
  fixture (`tools/tests/fixtures/save_v1.json`). Saves on rest, on death, on closing the menu, on quitting.
  Level, XP, stats, points, skill ranks, belt and gold.
- **Feel:** hit-stop (50 ms, once per cast, at most 4 a second, only on hits of 25%+ of the target's life or
  elite kills, plan §9; a toggle), damage numbers (F6 or Options), blood decals that fade after 30 s, blood
  bursts. Level blocks between the camera and the hero turn see-through (the camera never hides the hero).
  Camera per plan §3: 55° pitch, 45° diagonal, 16 m, FOV 45.
- **The masked Leechwright (owner, 2026-11-28):** the class wears a cracked porcelain mask under the hood,
  with no facial animation and no face rig. The grey-box hero is the Kenney mini character in a dark-red
  coat with a pale porcelain shape on its head bone; the full art brief is in
  [planning/ART_DIRECTION.md](planning/ART_DIRECTION.md) (text only: the concept images stay out of the repo).

Placeholder art is only what was already committed: the KayKit Skeleton Minion (Hollowed, champions, the
unique and Thralls, tinted per family) and the Kenney mini characters (the hero; the zombie as the hound
stand-in). Nothing was downloaded or bought.

### Deliberately stubbed or left out

- **Sounds:** none (no audio files may be fetched for M1a; procedural placeholders were not made). The plan's
  M1a "placeholder sounds" are not done.
- **Tova and the stash stub** (plan's M1a map): left out, as this milestone's brief says no NPCs.
- **Loot, gold drops, inventory, items:** M1b.
- **Skills beyond the four:** Clot Shell, Red Thaw, Open Vein, Heartburst, Spine Wall and Raise Wailer show
  in the tree as "arrives in a later milestone".
- **Hounds are humanoids** (the 7-bone Kenney zombie, scaled down and sped up): no quadruped is committed
  (the quadruped gate has since passed, below; building the hound is later work).
- **Champion affixes:** champions have none. The plan's cut order mentions "the champion's second affix",
  but §7 gives champions no affixes; the unique has its two.
- **Respec, the corner map, item labels, remapping:** not in M1a.
- The unique's Shattering shards hit for the unique's own blow (10% of R(3)) within 3 m after a 0.8 s
  yellow-white ring; the plan gives the tell, not the damage.

## Verification (all by agent, all headless or on a virtual display)

`tools/run_tests.sh`: the import check and **9 test scenes, 282 checks (after the owner-decision commits), 0 failures, 0 script errors, no
engine ERROR lines, in about 13 s**; run twice on the final commit with the same result. New in M1a:

| Test | What it proves |
|---|---|
| `tools/tests/test_rules.tscn` (60 checks) | The plan's formulas: life 76 and Warmth 61 at level 1, XP 60 / 840 / 23,100, T(L) and R(L), variant multipliers, the §5 and §7 worked sums (Open Vein 49.6, Clot Shards 22.8, Leech Bolt 14.7), Defence (the new formula) and its caps, the ladder with Defence at levels 1, 20, 45 and 70, Thrall counts by rank, Red Mist's cost and range, skill-point gates and rank caps, the belt and the 25-kill refill, the death penalty by tier; saving: round trip, 3 backups, no leftover temp file, the version 1 fixture loads, an unknown version or a corrupt file is refused and changes nothing |
| `tools/tests/test_combat.tscn` (70 checks) | Each mechanic on the strip: the basic attack (and its Warmth; a click on an enemy walks into reach and holding the button keeps attacking; the stick cancels the walk), **Leech Bolt kills level 1 trash in 3-4 hits every time (24 trials: 14 x 3, 10 x 4, average 3.4)** and returns 2 Warmth, Clot Shards (3 shards, pierce, the fan, one hit per target per cast, 2 Warmth), Raise Thrall (needs a corpse, uses it, 12 Warmth, 2 at rank 1, attacks the locked target and not another, the F4 spike raises 16), Red Mist (9 m in 0.25 s through 3 enemies hitting and slowing them, 8 Warmth, a wall stops it, it follows the stick with a lock on), the dodge (4 m, follows the stick not the lock, 2 charges, recharge, a blow in the first 0.2 s does nothing and one after hurts), enemy tells (wind-up before the blow, 0.5 s, the cold glow on and off, stepping out avoids the blow), the lock rules (unique over trash, the 1.5x rule, flick, jump on kill, break at 25 m), enemies keeping apart, the hero pushing out of a surrounding pack, potions over time and the drink button (next draught, left to right), the dodge and Red Mist towards the cursor on keyboard and mouse, Shift + left mouse attacking in place, hit-stop limits, see-through occluders, far-tier shadows |
| `tools/tests/test_playthrough.tscn` (37 checks) | A scripted level 1 hero clears the road with all five abilities, dodges, locks with R3 and places every point by hand; **reaches level 2 after 7 kills, level 3 after 32, level 4 after 70 (two clears with a rest between; 614 XP a clear)**; kills the champions and the unique; potion refills arrive every 25 kills; dies (10% gold, no XP, enemies forget, back at the fire with full life after 2 s); the save on disk matches; a fresh load of the strip brings the same hero back |
| `tools/tests/test_smoke.tscn` (16 checks) | The main scene as the game starts it (preset b, 45 enemies), every enemy and the far end reachable on the navmesh, 900 frames driven through the real input actions (hold skill 1, basic attack, lock, dodge, belt, the menu opens, pauses and closes; a button held while the menu closes does not fire) |

The M0 tests were updated, not weakened: the input map is checked against the Diablo IV layout (R3 bound once, to `lock`; no W, A, S or D; holding D does not move; holding the left mouse button walks towards the cursor and follows it); the mouse keeps facing after 3 s with no input (the M0 review's 1.5 s reset is gone) and a gamepad touch hands facing back to the sticks; enemies
die through their death clip into corpses; the far tier draws off-screen enemies whose shadow is on screen.

**The game runs headless:** `godot --headless --audio-driver Dummy --fixed-fps 60 --path . --quit-after 900 -- save=off`
runs the main scene for 900 frames with no errors or warnings (and the smoke test does the same with input).

**Screenshots** (virtual display, software Vulkan, `tools/capture/capture_strip.tscn`; kept outside the repo
with the agent's evidence): the fire, a fight with Leech Bolts and blood, Thralls beside corpses, the
champions, the unique with its name, affixes and bar, the skill tree and the character sheet.

## Bench: is the crowd still inside 6 ms?

`tools/bench/run_m1a_bench.sh` (headless, `--fixed-fps 60`, 480 warm-up then 600 measured frames, every row
run twice interleaved; raw: `docs/m1a/cpu_m1a.jsonl`). The bench now uses the M1a crowd: enemies wind up and
land blows on the hero (who cannot die in the bench), hit flashes, death clips, static corpses (cap 40),
damage numbers and blood decals. It kills with M0's area burst (6 m every 0.6 s, enemy life 160 = 4 bursts)
so rows stay comparable with M0. ms of main-thread CPU per frame:

| scenario | enemies | preset | options | frame avg | frame p95 (each run) | physics avg | process avg | navigation avg | alive / within 14 m / attacking | Thralls / corpses | kills per s |
|---|---:|---|---|---:|---|---:|---:|---:|---|---|---:|
| ring (M0's) | 150 | a | skeleton_minion | 3.07 | 3.45 (3.48 / 3.43) | 1.20 | 1.13 | 0.21 | 138 / 78 / 6 | 0 / 40 | 21 |
| ring (M0's) | 150 | b | skeleton_minion | 2.32 | 3.04 (3.07 / 3.01) | 0.90 | 0.85 | 0.19 | 138 / 76 / 6 | 0 / 40 | 21 |
| ring (M0's) | 150 | c | skeleton_minion | 2.31 | 3.16 (3.28 / 3.04) | 0.88 | 0.90 | 0.19 | 138 / 77 / 6 | 0 / 40 | 21 |
| ring (M0's) | 150 | b | hollowed | 2.34 | 3.10 (3.11 / 3.10) | 0.93 | 0.84 | 0.19 | 136 / 73 / 6 | 0 / 40 | 24 |
| **dense** | 150 | a | hollowed | 3.86 | 4.54 (4.48 / 4.59) | 1.87 | 1.26 | 0.21 | 118 / 118 / 8 | 0 / 40 | 67 |
| **dense** | 150 | **b** | hollowed | **3.91** | **4.66** (4.65 / 4.67) | 1.88 | 1.30 | 0.22 | 119 / 119 / 8 | 0 / 40 | 66 |
| **dense** | 150 | c | hollowed | 3.93 | 4.81 (4.88 / 4.75) | 1.85 | 1.35 | 0.22 | 119 / 119 / 8 | 0 / 40 | 66 |
| dense | 150 | b | life 960 (3 kills a second) | 4.18 | 4.81 (4.79 / 4.82) | 2.28 | 1.15 | 0.24 | 148 / 148 / 8 | 0 / 5 | 3 |
| dense | 150 | b | no enemy collision | 3.46 | 4.62 (3.78 / 5.47) | 1.34 | 1.36 | 0.22 | 120 / 120 / 9 | 0 / 40 | 63 |
| dense | 250 | b | hollowed | 6.77 | **7.99** (7.90 / 8.08) | 3.44 | 2.14 | 0.33 | 212 / 212 / 9 | 0 / 40 | 80 |
| **summoner** | 150 | a | hollowed | 3.84 | 4.48 (4.48 / 4.47) | 1.67 | 1.42 | 0.25 | 128 / 126 / 43 | 16 / 40 | 45 |
| **summoner** | 150 | **b** | hollowed | **4.02** | **4.83** (4.70 / 4.96) | 1.78 | 1.48 | 0.25 | 128 / 128 / 38 | 16 / 40 | 46 |
| summoner | 100 | b | hollowed | 2.70 | 3.27 (3.22 / 3.31) | 1.12 | 1.03 | 0.18 | 84 / 83 / 29 | 16 / 40 | 33 |

Scenarios: **ring** is M0's (spawns and respawns 16-32 m out, the hero walks a circle). **dense** spawns and
respawns 2-9 m from the hero, so the whole crowd is inside the near band and the far tier is empty; the
hero also fires Clot Shards twice a second into it. **summoner** is dense plus 16 Thralls fighting beside the
hero (made sturdy so the count stays 16) and 40 static corpses on the ground (the cap).

What it shows:
- **The honest dense fight: 3.9 ms average, 4.7 ms p95 at 150 under the default preset b**, against the
  6 ms p95 crowd budget from M0. About 26 µs per enemy per frame (M0's placeholder crowd: 20 µs).
- **The summoner case (16 Thralls + 40 corpses + 150 enemies): 4.0 ms average, 4.8 ms p95. It fits the
  6 ms budget** with about 1.2 ms to spare at p95. At the plan's spike size (100 enemies): 2.7 / 3.3 ms.
- **In a dense fight b saves nothing over a** (everyone is near and on screen) and **c saves nothing over b**,
  as M0's review predicted. b stays the default (it is also the fastest in M0's owner GPU run); c stays
  behind F2.
- **Enemy-enemy collision** costs about 0.45 ms on average at 150 packed (3.46 vs 3.91 ms); the p95 of the
  no-collision row is noisy (3.78 / 5.47 between runs). One saving was taken: a body standing still and not
  touching the hero skips its physics step (dense p95 5.8 -> 4.7 ms).
- **250 in a dense fight is over the budget (8.0 ms p95).** Still under the 16.6 ms frame, but 250 packed
  round the hero is above the plan's density (30-45 on screen at peak).

What the scenario leaves out (so the real numbers will be higher):
- **Rendering's CPU work** (headless renders nothing; M0's owner run: 0.4-0.6 ms at 150) and **all GPU
  cost**: not measured in M1a. The corpses (one MultiMesh per family), decals, damage numbers and the glow
  materials have not been on the RTX 2070.
- The kill rate in the dense rows is very high (about 66 a second: everything within the 6 m burst dies
  every 2.4 s), so death clips, corpse rebuilds and respawn path queries are over-represented; the life 960
  row (3 kills a second, closer to play) costs about the same in total but more in movement.
- One enemy family on one rig; no ranged enemies, casters, projectiles from enemies, status effects other
  than Red Mist's slow, boss moves, or line-of-sight checks. Thralls in the bench never die, so no re-raising.
- Flat ground and a small navmesh (the arena: 218 polygons; the strip: 177).

## The two animation questions

Asked of a helper with the files already on disk (no new downloads); full report `docs/m1a/anim_gates.md`.

- **Quadruped (the Sledge-Hound): YES** (after the owner downloaded the pack, 2026-11-28). Quaternius'
  **Ultimate Animated Animals** (CC0 1.0, per the `License.txt` inside the archive; kept outside the repo in
  `~/.local/share/openclaw/rimeblood/downloads/quaternius_ultimate_animated_animals/`) has a Wolf (51 bones),
  Husky, Fox and ShibaInu sharing one clip set: `Gallop` (run), `Walk`, `Attack` (bite), `Idle_HitReact1/2`
  (hit), `Death`, `Gallop_Jump` and `Jump_ToIdle` (pounce), `Idle`, `Idle_2`, `Idle_2_HeadLow`, `Eating`. All
  four import into Godot 4.7.2 and every clip moves the skeleton; the Wolf's clips play on the Fox (56 of 56
  bone tracks), Husky (54 of 56) and ShibaInu (51 of 56; only missing tail bones), and the Husky's on the
  Wolf (54 of 54). One rendered frame shows the gallop, bite, hit and death poses correctly. Not done: the
  Sledge-Hound's special moves have no clips, and retargeting onto a rig from another pack was not tested.
  (Before that, the agent's own fetch from the author's Google Drive hit "quota exceeded" on every file.)
- **Casting clips (the Leechwright): YES.** KayKit's CC0 clips `Spellcast_Shoot` (cast forward),
  `Spellcasting` (a short channel loop), `Spellcast_Long`, `Spellcast_Raise`, and `Spellcast_Summon` (ground
  cast, Skeletons pack only) are on the same 41-bone rig as the Skeleton Minion the game already ships: 57
  of 57 tracks resolve with no retargeting, and through `SkeletonProfileHumanoid` they map 53 of 53 onto the
  minion and drive a 7-bone Kenney rig too. No dedicated self-buff clip (Cheer or Use_Item are the closest).
  Clips import without the loop flag. Checked numerically only, never rendered.

## Where the plan disagreed with itself or with this brief (reported, not redesigned)

1. **Defence versus the damage ladder.** §4.1's D / (D + 40 x attacker level) stopped 43% of a level 1
   Hollowed's blow for an un-geared hero (37 blows to die against §7's 15-29). **Resolved by the owner
   (2026-11-28): the formula changed, the ladder and the Agility rule stay.** See "Owner decisions" below.
2. **Keyboard layout.** §3's keyboard plan and M0's WASD movement could not both hold. **Resolved by the owner
   (2026-11-28): Diablo IV's layout, click-to-move, WASD removed.** See "Owner decisions" below.
3. **Strip size and contents.** The plan's M1a map is 200 x 60 m with 4 trash areas, Tova and a stash stub; this
   milestone's brief says about 120 x 40 m and no NPCs. Built to the brief.
4. **Hit-stop on almost every Leech Bolt at level 1.** §9 stops time for hits of 25%+ of the target's life; a
   Leech Bolt (6-10) is 25-42% of a level 1 Hollowed (24), so nearly every bolt at level 1 earns one (still
   at most 4 a second). Implemented literally; it is a toggle (Options) and an owner question.
5. **Unstated numbers, chosen as placeholders** (all in `systems/tuning.gd` or `data/skills/leechwright.json`):
   Leech Bolt flies at 26 m/s; Clot Shards at 30 m/s for 14 m; Red Mist's slow lasts 2 s and Red Mist gives
   no invulnerability; a cast roots the hero for 0.22 s (the basic attack 0.3 s); the starting weapon is a
   stub Gutting Lancet (2-5, the plan's Homespun lancet damage); the hero starts with 200 gold; with nothing
   in the lock cone, R3 takes the nearest enemy within 20 m; Raise Thrall at its count refuses (Diablo II's
   way) instead of replacing the oldest; monster levels on the strip are 1-2 for trash and 3 for elites, so
   level 2 comes after 7-8 kills, not "about 6" (the plan's 6 assumes level 2 monsters).
6. **Blender:** `AGENTS.md` said it was not installed; the plan says Blender 5.3 is (Flatpak). It is
   (`blender` runs headless; the animation helper used it). Nothing in the game depends on it.
7. **`main`**: this brief said `main` stays at d9f316b, but local and `origin/main` were already fast-forwarded
   to f8f226a (the M0 branch) before M1a started. M1a did not touch `main`.

## Owner decisions, 2026-11-28 (follow-up commits)

### Defence: a new formula

**reduction = D / (D + 250 + 10 x attacker level)**, capped at 75% (constants `Rules.DEFENCE_BASE` and
`Rules.DEFENCE_PER_LEVEL` in `systems/rules.gd`). In words: Defence equal to 250 + 10 x the attacker's level
stops half of a physical hit, and the cap needs three times that. The Agility rule (+2 Defence a point) and
§7's ladder are unchanged.

Why this shape: the plan's version put the whole denominator on the attacker's level (40 x L), so at level 1
the hero's 30 base Defence was huge (43%) and by level 20 it was nothing (4%), while gear scaling was too
weak at the top. A constant (250) keeps base Defence small at every level; a gentle level term (10 x L) still
asks for more armour as monsters level, about as fast as the plan's armour tiers grow (33 / 127 / 310 Defence
for a full Homespun / Raider / Rimeforged set).

Table (Hollowed blow = 5% of R(L) at monster level = hero level; the plan's stat growth for the reference
build, 3 Vitality and 2 Spirit a level, **Agility left at 15**, so 30 Defence without gear; "blows" = blows
from full life to dead, rounded up; §7's ladder for trash is 15-29):

| Level | Life | Blow | No Defence | Un-geared (30): reduction, blows | Old formula, un-geared | Geared: Defence, reduction, blows | Cap (75%) needs |
|---:|---:|---:|---:|---|---|---|---:|
| 1 | 76 | 3.6 | 22 | 10.3%, **24** | 43%, 37 | 53, 16.9%, 26 | 780 |
| 20 | 285 | 15 | 19 | 6.2%, **21** | 4%, 20 | 92, 17.1%, 23 | 1,350 |
| 45 | 560 | 30 | 19 | 4.1%, **20** | 2%, 19 | 206, 22.7%, 25 | 2,100 |
| 70 | 835 | 45 | 19 | 3.1%, **20** | 1%, 19 | 538, 36.2%, 30 | 2,850 |

Geared assumptions (from §6's base table and affixes; the Leechwright holds a vessel, so no shield):
- level 1: Homespun Wool Hood 5, Quilted Coat 12, Mittens 3, Fur Boots 3 = 23, plus 30 from Agility;
- level 20 (Tier I has only Homespun bases): the five Homespun armour pieces (25) with Stout about +30%,
  Soot in the helm and body (+30), plus 30;
- level 45: Raider helm, body, gloves, boots and belt (97) with Stout about +50%, Soot x2, plus 30;
- level 70: Rimeforged pieces (240) with Stout about +78%, the Longhouse Forging on the body (+60% of 110),
  Soot in the helm, plus 30.
- **Heavy investment at 70** (a Rimeplate Targe too, Stout +90% everywhere, 100 points in Agility, Hardened
  Blood rank 20 for +120% Defence): about 2,010 Defence, 68%, 58 blows. The 75% cap needs 2,850 against a
  level 70 attacker, so it takes that plus set bonuses (Snowblind +20%, the Saltwick Watch +25%), or fighting
  lower-level monsters.

Other rows of the ladder, un-geared at level 1: a champion's blow (x1.7) takes 14 to kill you (ladder 9-17),
the unique's (x2.0) 12 (ladder 8-15). **One plan mismatch Defence cannot fix:** the lightest trash blow
(3.5% of R(L), the hounds) takes 31 even with no Defence at all, because the level 1 hero's life (76) is
above R(1) = 72; with the new formula it is 34, against the ladder's 29. The heaviest (7%) takes 17. The
tests check the Hollowed row at levels 1, 20, 45 and 70, the champion and unique rows, and the cap
(`tools/tests/test_rules.tscn`).

### Controls: Diablo IV's layout

All bindings are InputMap actions written by `tools/setup_input.gd`; the HUD reads them back
(`systems/bindings.gd`), so a rebind screen later only edits actions (no rebind UI built).

| Action (InputMap name) | Gamepad | Keyboard and mouse |
|---|---|---|
| Move (`move_*`, `move_click`) | Left stick | Left mouse on the ground; hold to keep walking towards the cursor |
| Basic attack and interact (`basic_attack`, `move_click`) | A | Left mouse on an enemy (walks into reach, holds keep attacking) or on the fire |
| Attack in place (`stand_still`) | | Shift + left mouse |
| Core skill, Leech Bolt (`skill_1`) | X | Right mouse |
| Skill 1, Clot Shards (`skill_2`) | Y | 1 |
| Skill 2, Raise Thrall (`skill_3`) | RB | 2 |
| Skill 3, Red Mist (`skill_4`) | LT | 3 |
| Skill 4, empty (`skill_5`) | RT | 4 |
| Dodge (`dodge`) | B (left stick direction) | Space (towards the cursor) |
| Drink the next draught, left to right (`drink`) | LB | Q |
| Lock (`lock`) | R3 | Middle mouse |
| Aim and lock flick (`aim_*`) | Right stick | The cursor |
| Force interact (`interact`) | | F |
| Zoom (`zoom_in`, `zoom_out`) | | Mouse wheel, 11-22 m (it was trivial: one Tuning value) |
| Menu, sheets (`pause`, `character`, `skills_menu`) | Start | Esc, C, K |
| Debug | Back (crowd mode) | F2, F3, F4, F6 |

Removed: WASD, the T lock key, E and R skill keys, and the per-slot belt buttons (d-pad and 1-4): the belt
stays, drunk left to right. Red Mist, like the dodge, goes towards the cursor on keyboard and mouse.

### The quadruped gate: approved and passed

Approved download of Quaternius' Ultimate Animated Animals. The author's only free route (a Google Drive
folder linked from quaternius.com; the author's itch store has no page for this pack) refused every file with
"quota exceeded" for 20 minutes; the owner then downloaded it himself and a copy was inspected. **The gate
passes**: see "The two animation questions" above and `docs/m1a/anim_gates.md`.

## Not checked (needs the owner)

- **Real fps and GPU time** with corpses, decals, the glow materials and Thralls on the RTX 2070 (`tools/bench/run_gpu_bench.sh` still measures the arena, now with the M1a crowd).
- **A real gamepad:** every binding is tested through Godot's input actions, never with a controller in hand
  (right-stick flick feel, trigger thresholds for LT / RT skills, LB drink, B dodge).
- **Play feel:** hit weight, tell readability, dodge timing, Red Mist distance, hit-stop frequency, camera
  distance. The bot proves the rules; it cannot tell if they feel good.
- The 1600 x 900 window: the HUD scales (stretch mode canvas_items), seen only at 1280 x 720 on the virtual
  display.
- Audio (there is none), Wayland, 1440p.

## Risks that could change the milestone plan

1. **The quadruped gate passed** (clips for run, bite, hit, death and pounce, shared across the pack's four
   canines). What remains for M4's Sledge-Hound is the plan's own list: chain lash, sledge drag, harness
   snap and howl have no library clips (code-driven fallbacks or Blender keys), and the look at 2-3x scale.
2. **Crowd budget headroom is about 1.2 ms at p95** (150 packed, with Thralls and corpses) before M2's look,
   more families, ranged AI and status effects. b gives nothing in a dense fight, so savings must come from
   the AI and physics themselves (e.g. cheaper movement for enemies in the second rank) if M2 or M4 goes over.
3. **Defence versus the ladder** (above) changes every survival number in §7.
4. **The keyboard layout** (above) needs an owner decision before M1b adds the inventory and more keys.
