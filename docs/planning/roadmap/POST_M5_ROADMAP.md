# Rimeblood: after M5, to a public release

**DRAFT for the owner's review, 2026-11-29.** Writer. Nothing here is approved. Every phase, gate and date is **PROPOSED**.

**Inputs (read-only):** `GAME_PLAN.md` (cited as §n), `M0`–`M4B_RESULTS.md`, `PLAYTEST.md`, `SOUNDS.md`, `planning/ART_DIRECTION.md` (**AD**), `planning/OWNER_BRIEF.md` (**OB**), `planning/research/RIMEBLOOD_3D_BRIEF.md` (**3D §n**), all from the `wt-m4c` worktree on 2026-11-29.

**Labels.** **Plan**: the plan says so (section cited). **PROPOSED**: my call, with a reason. **Inferred**: my reading, not stated in any source. **Estimate**: a guess, not a commitment.

---

## 0. In short

- After M5 the game is **pre-alpha**. One class with 10 of its 30 skills. One trimmed region at Tier I, plus a temporary Tier II. About an hour of campaign. Placeholder art. Mostly stand-in sound. **Estimate: about 10% of the full game by content.** The systems are much further along than that.
- **Owner decision (2026-12-01): skip M6 as a standalone private build.** After M5, go straight to the remaining Region 1 art and sound polish, accounting for work already done in M4e. Keep the existing milestone IDs for reference. This decision supersedes the old M6 proposal and any friends-build prerequisites or timing estimates below. Revisit external playtests later, without making them a gate for starting polish.
- **PROPOSED order:** M7 art pass on region 1 → M8 sound pass on region 1 (**vertical slice gate**) → M9 the Hearthkeeper → M10–M12 regions 2–4 (**alpha gate** after M12) → M13 endgame to level 70 → M14 the Rimebreaker → M15 performance → M16 UI/UX and accessibility (**beta gate**) → M17 release prep (**release gate**).
- Packaging, crash-report handoff and outside feedback can be scheduled later when needed; they are not a standalone M6 milestone.
- **The bottleneck moves from code to the owner.** Agents built M0–M4b in about two days. Art taste, sound, playtests and spending can't go that fast. The calendar below is set by owner hours, not agent hours.
- **Estimate:** a public release about **11–18 months after M5**, if the third class waits until after launch. Section 4 states the assumptions.

---

## 1. Where things stand after M5

### What exists (assuming M4c, M4d and M5 land as §11 describes)

