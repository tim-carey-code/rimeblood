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

## Blender (2026-11-28)
The owner installed Blender 5.3.0 as a Flatpak (`org.blender.Blender`, system install). `blender` on the PATH is a small wrapper at `~/.local/bin/blender` that runs the Flatpak; headless `blender --background --python ...` works. The Flatpak has host file access.

## M0 GPU result (owner ran the bench, 2026-11-28)
RTX 2070 at 1080p, V-Sync off, fog, snow and fire light on, placeholder CC0 models: 150 enemies about 280 fps average (1% low about 165-177); 250 enemies about 185 fps (1% low about 118). All three crowd presets are within a few percent of each other; preset c (baked far tier) cuts draw calls by about 30% but does not raise fps. Full table: `docs/planning/owner-results/m0_gpu_bench_2026-11-28.txt`. **The Godot decision stands.** His CPU is an Intel Core Ultra 7 270K Plus.

## Decisions on 2026-11-28 (the plan's departures from Diablo II, and the gamepad)
Owner: "all good to the 9 questions, it's basically D2 but better which is what I want, which is also basically a mix of D2 + PoE, but also its own game, not just a clone of those two games." So, as recommended:
1. **No misses** (no hit-chance or attack-rating rolls).
2. **No durability or repairs**, and so no ethereal items.
3. **Level cap 70** for now.
4. **Potions D2-style** (dropped and bought, on the belt) **with a small refill from kills.**
5. **A dodge roll for every class.**
6. **Death:** lose some gold, plus a little XP on the harder tiers; no corpse run.
7. **Mana is called "Warmth"**; it works like mana.
8. **Hirelings, charms and weapon swap are left out for now**; they can come later.
9. **Rename** "Emberkeeper", "Ember Pot" (too close to Torchlight's Embermage and Ember gems) and "Hollowborn" (a 2026 Steam game title). **New names (owner, 2026-11-28): the Hollowed** (was Hollowborn), **Hearthkeeper** (was Emberkeeper), **the Hearth-Pot** (was the Ember Pot). Cinders and Forgings keep their names.
- **Gamepad layout approved as a start** (remappable): A basic attack or pick up/talk; X, Y, B, RB, RT skills 1-5 with the movement skill on RB; hold LB for skills 6-10; LT dodge; R3 target lock; D-pad potions.
- **Guiding line for every design call:** D2's systems plus PoE's pace, but its own game, not a clone of either.

## Decisions on 2026-12-01 (AI 3D)
- **Meshy approved** as an image-to-3D tool, next to Tripo3D (owner, 2026-12-01). The owner is on a **paid Meshy plan**, so
  the outputs are his for commercial use. Cleaned in the Blender pipeline (`tools/art/build_ai_props.py`) and logged in
  `assets/AI_ASSETS.md`. The first batch is props only; the Meshy creature (the rigged Hollowed) waits for its own slice.
- **ChatGPT approved** for images (owner, 2026-12-01): the Meshy props' source images were made with ChatGPT.
- **The Meshy props are textured by default** (owner's art review, 2026-12-01): the cleaned base-colour texture, not the
  flat K1 palette.

## Decisions on 2026-12-01 (quests)
- **Quests were never in the plan**; the owner asked for them ("I do not think they were in the game plan at all? We
  might want to start planning that"). Plan: `docs/planning/QUESTS_PLAN.md` (PR #13).
- **Decisions Q1–Q9 of that plan approved as recommended** ("questions 1-9 I agree with the recommendations"; "im on
  board with the document"): M4f, quests and the journal, is its own milestone; stoking a correct but unknown recipe
  works and teaches it; Brannoc hands over the pot; the Forgings quest is main-line; quests happen once per character;
  Act 1 gives 2 quest skill points and 4 stat points; X folds a recipe group; old saves keep Kindle Up, Brighten and
  Thaw; NPCs speak 1–4 skippable lines. **Show only the recipes found** (owner's playtest item 4).

## Decisions on 2026-12-02 (the studio)
- **Ten studio roles** (`docs/studio/STUDIO.md`): "10 roles is probably right ... perfect for a small team. Not too much
  not too little."
- **Agents may change placeholder `Tuning` numbers on their own** (said in the PR); the plan's formulas, drop rates
  and boss numbers still need the owner: "it will keep small tweaks fast and anything that shapes the game stays with me."

## Decisions on 2026-12-02 (the story)
- **Keep the world, replace the story** (owner, on a decision card): the title, the systems, the art sheets and Act 1
  stay; the old backstory (Mother Rime stole the sun) goes. The replacement is a draft, not canon:
  `docs/story/CLAUDE_PITCH_V2.md`. Why: the first pitches echoed too many existing games (the owner: "the story is not
  that original is it").
- **People speak.** "A BIG GAP ... is the 'nobody speaks' crap, can we get rid of that? We need the NPCs to speak, how
  else are we going to tell a story." The line "nobody in this game speaks" was an art note about face rigs, not an
  owner decision; it is withdrawn. The Leechwright stays masked with no face rig.
- **Text plus recorded voice, like Path of Exile:** "I can record voices of characters" (owner). The panel shows the
  text and a recording reads it; no lip-sync. Who voices which character is open.
- **Names locked: the Leeched** (was the Hollowed) **and the Widow of Varrow** (was Mother Rime). First "I suppose",
  then "those names are good enough to lock". The owner found "the Hollowed" too generic and "Mother Rime" too close to
  D&D's *Rime of the Frostmaiden*. `AGENTS.md`, the plan and `strings/` still carry the old names: renaming them is its
  own change.
- **The replacement story's direction is approved** (the owner's answers to `CLAUDE_PITCH_V2.md` §11): it reads as
  Rimeblood's own ("i love dark souls so fuck it", on the remaining Dark Souls echo); the Red Sun with the coal-lords is
  evil enough; the ending stands (every hearth goes dark so the sun can rise); voices wait until the lines exist. The
  one-page spine for his sign-off is `docs/story/STORY_SPINE.md`.
- **The ending: "the hero is the one who takes the fall."** Read as both meanings until he says otherwise: the hero
  pays the price (gives their own warmth for the sun's first beat) and takes the blame (walks out cold into a town of
  dead hearths). Every hearth still goes dark. **The hero survives, cold** (owner: "surviving the cold is right ... so the endgame
  not only will exist but makes sense story wise").
- **The Widow of Varrow must read clearly.** The owner could not tell if she was a villain or a victim. The spine now
  says: Chapter I's villain, right about the danger and wrong about the cure, an ally by the end. **He chose that**
  on a decision card ("Villain first, ally at the end") over a pure villain or a pure victim.
- **The story spine is signed off** (`docs/story/STORY_SPINE.md`): "yes the spine is good to sign off and the story
  bible can be built on it." It is now the story's canon backbone. `GAME_PLAN.md` §2 and `AGENTS.md` still describe the
  old story and names until they are updated.

## Decisions on 2026-12-02 (story bible, round 1)
Tim: "all yes" to round 1 (`docs/story/STORY_BIBLE.md` §15), on the signed-off spine (`docs/story/STORY_SPINE.md`):
1. Pitch v2's detail is the bible's working draft, changeable piece by piece.
2. **Rimeblood** is the sun's blood, frozen: the red threads in the ice and the veins under the Skarn.
3. The hero was half drained in the first years and learned to pull back; Tova treated them.
4. After the dawn the sun is mended but weak: short grey days, the endgame at night and underground, towns guarding
   ordinary fires that can die.
5. The chapters are **the Clamp, the Coal Road and the Red Sun**, replacing Dusk, the Long Night and Black Rime; the
   bible is written for ten acts with fold points.
6. The Hearth-Pot is one of the quay coal-pots Brannoc made: the pot that sold the sun mends it.
7. Free the Frozen stays, with a cost the Widow names in Act 4; Tova gives the opening relief-sledge job.

## Decisions on 2026-12-02 (story bible, round 2)
Tim: "all yes" to round 2 (`docs/story/STORY_BIBLE.md` §15):
1. The dated timeline of the nine years and the beats for Acts 2 to 4 are the working draft.
2. The Widow stays at Varrow through Chapter II, holding the waking sun alone.
3. At the start Saltwick fears the mask and needs the craft; Tova vouches for the hero.
4. The Hollow Reeve (shipped unique) is renamed **the Kept Thane**.
5. **The pinnacle is the missing fourth Sun-shard**: it never came back, which is why the mended sun is weak; the
   endgame hunts it and its holder is the pinnacle fight.
6. "Mother" is a hearth-witch's title (Mother Ninefrost, Mother Gravelid followed the Widow).
7. The voice guide (bible §12) stands.

## Decisions on 2026-12-02 (story bible, round 3: version 1)
Tim: "all yes" to round 3 (`docs/story/STORY_BIBLE.md` §15). The story bible is **version 1**.
1. Chapters II and III (Acts 5 to 10) as drafted are the working draft.
2. The coal-lords' cases stand, and their names stay Cinder titles (Harl Soot, Wick, Tallow, Glede).
3. **Saltwick kept the fourth Sun-shard**: hidden in the ice under the town, the Bore dug to fetch it; what its heat
   woke is the pinnacle.
4. Act 1 quest titles: The Quay Pot, The Relief Sledge, What the Ice Keeps, Tallow Then Soot, The Sledge Going North,
   The Kept Dead, Skarrow's Table, The Drag Marks.
5. An unnamed Saltwick voice speaks the act cards, shading the truth; the last card blames the hero.
6. The great evil's name stays **the Red Sun**.
7. One story for all three classes, with a few class lines per act.

## Decisions on 2026-12-02 (content)
- **World tiers become story chapters** (D1 in `docs/planning/CONTENT_ROADMAP.md`): "yeah i think tiers become
  chapters." Each tier brings new regions, foes and bosses; the campaign is never replayed at a higher difficulty. In
  the owner's words (2026-12-01): "new tier, new content, new challenges, new foes and bosses (some stronger old foes
  too because why not, fit it in the story), and we also need the story to back up a huge game." `GAME_PLAN.md` §2 and
  §8 now follow it (below).
- **The content roadmap's D1–D9, all as recommended** ("All as recommended", `docs/planning/CONTENT_ROADMAP.md` §10):
  plan all ten acts and decide each fold (Acts 2, 5, 9) when its act is about to start; level bands Chapter I 1–40,
  II 40–52, III 52–62, the endgame 62–70; the endgame after the story as E1 and E2, the temporary Tier II dropped and
  the `Tuning.world_tier` replay retired, Region 1's art after C1; C0 creature spike now and a decision on where the
  far-tier animation files live (Meshy credits beyond the plan come back to the owner); grey box first, art and sound
  one act behind; each boss its own rule and 6+ moves, move lists signed off by the owner before clips, 2–3 named
  uniques per act; `PIPELINE.md` before C0; voices written and recorded per act (who voices whom stays the owner's
  call); release shape decided at alpha. `GAME_PLAN.md` is updated to match (§2 chapters and bands, §8, the order of
  work, the M5 section).

## Decisions on 2026-12-02 (quests on the story bible)
Tim: "All as recommended" to `docs/planning/QUESTS_PLAN.md` §10 (version 2, on story bible v1):
1. Nobody from the relief sledge is alive in Act 1; Tova's job closes in Act 2, when one name from her list is among the
   roped village the hero cuts free.
2. Quest points keep §4.1's totals (6 skill, 10 stat) on the story's big turns: skill Act 1 two, Acts 3, 4, 7, 8 one
   each; stat Act 1 four, Acts 3, 6, 7 two each; the fold-point acts (2, 5, 9) and Act 10 none.
3. Edda's frozen sons wait for Act 4; in Act 1 she only asks.
4. Town NPCs talk the Diablo II way (greeting, this act's view, their thread, then the service) in a paged talk panel
   with voice (refines quest decision Q9).
5. Pierce is taught in Act 2's stilt town and Recast in Act 3's town, each by a town quest.
6. Quest XP is carved out of the plan's events line, at most 3% of an act's XP.
7. The Act 1 side-quest titles are working titles, each web-checked before it ships.
8. The Widow names Free the Frozen's cost either way; no story branches.
9. The shipped world-tier replay is retired from the story path; the content roadmap (PR #15) owns the change.

## Decisions on 2026-12-02 (the content pipeline)
Tim: "yes to both" to the two new sign-offs in `docs/studio/PIPELINE.md` §2 (PR #21, written under the content roadmap's D7):
1. A feel playtest at the end of each act's grey box (its C milestone), before its art starts.
2. Tim sees the concept or source images before anything goes into Meshy.
The rest of §2's table restates sign-offs already decided (STUDIO.md approval rules, D4, D6, D8).

## Decision on 2026-12-03 (the snowy night)
Tim: "it cant be a bright moonlight sky when its snowing". Of three overcast looks he picked **B** ("Yeah B looks good",
PR #57): while it snows there is no moon, only a soft top light from the cloud deck, the snow is the brightest surface,
and a faint cold light radius surrounds the hero. A moonlit night stays only for a clear night with no snow falling
(`Tuning.look_sky`).

## Decisions on 2026-12-03 (Act 2 bosses and the Frostjaw wolf)
Tim: "Approve as drafted" to PR #36:
1. The move lists in `docs/planning/briefs/ACT2_BOSSES.md`: Old Peatcrown (his armour regrows in red water) and the
   Long Drover (each tied rope shields him; cut the ropes). Numbers stay PROPOSED until the bench and Tim's sign-off.
2. B1: villagers still roped when the Drover reaches the north gate are lost; the fight never fails, only the count
   saved changes. B2: Peatcrown sits on the last floor of the bog barrow. B3: the Drover's dogs are the Frostjaw Hounds.
3. The Frostjaw wolf brief (`docs/art/frostjaw_hound/README.md`): local TRELLIS, fitted onto the Quaternius Wolf
   skeleton, Rigify only for missing clips; 6,000 triangles, 1024 px. Tim still approves the source image first.

## Decisions on 2026-12-03 (C1, Act 1 complete)
Tim: "C1-1 to C1-6 approved" (`docs/planning/briefs/C1_BRIEF.md` §2, PR #38):
1. C1-1: the Falls Road's shape as drawn (`docs/planning/C1_LAYOUTS.md` §3).
2. C1-2: the Ice Mine's shape: its room set, 2 floors at level 12, a waypoint on floor 2 (§4).
3. C1-3: the Mill Head gate opens with quest 8, after Skarrow's Table.
4. C1-4: try real height on the Descent as a spike; fall back to flat ground with drops if the tests fight it.
5. C1-5: the Ice Mine's floors are fixed (built once from a seed); rerolling waits for E1.
6. C1-6: signature drops as the brief's §4.4 table, with The Millstone at item level 7 so the Sledge-Hound carries it.
    The drop rates still come to Tim as a table from the Systems Designer.

**C1-6 follow-up (Tim, 2026-12-03):** Hask is level 5. He carries Grandmother's Mitten (item level 5), and
Mother Ninefrost keeps The Last Wick (item level 6), as recorded in the [C1 brief](briefs/C1_BRIEF.md#44-loot-uniques-sets-signature-drops).

## Decisions on 2026-12-03 (the pinnacle)
Tim, on `docs/planning/briefs/PINNACLE_BOSS.md` (PR #67): "1. dawn 2. yes 3. the key 4. Yes 5. Yes, but once its
defeated you need another key. Also the fight starts over from phase 1 6. Yes".
1. P1: the pinnacle is **Dawn**, Saltwick's council-head, woken by the fourth shard's heat (name working).
2. P2: his rule (warmth on credit: pots, the Tally, the Reckoning; the Draw in phase 3) and 12 moves in three phases as drafted.
3. P3: the fight opens with the Council's Seal (three pieces from the depth 3, 6 and 9 bosses, joined in the Hearth-Pot).
4. P4: the hero cannot carry the shard, leaves it, and Saltwick blames them; that is why he wakes again.
5. P5: a death keeps the Seal set for a retry, and a retry starts again from phase 1; a kill spends the Seal.
6. P6: the first kill guarantees one Dawn Cinder. Numbers and drop rates stay PROPOSED; lines DRAFT.
