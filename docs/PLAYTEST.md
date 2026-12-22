# Playtests

Each milestone ends with something for the owner to run. Newest first.

## C1: The Cutters, the Ice Mine's side quest (about 5 minutes on top of the mine)

Working title; every line is DRAFT. After Skarrow's Table, Old Hessa in Saltwick asks about the cutters' adit. Pin the
quest in the Journal to follow its marker. It is done when Mother Seamfast dies at the Red Seam (floor 2) and pays 150
gold (placeholder) and 2 Tinder. Say whether the walk is worth it, and write over Hessa's lines.

## F5 starts the game (2026-12-06)

The main scene is now the Overworld (`scenes/main/world.tscn`): open `~/Projects/rimeblood` in the Godot editor and
press **F5** — you wake in Saltwick Hold with your main save, the same as `tools/play.sh world`. A bare `tools/play.sh`
does the same. The M1 strip is still there as the practice road: `tools/play.sh` with no scene argument now starts the
world too, so for the strip use the editor (open `scenes/main/strip.tscn`, press F6) or
`godot --path . res://scenes/main/strip.tscn`. The older per-milestone sections below describe their branch as it was.

## Skarrow balance pass (about 10-15 minutes; 2026-12-04)

`tools/play.sh skarrow_fight`: a level 10 Drain hero at the Gnawing Hall's door, now in plain armour; he wakes there after
a death; never saved. Every Skarrow blow is 10% lighter and a Small Blood Draught heals 60 (was 40); the numbers and why
are in [planning/SKARROW_BALANCE_PASS.md](planning/SKARROW_BALANCE_PASS.md).

1. Fight him twice the way you would normally play. Note wins, deaths, how long it took and how many draughts were left.
2. Once, stand in a Belly Roar and take a Grab on purpose: each should hurt (about a third of your life) without being
   a death sentence at full life.
3. Say whether he still feels like an act boss, too soft, or still too hard. If the draughts feel too strong on the road
   (levels 1-10), say so: that number can move on its own.

## Show frame rate (about 2 minutes)

Options > Video > Show frame rate (off by default, on at once, kept with your settings). A small counter sits at the top
right, just left of the corner map, over the game and the menus: frames a second, the average frame time in ms, and the
1% low (the frame rate of the slowest 1% of frames over the last 5 seconds; a big gap between it and the fps is stutter).

1. Turn it on, close the menu and walk somewhere busy (the Whiteout with F10 is a good test, at 3440 x 1440 too).
2. Options > Interface > HUD size 130%: the counter grows and stays clear of the map.
3. Say if it is too small, too bright, or in the way.

## Exploring with everything open (test flags; 2026-12-03)

`tools/play.sh road -- god nomobs unlock`: a new level 30 hero in Rare gear in Saltwick, every waypoint found, every quest
and boss done (the mill relit, the Barrow Door and the Mill Head gate open), no monsters, and he cannot die or run out of
Warmth. The unlocked hero has 18 unspent skill points. Use any of the three alone or together on the strip, square, or Overworld starts. Quest and waypoint unlocks apply in the Overworld. With only `god` or `nomobs`, the slot's hero loads as usual (read-only); `unlock` starts a fresh one. **Nothing is ever saved** while a flag is on, so your
heroes are safe. In play, **F11** flips god mode and **F12** flips `nomobs`. Turning `nomobs` on clears nearby enemies and
ends any active world event. Turn it off to retry the event. The flags work in debug builds (the editor and
`tools/play.sh`), and release exports ignore them.

## C1: run speed and elemental resistance (about 5 minutes once geared)

Try this on an Act 1 hero after finding Sunless Path, Grandmother's Mitten or Saltwife's Bargain. Compare one gear
swap at a time and use the same enemy and attack for each damage comparison.

1. On a clear road, time the same stretch with plain boots and with Sunless Path. Try the stick and click-to-move.
   Sunless Path gives 20% more running speed. Check that the movement animation feels right.
2. Take a Rime-Caller's shard or Skarrow's Ice Hurl with and without the item. Start at full life and let the hit
   land without Clot Shell. Grandmother's Mitten reduces cold damage. Saltwife's Bargain increases it unless
   other gear has already put you above the resistance cap. Compare a Leeched melee hit as a physical control
   with the ring on and off.
3. Check that the Character and Inventory screens agree on your resistance. Note whether the ring's tradeoff
   and the boots' speed feel noticeable. Tune signature-drop rates after playing the loot loop.

## C1 S1: the Falls Road (about 10-15 minutes)

Act 1's road out ([planning/C1_LAYOUTS.md](planning/C1_LAYOUTS.md) §3, the shape you approved as C1-1). Grey box: the
props are Kenney stand-ins and every new name and line is a working DRAFT. The built map is `docs/m4e/falls_road.svg`.

```
tools/play.sh falls_road     # a level 11 hero just after Skarrow, by the mill's fire; never saved
```

1. Behind the fire, left of the Barrow Door, is the Mill Head gate (a palisade). It is open here (quest 8 is active). In
   a real save it stays shut until quest 8 starts (C1-3): walk into it and a DRAFT line says "not yet".
2. Through the gate: the gate road, a champion pack at the first bend, the Drovers' Post spur on the right (a cache).
3. The Rimewater Fork: the Gorge Rim (left, along the drop) or the Cutters' Track loop (right: sheds, a champion pack, a
   cache). They meet at the Cutters' Yard: touch the waypoint. The Ice Mine's door is the spur to the right.
4. The Narrows' champions, then the junction: right to the Haul Camp (Old Windlass in a ring of sledges), left to
   Windlass Head on the falls' lip: start the Lowering at the windlass and break the three rope anchors in 60 s.
5. The Descent's two switchbacks, the Undercliff cellar's door on the left at the foot, then the Mirewold edge (closed).