| Area | Full game in the plan | After M5 | Share (estimate) |
|---|---|---|---|
| **Classes** | 3: Leechwright, Hearthkeeper, Rimebreaker (§0, §5) | The Leechwright only | 1 of 3 |
| **Skills** | 30 per class, gates 1 to 30 (§5): 90 in all | 10 Leechwright skills (gates 1 and 6), the movement skill and the dodge (§0; M4B results) | About 11% |
| **Regions** | 4 regions × 3 tiers, plus the sun's heart-chamber (§2; was Mother Rime's, see the note under M13) | Region 1 trimmed: Saltwick Hold, Drift Road, Blackpine Wood, Frostgate Mill, Thaw Barrows, the Gnawing Hall (§2). Weeping Falls and the Ice Mine are "Later". Tier II is a temporary table for region 1 at 13–20 (§8) | About 1 of 13 region-tier slots, partly |
| **Levels** | Cap 70 (§4.1; OB "for now") | Skarrow at level 10, leave at 11 (§0). The temporary Tier II runs to about 20 (**Inferred** from §8's 13–20) | About 20 of 70 levels, but only 1 h of play |
| **Play time** | Level 40 in about 15–20 h; level 70 in about 140–180 h (§4.1) | 60–75 min of campaign (§0), plus Tier II, Whiteout and Bore farming | About 5% of the Tier I campaign; under 1% of the time to cap |
| **Bosses** | Sledge-Hound and Skarrow so far. One act boss per region in each tier (**Inferred**: four Sun-shards come from Tier III act bosses, §8). The pinnacle (§8) | Sledge-Hound, Skarrow, and Bore depth bosses on reused rigs (M5; first to cut, §11) | 2 of at least 5 hand-made bosses |
| **Monster families** | Not counted in the plan | 5 (§7) | Unknown |
| **Items** | 33 tiered bases, 60+ affixes, 30 Cinders, Smithed items, more sets and uniques (§6) | 13 Homespun bases, plus Raider bases in Tier II (§6). 30 affixes, 10 Cinders, 4 Forgings, 8 uniques, 2 sets, 5 Hearth-Pot recipes, Frozen drops | About a third |
| **Endgame** | Whiteout rotation, Ice Cores and the Bore to depth 12, Tier III, Sun-shards, the heart-chamber (§8) | Whiteout rotation, Bore and Cores on a temporary base, Tier II, the Rekindling Mark (§11 M5) | The loop exists; the depth doesn't |
| **Systems** | Drop roll, Forgings, Hearth-Pot, Frozen, filter, stash, saves, tests (§6, §10) | Almost all built and tested (1,306 checks at M4b). Smithed items, Sun-shards, Tier III and the pinnacle are still missing | **Estimate:** 60–70% |
| **Art** | Stylised 3D to the locked concept sheets (§9; AD) | Placeholder: Kenney and KayKit CC0 pieces, the M3 masked hero on a Quaternius rig, the M3 hound, five owner-made AI images (icons on; mask texture off; wool on the mantle; one ward banner; M4A results) | Close to 0% final |
| **Sound** | Every §9 slot, region drones, boss layer | Kenney CC0 packs and code-made stand-ins. Most combat and boss slots are marked **"Still needed"** (SOUNDS.md) | Close to 0% final |

**Honest summary (estimate).** About **10% of the full game** by content and **60–70% of its systems**. Final art and sound: close to none. That matches the owner's framing: pre-alpha, and at most something a couple of friends could try.

**What I could not confirm.** M4c (Thaw Barrows, Skarrow) is in progress. M4d appears to cover Blackpine Wood's Whiteout, but the M4 split plan isn't in the repo. M5 hasn't started. This roadmap assumes both deliver §11's scope. M5's own cut order (depth bosses first, then modifiers beyond 4) may leave some of it for M13.

---

## 2. The stage ladder (PROPOSED)

Each stage has a plain definition and a gate. The gate passes only when every line in it is true. **Next gate after M5: the vertical slice.** The old friends-build row is retained only as a reference, not a gate.

| Stage | Plain definition | Gate: all of these must be true |
|---|---|---|
| **Friends build** (after M6) | The M5 game, packaged so 2–5 people the owner knows can install it, play it and report back. Placeholder art is fine | 1. A friend installs from a zip with no help, on the platforms chosen (decision D2). 2. The first hour runs with no crash to desktop in the owner's own clean-install run. 3. A crash leaves a report the friend can find and send by hand. 4. Feedback reaches the owner (a form, or an in-game note key). 5. Saves from this build will load in every later build (a fixture, §10) |
| **Vertical slice** (after M8) | Region 1, start to Skarrow, at **final quality**: final art, final sound, themed UI. It shows what the whole game will look and sound like | 1. The owner signs off the look against AD's locked sheets (03, 05, 12, 02). 2. Every SOUNDS.md slot in region 1 is no longer "Still needed". 3. The §10 performance pass rule holds on the owner's PC with the final art. 4. The owner playtests the full slice and signs off on readability; outside feedback is optional. 5. Spending stays inside the approved budget |
| **Alpha** (after M12) | **Every system in, and the whole Tier I campaign (levels 1–40) playable start to finish with two classes.** Regions 2–4 are built to the slice's bar, but rough spots are allowed | 1. Both classes reach level 40 and beat every Tier I act boss, by bot (fight and faint tests, §10) and by the owner on a pad. 2. Both classes have all 30 skills. 3. No known blocker or save-breaking bug. 4. The release scope is decided (D9, D10) |
| **Beta** (after M16) | **Content complete for launch.** Tiers II and III, endgame to 70, final art and sound everywhere. From here on: fixes, balance and polish only, no new features | 1. Everything in the launch scope is in. 2. The §10 performance rule passes on the owner's PC and on the minimum-spec target (D11). 3. UI and accessibility checks pass (M16). 4. A wider group of testers (D10) plays for at least 2 weeks with no save loss. 5. Trademark clearance is done (D7) |
| **Release** (after M17) | The game is for sale on Steam (Early Access or full; D10) | 1. Beta's bug list has no open blockers. 2. The Steam page is live with the right AI disclosure (D4). 3. The release build is the build the testers played, plus fixes. 4. The owner approves the launch: date, price and the button press are his alone |

---

## 3. Phases after M5

**Sizes are relative:** **S** about one M4 sub-milestone of agent work; **M** about two to three; **L** about a full M4; **XL** more than a full M4, with heavy owner time. Agent time and owner time are in §4.

**Applies to every phase (Plan, §10 and §11):** each milestone ends with an owner check on his gamepad. The performance pass rule (95th-percentile frame under 16.6 ms at 1080p, no frame over 33 ms) **is re-measured at every milestone**, not only in M15. Each phase keeps the fight, faint, save and bench tests green.

---

### M6: friends build — **SKIPPED** (historical proposal below)

**Scope**
- **Packaging.** Godot export builds for the chosen platforms (D2), with one start command or shortcut, an icon and a version number on the title screen. **Inferred:** friends are likely on Windows, and the owner's PC is Arch Linux, so a Windows build needs a check on a real Windows machine.
- **Saves and stability.** Freeze the save format at that point and add its fixture (§10). From here on every build must load friends' saves through chained migrations. Add a load-failure screen that keeps the file and points to the 3 backups (§10) instead of starting over.
- **Crash reports.** On a crash, write the Godot log, the save version, the build version and the last zone to one file in the user folder. The game shows where it is. **No third-party crash service without the owner's approval** (it's an external account; D3).
- **Feedback loop.** A key or menu item writes a short note stamped with zone, level and time. Add a one-page questionnaire. An agent sorts the returned notes into a triage list for the owner.
- **Minimum options.** Remapping (§3 says remappable), volume sliders, the feel-pass and damage-number toggles (they exist; SOUNDS.md, PLAYTEST.md), resolution and window mode.
- **First-hour polish.** Only blockers and confusing moments from the owner's own M4 and M5 playtests.

