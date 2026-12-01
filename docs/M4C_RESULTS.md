# M4c results: the Barrows and Skarrow

Date: 2026-11-29. Branch `m4c/barrows`, from `main` at `5e76510` (M4b merged). Godot 4.7.2-stable, Blender 5.3. Built and
checked by an agent on the owner's PC, **headless with dummy audio**. No gamepad was in hand, there are no GPU numbers, no
sound went through the speakers, and nobody has judged the feel. Those are the owner's checks ([PLAYTEST.md](PLAYTEST.md)).

Scope is the M4c row of the coordinator's M4 plan:
- the Thaw Barrows generator: 3 floors of prefab rooms, every room reachable, the navmesh baked;
- the Barrow-Kin and the Rimelice;
- the Gnawing Hall;
- Skarrow at 2.5x, animated by the owner's Mixamo clips;
- corpse denial three ways;
- fight and faint tests.

Nothing from M4d (Frozen drops, Forgings, the Whiteout, the full run) was built.

Finish line (M4_PLAN): *reach Skarrow at level 10 and see every move; deny his feast three ways.* The automated checks
below meet all three. The owner still has to confirm them by hand.

## What was built

### 1. Skarrow's art: `fcae7b6`
- `tools/art/build_skarrow.py` (data in `skarrow.json`) reshapes the same CC0 Universal Base Character as the hero into a
  starved giant:
  - gaunt limbs, pulled 28% of the way towards their bones;
  - a swollen belly skinned to its own deform bone, `belly`;
  - ice on the spine and shoulders, small cold eyes, rags at the hips;
  - sockets `socket_hand_r`, `socket_hand_l` and `socket_mouth`.
- The figure is built at human size. The game scales it 2.5x (`data/enemies/skarrow.tres`).
- The owner's eleven Mixamo FBX files are read **in place** from `~/Downloads/mixamo/skarrow` and retargeted through M4b's
  `bonemaps/mixamo_to_ubc.json`, all in place. Clip mapping:

  | Game clip | Mixamo file | Length |
  |---|---|---|
  | `idle` | Zombie Idle | 6.1 s |
  | `walk` | Mutant Walking | 1.43 s |
  | `run` | Mutant Run (the frenzy run) | 0.87 s |
  | `swipe` | Mutant Swiping | 2.67 s |
  | `slam` | Mutant Jump Attack | 3.7 s |
  | `throw` | Throw | 2.2 s |
  | `roar` | Mutant Roaring | 5.4 s |
  | `feast` | Zombie Biting (the crouch-eat loop) | 2.33 s |
  | `hit` | Zombie Reaction Hit | 2.17 s |
  | `death` | Zombie Dying | 3.33 s |
  | `grab` | Grab And Slam (the owner's substitute for Mutant Grabbing) | 4.27 s |

  That covers §7's 12 clips. The stagger plays all of `hit`, and the light hit plays its first 35% (there is no Zombie
  Hit). There is **no 360 fallback for the slam**: Mutant Jump Attack is the slam.
- **No raw FBX is in the repo or its history.** CREDITS has a row for the body and a row for the clips, and the UBC licence
  sits beside the .glb.
- The pipeline test covers the new .glb (`tools/art/test_pipeline.sh`). `render_skarrow.py` renders review frames.
- The belly's keys are dropped from the clips when the game loads him, so the game can scale the bone for the Belly Roar.

### 2. The Thaw Barrows: `54a51db`
- **The generator** is `scripts/world/zones/barrow_layout.gd`. `generate(seed, rooms, origin)` is a pure function: it uses
  its own seeded generator and no autoloads.
  - It grows a random tree of rooms on a 5 x 4 grid of cells, 32 m apart. Growth runs mostly from the newest rooms (for long
    winding runs) and sometimes from any room (for side branches).
  - Each room is a prefab: crypt, gallery, cross-shaped barrow, round chamber, or vault. The stair rooms are vaults.
  - A straight 5 m passage joins each room to its parent.
  - Because the layout is a tree, the merged walkable shape is one polygon with no holes. Every room is reachable from the
    stair you come down.
  - The stair down (and, on floor 3, the Gnawing Hall's door) is in the room deepest down the tree.
- `tools/build_zones.gd` builds each floor into `scenes/zones/barrows_1.tscn` (and `_2`, `_3`): colliders, pillars, and the navmesh
  baked with islands dropped.
  - Rebuilds are byte-identical (checked by md5), and the older zones did not change.
  - The mill's scene gained one marker, the Barrow Door.
- **The floors:**

  | Floor | Seed | Rooms | Navmesh polygons | Level | Waypoint |
  |---|---|---|---|---|---|
  | 1 | 8101 | 11 | 415 | 8 | yes |
  | 2 | 8202 | 12 | 486 | 9 | no |
  | 3 | 8303 | 13 | 484 | 10 | yes |

  Each floor has exactly §7's 80 trash (Rimelice swarms of 15-25 in every third room, Barrow-Kin packs of 3-5 in the
  rest) and 1 unique: a named Barrow-Kin with 4-6 minions, in the room before the deepest. The uniques' working names
  are Mother Gravelid, Old Cairnjaw and The Hollow Reeve.
