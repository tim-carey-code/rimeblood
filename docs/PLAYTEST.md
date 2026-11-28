# Playtests

Each milestone ends with something for the owner to run. Newest first.

## M1a: combat feel (about 20 minutes)

A grey-box road to fight on, levels 1 to 4. Grey boxes and placeholder models, **no sound yet**, no loot.
What was built and measured: [M1A_RESULTS.md](M1A_RESULTS.md).

**Start it (one command, in a terminal):**
```
cd ~/Projects/rimeblood && git fetch && git checkout m1a/combat-feel && tools/play.sh
```
(`tools/play.sh` imports the assets, then opens the game in a window. Next time, `tools/play.sh` alone. In the
Godot editor, F5 does the same.) Your hero is saved when you rest, die, close the menu or quit; to start over,
delete `~/.local/share/godot/app_userdata/Rimeblood/saves/`.

### Controls

Diablo IV's layout (your choice, 2026-11-28). On keyboard and mouse there is no WASD: you move with the left
mouse button.

| | Gamepad | Keyboard and mouse |
|---|---|---|
| Move | Left stick | Left mouse on the ground (hold to keep walking towards the cursor) |
| Face and aim | Right stick (or the locked target) | The mouse cursor |
| Basic attack | A (next to the fire: rest) | Left mouse on an enemy: walk into reach and attack, hold to keep attacking |
| Attack in place | | Shift + left mouse |
| Leech Bolt (core skill) | X | Right mouse |
| Clot Shards (skill 1) | Y | 1 |
| Raise Thrall (skill 2) | RB | 2 |
| Red Mist (skill 3, the movement skill) | LT | 3 |
| (empty skill 4) | RT | 4 |
| Dodge roll | B (along the left stick) | Space (towards the cursor) |
| Drink the next draught (left to right) | LB | Q |
| Target lock (ours; Diablo IV has none) | **R3** (again to release; flick the right stick to switch) | Middle mouse |
| Rest at the fire | A next to it | Left-click the fire, or F next to it |
| Zoom | | Mouse wheel (11-22 m; 16 m is the plan's camera) |
| Menu: character, skills, options | Start (LB / RB switch tabs, A presses, B closes) | Esc; C character, K skills |
| Debug | Back: crowd mode | F2 crowd mode, F3 fps overlay, F4 minion spike (16 Thralls), F6 damage numbers |

Red Mist and the dodge never follow the lock: the left stick on a gamepad, the cursor on keyboard and mouse.
Hold a skill button to keep casting. Skill points do nothing until you place them: Start (or K) when the
gold "Points to place" line shows at the top left.

### What to try

1. **Fight at level 1.** Walk up the road (screen up-right; on the mouse, hold the left button ahead of you).
   Lock the first pack with R3 or middle mouse. Leech Bolt should
   kill a Hollowed in 3-4 hits; the basic attack is weaker but gives back Warmth. Watch for the **cold cyan
   glow**: that is an enemy winding up a blow. Step away or roll and it misses.
2. **Level 2 comes after about 7 kills.** Put the point where you like (Start, Skills tab): Clot Shards
   (a 3-shard fan that pierces), Raise Thrall (needs a corpse within 10 m; 2 Thralls at rank 1) or Red Mist
   (a 9 m dash through enemies). Spend the 5 stat points on the Character tab.
3. **Push through a pack.** Enemies now bump into each other, but they cannot trap you: you wade through them.
   Red Mist and the roll go where the left stick (or the cursor) points, never towards the lock.
4. **Champions and the unique.** The blue champion pack is past the broken wall; **Oskel Coldmouth** (gold, his
   name and life bar at the top) is near the far end with 4 fast minions. R3 should pick him over the trash.
   When he dies, a yellow-white ring means "move": shards land after 0.8 s.
5. **Potions.** LB / Q drinks the next draught in the belt, left to right (two Blood, then two Warmth);
   they heal over 2 seconds. Every 25 kills a Small potion refills an
   empty slot. Four more wait by the fire after each rest.
6. **Rest and farm.** Back at the fire, A, a left click on the fire, or F rests: life, Warmth and potions back, the whole road fills
   again, the game saves. Level 4 takes about two runs down the road.
7. **Die once.** You lose 10% of your gold (shown in the middle of the screen) and wake at the fire.
8. **Quit and start again** (Start, "Save and quit", then `tools/play.sh`): you should be exactly where you left
   off (level, points, skills, belt, gold), standing at the fire.
9. Optional: F4 then Raise Thrall near several corpses raises up to 16 Thralls (the minion stress case); F3
   shows fps.

### The three questions we most need answered

1. **Does the hit feel good?** Leech Bolt and Clot Shards on the Hollowed: is there enough weight (the short
   hit-stop, the flash, the numbers, the blood)? Too much hit-stop? (It can be turned off under Options; tell
   us which you prefer.)
2. **Is the crowd readable?** Can you see which enemy is about to hit you (the cyan wind-up glow) in a pack of
   10-20, and tell champions (blue) and the unique (gold) from the rest at a glance?
3. **Is the dodge timing right?** (B, or Space towards the cursor.) The roll is 4 m in 0.35 s, safe for the first 0.2 s, 2 charges that come
   back 2.5 s after use. Too short, too long, too few charges?

Also useful if you notice it: does the Diablo IV layout feel right on both the pad and the mouse; is the camera
(55°, 16 m; the wheel zooms) too close or too far; does R3 ever grab the wrong
enemy; and your fps with F3 in the thickest fight.

## M0: what to run

M0 is a technical test, not a game: one grey arena, placeholder skeletons, one burst. It answers whether
Godot can hold a dense fight on your machine. Results so far: [M0_RESULTS.md](M0_RESULTS.md).

Branch: `m0/engine-spike` (check it out first: `git -C ~/Projects/rimeblood fetch && git -C ~/Projects/rimeblood checkout m0/engine-spike`).

1. **Walk around.** Open `~/Projects/rimeblood` in Godot 4.7.2 and press **F5**. 150 skeletons chase you
   (crowd mode b, the default). *Since M1a, F5 opens the M1a strip; the M0 arena is `scenes/main/arena.tscn`
   (open it and press F6 to run that scene).*
   - Move: left stick, or click / hold the left mouse button on the ground (WASD was removed in M1a).
   - Face: right stick, or the mouse.
   - **F2** (or Back) cycles the crowd mode (a, a_tree, b, c, c_only, off); **F3** shows the counter.
2. **Run the GPU bench once and paste the summary back.** *Done 2026-11-28 14:04 (RTX 2070: 150 enemies about
   280 fps, 1% low 164 to 177; kept in `docs/m0/gpu_owner_2026-11-28.txt`).* To run it again (for example after
   M2's look test), in a terminal:
   ```
   cd ~/Projects/rimeblood && tools/bench/run_gpu_bench.sh
   ```
   It imports assets first, then one window opens (no sound) and runs by itself for about 2 minutes; don't touch it. When it closes, copy
   everything between `===== copy from here =====` and `===== to here =====` into the chat.
   Optional stretch goal: `tools/bench/run_gpu_bench.sh --1440` runs it at 2560x1440.