**Owner decisions:** D1 (this ladder), D2 (who and which platforms), D3 (how reports come back).

**Owner checks on gamepad (about 45 min)**
1. Install from the zip as a new user, not from the dev checkout. Play Saltwick to the Mill on the pad.
2. Press the debug crash key and find the report where the game says it is.
3. Leave a note with the feedback key, then find it in the file.
4. Load an M5 save in the friends build. Everything is there.
5. Remap one button and check that it sticks after a restart.

**Cut order:** options beyond remap and volume → the in-game note key (keep the questionnaire) → the second platform. **Never cut:** the save fixture and migrations, crash reports, a build that installs without help.

---

### M7: art pass on region 1 (vertical slice, part 1) — **L**, owner-bound

**Gated on D5 (#27, art budget) and D4 (#28, whether AI art can ship).** Without a budget, the free route still works (M3 results), but it buys less variety and finish.

**Scope**
- **One style family for everything** (3D §3: "Do not mix styles"). Either one paid stylised kit or Quaternius plus KayKit. Retint and remix it through the headless Blender pipeline (M3).
- **Monsters to AD's sheets.** Trash Leeched as the rag-wrapped corpse (sheet 05; currently the KayKit skeleton, M4A results). The elite Leeched with the frost cavity (sheet 02). A trash Frostjaw Hound from Quaternius' animals (M4A results suggest it). The Rime-Caller, Barrow-Kin and Rimelice. **Reduced Skarrow** (crossbar, tattered coat, one crow; AD).
- **The hero.** A textured coat and hood to sheet 12. Raider and Rimeforged gear tints (M3 results say they wait for M5). Real set and unique trims via a trim mask (M3 results).
- **Places.** Saltwick Hold to sheet 03. Drift Road, Blackpine Wood, Frostgate Mill, the Barrows (prefab rooms) and the Gnawing Hall. The glacier backdrop and wound to sheet 09 (AD calls it "the cheapest hero shot").
- **Icons and UI.** Icons for every base in the sheet 07 style. A themed UI to replace the fallback font (M1B results risk 4). Rarity colour stays the only saturated hue (AD).
- **AI log.** Every AI-made asset gets logged in `assets/AI_ASSETS.md` (the log already exists; M4A results).

**Owner decisions:** D4, D5 (both before this phase starts), D7 part 1 (a quick name search before any logo work).

**Owner checks on gamepad (about 90 min, plus art reviews)**
1. Play Saltwick to Skarrow. Compare 5 screenshots with sheets 03, 05, 09 and 12.
2. Read every enemy and every tell at night and in the Whiteout (§9 readability; the M2 check, repeated).
3. Every monster clip looks right by eye (§7: "the owner checks every clip").
4. Fill an inventory and check the icons read at grid size.
5. Run the bench: PASS on the owner's PC with the final art.

**Cut order:** full modular armour (§12 already leaves it out) → Barrow room variety (fewer prefabs) → elite Leeched separate from trash (tint the trash model) → the glacier close-up. **Never cut:** the hero, the 5 families, both bosses, readability.

---

### M8: sound pass on region 1 (vertical slice, part 2) — **M**, owner-bound

**Scope**
- Fill every **"Still needed"** slot in SOUNDS.md. That covers most skill casts, all Sledge-Hound moves, `boss_tell`, `fire_relit`, and the fire and wind loops. Add the M4c and M5 slots.
- **§9's list:** footsteps by surface; deaths (shatter, squelch, bone); a cue per big boss move; wind, sea, pines, fire, the Whiteout roar; region drones and a boss layer.
- **A mix pass.** Combat stays at least 3 dB under the Rare drop (SOUNDS.md; the tests check it). Add a ducking rule for boss fights.
- **Music:** §9 names only drones and a boss layer. Whether there is a music score is D6.
- The slot system (drop a file named for the slot in `assets/sounds/`) lets the owner swap sounds himself with no code change (SOUNDS.md).

**Owner decisions:** D6 (sound route and budget, music or not).

**Owner checks on gamepad (about 45 min, headphones)**
1. A 30-minute run: nothing grates or repeats like a machine.
2. Tell a Rare, a Unique, a Cinder and a Frozen drop by ear alone (the M1b check, repeated).
3. Hear every Sledge-Hound and Skarrow tell before seeing it.
4. Swap one sound yourself using SOUNDS.md's steps.

**Cut order:** surface-specific footsteps (keep snow) → region drones (keep wind) → the boss music layer. **Never cut:** drop sounds, boss tells, skill casts and hits.

**Vertical slice gate after M8** (section 2). **PROPOSED:** send the slice to the same friends as M6 and compare.

---

### M9: the second class, the Hearthkeeper — **L**

**Gated on D8 (#25).** The plan recommends the Hearthkeeper because she reuses the caster clips C1–C6 (§5). Her concept is locked (AD sheet 10).

**Scope**
- Her three tabs: Hearth, Cinder, Kindling (§5 outline). **The plan gives only the outline**, so her 30 skills need a design pass first, written up like §5's Leechwright tables. This roadmap doesn't invent them.
- This phase: her **first 10 skills** (gates 1 and 6), her free Coal Toss rank, the blink movement skill (§5) and the shared dodge. She plays through region 1, to the same bench bands as the Leechwright's three paths (§5 bench rule).
- Her model to sheet 10: fur as 3–4 sculpted clumps, the caged-brazier staff as her light (AD). Her stats and start values, in a §4.1-style table.
- **Class select** and a save field for the class (a save migration).
- AD asks the owner to confirm her skill identity: "light, warmth, warding".

**Owner decisions:** D8 (which class, and confirming her direction).

**Owner checks on gamepad (about 90 min)**
1. Play the Hearthkeeper from level 1 to Skarrow on each of her paths.
2. From the game camera, her silhouette can't be mixed up with the Leechwright's (AD's 40 px rule).
3. Same pad layout, same lock rules; her blink follows the left stick, never the lock (§3 rule 2).
4. A Leechwright save from M6 still loads.

**Cut order:** her third path in this phase (two paths ship, the third comes with M10) → her bespoke effects (reuse with recolour). **Never cut:** the bench parity, class select, save migration.

---

### M10, M11, M12: regions 2, 3 and 4 (Tier I) — **XL each**

One phase per region, in §2's order. **Each region is built to the vertical slice's bar**, art and sound included, so there is no separate art pass later.

| Phase | Region (Tier I levels, §2) | Its own look (§2, §9) | Skill gates opened for both classes |
|---|---|---|---|
| **M10** | **The Mirewold** (12–22) | Black peat bog, half-sunk longhouses, steam vents, marsh-lights | 12 and 18 |
| **M11** | **The Ashfell** (22–32) | Burned farms, ash in the snow, flaring embers | 24 |
| **M12** | **Varrow Glacier** (32–40) | Blue ice canyons lit gold from below | 30 |

**Scope of each region (PROPOSED shape, copied from region 1):** a town or stronghold to relight, 2–3 outdoor zones, a generated dungeon, a mini-boss and an act boss with phases and 6+ moves (Pillar 4, §1), 1–2 new monster families, cellars and an event per zone, the region's item bases, affixes and Cinders by ilvl (§6), and the remaining region 1 places (Weeping Falls, Ice Mine; §2) in M10. **Inferred:** the plan names no bosses, families or zones beyond region 1. Each needs a design pass like §2 and §7 before building.

**Also in these phases:** each class's remaining skills by gate (§5: Leechwright tiers 12–30 are designed; the Hearthkeeper's need writing up). The full stash and filter for the new bases. **Long-run save tests**: a level-40 fixture.

**Owner decisions:** sign off each region's boss designs and concept references. Approve any per-region art spend inside the D5 budget.

**Owner checks on gamepad (about 2–3 h per region)**
1. Play the region's campaign leg with one class; the bot runs the other (§10 fight tests).
2. The act boss uses every move, and every tell reads (§7 tell rules).
3. Cross every zone edge with no pause (§2 test).
4. The region looks like itself from one screenshot (§9: colour and a tall landmark).
5. Spot-check a new skill gate on each class.

**Cut order (within a region):** the event → the second cellar → a third outdoor zone → the mini-boss (keep the act boss). **Never cut:** the act boss, a town to relight, the skill gates, saves.

**Alpha gate after M12** (section 2).

---

### M13: endgame depth to level 70 — **XL**

**Scope**
- **Tiers II and III across all four regions** with §2's real level bands. This replaces M5's temporary table (§8). Tier resistance penalties 0 / −30 / −60 (§4.1; #23).
- **Items to the full plan:** Raider and Rimeforged bases (33 tiered, §6), affixes to 60+, Cinders 11–30 up to Dawn, Bright gems in use, more Forgings, sets and uniques. **Smithed items** (#24; §6 says "after M5").
- **The Bore to depth 12** (monster level 69–80), all 8 modifiers, depth bosses (§8).
- **Sun-shards** from Tier III act bosses, joined in the Hearth-Pot to open **the sun's heart-chamber** (level 72, AD sheet 08). That means a pinnacle boss design. **Open (story, 2026-12-02):** the signed-off spine (`docs/story/STORY_SPINE.md`) replaces Mother Rime with the Widow of Varrow (Chapter I's villain, then the hero's ally), puts the Sun-shards in the Hearth-Pot at the end of Chapter II, and ends the story in the heart-chamber; who or what the pinnacle fight is, and where it goes, is not decided.
- The XP curve to 70 checked against §4.1's 140–180 h, and the Dawn target (about 100–270 h, §6), **by bot and statistics test**. No human can play this to check it.

**Owner decisions:** the pinnacle boss's concept. Whether 140–180 h to cap is still right (§4.1). Smithed recipes.

**Owner checks on gamepad (about 3 h, using debug heroes)**
1. A debug level-60 hero in Tier III: is it visibly harder, and does the resistance penalty show (the M5 check, extended)?
2. A depth-8+ Bore run with 3 modifiers.
3. Join four Sun-shards and fight the pinnacle boss (to be decided, see above): every move, every tell.
4. 30 minutes of the §8 farming session. Does it feel like the table says?

**Cut order:** Bore depth bosses beyond 4 → Smithed items (to after launch) → Cinders 26–30 (Dawn stays) → extra Forgings. **Never cut:** Tiers II and III, the heart-chamber, the Dawn chase.

---

### M14: the third class, the Rimebreaker — **L to XL**

**Scope:** the melee class (Axe, Thaw, War-Cry; §5 outline) with all 30 skills. It is **the most new animation** (§5): a new melee clip set and a leap. The attack-pool items (axes, daggers, Keen, Smouldering; §6) get their first real user. Hit-stop and lock behaviour for melee range.

**Owner decisions:** D9 (at launch or after launch).

**Owner checks on gamepad:** melee feel at level 1, 10 and 40 (debug heroes); the lock at melee range; the heat build-up of Thaw reads.

**Cut order:** the whole class moves to a post-launch update. **PROPOSED default.** *Reason: it is the costliest class to animate, and two finished classes beat three thin ones.*

---

### M15: performance and optimisation — **M**

**The per-milestone pass rule already applies** (§10; re-measured at each milestone). This phase is the **dedicated pass before beta**.

**Scope**
- The bench on the owner's RTX 2070 with **all** final art, the full minion cap (16), 40 corpses and Whiteout density (+30%) together. The worst case in each region.
- **A second, weaker machine** at the minimum spec chosen in D11.
- First-sight shader compile hitches. M2 results warn that they can cause a single frame over 33 ms. Add shader warm-up on load.
- Load times across zone edges and into Bore caves. Memory over a 3-hour session.
- The crowd CPU budget. M1a results put headroom at about 1.2 ms p95 before the look, more families and ranged AI were added. The M0 reserve (the baked far tier) is ready if needed (§10).
- **Note:** I found no owner GPU bench result after M0 in the docs I read (the M2, M3 and M4a benches were asked for in PLAYTEST.md). If the results exist elsewhere, they belong in this phase's baseline.

**Owner checks:** run the bench and paste the table. Play the thickest fight in each region and watch the F3 fps overlay. No stutter the first time an effect plays.

**Cut order:** 1440p targets → the weaker machine's high preset. **Never cut:** the §10 pass rule on the owner's PC.

---

### M16: UI/UX and accessibility — **M**

**Scope**
- Menus all reachable and comfortable on the pad without the keyboard (the grid on a gamepad was M1b's risk).
- Full remapping (keyboard and pad), Xbox and PlayStation button glyphs (§3 lists both).
- **Colourblind support for rarity.** Rarity colour is the only saturated hue in the UI (AD), so it needs a second cue: shape, icon or label text. Drop sounds already carry rarity by ear (M1b).
- Text size, high-contrast labels on snow (M1B results risk 2), screen shake and hit-stop toggles (the feel-pass toggle exists), a clear setting for the R3 auto-switch (§3 rule 3).
- First-time hints that teach the controls **without pushing skill choices** (OB: he dislikes being pushed into skills; §1 Pillar 2).
- Strings all in `strings/en.json` (§10). This keeps translation possible later; no translation is planned.

**Owner checks on gamepad:** new character to the first Forging with no keyboard; remap and restart; play 20 minutes in a colourblind mode and still tell a Rare from a Magic item.

**Cut order:** PlayStation glyphs → first-time hints → text size. **Never cut:** pad-only menus, remapping, the rarity second cue.

**Beta gate after M16** (section 2).

---

### M17: release prep — **M**, mostly owner-bound

**Scope**
- **Trademark check (#29)** of "Rimeblood" and key names. The plan flags "Forging" as close to Last Epoch's forge terms (§14). **Paid clearance is spending** (D7).
- **Steam page:** capsule art, screenshots, a trailer, a description, tags, system requirements from M15. The Steam Direct fee is $100 per game (3D §9; **not checked today**). The Steamworks account, page and fee are the owner's alone.
- **AI disclosure** if any AI-made content players see ships (3D §3: Steam requires it; tools used behind the scenes are exempt). The source list is `assets/AI_ASSETS.md`.
- **Licences and credits.** `assets/CREDITS.md` complete. Check that Mixamo clips are used only inside the game (3D §3: no redistribution of raw files). If a Synty Pass was used, **read whether assets stay licensed after the subscription ends** (3D, "Unverified" list).
- Release build, store branches, a final save-migration check from the friends build onward.
- A crash-report and feedback route for public players (D3 again, at a larger scale).
- **Inferred, not checked:** Steam may need the page live as "coming soon" for some time before launch. Check the rules when the time comes.

**Owner decisions:** D7, D10, price, launch date, the final go.

**Owner checks:** install from Steam on his own account (a private branch) and play the first hour on the pad. Read the store page as a buyer.

**Cut order:** the trailer (screenshots and a short clip only) → localised store text. **Never cut:** trademark clearance, AI disclosure, credits.

**Release gate after M17** (section 2).

---

### Phase summary

| Phase | What | Size | Gate after | Blocked on |
|---|---|---|---|---|
| M6 | Standalone friends build skipped | — | — | Owner decision |
| M7 | Art pass, region 1 | L | — | **D4, D5** |
| M8 | Sound pass, region 1 | M | **Vertical slice** | D6 |
| M9 | The Hearthkeeper (first 10 skills) | L | — | D8 |
| M10 | The Mirewold, skill gates 12–18 | XL | — | Region design |
| M11 | The Ashfell, skill gate 24 | XL | — | Region design |
| M12 | Varrow Glacier, skill gate 30 | XL | **Alpha** | Region design; D9, D10 |
| M13 | Endgame to 70: Tiers II–III, Bore to 12, Sun-shards, heart-chamber, Smithed | XL | — | Pinnacle design |
| M14 | The Rimebreaker | L–XL | — | D9 (default: after launch) |
| M15 | Performance pass | M | — | D11 |
| M16 | UI/UX and accessibility | M | **Beta** | — |
| M17 | Release prep | M | **Release** | D7, D10 |

**PROPOSED overlaps:** M8 can start once M7's first zone is final. M15 and M16 can run beside M13. Save-migration and stability work runs in every phase from M6 on, not as its own phase.

---

## 4. Pacing

### Two speeds

| Agent-speed work (days) | Owner-bound work (weeks) |
|---|---|
| Systems code, data tables, tests, benches, bots | Art taste: every model and clip reviewed by eye (§7) |
| Zone layouts, generators, save migrations | Sound taste: hearing every slot |
| Packaging, crash reports, the triage list | Gamepad playtests at the end of every phase |
| Blender pipeline runs (import, retarget, tints, icons) | Spending decisions and buying |
| Balance sweeps by bot to level 70 | Concepts for new bosses, regions and the class |
| Steam text drafts | Trademark, Steam account, AI disclosure, launch |

**Evidence for the split:** M0 to M4b took about two days of agent work (M0 approved 2026-11-28; M4b results dated 2026-11-29). Every results file lists "checks I could not run" that fall to the owner: gamepad feel, GPU numbers, sound by ear.

**The rule this suggests (PROPOSED):** agents should not run more than one phase ahead of the owner's last check. Otherwise unreviewed work piles up, and a late "no" throws more of it away.

**Playtest load grows fast.** The first playable is 60–75 minutes (§0). The Tier I campaign is about 15–20 h, and level 70 about 140–180 h (§4.1). The owner can't replay that each phase. So from M10 on: bots play the full run (§10 fight and faint tests), friends and testers play long stretches, and the owner spot-checks with debug heroes.

### Calendar (an estimate, not a commitment)

The plan has no dates (§11). **Assumptions:**
1. The owner has about **6–10 hours a week** for playtests, reviews and decisions.
2. The budget (D5) and AI art (D4) decisions come within about 2 weeks of M5.
3. One style kit is bought, and AI is allowed for 2D (icons, textures). Without these, add months to M7 and every region.
4. The Rimebreaker ships after launch (D9 default).
5. No rename forced by the trademark check.
6. Counted from M5's owner sign-off.

| Gate | After M5 (estimate) | What drives it |
|---|---|---|
| Friends build | **1–3 weeks** | Mostly agent work; the owner's install check; finding 2–5 friends |
| Vertical slice | **2–4 months** | Art reviews and the budget decision |
| Alpha | **6–11 months** | Three regions with bosses, each at slice quality; the Hearthkeeper's design |
| Beta | **9–15 months** | Endgame depth; performance and UI passes in parallel |
| Release | **11–18 months** | Trademark clearance, the Steam page, the beta test window |

**With the Rimebreaker at launch:** add about 1–3 months. **With more owner hours or a bigger art budget:** the low end gets closer. Compare 3D §1: small teams that shipped similar games took years; "plan in years" is that brief's advice.

---

## 5. Owner decisions, in order

| # | Decision | Needed by | Recommendation |
|---|---|---|---|
| **D1** | Accept this ladder, with the friends build **before** the vertical slice? | End of M5 | **Yes.** Outside players test the fun before money is spent on looks |
| **D2** | Who are the friends (2–5), and which platforms: Linux only, or Windows too? | Start of M6 | **Windows and Linux.** **Inferred:** most friends are on Windows. Keep it to people you trust with an unfinished game |
| **D3** | How crash reports and feedback get back: by hand (a file they send you), or a crash service (an external account)? | Start of M6 | **By hand for the friends build.** Revisit before beta |
| **D4** | **#28: may AI-made art ship, with Steam's disclosure?** So far you've allowed AI icons, textures and one test prop into the build (M3 and M4A results), but the plan (§0, §14) still lists shipping as open | Before M7 | **Yes for 2D** (icons, textures, decals, UI), logged in `AI_ASSETS.md` and disclosed. **3D AI as drafts only**, rebuilt or cleaned in Blender (3D §3). Raw AI output has no copyright protection in the US (3D §3), so keep the hero, the bosses and the logo human-made or heavily edited |
| **D5** | **#27: the art budget, and which kit?** | Before M7 | **Approve about $200–600** (3D §9's envelope) for **one** style family, plus 1–3 months of one AI tool if D4 allows. **Prefer a one-time pack licence to a Synty Pass** until the Pass's after-cancellation terms are read (3D, "Unverified") |
| **D6** | Sound: free CC0 only, or a small budget for paid effects or music? Is there a music score at all, or only §9's drones and boss layer? | Before M8 | **CC0 first, with a small paid library only where a slot can't be filled. Drones and a boss layer; no score** for the slice. Revisit at alpha |
| **D7** | **#29: trademark check** of "Rimeblood" and key names | A free search before M7's logo work; paid clearance before M17 | **Do a free database search now** (cheap and early), **then paid clearance before the Steam page.** A late rename costs art and store work |
| **D8** | **#25: second class.** Hearthkeeper or Rimebreaker? And confirm her direction (light, warmth, warding; AD) | Before M9 | **The Hearthkeeper** (§14's recommendation: she reuses the caster clips; her concept is locked) |
| **D9** | The third class: at launch or in a later update? | Alpha (end of M12) | **After launch.** Most new animation (§5); two finished classes beat three thin ones |
| **D10** | Early Access or full release, a wider beta group, and price | Alpha | **Decide at alpha with real play-time numbers.** **Inferred:** a loot game with endless replay suits Early Access, but that is a business call for you |
| **D11** | Minimum spec and platforms for the store (a weaker PC? handheld?) | Before M15 | **Your RTX 2070 as the recommended spec**; set the minimum after M15 measures a weaker machine. Leave handhelds as a later target |
| — | Level cap stays 70 for release? (OB: "for now") | Before M13 | **Yes.** §13 #3: one developer can't fill a 99-level curve |
| — | #24: Smithed items in M13? | Before M13 | **Yes** (§14's recommendation); first to cut to after launch |

Listed in the order they block work. Plan question numbers (§14) are marked #.

---

## 6. Risks

| # | Risk | Effect | Early test or guard |
|---|---|---|---|
| 1 | **The owner becomes the bottleneck.** Agents outrun reviews and playtests | Unreviewed work piles up; a late "no" wastes more of it | The rule in §4: agents stay at most one phase ahead of the last owner check |
| 2 | **Nobody can play the full game to test it.** 15–20 h campaign, 140–180 h to cap (§4.1) | Balance and pacing problems surface late, from players | Bots and the bench at every level (§10); friends from M6; owner spot-checks with debug heroes |
| 3 | **Real art costs more frame time than placeholders** (§12 risk 1) | The pass rule fails late, with art already made | Re-measure at every phase (§10). **No owner GPU result after M0 is recorded in the docs I read**; get one at M5 or M6 |
| 4 | **Mixed art styles.** CC0 kits, a paid kit and AI textures don't match | The look reads as patched together | One style family (3D §3); the owner reviews against AD's sheets |
| 5 | **AI art ships, then causes trouble:** disclosure, player reaction, no copyright on raw output | Store friction; assets others can copy | D4's split: 2D only and logged; hero, bosses and logo human-made |
| 6 | **The name is taken** (#29) | A rename after the logo, art and store page exist | D7: a free search before M7, paid clearance before M17 |
| 7 | **Saves break once friends have them** (§12 risk 7) | Lost progress; lost testers | Freeze the format at M6; fixtures and chained migrations for every shipped format (§10) |
| 8 | **Scope.** 90 skills, 4 regions × 3 tiers, at least 5 act bosses, each with clips and effects (§5, §7) | Release keeps slipping | Cut orders in every phase; the Rimebreaker after launch by default |
| 9 | **Boss and melee animation.** Free libraries lack quadruped, giant and melee combo clips (§12 risk 2; M3 results) | Bosses feel stiff; the Rimebreaker costs most | §7's code-driven fallbacks; Mixamo (approved, M3 results); a paid animator only with budget |
| 10 | **Licence terms:** Synty Pass after cancellation, Mixamo raw-file rules (3D §3, "Unverified" list) | A legal problem at release | Read the licences at D5; credits complete at M17 |
| 11 | **Windows builds are untested** (the owner's PC is Arch Linux; OB) | Friends hit bugs the owner can't reproduce | A real Windows machine in M6; crash reports by hand |
| 12 | **The engine moves** (Godot 4.8 is in beta; 3D §2) | A mid-project upgrade breaks add-ons or rendering | Stay on 4.7.2 until beta; upgrade only as its own tested step |
| 13 | **Thin crowd CPU headroom** (about 1.2 ms p95; M1a results risk 2) | New families and ranged AI push the bench over | M15's pass; the baked far tier stays in reserve (§10) |
| 14 | **Region designs don't exist yet.** The plan details only region 1 (§2, §7) | M10–M12 wait on design work and owner sign-off | A design pass like §2 and §7 at the start of each region phase |

---

*Draft. Every phase, size, gate and date is PROPOSED or an estimate; every number from the plan is still a test value (§0).*
