# New ARPG: owner brief (2026-11-28)

Status: planning from scratch. Lantern Keeper stays as it is (github tim-carey-code/lantern-keeper, play branch proto/kl-hollow at 634c10d); nothing there is deleted or archived.

## Why start over (owner)
"I think we need to start over and plan another ARPG especially since this game was not an ARPG from the start so we have been fighting backwards now trying to make a game that wasn't meant to be made that way to start."

## What the owner wants (his words, lightly tidied)
- **Diablo II is my favorite ARPG of all time.** I love:
  - the loot system; "the whole item balancing is perfect": whites, socketable items, rares, set items, uniques, etc.
  - runes and runewords
  - the leveling, the skill tree
  - the character equipment and equipping gear
  - health and mana potions
  - the theme of blood and evil, fighting against Diablo and evil
  - the different character classes and their unique abilities
- **Path of Exile**, because of how fast paced it is; same with **Torchlight**.
- **Size:** "something built around endless replay with loot chasing."
- **World:** "if we could somehow combine the world aspect of D4 but have all the other aspects of Diablo II, that could be something."

## Not yet answered by the owner (assumptions until he says otherwise)
- **Decided (owner, 2026-11-28): a new world.** "New world definitely, let's leave Lantern Keeper for now." Dark blood-and-evil theme, original names and lore. Lantern Keeper is parked, untouched.
- Shape: assumed Godot 4.7.2, 2D, gamepad first with keyboard/mouse, Linux, one developer plus AI agents; art via the Gemini sheet -> sprite tool pipeline built for Lantern Keeper. Top-down vs. isometric is open.

## Known from Lantern Keeper playtests (owner)
- Loves target lock on R3; plays on a gamepad.
- Bosses must actively fight, with move variety; "boring" is the worst outcome.
- Enemy damage must make sense (a mid-boss must hit harder than trash).
- Dislikes the game pushing upgrades for skills he isn't using; wants to choose.
- "Art and sounds will go a long way."

## Decisions on 2026-11-28 (after the pitches)
- **Pitch chosen: Rimeblood's world, with the Leechwright** (the blood mage from The Red Tithe) in place of the Wolfsworn. Owner: "Rimeblood's world with the leechwright sounds AWESOME especially with some pretty good graphics." Classes: Emberkeeper, Rimebreaker, Leechwright. Which is built first: open.
- **3D, not 2D.** Owner: "I think I want to do 3D like PoE, D4, Last Epoch etc." This replaces the 2D assumption above and the research brief's section 7 (scope and camera), which was written for 2D. Engine, art pipeline and scope for 3D are being researched before the plan is written.
- The 2D sprite pipeline (Gemini sheets -> sprite tool) does not carry over to 3D characters. It may still serve for icons, UI and concept art.

## Owner's machine (checked 2026-11-28)
RTX 2070 (8 GB), 24 threads, 30 GB RAM, Arch Linux, about 95 GB free disk. Godot 4.7.2 installed. Blender not installed.

## Decisions on 2026-11-28 (after the 3D brief)
Owner, in reply to the 3D brief's decision list:
1. **Engine: Godot** (4.7.2, 3D, Forward+). If the 150-enemy stress test fails on his RTX 2070, the engine question reopens.
2. **Look: stylised**, carried by lighting, fog, snow, firelight and blood.
3. **Camera: fixed angle** (like D2 and PoE).
4. **First class: the Leechwright** (blood mage). Emberkeeper and Rimebreaker follow.
5. **Project at `~/Projects/rimeblood`, private GitHub repo: approved. Installing Blender: approved** ("I was going to get it anyway").
- **Spending: none approved.** Free CC0 kits and free animation libraries only, until the owner has seen the look test and approves a budget. AI-made art in the shipped game: not decided.
- "Rimeblood" and all names are working names, not checked against trademarks.
