# Hold-to-walk with the left mouse button: research and Rimeblood's fix

*Gameplay Programmer, with Tech Director input, 2026-12-03. Written after the owner's playtest of the M+KB pass: holding
the left button close in front of the hero stuttered, and holding it over Saltwick's gate (out to Drift Road and back)
bounced him off an invisible wall.*

**How to read this.** **[code]** means the source was read in the project's public code. **[doc]** means a developer or
an official statement. **[obs]** means a player observation on a forum, with no staff answer.

## What other games and engines do

### Unreal Engine 5, the top-down template [code]
Source: Epic's template C++, `TP_TopDownPlayerController.cpp` (a copy:
https://raw.githubusercontent.com/blacktowerjp/TopDownTemplate/HEAD/Source/TopDown/TopDownPlayerController.cpp).
- **Press:** `StopMovement()` cancels any walk.
- **While held, every frame:**
  - It adds the frame time to `FollowTime`.
  - It traces under the cursor and caches the hit as the destination. On a miss it keeps the last point.
  - It steers straight at that point with `AddMovementInput(dir, 1.0)`. It does not pathfind.
- **Release:** if `FollowTime <= ShortPressThreshold`, it calls `SimpleMoveToLocation`. Only a short click pathfinds on
  the navmesh, and letting go of a hold stops the pawn.