- **The way in** is the **Barrow Door**, behind the mill's fire. It stays sealed ("Frost seals the barrow door") until
  the Sledge-Hound is slain.
- Stairs go both ways. Each trip fades, frees every other zone, loads the next, and leaves corpses behind.
- The Barrows' floors and the hall are a new zone kind (`dungeon`, `arena`) beside M4a's cellars.
- Saves wake you on a floor's waypoint, and the waypoint menu lists floors 1 and 3.
- **What you see** (`zone_dressing.gd`) is grey-box: a stone floor, piled-stone walls, pillars, torches, a dim cold light
  from above, a dark stair down with a warm glow, and a lit stair up.
- **The Gnawing Hall** (`gnawing_hall_layout.gd`, level 11) is a round hall about 40 m across, with a stair passage and
  four lit **fire bowls**. Four old corpses ("his meals") lie by the walls; they are put back at every reset.

### 3. The Barrow-Kin and the Rimelice: `54a51db`
Both families are data (`data/enemies/barrow_kin.tres`, `rimelice.tres`, class `EnemyDef`). The Crowd ticks them (they
have no per-node process), and their names live in `strings/world_en.json`, beside M4a's families.
- **Barrow-Kin:** 1.6 x T, 7% of R(L) every 2.2 s, 3.0 m/s, XP x1.5.
  - The shield **blocks 50% of a projectile's damage when the shot comes at its front** (within 60° of where it faces).
  - Projectiles tell the Crowd their flight direction while a hit is dealt (`Crowd.shot_dir`).
  - Ground skills, Open Vein and blows from behind or the side are never blocked.
  - A code-made round shield hangs on the left hand.
- **Rimelice:** 0.25 x T, 1.5% every 0.8 s, 5.0 m/s, XP x0.25. §7's swarm check holds: a level 10 louse has 16.6 life,
  and one Drain-path Heartburst (24.8) clears a swarm.
- Both are grey-box on the KayKit Skeleton_Minion already in the repo (see decisions).

### 4. Skarrow Hollowbelly: `54a51db`, `1a8efb5`
`scripts/enemies/skarrow.gd` holds the fight; its numbers are in `data/bosses/skarrow.json`. His body is a crowd Enemy of
variant "boss" with the act boss's own numbers (new `EnemyDef` fields): 90 x T(11) = **6,709 life**, XP x65 (**2,470**),
and the `act_boss` treasure class.

His moves follow §7's table, as shares of R(11):

| Phase | Move | Tell | Blow | Notes |
|---|---|---|---|---|
| 1 | Swipe | 0.6 s | 18% | |
| 1 | Two-Fist Slam | 1.2 s | 30% | 5 m circle; leaves cracked ice that slows 40% for 6 s; from range he leaps up to 10 m in the tell's last 0.5 s |
| 1 | Ice Hurl | marker, 1.0 s | 18% | |
| 1 | Belly Roar | belly swells to 1.6x, 1.0 s | 10% x 4 ticks over 1.5 s | 50% slow |
| 2 | Hollow Call | roar, 1.5 s | none | 6 Hollowed every 25 s; they count for no potion refill |
| 2 | Feast | none (walks to the corpse) | none | 2.5 s channel, heals 4% |
| 2 | Split Hurl | 1.0 s | 18% | 3 markers 3 m apart, radius 1.3 m: only one can hit you |
| 3 | Triple Slam | 0.9 s each | 25% each | steps towards you; 1.05 s apart |
| 3 | Ceiling Fall | 6 markers, 1.2 s | 20% | |
| 3 | Grab | hands open, 1.0 s | 45% | a lunge; you are held, hidden, in his fist for 1.6 s, then thrown down |

Rules he follows:
- Every phase keeps the earlier moves that §7 lists, and the frenzy below 30% adds +20% move speed.
- **§7's telegraph rules:** every tell has a wind-up, a decal (deep red for heavy blows, pale blue for cold, yellow-white
  for the grab) and a sound. Tells are never shortened. There is no idle gap over 2.5 s and no move three times in a row.
  No two 25%+ blows land within 1.0 s, and no move takes over 50% of R(L) in all.
- **Light hits and the stagger:** once he has taken 1% of his life since the last light hit, he flinches between moves
  (the first part of `hit`). A feast denied by damage staggers him (all of `hit`).
