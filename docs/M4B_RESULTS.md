# M4b results: the kit and the Mill

Date: 2026-11-29. Branch `m4b/mill`, from `main` at `80e6609` (M4a merged). Godot 4.7.2-stable. Built and checked by an
agent on the owner's PC, **headless with dummy audio**: no gamepad in hand, no GPU numbers, no sound through speakers,
no play feel. Those are the owner's checks ([PLAYTEST.md](PLAYTEST.md)). Scope: the M4b row of the coordinator's M4 plan
(the rest of the first playable's 10 skills and the movement skill, §5's minion rules, Frostgate Mill and the full
Sledge-Hound fight, relighting gives the waypoint, the second town and the quest skill point, and fight and faint tests).
Nothing from M4c (the Barrows, Skarrow) or M4d.

Finish line (M4_PLAN): *every skill usable by level 6; each path works; beat the Hound at level 8 and see every move.*
All three are met by the automated checks below. The owner still has to confirm them by hand.

## What was built

### 1. The rest of the kit (§5): `13a3096`
- **Heartburst**, **Clot Shell**, **Spine Wall**, **Red Thaw** and **Raise Wailer** use §5's numbers, which live in
  `data/skills/leechwright.json`. With M1a-M2's Leech Bolt, Red Mist, Open Vein, Clot Shards and Raise Thrall, that
  makes ten skills.
- **The movement skill is Red Mist** (M1a, on RB): it follows the left stick or the cursor, never the lock.
- **Gates:** five skills open at level 1 and four at level 6 (Open Vein, Heartburst, Spine Wall, Raise Wailer). Leech
  Bolt's free rank counts as a prerequisite. Unlocking all ten costs 9 placed points, and a new hero has earned 5 by
  level 6. So at level 6 every skill can be learned and slotted, and each path's gate-6 skill can be bought with earned
  points.
- **Clot Shell** absorbs damage before Defence does, and no slows land while it holds.
- **Spine Wall** stops hostiles but lets the hero through. It is an avoidance obstacle, and touching it hurts every 0.5 s.
- **Wailers** are ranged minions on the Rime-Caller's rig, tinted red. They have their own count (1/2/3/4 at ranks
  1/6/12/18) and share the hard cap of 16 minions.
- Every new skill has its own sound slots (`systems/sound_bank.gd`, `docs/SOUNDS.md`).

### 2. Minion AI (§5): `1964cf9`
Thralls and Wailers follow the same rules:
- They lock onto the R3 target within 15 m and ignore it beyond 15 m.
- With no lock they only fight enemies that hit the hero or a minion.
- They follow the hero within 6 m, drop their foe past a 20 m leash, and are teleported beside the hero past 30 m.
- They draw blows from nearby hostiles.

### 3. The paths: `21fdf34`
`test_paths` builds §5's Drain, Wall and Choir paths at level 10 with the reference gear and sets each against a
level 10 champion (199.7 life):

| Path | Key number (matches §5) | Kill time |
|---|---|---|
| Drain | Open Vein 49.6/s, Leech Bolt 14.7, Heartburst 24.8 | 4.0 s |
| Wall | Clot Shard 22.8 (rank 6, +5% per placed Spine Wall point), Spine Wall 29.0 a tick | 2.0 s |
| Choir | 3 Thralls and 1 Wailer | 5.7 s |

All three paths kill within the bench rule of 1.5 × Drain's time. To match §5's synergy table, Clot Shards gained
**+5% per placed Spine Wall point**.

### 4. Frostgate Mill and the Sledge-Hound: `32f4aee`
- **The mill** is a level 7 stronghold (`scenes/zones/frostgate_mill.tscn`, `scripts/world/zones/frostgate_mill_layout.gd`).
  - Blackpine Wood's pass is now open, and the mill loads in the background the way M4a's edges do (no fade).
  - The climb holds 60 trash and the yard holds none.
  - The yard has the cold great fire, the frozen water wheel, Edda's place, the stash and the waypoint.