- **Dead zone:** none.
- **Epic's page** says only "click and hold the mouse down to move the character in a direction"
  (https://dev.epicgames.com/documentation/unreal-engine/top-down-template-in-unreal-engine).

### DevilutionX, the open Diablo 1 [code]
Sources: https://raw.githubusercontent.com/diasurgical/devilutionX/master/Source/diablo.cpp and `Source/track.cpp`.
- **Repeats:** `RepeatPlayerAction()` runs every game frame. `RepeatWalk` sends a new walk to the cursor's tile only
  when all of these hold:
  - the hero is standing, or about one tile step into a walk;
  - the cursor's tile changed;
  - the same request from the same tile has not already failed.
- **Every walk is an A\* path,** capped at 100 steps. An unwalkable destination tile is allowed ("We allow targeting a
  non-walkable node if it is the destination", `Source/engine/path.cpp`).

### Flare, an open 2D ARPG engine [code]
Sources: https://raw.githubusercontent.com/flareteam/flare-engine/master/src/EngineSettings.cpp and `src/Avatar.cpp`.
- **Dead zone round the hero, with hysteresis:** `mouse_move_deadzone_not_moving = 0.75` tiles to start and
  `mouse_move_deadzone_moving = 0.25` to keep going, "to prevent erratic behavior".
- **Steering:** it walks straight while the line of movement is clear. It switches to a path only when that line is
  blocked or the hero collides.
- **Repaths:**
  - at once on a collision, or when the target moves more than a tile;
  - otherwise about every 0.35 to 0.7 s, staggered between agents;
  - 2 s after a failed search.
- **Cursor off valid ground:** it keeps the last valid target.

### Commercial games
- **Diablo IV [obs]:** "Holding the mouse keeps you moving in the direction of your cursor", past the point first
  clicked (https://us.forums.blizzard.com/en/d4/t/movement-is-broken/48115). Zones and dungeon levels join with no
  loading screens (BlizzCon, reported at https://www.pcgamesn.com/diablo-4/no-loading-screens).
- **Last Epoch [doc]:** a developer says each zone has a walkable "blob". "If you click off the walkable area, you click
  at your feet instead." He adds that finding the nearest valid point reliably is the hard part
  (https://forum.lastepoch.com/t/stickiness-of-pathing/45314). Players complain the hero stops when they hold over a
  bridge's sides (https://forum.lastepoch.com/t/pathfinding-issue/45039).
- **Diablo II: Resurrected [obs]:** "as soon as the cursor went off the edge, character stops walking"
  (https://us.forums.blizzard.com/en/d2r/t/charactor-movement-when-cursor-is-outside-of-zone-walls/10093).
- **Path of Exile 2 [obs]:** click-to-move is the mode that pathfinds; WASD does not
  (https://www.pathofexile.com/forum/view-thread/3628679). A held move stops over UI and buff icons
  (https://www.pathofexile.com/forum/view-thread/3062225).
- **Godot community:** the usual answer steers straight at the cursor with a small stop distance and no navigation
  (https://forum.godotengine.org/t/i-do-not-know-how-to-make-a-character-move-like-in-diablo-4-or-torchlight-2/58336).
- **D2, D3, Grim Dawn, Torchlight:** no reliable public source on the dead zone or on how they cross zone edges.

### The patterns that matter
1. **A dead zone round the hero,** wider to start than to keep going (Flare).
2. **A hold keeps walking in the cursor's direction;** it never "arrives" (Unreal, D4).
3. **Letting go of a hold stops the hero; a short click walks to the point** (Unreal).
4. **Steer every frame; plan a route only to get round what is in the way** (Flare, Unreal).
5. **Keep the last good target when the cursor is off the walkable ground,** rather than stopping (Unreal, Flare). Players
   complain when it stops (Last Epoch, D2R).

## What Rimeblood did (main, before this fix)
`Player._physics_process`, while the button was held on the ground:
- **Every 0.15 s** it asked the navmesh for a path to the ground under the cursor (`move_to_screen_point`), and
  `_follow_path` walked it.
- **On release** it walked the rest of the last path.

### Bug 1: the close-cursor stutter
- **The camera trails the hero.** `ArpgCamera` eases after him at `Tuning.camera_follow_speed` (10/s). At 6.5 m/s that is
  about 0.65 m behind, so a cursor held 1 m ahead on screen is only about 0.35 m ahead on the ground.
- **The hero reaches that point at once.** He comes within `click_arrive_distance` (0.35 m) and stops, the camera
  catches up, and the next re-aim starts him again.
- **Measured** (`test_click_move`, a cursor held still on screen): at 1.0 m he stopped 6 times in 1 s and moved 40 of 60
  frames. At 1.5 m he stopped 4 times.

### Bug 2: the bounce at the zone edges
- **How zones join.** Each zone's navmesh stops just short of its edge line (`tools/build_zones.gd` bakes a wall
  there). Three `NavigationLink3D`s, 1.4 m each side of the line, join the two meshes while the neighbour is loaded.
- **Why it bounced.** A path that crosses the edge always runs through a link's *start*. Once the hero was on the link,
  every re-aim (each 0.15 s) planned a fresh path that began by walking back to that start. So he turned round, and the
  next re-aim did the same: he rocked on the line forever.
- **Measured:** on main he got stuck at every open edge (Saltwick's gate, Drift Road's bridge, the Frostgate pass),
  both ways.
- **Why only holds.** A single click asks for one path and walks it, so it crossed fine. That is also why the edge
  tests (`test_edge`, `test_road_bot`, which re-path once a second) never saw it.

## The fix (`Player._tick_hold`, `Player.move_to`, `Player._end_hold`; numbers in `Tuning`)
1. **Lag-free cursor.** While held, the cursor's offset is measured from the camera's focus (`rig.global_position`), not
   from the hero. That offset is just the cursor's place on the screen, so the camera's follow lag can't shorten it.
2. **Dead zone with hysteresis.** A held cursor inside `hold_deadzone` (0.6 m) stops the walk, and the hero only turns.
   A stopped walk starts again past `hold_resume` (0.9 m).
3. **Lookahead.** A held cursor nearer than `hold_lookahead` (3 m) walks the hero 3 m its way, so a held walk never
   arrives. A farther cursor walks to the ground under it, round walls on the navmesh. A cursor on an obstacle walks to
   its near side (`walkable_point_toward_player`, as before). A cursor off the ground keeps the last walk.
4. **Path asks.** While held, a path is asked for every `hold_repath` (0.05 s; a query is about 16 µs on these meshes),
   so the direction follows the cursor smoothly. The 3 m lookahead point stops on the near side of a solid between it
   and the hero (a ray cast), so a near cursor never sends him round a fence or a cart.
5. **Links.** `move_to` asks with path metadata. If the first link on the path is one the hero is already alongside,
   between its ends, the path starts at the link's end instead of sending him back to its start.
6. **Click or hold.** A press released within `click_tap_time` (0.35 s) is a click and walks on to the clicked point,
   unless he is already past it. Letting go of a hold stops him.
7. **Presses on things.** A press on something to use (an item, a person, a door) walks there and uses it however long
   the button is held; it never steers. A screen that opens mid-hold (the talk panel on arrival) ends the hold.
8. **Facing.** On a clicked or held route, the hero faces the way he walks, round walls too. Standing, or casting, he
   faces the cursor as before.

**Not changed:**
- the gamepad stick;
- a click on an enemy (walk into reach and attack; hold to keep attacking);
- Shift with the button (attack in place);
- the edges' navmesh and links.

**Tests:** `tools/tests/test_click_move.tscn`. On main 12 of its 18 checks fail; with the fix all pass.