Questions: does the road read as one road with the gorge on the left? Is 565 m (about 5-6 minutes on the main road) too
long? The Descent is flat ground for now (C1-4's fallback, see [C1_FALLS_ROAD.md](C1_FALLS_ROAD.md)).

## C1: the Ice Mine (about 10 minutes)

The optional farming dungeon off the Falls Road ([planning/C1_LAYOUTS.md](planning/C1_LAYOUTS.md) §4): two fixed
floors at level 12, grey-box (placeholder ice, blocks and timber; the art comes in A1). Walk in by the Falls Road's Mine Door, or start
inside: `tools/play.sh ice_mine` (a geared level 12 hero at the top of floor 1, never saved), then:

1. Walk floor 1 to its stair down. Halfway, Splitmaul (a Leeched cutter, Swift and Shattering) waits with his pack.
   **The Sealed Cutters** (redesigned 2026-12-03, [planning/WORLD_EVENTS_PLAN.md](planning/WORLD_EVENTS_PLAN.md)):
   in the far dead-end cutting, walk up to the lantern on a post; the event's card shows top right. Use the lantern
   (A, or click it / F) to begin. Use a block of ice (click its top, or A next to it) and stand still for 3 s to thaw
   a cutter: it fights with you. When a blue beam runs from a Rime-Caller to a cutter, hit that caster to break it.
   Help a downed cutter up the same way (2 s). With all three free the Rime-Warden steps out; kill it for the chest by
   the lantern (gold bands if no cutter was re-sealed). Say whether you always knew what to do next, whether the click
   on the ice works first time, and whether the cutters help enough.
2. Go down. Floor 2's waypoint is by the stair. Walk to the deepest room: the Red Seam glows in its far wall, Mother
   Seamfast (a Rime-Caller, Iceskin and Rime-Trail) stands before it, and the chest is beside it.
3. Take the waypoint menu back to the second floor and say whether a farming run (waypoint, walk, Seamfast) feels short
   enough.
4. Say whether the mine reads as cold, pale and quiet, and whether the walls ever hide the hero.
5. The stair up on floor 1 goes to the Falls Road's Mine Door in the Cutters' Yard; the Mine Door brings you back.

## Auto-equip on pickup (about 3 minutes)

Gear you pick up goes straight on when its slot is empty and you can wear it; worn gear is never swapped. `tools/play.sh
autoequip` (a new level 2 hero by Brannoc, never saved, wearing only the lancet, gear on the ground in front), then:

1. Pick up the hood, coat, mittens, boots, clay vessel and amulet: each goes on, with "Equipped: <name>" in the middle
   of the screen, and the backpack stays empty.
2. Pick up both rings: left, then right.
3. Pick up the rope belt (level 3), the staff (two-handed, and the main hand is full) and the lancet: all three go to
   the backpack.
4. Options > Gameplay > Auto-equip pickups off, take something off, drop it, pick it up: it goes to the backpack.
5. Say if the message is too quiet or too loud, or if anything should not have gone on.

## Walking with the mouse (about 5 minutes)

Holding the left button no longer stutters near the hero or sticks at zone edges (research and causes:
[planning/research/CLICK_MOVE_RESEARCH.md](planning/research/CLICK_MOVE_RESEARCH.md)). `tools/play.sh road`, then:

1. Hold the left button with the cursor just in front of the hero (a hand's width on screen): he walks on smoothly.
2. Hold it right on the hero: he stands and turns. Move it a little away: he sets off.
3. Hold it toward Saltwick's gate and walk out to Drift Road, then back in: no invisible wall either way.
4. Let go mid-walk: he stops. A quick click: he walks to the point and stops there.
5. Say if the dead zone feels too big or small, or the stop on letting go too sudden (all in `Tuning`: `hold_*`,
   `click_tap_time`).

## Timed run for the XP curve (about 60-75 minutes)

Measures the real time the XP curve check ([planning/XP_CURVE_CHECK.md](planning/XP_CURVE_CHECK.md)) is built on. The
game keeps a play clock: "Play 0:12:34" at the end of the HUD's top line and "Play time" on the character sheet. It
counts real time, hit-stop included, and keeps counting with the Inventory, Character or Skills tab open (shown apart as
menu time, since gear and points are part of play). It stops only on the **Options** tab (the pause menu) and while the
game is shut.

1. `tools/play.sh timed -- fresh`: a new hero in the timed run's own save slot (`user://saves/timed/`), so your road,
   mill and Barrows heroes are not touched. Play Saltwick to Skarrow the way you would normally play: side paths, cellars
   and caches as you like. Don't farm the Whiteout, so the run matches the plan's. To carry on after quitting, run
   `tools/play.sh timed` without `fresh`.
2. If you step away, open the Options tab first, so the clock stops.
3. Kill Skarrow (or stop wherever you get to), then quit from the menu.
4. Send back `~/.local/share/godot/app_userdata/Rimeblood/saves/timed/character_play_log.txt` (paste it, or just say it's
   done: the file is on your PC). It has the total time and the menu share, each level's time and minutes, every zone's
   first visit, the hound and Skarrow, your deaths, kills and the time per zone.
5. In a line or two: did any level feel slow, and where?

## M4f: Act 1's quests and the talk panel (about 60-90 minutes)

People speak now, and Act 1 is told through seven quests: The Quay Pot, The Relief Sledge, What the Ice Keeps, Tallow,
Then Soot, The Sledge Going North, The Kept Dead and Skarrow's Table (The Drag Marks comes with Weeping Falls, C1). **Every
line is a placeholder** drafted from the story bible's voice guide and shows a red DRAFT tag: the words are yours to
rewrite (`strings/talk_en.json`). No voices are recorded yet, so the panel is silent. Results: `docs/M4F_RESULTS.md`.

```
tools/play.sh quests -- fresh   # its own slot (saves/m4f/); plain `tools/play.sh quests` carries on
```

1. **A new hero, the road first.** There is no start chest now: Tova has an ember rune over her head (a placeholder
   until the Art Director's), and the corner map marks her with it. Talk to her (A, F or a click). Her conversation
   plays first, page by page (A or a click turns the page, B closes); then her greeting over Talk, her service and
   Leave. The tracker under the corner map says what to do next, and fades after 10 seconds (the map button brings it
   back). The Relief Sledge: the wrecked sledges on Drift Road (their coals: 4 Soot and a Tallow), the Whale Strand
   waystone, home (a town portal is quickest, but the waystone or the road count too), and Tova. Her last words start
   The Sledge Going North: once the lancet is done, the tracker and the map's rune lead up the road to the mill.
2. **The Quay Pot, then the lancet.** Brannoc has the rune now: he adds 3 Rough Amber and teaches the pot. Open it,
   stoke 3 Soot, then 3 Rough Amber, and show him; the step news shows on the menu's line, over the pot. Before you
   stoke Kindle Up the "Stoke gives" line says "Stoke to find out". Open the recipe book (View / Back or R): two groups,
   Hearth-Pot and Forgings; X on a group's header (or a click) folds it. Straight after, Brannoc gives his 2-socket
   lancet: socket Tallow, then the last Soot (Banked Fire needs level 3). Try the wrong order first (Soot, then
   Tallow): the tracker says to pay Brannoc. Talk to him, choose **Pull coals** (d-pad and A, or a click), pick the
   lancet (24 gold, a placeholder): both coals come back to the pack and the sockets are empty, so Tallow then Soot still
   makes Banked Fire. B or Escape goes back to his menu.
3. **The Journal** (J, or Start then RB to its tab). Quests: the running ones, each with the steps you have reached;
   A on one tracks it (the tracker and the map marker follow; A again stops). "Done" unfolds the finished ones. LT / RT
   (or a click) turns to Recipes and Lore. When a step is in another zone, the map's rune sits on the edge or stair that
   leads there ("the way on").
4. **Play on** to Skarrow, following the tracker and the map's rune: Old Hessa's What the Ice Keeps (her rune is up
   once you are back from the road; any Frozen block you find counts), the mill and Edda, the Barrows' third floor and
   the Kept Thane, the Gnawing Hall and back to Tova.

Your main save (`tools/play.sh world`) moves to save version 7: its quests are worked out from what you have done (the
hound, the relight, Skarrow), and you get the quest points those quests give (2 stat points once the hound is dead, 1
skill point once Skarrow is) but not their items, gold or XP.

Questions:
- Does each quest teach what it says, in the order you meet it? Does any step feel like busywork?
- Is the talk panel easy to read and to get out of, on the pad and with the mouse? Do the D2-style choices (Talk, the
  service, Leave) feel right, or should the service open straight after a quest conversation?
- The lines: rewrite any you like (or tell me which to keep), and I will mark them final.
- The Journal and the map's rune: is the way on clear enough, or do you want a marker on the compass or the screen edge
  too? Is the rune readable over a person's head?

## The Meshy hero: your whole Leechwright (about 5 minutes)

`tools/play.sh gear`: the fire square with a fresh, never-saved hero, your Meshy model at 2.25 m, and the M3 gear in his
backpack. By eye at the game camera, then with **V** (the close view): the hood, the pale beak, the coal on the beak,
the run, the attacks, a death. Does he read at night? Armour no longer changes how he looks (your call, 2026-12-02):
an item's quality shows on its name, label and frame; helmets are not drawn over his hood.

## The close view: a Diablo IV style camera zoom (about 5 minutes)

Press **V** (keyboard) or **L3** (pad) to push the camera in on the hero, and again to pull back. It eases in over about
a third of a second, drops to a lower angle and aims at the hero's chest so he stays in the middle of the screen. The
mouse wheel still sets the normal view's distance; one notch in past its nearest zoom (11 m) eases into the close view
too, and wheeling out while close eases back out first. Walk and fight in it
in Saltwick and Blackpine Wood. Is 6.5 m close enough, is the lower angle right, and is the speed right? The numbers are
`camera_close_*` and `camera_zoom_time` in `systems/tuning.gd`.

## The Leeched shamble (about 5 minutes; 2026-12-02)

`tools/play.sh road`: the Leeched now wear your Meshy body by default and shamble like zombies. Leave Saltwick and walk
at a pack. They notice you at about 9 m, stand half a second to a second and a half, then shamble after you (1.6 m/s, a
short lurch if you stand still). At night their eyes glow cyan.

1. **Pace**: is 1.6 m/s too slow, too fast or right? Are they still a threat in a pack?
2. **Feet**: do the feet stay planted on the shamble (no skating), near and past 12 m (the far tier)?
3. **Night**: do the eyes read at the game camera?

## C0: your Meshy Hollowed in the game (about 5 minutes)

`tools/play.sh creature`: the M1 strip with every Hollowed in your rigged Meshy body (`hollow_rigged.glb`, cleaned to
6,000 triangles, Meshy's own rig and clips; never saved). It is a cost test, not a final look: the creature may not fit
the story. The same swap works on any start: `tools/play.sh road -- swap=hollowed:hollowed_meshy`.

1. **By eye** (your sign-off for any monster, PIPELINE.md §2): the idle, the run, the claw (one swipe trimmed out of
   Meshy's 4 s flurry), the death and the corpse. Does it read at the game camera, at night, beside the hero?
2. **Far away**: walk back from a pack. Past 12 m the Hollowed switch to the far tier (baked at import now, nothing in
   git); they should still run and swing, not slide.
3. **Questions:** keep Meshy's run as their walk, or the slower `walk` or `shamble` clips? Is 6,000 triangles enough
   detail? How many Meshy credits did the image, rig and animations cost you (C0_RESULTS.md asks)?

## M4e S9: the whole run, and the bench (about 90 minutes plus 15)

The road with every M4e layout (S2, S4, S6, S7, S8), still in grey placeholder dressing.

1. **Full run with a new hero**, Saltwick to Skarrow: `tools/play.sh barrows -- fresh` is not it (that starts at the
   mill); use `tools/play.sh road -- fresh` and play on through the mill and the Barrows. Note your time, your level at
   the hound and at Skarrow, and your deaths. (The bots: a full clear of Drift Road takes about 5.6 min of game time and
   leaves at level 5, Blackpine's waypoint at level 6; main road only, 2.7 min, level 4, and level 5 at the waypoint. The
   bots are not players: nothing is tuned from them.)
2. **Then the bench, on your PC with Ollama off**: `tools/bench/run_m4a_bench.sh` (realistic). It now walks the main road
   plus one loop per zone (Drift Road's shore path, Blackpine's Stream walk). Paste the summary back. This run becomes
   M4e's baseline (D10): the dressing slices (S3, S5, the town's lanterns and smoke) wait for it to pass.

## M4e S8: four cellars and the caches (about 10 minutes)

Plan §3.5 and D6. Each cellar is its own room now: the Salting Shed a long gallery (a cold sea-grey light), the
Ice-House a round chamber with one shaft of cold light from a roof hatch, the Root Cellar a pillared crypt, the Charcoal
Kiln a small vault with an ember glow (the one warm cellar). Their props come with the Rimeblood kit. Four caches stand
at dead ends: at the Salting Shed and by the drowned longhouses on Drift Road's shore path, on Blackpine's Stream walk,
and on the Mill's Sluice ledge. A cache gives one pick of the cellar chest's loot, once until the areas reset (a rest at
the town fire). The lore lines (the drovers' tally board, the miller's ledger, the Hollow Pine's post) wait for your
words (D11).

Visit all four cellars. Does each feel like a different place? Did each cache feel worth the walk?

## M4e S7: Saltwick Hold, the structural part (about 5 minutes)

Plan §3.1. The two corners where the gate lane meets the market are chamfered (where the bench hero used to stick); the
overlook road ends in the Watch Ledge with a cold beacon (unlit: the great fire stays the only open flame); the Bore's
plot east of the gate lane is fenced and snowed over (not walkable until M5); a whale-rib arch stands over the gate lane
(a grey placeholder until the Rimeblood kit). Still to come, with the dressing pass after a passing bench on your PC:
the small lanterns, chimney smoke, coast props and townsfolk; the beacon's lore line waits for your wording (D11).

```
tools/play.sh road
```

Do your errands: fire, stash, Brannoc, Tova, the gate. Under a minute? Press into the lane corners with the stick: do you
slide out? Walk up to the Watch Ledge: is it worth the walk?

## M4e S6: the Frostgate Mill climb (about 10 minutes)

Plan §3.4. The straight climb from the pass is now a switchback round a rock rib (two bends; the last one turns to face
the yard), with the Millrace gorge below on the left and the Sluice spur to a ledge over it (10 of the climb's 60 trash).
The yard is as it was; the water wheel is 1.5x. The built map is `docs/m4e/frostgate_mill.svg`.

```
tools/play.sh mill           # your M4b slot (save v6)
tools/play.sh hound_fight    # the yard and the hound, unchanged
```

Climb to the hound. Does the wheel come into view on the last bend? Then fight him: does the fight feel the same as before?

## M4e S4: Blackpine Wood laid out again (about 15 minutes)

Plan §3.3. From the bridge: the Stream gate, the Fork (the Logging track with the camp's two huts, or the Stream walk on
the right beside a frozen stream; they meet at the waypoint, which has not moved), the Root cellar spur (left of the
camp: a unique and cellar 1), the Hollow Pine loop (left: a clearing on the lip of the Blackwater Ravine with Free the
Frozen), the Charcoal Pit spur (right: a unique and cellar 2), then the pass. Warm lanterns stand at the junctions and
guide-rope posts line the main road's edge (grey placeholders; the look comes in S5). The built map is
`docs/m4e/blackpine.svg`.

```
tools/play.sh whiteout       # a level 6 hero at the waypoint in the storm, never saved
```

On the pad, in the storm: take both halves of the Fork and the Hollow Pine loop, find both cellars. Did you ever lose
the way? Could you tell the main road from a side path in the fog (the lanterns, the posts, the trodden snow)?

## M4e: Region 1 comes alive, S1-S2 (the layout engine and the new Drift Road; about 15-20 minutes)

Plan: `docs/planning/roadmap/M4E_REGION1_PLAN.md` (§3.2, §5.2). The Drift Road is laid out again:
a main road that turns, the Salting Shed spur (cellar 1), the Wreck Fork (the upper road or the shore loop round a black
rock bluff), the Whale Strand (the waypoint, moved about 30 m), Cairn Head (Keep the Cairn Lit, a dead end over the sea),
the Drifts (a 14 m choke) and the Drovers' Camp (the unique and cellar 2). The dressing is still the grey M4a kit: the
look comes in S3 (after a passing bench on your PC and the Rimeblood kit). The built map is `docs/m4e/drift_road.svg`
(open it in a browser).

```
tools/play.sh road           # your M4a slot: it migrates to save v6 and keeps its explored map and waypoints
tools/play.sh road -- fresh  # or start that slot over
```

On the pad:
1. **S1 (optional): your old map.** Load your M4a or M4b hero and open the map on the Drift Road (View / Tab): the ground
   you had walked before still shows where it is in the world (a spot that is now the rock bluff is not drawn). An open
   town portal from before still works: using it puts you on walkable ground next to where it was.
2. **S2: the main road only.** From Saltwick's gate to the bridge on the main road, ignoring every side path. Note the
   time (the bot takes about 2.6 minutes of game time and leaves at level 4).
3. **S2: everything.** Take the shore loop at the Wreck Fork (left, by the sea), find both cellars (the Salting Shed
   spur on the right just past the first bends; the Drovers' Camp on the right after the Drifts) and the cairn (Cairn
   Head, left, after the Whale Strand). The full clear is about 6 minutes for the bot.
4. **Questions.** Did the hero stick anywhere (a corner, between a rock and the edge)? Did any click stop on snow that
   looked walkable? Did a side path feel worth the walk? Was the main road always the obvious way on?

## UI overhaul: the menu frame, inventory, detail card, compare, shop, stash, Hearth-Pot (S1-S7), the town portal

The menu is one full-screen frame now (`docs/planning/UI_OVERHAUL_SPEC.md`, the look from `UI_STYLE_SHEET.md` with
placeholder textures). For the checks, start the UI check hero: a new level 11 hero in Saltwick Hold between the stash
and Brannoc, with stat and skill points unspent, 5000 gold, and a kit for every check below. He is **never saved**.

The branch is local only (not pushed); your checkout shares it:
```
cd ~/Projects/rimeblood && git checkout --detach ui/overhaul && tools/play.sh ui
```

What he carries: worn, a Steaming Gutting Lancet with Smoor, a clay vessel off-hand, a Magic ring (left), hood, coat,
gloves, boots, belt; in the backpack, a Gutting Lancet with Balefire in one of two sockets (it needs level 12, so its
card shows the unmet requirement with a cross), a Banked Fire lancet, a two-handed Driftwood Staff, a Rare ring, a Worn
knife, The Last Wick (unique), 3 Smoor, Tinder, a Frozen block and a draught.

On the pad:
1. **S1 frame.** Start opens; LB / RB cycle Inventory, Character, Skills, Options and wrap. (Remapping a button and
   2560 x 1440 are checked by the tests; at 1440p the layout should look the same, only sharper.)
2. **S2 zones and memory.** Move to the backpack's bottom-right, RB to Character and LB back: the cursor is where you
   left it. A, X, Y, B, R3 twice and LT / RT all still work as before. The paper doll: helm on the head, body on the
   chest, weapons left and right, rings either side of the belt, gloves bottom left, boots bottom right, the masked
   Leechwright dim behind the slots.
3. **S3 card and marks.** The Balefire lancet shows a coal pip and a hollow ring (readable in black and white); the
   Rare and Magic rings show R and M and different frames.
4. **S4 compare.** L3 on the Banked Fire lancet shows the table; L3 again hides it. Close and reopen: it remembers.
   Push the left stick around for 10 s: compare never flips. On the Rare ring, RS right picks the right ring and A
   equips into it. The staff shows the vessel's Warmth as lost.
5. **S5 shop.** At Brannoc: LT goes to the backpack, RT to the stock, each to its last cell, and a dim dashed outline
   shows where the other one would land. X quick-sells, A buys, the card shows the price and your gold. Y opens the
   Hearth-Pot; LT / RT come back to the shop pair.
6. **S6 stash.** At the stash: LT / RT cycle Personal, Materials, Shared I, II, III, Hearth-Pot in that order. X moves
   the item under the cursor to the open tab; on Materials, X puts a Smoor in and its count goes up.
7. **Buyback** (owner 2026-11-30). At Brannoc, sell the Worn knife (X on it in the backpack). RT goes to his stock; RT
   again opens the Buyback tab with the knife first, priced at what he paid. A buys it back, the same knife. Sell
   something at Tova or Old Hessa too: it shows in the same list.
8. **No fighting in town** (owner 2026-11-30). In Saltwick press A away from people, X, Y, RB: nothing, and a quiet
   "Not in town". B still dodges and LB still drinks. Walk out of the gate: X casts again.
9. **Boss leash** (owner 2026-11-30; `tools/play.sh hound_fight`). Hurt the Sledge-Hound, then run out of his yard down
   the climb: he follows, and he is still hurt when he catches you. Run far and stop fighting: after about 8 s he gives
   up and walks home, still hurt. Die to him: he is back to full.
10. **Town portal** (owner 2026-11-30). Walk out of Saltwick's gate onto the Drift Road, hold d-pad up (T): a ring
   fills over the hero for 2 s and you arrive in Saltwick beside a portal. Use it (A or a click): you are back on the
   exact spot and it closes. Try letting go early, walking or being hit while it fills: each cancels it. Holding it in
   Saltwick says you are already in town. It works in a cellar too (you come back down into it), and at Frostgate
   Mill everywhere but the hound's yard while the hound lives. (The UI check hero is never saved, so a portal kept through a quit and
   reload is checked by the tests, not here.)
11. **S7 Hearth-Pot.** Put the 3 Smoor in (X): Kindle Up lights and the line says "Stoke gives: Balefire Cinder". Y
   stokes. Take it out, put the Frozen block and the Tinder in: Thaw lights and the line says "a random roll".
   Since the owner's 2026-12-01 calls, the recipe list shows only recipes you have found (stoked once). It is folded
   under "Recipes found: n": View / Back (R, or a click on it) opens and folds it.
12. **S8 Character.** Life, Warmth, Defence and the four resistances should read from the sofa. Hold A on Vitality:
    points go in steadily, pause at every 5 (press A again) and stop at 0. LT / RT jump between Attributes and Offence.
13. **S9 Skills.** LT / RT jump between the three trees and come back to the same node. Place a point in Heartburst (A),
    then X on it and press RB: it is on the RB slot and the action bar agrees. In a fight (out of town) the swap is
    refused with a message.
14. **S10 Accessibility** (Options, first rows). Text size 150%: on the Banked Fire lancet with compare on, the table
    scrolls with RS and nothing overlaps. Button glyphs PlayStation: every hint shows ✕ ○ □ △ / L1 R1 L2 R2 / Options.
    Rarity letters off: the corner letters go (the frame patterns stay). These are kept for the session only.

## M4d: Frozen loot, Tinder and the Whiteout (the full run: about 75-90 minutes)

Equipment now sometimes drops as a **Frozen block** (a cold-blue beam and a crack): 4% from monsters and chests, 8% in
the Whiteout, 10% from bosses. Put a block and Tinder (Brannoc sells it) in the Hearth-Pot and Stoke: one Tinder burns
and the item comes out, rolled from what was stored when it dropped. **Blackpine Wood** now has its **Whiteout**: 20
minutes of storm, then 10 clear, in play time. The first storm comes 10 minutes after a new hero starts. While it is on,
monsters there are your level + 2, packs are 30% bigger, kills give 25% more XP and 1.5x Cinders, and a Storm-Led elite
comes every 2 minutes. The map shows the storm and the time left. What was built and checked:
[M4D_RESULTS.md](M4D_RESULTS.md).

The branch is local only (not pushed); your checkout shares it:
```
cd ~/Projects/rimeblood && git checkout --detach m4d/whiteout && tools/play.sh mill -- fresh
```
To see the storm at once: `tools/play.sh whiteout` (a new level 6 hero in Blackpine with the storm just begun; never
saved). Add `-- whiteout_left=60 whiteout_speed=10` to watch it lift and come back quickly.

### Try these (on the pad)
1. **The whole run,** with a new hero: Saltwick to Skarrow. The plan expects 60-75 minutes and about level 10 at Skarrow.
   Note your time, level, gear, retries and how long Skarrow took.
2. **Farm Blackpine in both phases.** Does the storm feel harder but fair? Can you read every enemy and tell inside 12 m?
3. **Thaw** a block with Tinder (X moves it into the pot, Y stokes), then with the mouse (click Stoke). Try it with no
   Tinder too.
4. **Finish a Forging,** ideally on a thawed base (Banked Fire: a 2-socket Plain or Fine lancet or dagger, Tallow then
   Soot).
5. **Both bosses' moves and Skarrow's three corpse denials** (use up, burn, 101 damage in the channel); does he fall
   cleanly?
6. **Performance:** `tools/bench/run_m4a_bench.sh` and `tools/bench/run_m4a_bench.sh --whiteout` at 1080p. Paste both
   summaries.

## M4c: the Barrows and Skarrow (about 30-45 minutes)

Behind the mill's fire there is now a **Barrow Door**. It stays sealed until the Sledge-Hound is dead. It leads down
into the **Thaw Barrows**: three generated floors of burial rooms at levels 8, 9 and 10, each with about 80 **Barrow-Kin**
(shield-bearing dead) and **Rimelice** (fast swarms), plus one named unique. Floors 1 and 3 have waypoints. The third
floor's deepest room opens on **the Gnawing Hall** (level 11), where **Skarrow Hollowbelly** waits: a starved giant at
2.5x size, animated by your Mixamo clips. He slams, hurls ice, roars from his swelling belly, calls the Leeched,
grabs you, and **eats corpses to heal unless you stop him**. What was built and checked:
[M4C_RESULTS.md](M4C_RESULTS.md).

The branch is local only (not pushed); your checkout shares it:
```
cd ~/Projects/rimeblood && git checkout --detach m4c/barrows && tools/play.sh barrows
```
`barrows` uses its own save slot (`user://saves/m4c/`), so your other heroes are untouched. The first start is a level 8
hero standing by the mill's lit fire, with the hound already dead and 8 skill points to place (press C or K). After that
he loads where you left him. `tools/play.sh barrows -- fresh` starts that slot over.

To go straight to the boss, run `tools/play.sh skarrow_fight`. You get a level 10 hero at the Gnawing Hall's door with
a socketed lancet, eight potions, and Drain and corpse-denial skills already on the hotbar. Nothing is saved; he wakes there again after a death.

### Try these
1. **Down the Barrows.** Go through the Barrow Door (A, F or a click) and down all three floors (look for the warm
   glow of the stair down in the deepest room). Each floor is a different maze of rooms, the same every time. Touch the
   waypoint on floors 1 and 3.
2. **The Barrow-Kin's shields.** Shoot a Barrow-Kin in the face with Leech Bolt or Clot Shards, then from behind. From
   the front its shield should take half; from behind or the side it should not. Ground skills (Heartburst, Red Thaw,
   Spine Wall) and Open Vein are never blocked.
3. **A Rimelice swarm** (15-25 lice). Does one or two Heartbursts clear it at your level?
4. **Reach Skarrow at level 10.** The plan expects you to be level 10 by the end of floor 3.
5. **See every move.** His name and bar show at the top in red-orange. The ten moves:
   - from the start: the swipe, the two-fist slam (from range he leaps; it leaves slowing cracked ice), the ice hurl,
     and the belly roar (the belly swells first; the cone freezes and slows);
   - from 65% life: the Hollow Call (6 Leeched every 25 s), the feast, and the split hurl (3 shards; only one can
     hit you);
   - below 30%, in a frenzy: the triple slam stepping towards you, the ceiling fall, and the grab (you are held in his
     fist, then thrown down; the hardest blow).
6. **Deny his feast three ways.** When he crouches over a corpse to eat (2.5 s, heals 4%):
   - **use the corpse up:** Raise Thrall or Red Thaw on it;
   - **let it burn:** a corpse within 2 m of one of the four fire bowls catches fire after 3 s, and that ends the feast.
     Kill the Leeched near a bowl;
   - **hit him hard:** about 101 damage during the channel stops it and staggers him. Open Vein held on him does it.
   A "Feast denied" message shows each time.
7. **Die to him once.** You should wake at floor 3's waypoint. He should be back at full life, with his old bones by
   the walls, and nothing left over: no Leeched, no ice, and you out of his hand.

Our bot (level 10, the Drain path, a 2-row belt) beats him in about 3 to 4.5 minutes with 4 to 8 potions. The plan
says about 3.2 minutes.

### Questions
1. **Do your Mixamo clips read on a giant?** The swipe, the jump slam, the throw, the roar, the feast, the grab, the
   hit and the death. Do any look wrong at 2.5x?
2. **Is the feast clear?** Can you see what he is about to eat in time to deny it? Is each of the three ways worth
   doing?
3. **Can you read the tells?** Is there enough warning before the slam's leap, the ceiling fall and the grab? Is any
   blow unfair?
4. **Does the fight last about right?** Is it too long or too spiky with the Leeched coming every 25 s?
5. **Do the Barrows feel like burial mounds,** or just grey rooms? (They are grey-box: stone, pillars and torches.)
6. Any stutter on the stairs or with a swarm on screen? (Your RTX 2070 numbers are the only real ones.)

## Red Slush and Gorge: Act 1's last two skills (about 10 minutes)

Every gate 1 and gate 6 skill in the tree is now built, so all of Act 1's levels have real choices (12 of 30 skills).
Both are gate 6.

```
tools/play.sh slush_gorge
```
A new level 9 hero (never saved) at the top of Barrows floor 1, with the two skills placed and slotted: **X** Leech
Bolt, **Y** Raise Thrall, **RB** Red Slush, **LT** Gorge, **RT** Red Thaw (keys 1-4 on keyboard and mouse).

| Skill | Needs | What to look for |
|---|---|---|
| **Red Slush** (Clot) | Clot Shell | A glossy red pool, 4 m across, for 6 s, where you aim (your target's feet, else the cursor, else 5 m ahead). Enemies in it are slowed 35% (+1% a rank, up to 55%) and burn for 4 Blood a second (+15% a rank). Two pools on one spot don't stack. Your Thralls join in on whatever burns in it |
| **Gorge** (Thrall Choir) | Raise Thrall | Each Thrall runs to the nearest corpse within 10 m of you, crouches and eats it (about 1.2 s), heals half its life and hits 20% harder for 8 s (+2% a rank). Fed Thralls look a little swollen. The corpse is used up. Wailers don't eat |

### Try these
1. Raise two Thralls, let them take some hits, then Gorge. Do they go to the corpses and eat, and does the eating read
   at the default zoom and in the close view (V / L3)?
2. Drop Red Slush on a pack coming at you. Can you see the slow? Is 4 a second enough to matter at level 9?

### Questions
1. Does the eating clip look like eating? (It is made from the skeleton rig's pick-up crouch; a real one comes with the
   Thralls' own body.)
2. Is the pool's red too bright or too much like loot or a penalty?

## M4b: the kit and the Mill (about 30-45 minutes)

This adds the Leechwright's whole first-playable kit: ten skills, with Red Mist as the movement skill. Thralls and the
new **Wailers** (ranged minions) follow §5's rules. Beyond Blackpine Wood the pass is open to **Frostgate Mill**, a
level 7 stronghold with **the Sledge-Hound** in its yard. Relighting the mill's cold fire after the kill gives you a
waypoint, a second town (Edda the miller, the stash, a fire to rest at) and a quest skill point. Skills, the dodge and
potions play your Mixamo clips. What was built and checked: [M4B_RESULTS.md](M4B_RESULTS.md).

The branch is local for now (not pushed); your checkout shares it:
```
cd ~/Projects/rimeblood && git checkout --detach m4b/mill && tools/play.sh mill
```
`mill` uses its own save slot (`user://saves/m4b/`), so your other heroes are untouched. It starts a new level 1 hero
in Saltwick; `tools/play.sh mill -- fresh` starts that slot over. To go straight to the boss, run
`tools/play.sh hound_fight`: a level 8 hero at the foot of the mill's climb, with 7 skill points to place (C or K) and
nothing saved.

### New in the kit
| Skill | Opens at | What to look for |
|---|---|---|
| **Heartburst** | level 6 (needs Leech Bolt) | A 6 m blast round you; each enemy hit gives Warmth back |
| **Clot Shell** | level 1 | A shield that soaks the next hits (20, +12 a rank) and stops slows for 20 s |
| **Spine Wall** | level 6 (needs Clot Shards) | A 6 m wall of spikes 5 m ahead: monsters can't cross it and it hurts them; you walk through it |
| **Red Thaw** | level 1 | Bursts a corpse within 4 m for 30% of its life |
| **Raise Wailer** | level 6 (needs Raise Thrall) | A red ranged minion that shoots Blood bolts at your lock from 12 m |

Every skill goes on a slot from the skill screen (C or K), the same way as before.

### Try these
1. **Every skill by level 6.** Play from Saltwick into Blackpine and spend your points. By level 6, can you have all
   ten learned and slotted with the points you earned? (Unlocking all ten costs 9 points, so you'll get there after 6.)
2. **Minions on the lock.** Raise two Thralls and a Wailer, lock a target with R3 within 15 m, and watch them go for
   it rather than the nearest monster. Walk away: they follow within 6 m. Past 30 m they should appear beside you.
3. **Spine Wall in a pack.** Drop it between you and a pack. Do they stop at it, and can you walk through?
4. **The pass and the climb.** Walk through Blackpine's pass into the mill (no fade, as at M4a's edges), then up the
   climb through about 60 monsters to the yard.
5. **The Sledge-Hound.** Walk into the yard and it wakes. Its name and bar show at the top in red-orange, even without
   a lock. Try to see all seven moves:
   - the bite pair and the chain lash;
   - the sledge drag, which leaves corpses;
   - the harness snap at half life (it gets faster, and the sledge stays behind as cover);
   - the pounce;
   - two howls (at 40% and 20%), each bringing 4 hounds;
   - circle and rush.

   Our bot beat it at level 8 in about 54 s with 4 potions.
6. **Die to it once.** You should wake at Blackpine's waypoint, and the hound should be back at full life in its yard,
   still harnessed.
7. **Relight the mill.** After the kill, press A (or F) at the cold fire in the yard. You should get one skill point,
   the waypoint, Edda (talk to her: she heals and sells draughts), the stash and a fire to rest at. Quit and reload:
   you should wake at the mill with the fire burning and no hound.

### Questions
1. **Can you read the hound's tells?** Is there enough warning before the lash, the drag, the pounce and the rush? Is
   any blow unfair?
2. **Does it last about right?** The plan says about 60 s at level 8. Is it too long, too short, or too spiky?
3. **Do your Mixamo clips read at the game camera?** The burst, the ground cast, the raise, the buff, the roll and the
   drinking. Any that look wrong?
4. **Are the minions useful, or in the way?** Do the Wailers keep their distance?
5. **Does the mill feel like a second town** once it's lit?
6. Any stutter on the climb or in the fight with the summoned hounds? (Your RTX 2070 numbers are the only real ones.)

## M4a: the road out (about 30-40 minutes)

The first-playable world up to Blackpine Wood: **Saltwick Hold** (the town: the fire, Brannoc, Tova the healer, Old
Hessa the ice-cutter, the stash, a waypoint), **Drift Road** (levels 1-3) and **Blackpine Wood** (levels 4-7), joined by
edges that load ahead so you walk through without a pause. Waypoints, a corner map and a full map, the full stash
(material tab and shared tabs), 4 cellars, 2 events, and saves that put you back at your last waypoint. Frostgate Mill
and the Sledge-Hound are M4b: the pass beyond Blackpine is closed. What was built and checked:
[M4A_RESULTS.md](M4A_RESULTS.md).

```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m4a/world && tools/play.sh road
```
`road` plays in its own save slot, so your M1-M3 hero is not touched. The first time it starts a new level 1 hero in
Saltwick Hold; after that it loads him where he last touched a waypoint. To start over: `tools/play.sh road -- fresh`.

### New controls

| Do | Pad | Keyboard and mouse |
|---|---|---|
| Use a waypoint (travel menu) | A next to its blue ward flame | F, or click it |
| In the menu: choose, travel, close | d-pad or stick, A, B | arrows and Enter, or click a row; Esc or click outside |
| Full map | **View** (Back): a tap opens and closes it; the corner map shows "Back: map" | **Tab** |
| Close the map | View or B | Tab, Esc or a click |
| Drop an item at your feet (inventory) | **hold X** on the held or focused item, never on worn gear (a bar fills; since 2026-12-03, R3 sorts) | click outside the panel with it held, or G twice |
| Item labels on / off | Options tab (View is now the map) | L |
| Go down a cellar / climb out | A at the door / at the stair | F, or click |
| Start an event | the cairn starts when you walk in; elsewhere A at the event's lantern on a post | F, or click the lantern |
| Thaw someone / help an ally up (events) | A next to them, then stand still | F, or click them (the top of the ice works) |
| Stash tabs (at the stash) | LT / RT | click the tab names |
| Material tab: put in / take out | A on a held item / A on a slot; X takes one to the backpack | click; right click |
| Sort the backpack or a stash tab (2026-12-03) | **R3** sorts the grid the cursor is on (the backpack otherwise) | **O**, or the Sort chip |

### Try these

1. **Start a new hero in Saltwick Hold and walk out through Drift Road into Blackpine Wood without a pause at the
   edge.** Leave by the gate south of the market (the lane past the stash). At the far end of Drift Road a plank bridge
   crosses a frozen stream into the wood: walk straight over it. Is there any hitch, stutter or black fade at the gate
   or the bridge? (A short fade is the fallback if the next zone isn't ready; you should not see it.)
2. **Touch each waypoint and travel home.** Each zone has one (a cold blue-white ward flame on a carved stone in a ring of
   standing stones, since your playtest: Saltwick's by the market, Drift Road's half way, Blackpine's half way through
   the wood; the orange fire is only the town's). Walk up to it (the ward flame lights), press A
   at it, pick Saltwick Hold. Then travel back out.
3. **Clear a cellar.** Doors in rocks by the road (two on each road; they show as squares on the map). Go down, kill the
   pack, open the chest, climb out.
4. **Use the stash and the material tab.** At the stash in the market: put gear in the personal tab, Cinders, gems and
   Tinder in the material tab (they stack to 999), and something in a shared tab. Talk to **Tova** (free healing,
   draughts, a free respec below level 15) and **Old Hessa** (gambling: an unknown item for 300 + 150 x your level).
5. **Read the map on the gamepad.** Press View for the full map, and glance at the corner map while you walk. Can you
   find the next zone, the waypoint and the cellar doors?
6. **Quit and reload.** Quit anywhere (the menu's Save game & quit, or close the window), start `tools/play.sh road` again:
   you should be at the last waypoint you touched, with everything you carried.
7. **The events (optional):** on Drift Road, the cairn: keep its fire lit 60 s against waves (stay close). In Blackpine
   Wood, Free the Frozen: begin at the lantern, then use each frozen villager's ice and stand still to thaw them while
   Rime-Callers try to seal them again (a blue beam: hit the caster). The event's box top right says what to do.

**The performance check (about 15 minutes, one window, no sound, your saves untouched):**
```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m4a/world && tools/bench/run_m4a_bench.sh
```
A hero who cannot die walks Saltwick -> Drift Road -> over the bridge -> Blackpine Wood's waypoint. Please paste the
block between the "copy" lines back.

**Your AI images are in** (a separate commit): the painted icons in the inventory (Options -> "Painted item icons" to
compare with the rendered set), two ward banners in Saltwick (one by the fire), and the wool as a faint detail on the
mantle. (The textured porcelain mask that was here, off by default, is retired: the hero now wears sheet 13's beaked
mask, 2026-12-02.)

### Please re-check after the playtest fixes (2026-11-29)

1. **The full map on the pad:** press **View** (Back) in town, on the road and in a cellar: it opens; View or B closes
   it. The corner map shows "Back: map". Item labels are now in the Options tab (L on the keyboard).
2. **Dropping on the pad:** in the inventory, put the cursor on an item (or hold one) and press **R3**: it asks; press
   R3 again to drop it at your feet. Then walk onto it and pick it up with A. Moving the cursor cancels the question.
3. **The waypoint vs the town fire:** in Saltwick, the waypoint is now a cold blue-white flame on a carved stone; the
   great fire stays orange. On both maps the waypoint is a blue flame on a stone, the fire an orange disc.
4. **Fuller zones:** pines now stand at the road's edges in Drift Road and Blackpine, with a faint cold edge so they
   read at night. Does it feel less empty, and do the trees get in the way? **Please rerun the bench**
   (`tools/bench/run_m4a_bench.sh`) and paste its table: there are more trees to draw.

### Questions
1. **Does levelling 1 -> 6 feel right?** The plan expects about level 5 leaving Drift Road and 6 early in Blackpine Wood
   (our bot: level 5 after 5 minutes on Drift Road, 6 at Blackpine's waypoint).
2. The gate and the bridge: **any pause at all?**
3. Are the packs too dense, too sparse, or right? (Blackpine has 250 monsters; packs come about every 13 m.)
4. The **Rime-Callers** (the blue mages in the wood): can you read their shard tell (a pale blue line on the ground,
   1 second) and their ice shields on other monsters?
5. The map and the waypoint menu on the pad: easy to read and use?
6. The night look is on in every zone: does it hold up on the roads, and the bench's last line: PASS or FAIL?
7. Your images: keep the painted icons as the default? Does the banner hold up next to the kit pieces? Mask on or off?

## M3: the art route trial (about 20 minutes)

The Leechwright is a real character now: a CC0 body and rig with hands (Quaternius), dressed by a script as the
masked Leechwright (dark hood, sheet 13's beaked mechanical mask with round dark lenses and a coal breathing in the beak, ragged mantle, long coat, the bone saw on his back), with 9
clips retargeted from a CC0 animation library. Weapons sit in his fist, the helm on his head, and armour tints his coat,
gloves, boots and belt. The Sledge-Hound has its first clips and a code-driven chain lash. Everything comes out of one
scripted Blender pipeline, at $0. What was built and checked: [M3_RESULTS.md](M3_RESULTS.md).

**1. Look at the renders and screenshots** in `~/.local/share/rimeblood-agents/evidence/m3/` (software-rendered on a virtual
screen; your GPU will show the same models): `renders/sheet_bare.png` (four angles), `renders/sheet_*.png` (each
weapon, the helm, the three armour tints), `m3_1b_square_night_bare_crop.png` (the game camera at night, close),
`icons/icons_sheet.png`, and `m3_hound_clips.mp4` (35 s, every hound clip).

**2. Swap gear and watch the hero change (about 10 minutes):**
```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m3/art-route && tools/play.sh gear
```
The square at night with a fresh level 5 hero who is **never saved** (your own hero is not loaded and your save is not
touched). He wears a plain Quilted Coat and holds the Gutting Lancet; the rest is in his backpack. Open the inventory
(Start / **I**) and try:
- **each weapon**: equip the Hatchet, then the Skinning Knife, then the Gutting Lancet again (X on the pad, right click
  with the mouse). Each should sit in his right fist and swing with his attack. Take the weapon off on the paper doll
  (X or right click on the main-hand slot): his hand should be empty.
- **the helm**: equip the Wool Hood. It takes the place of his own dark hood, and the mask should still show. Take it
  off: his own hood comes back.
- **the armour tints**: swap the plain Quilted Coat for the Magic one (indigo), then the Rare one (oxblood); equip the
  Rare Mittens, Fur Boots and Rope Belt. Only the piece you change should change colour. Take the coat off: the coat
  goes back to his own near-black.
- the icons: the M3 items now show rendered icons instead of drawn shapes.

Then close the menu and walk round the square and up the road. **Listen to the footsteps** (fixed after your first
playtest): one per foot as it lands, with a boot print going down under that foot at the same moment; none while he
stands, casts or rolls. Walk in a straight line and in curves. (the Leeched are there as in M2). **Does he read as the
masked Leechwright at game distance, at night**, walking down the screen towards you (the mask shows) and away (the hood
and mantle carry it)? `tools/play.sh square` shows your own hero with the new model, read-only as before.

**3. Review the hound's clips by eye (about 5 minutes):**
```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m3/art-route && tools/play.sh hound
```
| Do | Pad | Keyboard |
|---|---|---|
| Pick a clip: 1 idle, 2 run, 3 walk, 4 bite, 5 hit, 6 death, 7 pounce, 8 **chain lash** (code-driven) | d-pad left / right | **1-8**, or the arrows |
| Replay it | A | Enter |

The camera circles slowly; the hero stands beside it for scale. Clips that end replay after a short pause. Judge each
one: does it read as a huge, heavy hound? The chain lash is the §7 fallback (the bite clip plus a chain swung by code:
it glows for 0.9 s, then sweeps 120° in front).

**4. The performance check (about 2 minutes, one window, no sound, your save untouched):**
```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m3/art-route && tools/bench/run_m2_bench.sh
```
M2's bench, now with the new hero (68 bones, about 27k triangles instead of Kenney's 7-bone figure). Please paste the
block between the "copy" lines back. The pass rule: 95% of frames under 16.6 ms and none over 33 ms at 1080p.

### Questions
0. **Footsteps:** does each sound land with a foot now, and does each print appear under it? Do his feet still slide
   on the snow at a run?
1. Does each weapon, the helm and each armour tint **change the hero the way you expect, and change back**?
2. **Does the hero read as the masked Leechwright at game distance, at night?** Is the mask too bright, too dim, or
   right? (Its faint self-light is one value: `hero_mask_glow` in `systems/tuning.gd`.)
3. The helm: is replacing his hood (mask still showing) the right call, or should helms sit over the hood?
4. **Each hound clip**: keep, fix, or replace? Is the chain lash good enough as a code-driven move?
5. The bench's last line: PASS or FAIL?
6. Plan questions #27 (a paid kit) and #1 (Mixamo): see "What a paid kit or Mixamo would add" in
   [M3_RESULTS.md](M3_RESULTS.md).

## M2: the look test, "one beautiful room" (about 15 minutes)

Saltwick's fire square at night and 52 m of road along a cliff, with the full look: volumetric fog, falling snow,
snow on the ground with blue shadows, the fire as the only warm light, blood on the snow, a colour grade, bloom, a
vignette, footprints, the glacier's red wound in the valley mist. 20 Leeched on the road. **Open Vein** is new (and
lent to you here at any level). The houses, pines and props are Kenney placeholder kits (CC0); M3 is the art
route. What was built and checked: [M2_RESULTS.md](M2_RESULTS.md).

**1. Look at the 5 screenshots and the 2-minute clip** in `~/.local/share/rimeblood-agents/evidence/m2/`
(`m2_1_square.png` ... `m2_5_whiteout.png`, `m2_clip.mp4`). They were rendered in software on a virtual screen:
your GPU will show the same scene, possibly a little different in colour and bloom.

**2. Play it (about 5 minutes):**
```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m2/look-test && tools/play.sh square
```
Your M1 hero is loaded but **your save is never written here**, so nothing you do in the square sticks. Everything
plays as on the M1 road: walk out of the square up the road (screen up-right), fight the four packs, rest at the
fire to bring them back. `tools/play.sh` with no word still starts the M1 road.

| Do | Pad | Keyboard and mouse |
|---|---|---|
| Open Vein: hold to drain one enemy within 12 m (heals you a little, costs Warmth) | hold **RT** | hold **4** |
| The Whiteout on / off | Start, Options, "Whiteout" | **F10** |
| The Leech Bolt feel pass on / off (as before) | Start, Options | F9 |

**What to read, at night and then in the Whiteout:**
1. Every Leeched: its **cyan eyes**, and its body flashing cyan when it winds up a blow (the tell). In the
   Whiteout, the ones within 12 m of you get a dark outline (cyan during the tell); farther ones fade into the storm.
2. You: a small warm light in front and a cold rim behind; the fog and snow thin out round you.
3. Blood: bright and steaming when fresh, dark red after a few seconds, gone after 30 s.
4. Drops: labels and beams stay sharp through the fog.

**The performance check (about 2 minutes, one window, no sound, your save untouched):**
```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m2/look-test && tools/bench/run_m2_bench.sh
```
A scripted hero walks the road fighting at night, then back in the Whiteout. Please paste the block between the
"copy" lines back to us. The pass rule: 95% of frames under 16.6 ms and none over 33 ms at 1080p.

### Questions
1. **Do the 5 screenshots and the clip look like the village sheet (ART_DIRECTION 03)?** What is the first thing
   you would change?
2. Can you read every enemy and every tell at night? In the Whiteout?
3. Is the fire warm enough and the rest cold enough, or is the grade too blue?
4. Does Open Vein look and feel like draining blood?
5. The bench's last line: PASS or FAIL?

## M1b follow-up: the Leech Bolt feel pass (about 10 minutes)

You said Leech Bolt might feel flat. This pass changes how it **looks and sounds**, not what it does: still
6-10 damage, 2 casts a second, 22 m, free, +2 Warmth a hit, and level 1 trash still dies in 3-4 bolts. The game
now has **real recorded sounds** from the three Kenney packs you downloaded (CC0), plus code-made stand-ins where
nothing in them fitted. Details: [M1B_RESULTS.md](M1B_RESULTS.md) ("The Leech Bolt feel pass"); every sound and
its file: [SOUNDS.md](SOUNDS.md).

**Start it** (the branch is checked out in the agent's worktree, so check out the remote branch detached):
```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m1b/loot-loop && tools/play.sh
```

**Press F9 any time** (or Options, "Combat feel") to switch the whole pass off and on, in the same fight, and
compare. Off is exactly M1a's bolt: round, from your body, 26 m/s, silent.

What changed, with the feel on:
1. **Sound.** A hiss when the bolt leaves your hand, a soft wet hit, a heavier hit on a kill, each with a slightly
   different pitch every time. The rest of the kit has a sound too: the basic attack (swing and hit), Clot Shards
   (throw and a glassy hit), Raise Thrall, Red Mist, the dodge, an enemy dying, you being hit, footsteps in the
   snow. The Rare drop is still the loudest thing in a fight. The inventory and menus have sounds too (coins,
   leather, a latch for sockets, the pot, the stash's lid, menu clicks, a buzz when something is refused);
   those stay on with F9.
2. **The leech.** On each hit a small red ember flies back from the enemy to you (about 0.3 s) and your Warmth bar
   glows when it arrives. (The Warmth itself still comes at the moment of the hit.)
3. **The bolt.** It leaves your hand, not your middle; it is stretched along its flight with a short fading red
   trail and a small red light on the snow, and it flies faster (33 m/s instead of 26).
4. **The cast.** A red flash at your hand and a small kick back of your body (only the model; you don't move).
5. **The impact.** The enemy flinches away along the bolt, a blood splash lands on the snow along it, a quick light
   flashes. A killing bolt makes a bigger burst, and the body falls back and slides a little along the bolt.

No camera shake, and hit-stop is unchanged (still in Options).

### Questions
1. **Does Leech Bolt still feel flat?** Compare F9 on and off on the first pack.
2. **Do any sounds sound wrong?** Tell us the slot name from [SOUNDS.md](SOUNDS.md) (find it by what you were
   doing). Five are still code-made stand-ins because nothing in the packs fitted: the Leech Bolt cast, the wisp,
   the Clot Shards throw, Raise Thrall and Red Mist. If you find files for those, drop them in `assets/sounds/`
   named after the slot (e.g. `bolt_cast.ogg`).
3. Is the wisp readable in a pack, or too much with The Last Wick (F7; three bolts a cast)?

## M1b: the loot loop (about 20-30 minutes)

The M1a road, now with loot: every kill rolls the drop table, items lie on the ground with coloured labels,
beams and drop sounds, and you have an inventory, a paper doll, Brannoc the smith, a stash, the Hearth-Pot and
the first Forging, **Banked Fire**. Also new: the **skill-slot screen** (your 2026-11-28 decision). Grey boxes,
placeholder icons and placeholder drop sounds made in code. What was built and
measured: [M1B_RESULTS.md](M1B_RESULTS.md).

**Start it (one command, in a terminal):**
```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m1b/loot-loop && tools/play.sh
```
Your M1a hero carries over (the save is upgraded on load: your stub lancet becomes a Plain Gutting Lancet in
your hand; your gold, level and skills stay). A new hero starts with no gold. To start over, delete
`~/.local/share/godot/app_userdata/Rimeblood/saves/`.

### New controls

Everything from M1a stays. New:

| | Gamepad | Keyboard and mouse |
|---|---|---|
| Inventory (paper doll, backpack, Hearth-Pot) | Start (opens on the inventory; LB / RB to the other tabs) | I (or Esc) |
| Pick up an item, open the chest, talk to Brannoc, open the stash | A next to it (the item's label grows when A will take it) | Left-click the item, its label, the chest, Brannoc or the stash |
| Choose among items lying on top of each other (owner playtest 2026-12-01) | d-pad right moves A's pick to the next item in reach (the hint shows "2 of 3") | Left-click the label you want |
| Gold and potions | Walk over them | Walk over them |
| Item labels on / off | Options tab (View is the full map since M4a) | L; hold Alt to show them while they are off |
| Loot filter: Show all, Default, Strict, Very strict | Options tab | Z |
| Skill slots | Start, then RB to Skills (top row) | K (top row) |
| Debug drops | | F7: The Last Wick (the unique); F8: a Tallow and a Soot |
| Combat feel on / off (the Leech Bolt pass) | | F9 (also in Options) |

**In the inventory** (the game keeps running behind it; the hero stands still while it is open):

| | Gamepad | Mouse |
|---|---|---|
| Move the cursor | D-pad or left stick (hold to repeat); it jumps between the doll, the backpack and the side panel at their edges | Point |
| Pick up / place / swap / equip on the doll / socket a Cinder or gem into an item / buy / sell | A | Left click |
| Quick move: equip or take off, to and from the stash or the Hearth-Pot, sell at Brannoc, buy from him | X | Right click |
| Stoke the Hearth-Pot, or drink a potion under the cursor | Y | The Stoke button / right click on a potion |
| Put a held item back (then close) | B | Esc |
| Drop an item at your feet | **hold X** on the held or focused item, never on worn gear (2026-12-03; was R3 twice), or X while holding it | Click outside the panel with it held, or G twice |
| Side panel (Hearth-Pot / stash / Brannoc) | LT / RT | Click its name |

### Try these (the seven M1b checks)

1. **Labels and sounds.** Fight up the road. Drops show coloured labels: grey Worn is hidden, white Plain,
   grey for socketed whites, blue Magic, **yellow Rare** (with a beam and a bright rising bell), gold Unique,
   pale red Forgings, tan for Cinders, gems and Tinder (Cinders get an ember-coloured beam). **Can you tell a
   Rare by its sound alone, without looking?** (Expect a Rare every two or three clears, more from the
   champions and Oskel; F7 drops the unique if you want to hear its gong.)
2. **The Default filter.** It hides Worn junk but keeps socketed whites and Fine ones ("Fine Wool Hood").
   Press Z (or the Options tab) to try Strict and Very strict, then come back to Default.
3. **The lancet in your hand.** Your weapon is drawn on your right hand. Swap in another weapon (a Skinning
   Knife, a Hatchet, a Driftwood Staff) and watch it change; a vessel or a shield shows in the left hand.
4. **Banked Fire.** Open the **old chest** by the fire (once per save: 1 Tallow, 4 Soot, 3 Rough Amber). Buy
   the **2-socket Gutting Lancet** from Brannoc (150 gold, about two clears of the road; your M1a hero already
   has 200). In the inventory, pick up the Tallow (A), put it on the lancet (A), then the Soot: the lancet
   becomes **Banked Fire** (pale red). Brannoc always has another 2-socket lancet: put a Soot in first and a
   Tallow second, and nothing forms. (The chest's Tallow goes into the first lancet; for the second you need
   one more Tallow and Soot from drops, or F8.) Banked Fire needs level 4 to wear.
5. **The Hearth-Pot.** Put 3 Soot in the pot (X on each) and Stoke (Y): one Peat. Then 3 Rough Amber: one Cut
   Amber.
6. **Leech Bolt on the sheet.** On the Character tab, Leech Bolt's line ends with "gear x1.05" with the plain
   lancet. Wield Banked Fire: it reads x1.16 to x1.24 (x1.20 on an average roll), about 15% more damage.
7. **The stash.** Put something in the stash (the box right of the fire; X moves things across), quit
   (Start, "Save game & quit"), start again: it is still there.

**And the skill slots:** Start, RB to Skills (or K). The top row is your six slots (basic, core, 1-4). Press
one, then pick a learned skill; a skill already on another slot swaps with it. Try Clot Shards on X (right
mouse) and Leech Bolt on Y (1). It refuses while you are fighting (a blow in the last 4 seconds or an awake
enemy within 15 m). The bar at the bottom follows, and the layout is saved.

### The questions we most need answered

1. **Is loot exciting?** Do drops make you want to clear "one more road"? Is the rate right (about 20 drops
   a clear, most of them white), and does a Rare feel like an event?
2. **Is the inventory comfortable on the pad?** Moving the cursor, picking up, socketing, selling and stashing
   with A / X / Y / B. Anything slow, unclear or easy to do by mistake? (The cursor moves one cell a press; the
   stick repeats.)
3. **Is the skill swap clear?** Could you find it, and did you understand what each slot button is?

Also: **does Leech Bolt feel flat?** You liked Clot Shards and the Thralls but didn't mention it.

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
| Close view (in and out) | L3 | V, or wheel in past the nearest zoom |
| Menu: character, skills, options | Start (LB / RB switch tabs, A presses, B closes) | Esc; C character, K skills |
| Debug | Back: crowd mode | F2 crowd mode, F3 fps overlay, F4 minion spike (16 Thralls), F6 damage numbers |

Red Mist and the dodge never follow the lock: the left stick on a gamepad, the cursor on keyboard and mouse.
Hold a skill button to keep casting. Skill points do nothing until you place them: Start (or K) when the
gold "Points to place" line shows at the top left.

### What to try

1. **Fight at level 1.** Walk up the road (screen up-right; on the mouse, hold the left button ahead of you).
   Lock the first pack with R3 or middle mouse. Leech Bolt should
   kill a Leeched in 3-4 hits; the basic attack is weaker but gives back Warmth. Watch for the **cold cyan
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
8. **Quit and start again** (Start, "Save game & quit", then `tools/play.sh`): you should be exactly where you left
   off (level, points, skills, belt, gold), standing at the fire.
9. Optional: F4 then Raise Thrall near several corpses raises up to 16 Thralls (the minion stress case); F3
   shows fps.

### The three questions we most need answered

1. **Does the hit feel good?** Leech Bolt and Clot Shards on the Leeched: is there enough weight (the short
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