- **The Sledge-Hound** (`scripts/enemies/sledge_hound.gd`) is a "boss" variant with 35 × T(7) = 1,658 life, ×25 XP
  (650) and the mini-boss treasure class. It uses M3's clips and §7's fallbacks. Its moves:
  - the bite pair and the chain lash;
  - the sledge drag, which spills corpses;
  - the **harness snap at 50%**: phase 2 is 25% faster without shortening any tell, and the sledge stays behind as cover;
  - the pounce;
  - **howls at 40% and 20%**, each bringing 4 hounds (these don't count towards potion refills);
  - circle and rush.

  Blows follow §7's ladder (16/24/30% of R(7)). Tells last at least 0.6 s for blows of 15% or more and 0.9 s for 25% or
  more. No move plays three times in a row, and there is no idle gap over 2.5 s. Decals and sounds come with the moves.
  If the hero dies, the boss resets at once.
- **Relighting** is refused while the hound lives. After it dies, pressing A at the cold fire relights it and gives:
  - **a quest skill point** (§4.1), once only;
  - **the mill's waypoint**;
  - **the second town**: a resting fire, **Edda the miller** (she heals and sells draughts) and the stash.
- **Saves** are now **v4**, which adds quests (`sledge_hound_slain`, `frostgate_relit`). The v3 fixture migrates and a
  new v4 fixture loads (`test_saves_world`). After a reload
  the hero wakes at the mill with its fire burning, and the hound does not come back.
- **Play entries:** `tools/play.sh mill` (its own save slot, `user://saves/m4b/`) and `tools/play.sh hound_fight` (a
  level 8 hero at the foot of the climb, never saved).

### 5. The owner's Mixamo hero clips: `20c4ff7`, `57f9b72`
- The pipeline retargets eight of the owner's Mixamo clips onto the Leechwright: burst, ground, raise and buff (§5's
  C3-C6), plus the dodge roll, drinking, a heavy hit and a hurt idle.
- It reads them in place from `~/Downloads/mixamo/hero`. The raw FBX files are **never committed**, and CREDITS has the
  row.
- Skills, the dodge, potions and heavy blows play these clips. `tools/art/render_hero_clips.py` renders them for review.

### 6. Fixes along the way
- `7be9537`: `test_skills_m4b` lets `clear()` free its dummies. A `queue_free` had left a stale crowd entry that
  crashed the HUD at exit.
- `9cf797d`: the HUD shows a hunting boss's name and bar in a boss colour (red-orange) whenever it is within 25 m, with
  no lock needed. `test_hound_fight` gained a check for this.

## Verification (all by agent)

**Full suite, run twice** (`tools/run_tests.sh`: the import check plus every test scene, headless, `--audio-driver Dummy`):

| Run | Steps | Checks | Failures |
|---|---|---|---|
| 1 | 32 | 1,306 | 0 |
| 2 | 32 | 1,306 | 0 |

The two runs' outputs are identical. M4a ended with 1,088 checks.

New M4b tests:

| Test | Checks | What it shows |
|---|---|---|
| `test_skills_m4b` | 75 | §5's data for the five new skills; gates, prerequisites and points (all ten usable by level 6); each skill's behaviour; the minion cap of 16; all ten cast from a button; the Mixamo clips play |
| `test_minions` | 21 | every §5 minion rule, for Thralls and for Wailers |
| `test_paths` | 16 | Drain, Wall and Choir at level 10 against §5's table and the bench rule |
| `test_mill` | 27 | the pass, the edge, reachability, 60 trash, the cold fire, the relight, the quest point, the waypoint, Edda, the stash, the rest fire, a v4 reload |
| `test_hound_fight` | 31 | a level 8 reference build (153 life, 4 potions) **beats the hound in 53.5 s** (§7's band is 45-75 s). **Every move is seen**: bite pair 2, chain lash 6, sledge drag 6, harness snap 1, pounce 3, howl 2, circle and rush 3. It also checks the damage ladder, tells, phase 2, the cover, 18 spilled corpses, 8 summoned hounds, 650 XP and the HUD's boss bar |
| `test_hound_faint` | 43 | the hero dies during each of the 7 moves. Each time the boss resets at once (full life, harnessed, home), nothing gets stuck, the hero wakes at the Blackpine waypoint in 2.4 s, and the save loads with the hound not slain |

## Evidence (`~/.local/share/rimeblood-agents/evidence/m4b/`)
- `tests/run1.txt` and `tests/run2.txt`: the two full-suite runs.
- `tests/test_*.log`: the full PASS lines of the six M4b tests.
- `m4b_hero_clips_sheet.png` and `clips/`: frames of each Mixamo clip at 20/50/80%.

## Checks I could not run
- **Gamepad feel and the fight by hand.** The fight test is a bot with a fixed build, so whether the hound *reads* well
  (its tells, the howl, the harness snap) needs a human.
- **GPU frame times** in the mill, and with 16 minions and the hound's summons on screen. The bench logic is checked
  headless, but only the owner's RTX 2070 gives real numbers.
- **Sound.** Every new slot loads, but nothing was played through speakers.
- **Screenshots** of the mill were not taken in this run.

## For M4c
The Thaw Barrows, Barrow-Kin, Rimelice and Skarrow, using the owner's `~/Downloads/mixamo/skarrow` clips (see
M4_PLAN). None of it was started here.