- **He resets** when the hero dies or leaves through the stair: full life, phase 1, home, no decal, no ice, no Hollowed,
  the hero out of his hand, his meals back.
- The Overworld spawns bosses by the zone's `boss` id. The hound's fight is still in `boss_brain`; Skarrow's is in
  `skarrow_brain`. A kill sets the quest `<id>_slain`.
- To support his moves the hero gained **slows** (`Player.apply_slow`; Clot Shell still refuses them) and **being held**
  (`grab_hold` / `grab_release`: while held he cannot move, cast or dodge).

### 5. Corpse denial three ways: `54a51db`, `1a8efb5`
- **Use the corpse up:** Raise Thrall or Red Thaw on it, during the walk or the channel. Gorge is not built (§5 has it
  later), so these two are the corpse-users.
- **Let it burn:** a corpse within 2 m of a fire bowl's rim catches fire after 3 s and burns away 3 s later. Burning ends a
  feast on it, and he never picks a burning corpse.
- **Hit him hard:** 1.5% of his life (101) during the 2.5 s channel ends it and staggers him. The Drain path's Open Vein
  does it in about 2 s.
- Corpses now carry an id (`Corpses.index_of`), so a feast follows its own corpse.

### 6. Play steps
- `tools/play.sh barrows` uses its own save slot (`user://saves/m4c/`). The first start is a level 8 hero by the mill's lit
  fire, with the hound slain and 8 skill points to place. `-- fresh` starts the slot over.
- `tools/play.sh skarrow_fight` starts a level 10 hero at the Gnawing Hall's door with 10 skill points to place. He wakes
  there after a death, and nothing is saved.
- `docs/PLAYTEST.md` has the M4c steps and questions.

## Decisions (the plan's recommendation, or ours where the plan is silent)
1. **Floors are generated at build time from fixed seeds** and committed with their baked navmesh. The plan asks for
   "deterministic from a seed" and "navmesh baked", and the repo's rule is that the game runs from a checkout with no bake
   step. So each floor is the same every visit. New floors per area reset would need a run-time bake: see the gaps.
2. **Waypoints on floors 1 and 3.** Floor 3's waypoint means a death to Skarrow costs one floor, not three.
3. **The Barrow Door opens when the hound is slain.** Relighting the mill is not required.
4. **Rimelice and Barrow-Kin reuse the KayKit Skeleton_Minion** (CC0, already credited), at 0.45x tinted pale and at 0.95x
   with a code shield. §7's fallback for the Rimelice allows "the per-enemy animator at a low far update rate (M0
   default)", which is what this is. Neither has a dedicated model yet.
5. **The Two-Fist Slam leaps from range** (Mutant Jump Attack *is* a jump). Without it, a hero 6-16 m off in phase 1 left
   him only the Ice Hurl, and the no-third-in-a-row rule then broke the 2.5 s idle rule. There is also an any-range
   fallback after 1.25 s with no move. The plan's 5 m circle, 1.2 s tell and 30% are unchanged.
6. **Belly Roar cone: 7 m and 60°, used within 6 m.** The first try (10 m, 70°) drove the bot out of Open Vein's range
   for most of the fight.
7. **Triple Slam blows 1.05 s apart, not 1.0 s.** This keeps rule 3 ("no two 25%+ hits within 1.0 s") with a frame to
   spare. **§7 rule 3's 50% cap is enforced per move:** 3 x 25% would be 75%, so the third slam lands for what is left
   (0 if two landed).
8. **Leash 40 m from his home.** That covers the hall and its stair passage; going up the stair resets him.
9. **The fight test's reference hero wears §7's 2-row belt** (4 Blood, 4 Warmth draughts). §7 itself says the 1-row
   reference runs dry against him.
10. Corpses are cleared when you take a stair (a floor's dead stay on that floor).
11. Shown names for the new zones, families and uniques are in `strings/world_en.json`, beside M4a's.

## Verification (all by agent)

**Full suite, run twice on the final commit** (`tools/run_tests.sh`: the import check plus every test scene, headless,
`--audio-driver Dummy`):

| Run | Steps | Checks | Failures |
|---|---|---|---|
| 1 | 37 | 1,521 | 0 |
| 2 | 37 | 1,521 | 0 |

M4b ended with 1,306 checks in 32 steps (1,313 on `5e76510`, the baseline run here).

**A flake found and fixed.** One earlier double run failed once in M2's `test_square` ("the dodge and the basic attack
worked", 0 attacks). The cause: A picks up a drop within reach before it swings (§3, by design), and the kills' drops land
round the hero at random, so a pick-up could use up the whole press. The test now clears the drops before that press
(`3ee3069`). It then passed 6 runs out of 6, and the M4c code was not involved.

New M4c tests:

| Test | Checks | What it shows |
|---|---|---|
| `test_barrows` | 61 | The generator is pure: the same seed gives the same floor and another seed gives another; 40 more seeds have every room on one polygon. The built scenes match the seeds. On each floor, every room, stair, waypoint and pack is reachable on the baked navmesh. 80 trash and 1 unique a floor; levels 8/9/10. Barrow-Kin and Rimelice only. Packs spawn and wake. The door is sealed, then opens. Down to the hall and back up, the waypoint menu, a reload on floor 3, and both play starts. |
| `test_barrow_kin` | 18 | The data against §7 and the names. The Crowd ticks them. The shield blocks 50% from the front only (a real Leech Bolt into the face, then the back); ground skills are never blocked. The swarm check. Both families strike at their share of R(L). |
| `test_skarrow_fight` | 40 | The level 10 Drain bot (Open Vein 49.6/s) **beats him**. **Every one of the 10 moves is used**, each starting its own clip, and every blow is §7's share after a long enough tell. The caps, the phases, the frenzy speed, the calls, the belly swell, the slows, the grab hold, the feasts and their denial, the light hits and staggers, 2,470 XP, the act boss's drop, the quest. |
| `test_skarrow_faint` | 70 | The hero dies in each of his ten moves and while held. Each time he resets clean (no stuck grab, feast or summon), the hero wakes at floor 3's waypoint full and visible, and the save is valid. |
| `test_skarrow_feast` | 19 | §7's numbers. An undenied feast heals 4% (268) and eats the corpse. Denied by Raise Thrall and by Red Thaw (used up), by a fire bowl (burned, mid-channel), and by Open Vein (about 106 dealt in about 1.7 s; he staggers). 90 damage is not enough. A burning corpse is never chosen. |

**The fight bot's time varies from run to run** (the navigation server's avoidance runs on threads). On the final fight code it won all 9 runs, in 166-262 s
(most 212-262 s) with 4-8 potions. §7's estimate is 193 s (band 150-240 s); the overrun comes from the Hollow
Call and the feasts, which §7's sum leaves out. The test accepts 120-330 s and records the time.

**The art pipeline test** (`tools/art/test_pipeline.sh`) rebuilds everything, Skarrow included, and matches the manifest.
**The import check** and `python3 tools/check_docs.py` both pass.

## Evidence (`~/.local/share/rimeblood-agents/evidence/m4c/`)
- `tests/run1.txt`, `tests/run2.txt`: the two full-suite runs. `tests/fight_repeat.txt`: the repeat fight runs.
  `tests/baseline.txt`: the suite on `5e76510` before M4c.
- `clips/`: Skarrow's eleven clips at 20/50/80% (Blender renders), and `skarrow_belly_50.png` (the belly bone at 1.5x).
- `shots/`: game frames on a virtual display with software rendering (`tools/capture/capture_m4c.tscn`). They show the
  Barrow Door, a pack on each floor, the hall, each of Skarrow's ten tells, the grab's hold, and a corpse burning by a bowl.

## Checks I could not run
- **Feel and readability by hand:** whether the tells read on a 2.5x giant, whether the feast is clear in time, and
  whether the Hollow Call makes the fight too long.
- **GPU frame times** with a 25-louse swarm on screen, or in the hall with four fire bowls and Skarrow. Software
  rendering only.
- **Sound.** Skarrow's seven new slots reuse Kenney files and stand-ins, all marked "still needed" in `docs/SOUNDS.md`.
- **Gamepad.** Nothing new needs a new button: doors and stairs use A / click like the cellars.

## Not built, or cut, and why
- **Gorge** (a §5 corpse-user). It is not in the first-playable 10 skills. Raise Thrall and Red Thaw deny by use instead.
- **New floors per area reset.** This needs a run-time navmesh bake (decision 1). The generator is ready for it: it is a
  pure function of a seed.
- **Dedicated models** for the Barrow-Kin and the Rimelice, and real barrow dressing (mounds, bones, grave goods). M4c
  is grey-box: stone, pillars and torches.
- **A flying ice shard** for the hurls. They show a marker, then a burst where it lands.
- **The balance bench's "every path can deny Skarrow" row** (§10) is M4d's bench. M4c's tests cover the Drain path's
  damage denial and the Choir path's corpse use; the Wall path's 114 in 2.5 s is §7's sum, not yet checked by a bot.

## Open decisions for the owner
1. **The fight's length:** about 3-4.5 minutes for the reference bot (most runs 3.5-4.5), against §7's 3.2. Keep the Hollow Call at 6 every
   25 s, or thin it (for example 4, or every 30 s)?
2. **The Barrows reseeding per area reset** (decision 1): wanted for M4d or later?
3. **The waypoint on floor 3** (decision 2): keep it, or make the Barrows one waypoint deep?
4. **The slam's leap from range** (decision 5): fine as a reading of the Jump Attack clip?
