# Rimeblood: the endgame to 99 without the grind

**PROPOSED, for the owner (2026-12-02); revised the same day with the owner's first answers (§10).** Game Director with the Systems & Balance Designer. Planning only: no code,
formula or data changes come with this doc, and every number in it is an illustration for the Systems pass, not a
setting. The XP curve from 62 to 99 and the death penalty belong to the XP curve check (`XP_CURVE_CHECK.md`, PR #23,
decisions X2 and X4); this doc quotes that thread's numbers and designs what the player *does* after the dawn: where XP
and loot come from, what each stretch of levels is for, and how repetition stops being the best way to play.

The owner's brief (2026-12-02): "I do want up to level 99 like Diablo 2. What I want to fix is the grind though... we
can come up with something better than thousands of hours of Baal runs and terror zones."

## 1. The answer

- **Diablo II's grind is not the cap; it is one best spot.** Its last levels are long, but what makes them a grind is
  that one short run (Baal, later terror zones) gives far more XP an hour than anything else, so the best way to level
  is to do the same five minutes thousands of times. Fix that and 99 can be long without being a slog.
- **My pick is Direction C, "the Cold Ledger" (§4):** the Bore's deep caves are the spine and the place the story goes
  on; the Night Watch keeps the world in use; and three rules make goals and variety pay better than repetition:
  **Feats** (large one-off XP for doing something new), **Embers** (banked bonus XP earned by switching activities,
  spent on kills), and **Cold Marks** (a small, felt reward every five levels, so levels 70 to 99 never go empty).
- **The rule that replaces Baal runs:** *mixed play must level at least as fast as the best single farm.* It is
  measurable (§8), and the bench checks it at every endgame build.
- **Length (revised, owner 2026-12-02: "it should be a grind but not the extreme that D2 is"):** the target is
  **about 100–110 h from 62 to 99 at your pace for varied play (about 155 h first time)**, and about 155 h at your pace
  for someone who farms one thing all the way. Feats and Embers still cut about a third off the bare curve; the length
  comes from the curve, which is the XP thread's X2 (§10, E3: about ×1.09 a level with monsters topping out at 92).
  Diablo II is thousands of hours for most players.
- **Monsters top out at 92 at depth 12, and the pinnacle is 100 (owner, 2026-12-03, E8).** Full XP all the way to 97;
  only the last level, 98 to 99, takes the gap penalty (a kill gives 85%), so 99 is earned without Diablo II's trap.
  Researched in §6.
- **Other things the cap of 99 breaks today** (§6), all E1 work: items stop at ilvl 83, and the pinnacle sits at
  level 72.

## 2. What the genre teaches (from general knowledge, not measured)

| Game | What it does for long-term levelling | What works | What goes wrong |
|---|---|---|---|
| **Diablo II** | Cap 99; XP to next climbs steeply (92 is about half the XP of 99); XP is cut hard on monsters far below you; XP lost on death from Nightmare on. Later, rotating terror zones | Real, rare prestige; levels give skill and stat points; any run can drop anything | One best spot (Baal, cows, then whichever zone is terrorised). Death in the 90s costs hours. Levels past about 90 change nothing you can feel |
| **Diablo III** | Cap 70, then endless Paragon points; rifts, Greater Rifts, bounties with caches | Bounties send you round the world for a chosen cache; Greater Rift depth is a clear goal | Endless points with no end; Greater Rift spam is the one best activity; Paragon is account-wide, so alts start strong (good) |
| **Diablo IV** | Cap 60 plus Paragon boards to 300 (launch: cap 100, then cut); Helltides, Nightmare dungeons, the Pit, Tree of Whispers bounties; seasonal journeys | Bounty boards that point at different activities; boards with real choices per point; later seasons cut the slog hard | Launch 1–100 drew slog complaints; real-time dailies and season clocks feel like chores |
| **Path of Exile** | Cap 100; maps on an atlas with its own passive tree; 10% XP loss on death at high levels | Huge variety of map content; an atlas tree lets you choose what you farm; 100 is optional prestige | Death loss makes 95+ a dice game; the best strategy narrows to a few farms |
| **Last Epoch** | Cap 100, reached fairly quickly; Monoliths of Fate with branching echoes, Corruption as an endless difficulty, factions | You pick the echo and see its reward before you run it; targeted farming; level 100 doesn't gate power | Corruption pushes the same content harder forever |
| **Grim Dawn** | Cap 100; Shattered Realm and Crucible; Devotion constellations | Devotion points come from shrines found in the world, so exploration levels you | Endgame modes are menu arenas outside the world |
| **World of Warcraft** (not an ARPG) | Rested XP | Famous lesson: its beta *cut* XP after long play and players hated it; the same maths renamed as a *bonus* for coming back was loved | Rewarding time away from the game; needs a real-time clock |

**Nine lessons, as rules for Rimeblood:**

1. **No one best spot.** Variety must pay more than repetition, by design and by measurement.
2. **Goals over grind.** Every stretch of levels has a named thing to reach, not just a number.
3. **Levels must give something** you can feel, all the way to 99.
4. **Bonuses, not penalties.** Reward switching activities; never cut XP for repeating one (the rested-XP lesson).
5. **No real-time chores.** Single player and offline: nothing expires on a wall clock, no dailies, no seasons.
   "Nights" run on play time.
6. **Targeted farming.** You choose what you hunt and see the reward before you go, so luck can't stall you.
7. **No cliff at the end.** The last levels are long, but measured in evenings, not months (the XP thread's X2).
8. **Death costs minutes, not days** (the XP thread's X4: capped at about 5 minutes of play).
9. **No endless harder replays.** The owner's rule: a new tier is new content. The depth ladder ends; it does not
   scale the same rooms forever.

## 3. What Rimeblood already has to build on

| Piece | Today (`GAME_PLAN.md` §6, §8; bible §10) | Endgame use |
|---|---|---|
| **The Bore and Ice Cores** | A Core opens a generated ice cave, 3–6 rooms plus a boss room, 6–10 minutes, depth 1–12, monster level 68 + depth; 8 modifiers; roughly breaks even on Cores | The spine: the dig toward the fourth shard |
| **The Whiteout** | Rotates every 20 minutes of play; after the dawn any zone at the hero's level + 2, up to 72; XP +25%, Frozen 8%, Cinders ×1.5, Cores | The clock for "nights", and one activity among several |
| **Cinders and Forgings** | 30 Cinders, rare band 23–30 up to Dawn (about 100 h with Kindle Up); Forgings shown in the recipe list once made | Long item chases; discovering a Forging is a Feat |
| **The Hearth-Pot** | Kindle Up, Brighten, Thaw, Forgings; later the Rekindling Mark, Smithed recipes | Targeted farming: Core recipes; Embers from Tinder |
| **Frozen drops** | 4% / 8% Whiteout / 10% bosses; never vendors, gambling or the Pot; thaw with Tinder (a gold sink) | Unchanged; the Night Watch and caves feed them |
| **Towns after the dawn** | Ordinary fires that can die, guarded; Saltwick blames the hero; the hero is the one person the dawn doesn't warm (LOCKED) | The Night Watch: the cold hero keeps other people's fires lit |
| **Area reset** | Monsters, chests and bosses reset on reload or when you rest at a town fire | Resting at a fire is when banked Embers are counted |

## 4. Three directions

### Direction A: the Deep Bore (a depth ladder)

**The idea:** the endgame *is* the Bore. Cores open caves; depth 1 to 12 is the ladder; the pinnacle is at the
bottom. Levels come almost entirely from caves. Like Diablo III's rifts, Path of Exile's maps and Last Epoch's
Monoliths.

- **How it would work:** extend depth so monster level reaches 92 by depth 12; more modifiers per Core with
  depth; depth bosses (story rigs, Kept) every few depths; the Hearth-Pot upgrades Cores (3 at depth *d* → 1 at *d*+1).
- **Good:** all new content, on Chapter III's vein generator (C8), so it obeys "new tier, new content"; a clear goal
  (depth); cheap to extend; matches the story (digging toward the shard).
- **Bad:** it is one activity. Whatever cave layout and modifiers give the most XP an hour becomes the new Baal run, and
  the bench can't stop players finding it. The rest of the world goes unused after the story. Generated rooms wear thin
  over 100 hours unless the room sets are large.

### Direction B: the Long Night (an open-world loop)

**The idea:** the endgame is the whole Skarn at night. The Whiteout roams every zone; every relit town posts **Watches**
(contracts) to keep its ordinary fire alive; finishing a night's Watches gives a chosen cache. Like Diablo III's
bounties, Diablo IV's Helltides and Tree of Whispers, and Diablo II's terror zones.

- **How it would work:** every 20 minutes of play is a "night"; the map shows three Watches from different towns
  (hunt a named thing, hold a fire, free the frozen, clear a cellar); doing all three opens a Night Cache you choose
  (weapons, armour, Cinders or Cores).
- **Good:** uses all ten acts' zones; cheap content (events and named hunts on existing zones); strong story (the cold
  hero keeping fires lit for a town that blames them); variety built into the board.
- **Bad:** it is mostly old zones at a higher level, which leans against your "never replay the same areas harder"
  rule (the roadmap already allows the Whiteout on old zones after the dawn, but only as optional farming). Without a
  depth or story goal, it is the terror zones you asked to get away from.

### Direction C (my pick): the Cold Ledger (goals first, three activities, anti-grind rules)

**The idea:** keep A's spine and B's world, and add three rules that make goals and switching pay. The name is a
working name: Edda's sales ledger was the paper trail of the sun's sale; the hero's ledger is what the cold has cost
them and what they've kept alive.

**Three activities:**

1. **The Bore (the spine, the story).** Depth 1 to 12, as A, toward the fourth shard. The endgame's story goes on
   here in three beats (DRAFT for the Narrative Lead; the owner writes the words): around **depth 4** the first drill
   crew, Leeched at their posts, and the council's orders in the ice; around **depth 8** the shard's heat, the ice
   turning to water, the Bore's truth (Saltwick dug for money, not for the sun); **depth 12** the pinnacle, what the
   shard's heat woke. Depth bosses are Kept versions of story bosses (reused rigs, as planned). Depth by depth: §4.1.
2. **The Night Watch (the world).** B's Watches, but as one of three activities, never the main one. Every night (20
   minutes of play, the Whiteout's clock) the map offers three Watches from different towns; at most one of them is in
   an old zone under the Whiteout, and at least one points into the Bore (for example: "Saltwick's diggers want depth
   5 cleared with Bitter Cold on"). Unfinished Watches wait; nothing expires in real time; at most three nights stack.
   A town whose Watches you keep grows: Brannoc's Smithed recipes, Hessa's better gambling, a town fire you can rest
   at in more places.
3. **The Hearth-Pot (the craft).** The long item chases: Dawn and the rare Cinders, endgame Forgings, Smithed gear,
   Core recipes (upgrade a Core's depth; add a Cinder to choose one modifier). Not XP by killing, but Feats come from
   it, so a crafting evening still moves your level.

**Three rules:**

- **Feats: one-off XP for doing something new.** A large XP award, worth a share of a level, the first time a hero does
  each thing on a list: each first clear of a depth, each depth boss, the pinnacle, each zone's first Night Hunt,
  each town's fire kept for ten nights, each Forging discovered (the recipe list already tracks this), each rare
  Cinder first made, each set completed, each Frozen unique thawed. About 100 Feats over the endgame. **Budget: Feats
  give about a quarter to a third of the XP from 62 to 99.** They show in the Journal, so the next goal is always on
  screen.
- **Embers: banked warmth for switching.** When you finish an activity of a different kind from your last one (a cave
  after a Watch, a Watch after a Forging, any of them after a Whiteout sweep), you bank Embers. Feeding a town fire
  Tinder at night banks more (a capped gold sink, so the gold you farm turns into XP, not just thawed blocks). While
  you hold Embers, kills give double XP and use them up. The bank holds at most about one level's worth, and it is
  counted when you rest at a town fire (the same rest that resets the area). Repeating one activity never *loses* XP;
  it just doesn't earn the bonus. This is the rested-XP lesson without a real-time clock: the cold hero, drawing warmth
  to stay alive, banks it from a varied hunt.
- **Cold Marks: something you feel every five levels.** Levels keep Diablo II's 1 skill point and 5 stat points. On
  top, at 65, 70, 75 ... 95 (seven Marks) and a last one at 99, the hero takes a **Cold Mark**: a choice of one of three
  small passives themed on the frozen heart (for example: "cold damage you take heals you for a little"; "Thralls
  share your chill resistance"; "+1 to a skill tab's top skills"). Bounded, eight in all, respec with the Rekindling
  Mark. The hero's look grows frostier with each, which also answers "what does level 90 look like" on screen. Owner
  (E4): yes, if it looks right; the Art Director and Technical Artist design the look before it is built, and it can
  still be cut to "points only".

**What an evening looks like (level 80, about 60 minutes of play, illustrative):**

| Time | What happens |
|---|---|
| 0:00 | Rest at Saltwick: the Embers from last session's switching are counted. The map shows three Watches and the Whiteout on the Mirewold's reed-flats |
| 0:02–0:12 | Watch 1 (Frostgate Mill): clear a cellar in the Whiteout zone. Embers start; first-ever Night Hunt in that zone: a Feat |
| 0:12–0:30 | Watch 2 (Saltwick diggers): a depth-7 Core with two modifiers; a new depth boss: a Feat, about a fifth of a level |
| 0:30–0:38 | Town: thaw blocks with Tinder, feed the fire (Embers), Kindle Up two rare Cinders |
| 0:38–0:55 | Two more caves on Cores from the Pot (Embers being spent: double XP) |
| 0:55–1:00 | Try a Forging on a thawed 4-socket staff: a new one is a Feat |

About half a level in the hour at your pace (on the E3 curve, level 80 is about 3.1 h of plain killing;
this evening is Feat-heavy, a plain one gives less), with no step repeated more than twice.

**Good:** every lesson in §2 has a home; the Bore carries the "new content" rule and the story; old zones are
seasoning, not the meal; the anti-Baal rule is a number the bench can check. **Bad:** the most to build (Feats and
Embers are small systems; Cold Marks is a medium one; Watches need event templates); and tuning three XP sources
together is harder than one. **Why it is still the pick:** Directions A and B each leave one best activity, which is
the grind you asked to get away from. C is the only one where the best way to level is to play the whole game.

### 4.1 The Bore, depth by depth (the owner asked for more detail, E1)

**A run.** An Ice Core is a 1 × 2 item with a depth (1–12) and 0–4 modifiers. Set it in the drill rig at Saltwick and
the rig opens a generated cave: 3–6 rooms and an end room, 6–10 minutes, built by the same pure `generate(seed)`
generator as the Barrows and Chapter III's veins. At the end a chest gives about one Core back (same depth, one deeper
or one shallower), so the Bore roughly pays for itself; the Whiteout, Watches and Pot recipes give the surplus that
lets you climb. No level gate: any Core opens, but deep monsters are hard.

**Monster level** = 66 + 2.2 × depth, rounded: 68 at depth 1, 92 at depth 12 (E8); the pinnacle is 100.

**Four strata of three depths**, each with its own room set, look and story (the names and beats are DRAFT for the
Narrative Lead and World & Level Designer; you write the words):

| Depths | Stratum (working name) | Monster level | What it is | Boss | Modifiers per Core |
|---|---|---|---|---|---|
| 1–3 | **The Drill Galleries** | 68–73 | Timber-propped tunnels, rails and dead lanterns; the drill crews, Leeched at their posts | Depth 3: a Kept story boss | 0–1 |
| 4–6 | **The Sealed Ice** | 75–79 | The council's ice: chambers cut to hide the shard, crates of coal-tally and orders frozen into the walls. **Beat 1 at depth 4**: the first crew's foreman and the council's orders | Depth 6: a Kept story boss | 1–2 |
| 7–9 | **The Wet Dark** | 81–86 | The shard's heat melts the ice: water, steam, bad footing, a new "Meltwater" modifier. **Beat 2 at depth 8**: Saltwick dug for money, not to mend the sun | Depth 9: a Kept story boss | 2–3 |
| 10–12 | **The Shard's Hollow** | 88–92 | Red-gold light through the ice; things grown fat on the shard's heat | **Depth 12: the pinnacle (beat 3), level 100** | 3–4 |

**The pinnacle's design** (PROPOSED, 2026-12-03): [briefs/PINNACLE_BOSS.md](briefs/PINNACLE_BOSS.md), Dawn under Saltwick.

**What each depth gives:** the first clear of each depth is a Feat (12), each depth boss a Feat, the pinnacle a big
one; deeper caves drop more Cores, more Cinders (the endgame's ×2) and higher ilvl; the boss rooms have the signature
drops (E6).

**Cost:** four room sets on one generator (Chapter III already builds the generator and one set), three depth bosses on
reused rigs with Kept affixes, one new rig for the pinnacle, and three short story scenes in the talk panel.

**After depth 12** there is no depth 13: you replay depths with better modifiers, chase signature drops and the
pinnacle, and climb the last levels. More content past this is a future topic (§11).

### Side by side

| | A: the Deep Bore | B: the Long Night | **C: the Cold Ledger** |
|---|---|---|---|
| Best single farm? | Yes: the best cave | Yes: the best Watch zone | **No by design; measured (§8)** |
| Named goals 62–99 | Depth only | None beyond caches | Depth, the shard's story, ~100 Feats, 8 Marks, Dawn |
| "New tier, new content" | Yes | Leans on old zones | Yes: old zones are optional, at most 1 of 3 Watches |
| Story after the dawn | The dig | The Watch for a town that blames you | Both |
| Levels 70–99 feel | Points only | Points only | Points plus a Mark every 5 |
| Build cost (E1 + E2) | Smallest | Small–medium | Medium–large |
| Varied player to 99 (your pace, target E3) | The curve, about 178 h | The curve, about 178 h | **About 115–120 h** (first time about 180 h) |

## 5. Targeted farming

- **See the reward first.** Watches name their cache before you take them; Cores show depth and modifiers; the Night
  Cache lets you pick its kind.
- **Core recipes** in the Hearth-Pot (no Frozen involved, so the "never from the Pot" rule holds): three Cores of a depth
  make one a depth deeper; a Cinder added picks one modifier. The Bore can't strand you below the depth you want.
- **Boss signature drops with a bad-luck counter (E6; owner 2026-12-03: yes in principle, with a higher ceiling,
  "still grindy"):** each depth boss and the pinnacle has 2–3 signature items, and each item has its own counter,
  saved per hero. Every kill that doesn't drop it raises its chance a little; getting it resets the counter.
  **Proposed curve:** 1% on the first kill, +0.05% for each kill without it, and a sure drop on the 150th.

  | | Rimeblood (proposed) | Diablo IV-style, about 2% a kill, no pity |
  |---|---|---|
  | Half of players have it by | 37 kills | 35 kills |
  | Average | about 41 kills | about 50 kills |
  | 9 in 10 by | 78 kills | 114 kills |
  | 99 in 100 by | 117 kills | 228 kills |
  | Worst case | **150 kills** | none: some never see it |

  A depth-boss kill is a 6–10 minute cave, so a typical signature item is about 5–7 hours of Bore play and the
  unluckiest player's is about 15–25 hours: a real chase, never D2's "never". The counter comes into `loot.gd` as an
  argument, so the roll stays a pure function of its seed and inputs. Numbers are the Systems pass's to tune; the
  shape (low start, slow rise, a hard ceiling) is the decision. **Owner, 2026-12-03: accepted for now; tune after he and a few friends
  playtest.** The kills are of the same boss: four endgame bosses (depths 3, 6, 9 and the pinnacle), 2–3 signature
  items each, so about ten chases; each kill is a full cave run with its own rooms and modifiers, not a summon-and-kill.
- **What other games do (researched 2026-12-03; sources below, and aggregator figures disagree, so treat them as
  approximate):** Diablo IV's Mythic uniques drop at roughly 1.5–2% a boss kill with no pity or guarantee; its
  safety net is salvaging duplicates into Resplendent Sparks and crafting one (a few Sparks for the one you want).
  Path of Exile 2 added "unlucky drop protection" in 2025, but it guarantees a Rare from bosses, not a given unique;
  its developers admitted some items were so rare that "ordinary players will never get" them. Last Epoch gives each
  Monolith boss a pair of common uniques that one of drops every kill, with its rare uniques at a small chance raised
  by Corruption and rarity; no pity. Grim Dawn publishes no rates and has no pity; a few one-time chests guarantee an
  Epic. **Lesson:** nobody guarantees a specific chase item on a counter; Diablo IV comes closest through crafting.
  A visible, capped counter is a Rimeblood departure that keeps the chase but removes "never".
  Sources: [Icy Veins, D4 Mythic farming](https://www.icy-veins.com/d4/guides/how-to-farm-uber-uniques/),
  [AOEAH, D4 Season 11 boss loot](https://www.aoeah.com/news/4231--diablo-4-season-11-boss-loot-table--mythic-unique-drop-rate),
  [PureDiablo, Mythic uniques](https://www.purediablo.com/diablo4/Mythic_Uniques),
  [Sportskeeda, PoE2 0.1.0c](https://sportskeeda.com/mmo/path-exile-2-poe2-patch-notes-0-1-0c),
  [PCGamesN, PoE2 0.2.0g](https://www.pcgamesn.com/path-of-exile-2/update-020g-patch-notes),
  [Mein-MMO, PoE2 rare items](https://mein-mmo.de/en/path-of-exile-2-admits-that-ordinary-players-will-never-get-certain-items-developers-want-to-change-that-now,1370858),
  [Maxroll, Last Epoch unique farming](https://maxroll.gg/last-epoch/resources/unique-and-set-item-farming),
  [Grim Dawn, the hunt for loot](https://www.grimdawn.com/guide/items/the-hunt-for-loot).
- **The Storm Horn** (the plan's "a horn item that picks the zone could come later"): a Night Cache reward that calls
  the Whiteout to a zone of your choice for one night.
- **No catch-up for a second hero (owner, E7: no).** Every hero earns its own way to 99; the shared stash already
  carries gear.

## 6. What a cap of 99 breaks, and what E1 must fix

Both threads flag these; none is decided here.

| Problem | Why it matters | Proposed fix (owner and Systems pass) |
|---|---|---|
| **Monster levels stop at 80** (caves 69–80, the Whiteout up to 72) | XP is full only up to 5 levels below you, then −15% a level, down to 5%. A level-90 hero in a depth-12 cave (80) gets 5%. That is Diablo II's "only Baal pays" trap, rebuilt | **Monsters top out at 92, the pinnacle at 100 (owner, E8, 2026-12-03):** caves at 66 + 2.2 × depth (68 to 92); the Whiteout after the dawn at the hero's level + 2, up to 92; Watches at the hero's level, up to 92. Full XP to hero level 97; at 98 a kill gives 85%. On a ×1.09 curve that adds about 7 h of plain killing in all (178 h against 171 h with monsters at 99), all of it on the last level: 98 → 99 takes about 19 h of plain killing at your pace instead of 15. (Earlier answers: 90, then "a bit higher") |
| **Items stop at ilvl 83** and affixes at about 60 | Levels 85–99 can't find anything better | Extend ilvl to 92 in the deep Bore and 100 from the pinnacle (Frozen +3, capped at 100) for the deep Bore and the pinnacle, with a top affix rank or two and the last Rimeforged bases (an item-tier decision, not just a number) |
| **The pinnacle is level 72** | It would be done long before the cap | At the bottom of depth 12, level 100 (first reached around hero level 90–95); repeatable for its signature drops |
| **Trash life at 99 is about 1.6M** on today's curve (XP thread) | Fights get spongy | A Systems pass on monster life and damage 62–100, with the bench's time-to-kill bands |
| **The XP penalty per level gap** | If any activity lags the hero by more than 5 levels, it falls off a cliff | Keep the rule, but make sure every activity tracks the hero (above), so no one is forced into one spot |

**How modern games set the top monster level (researched 2026-12-03; guide sites, which sometimes disagree):**
- **Last Epoch:** character cap 100, and the top Monolith timelines are monster level 100, so the endgame always pays
  full XP; Corruption then makes the same fights harder without raising the level
  ([Maxroll, experience](https://maxroll.gg/last-epoch/resources/experience-guide),
  [Maxroll, Empowered Monoliths](https://maxroll.gg/last-epoch/monolith/empowered-guide)).
- **Path of Exile 2:** character cap 100, but the highest maps are area level about 79–82. The no-penalty range is
  3 + 1 per 16 character levels, so past about 90 the penalty is unavoidable and 100 is a deliberate prestige grind,
  close to Diablo II ([Mobalytics, PoE2 endgame levelling](https://mobalytics.gg/poe-2/guides/endgame-power-leveling-experience-gain)).
- **Diablo IV:** a low character cap (60, now 70 with its 2026 expansion) and then Paragon; monster levels run far
  above it (the Pit to tier 150, Nightmare dungeons to monster level 154), as a difficulty ladder with large XP
  bonuses ([DiabloBytes, levelling](https://diablobytes.com/diablo-iv/guides/leveling-guide/),
  [d4guides, the Pit](https://d4guides.gg/en/guides/endgame/the-pit-in-diablo-4-unlock-torment-tiers-and-rewards),
  [Maxroll, difficulty](https://maxroll.gg/d4/resources/difficulty-overview)).
- **For Rimeblood (owner's pick, 2026-12-03):** between Last Epoch and Path of Exile 2. Monsters top out at 92, seven
  under the cap, so only the last level feels the gap penalty (85% a kill) and the pinnacle at 100 stands above
  everything. Diablo IV's endless ladder would break "no endless harder replays".

## 7. The bands from 62 to 99 (goals, not gates)

Hours are plain killing at your pace on a ×1.09 curve with monsters topping out at 92 (the E3 target; first time about one
and a half times longer), before Feats and Embers take about a third off for varied play. Illustrative until X2 is set.

| Levels | Plain-killing hours (your pace) | What you are chasing | Marks |
|---|---|---|---|
| 62–70 | about 7 h | The first Watches; depths 1–3 and the first rare Cinders; the Rekindling Mark | 65, 70 |
| 70–80 | about 20 h | Depths 4–6 and the first beat of the shard's story; Kept depth bosses; Smithed gear; the Storm Horn | 75, 80 |
| 80–90 | about 47 h | Depths 7–9 and the second beat; towns kept to full | 85, 90 |
| 90–99 | about 103 h (the last level about 19 h) | Depths 10–12; the pinnacle (first kill is the endgame's story end); Dawn; the last Forgings; every Feat | 95, 99 |

## 8. How we'll know it isn't a grind (tests and playtests)

Your rule is real measured times, so each claim here has a check.

- **The anti-Baal ratio.** The play log from PR #23 gains an "XP source" field (kill, Feat, Embers, Watch). A bench run
  at levels 70, 80 and 90 compares XP an hour for (a) the best single activity repeated and (b) a mixed hour.
  **Pass: (b) ≥ (a).** If a single farm wins, tune Embers or that farm, never slow everything.
- **Feats share:** 25–33% of the XP from 62 to 99 in a full simulated run.
- **No dead hour:** in a mixed hour at any level, at least one Feat, Mark or chase item is within reach (the Journal
  shows the next three).
- **Your timed playtest at E1:** level 62 to 70 with the play timer on, mixed play; the log should show no level over
  the curve's time and no activity done more than three times in a row because it was "the best".
- **Unit and statistics tests:** Feats grant once per hero and survive a save round-trip; the Embers bank never
  exceeds its cap; Core recipes keep the Bore's Core economy near break-even (a Core statistics test, as planned for E1).

## 9. Build order (fits the roadmap's E1 and E2)

| Milestone | Adds | Roles |
|---|---|---|
| **E1, after the dawn** | Town night state; the Bore to depth 8 (three strata) on C8's vein generator; Ice Cores and Core recipes; the Whiteout over every zone; Watches (event templates from C1); Feats and the Journal tab; Embers; the Rekindling Mark; monster levels and ilvl past 80 (§6); XP-source logging | Systems & Balance Designer (lead), World & Level Designer, Gameplay Engineer, QA Lead |
| **E2, the fourth shard** | Depths 9–12 (the Shard's Hollow); the pinnacle; boss signature drops; Cold Marks and their look; the Storm Horn | Game Director (lead), Narrative Lead (the three beats), Gameplay Engineer |

Cut order if E1/E2 run long: the Storm Horn → town growth beyond one perk per town → Cold Marks' look change → Cold
Marks (to points only). **Never cut:** Feats, Embers, every activity tracking the hero's level, the anti-Baal check.

## 10. Decisions for the owner

Owner's answers, 2026-12-02 (first pass): E1, E2, E5 yes; E7 no; E4 yes if it looks right; E3 longer than 65 h; E6
asked to explain; E8 monsters stop at about 90.

| # | Question | Recommendation | Owner |
|---|---|---|---|
| **E1** | Take Direction C, the Cold Ledger, as the endgame's shape? | **Yes.** A and B each leave one best farm | **Yes** ("I like it"); asked for more on the 12 depths: §4.1 |
| **E2** | The anti-Baal rule: mixed play must level at least as fast as the best single farm, checked on the bench? | **Yes** | **Yes** |
| **E3** | How long to 99? Feats and Embers take about a third off the bare curve for varied play; the curve sets the length | **About 115–120 h at your pace for varied play** (about 180 h first time; about 178 h for one-thing farming): the XP thread's curve at about ×1.09 a level with monsters topping out at 92. Shorter: ×1.085 (about 105 h) or ×1.08 (about 93 h) | **Longer than 65 h**: "a grind but not the extreme that D2 is". The number is set in the XP thread's X2 |
| **E4** | Cold Marks: a three-way passive choice every five levels from 65, and at 99? | **Yes**, behind a cut line | **Yes, if it looks right**: the art team designs the look first |
| **E5** | Old zones: at most one of a night's three Watches, and the Whiteout, as optional? | **Yes** | **Yes** |
| **E6** | Boss signature drops with a bad-luck counter (§5)? | **Yes**: 1% a kill, +0.05% per dry kill, sure by kill 150 (average about 41, 9 in 10 by 78) | **Accepted for now (2026-12-03)** as a placeholder: "I won't really know until I play it myself and a few friends." Tune after the owner's and friends' playtests |
| **E7** | Catch-up for a second hero? | Was yes | **No**: removed |
| **E8** | Where do monster levels stop? | 92 at depth 12, the pinnacle 100 | **Monsters top out at about 92, the pinnacle at 100** (2026-12-03, after "about 90" and then "a bit higher"). Caves 66 + 2.2 × depth; ilvl 92 in the Bore, 100 from the pinnacle |

When you sign off, the cap moves from 70 to 99 in `OWNER_BRIEF.md` together with the XP thread's X2.

## 11. Future topic: endless endgame content, cheaply (owner, 2026-12-02; not this PR)

The owner asked: "What is a cost-effective way to deliver endless endgame content?" Out of scope here and noted for a
later design pass (Game Director with the World & Level Designer and the Producer). Starting points to weigh then: more
room sets and modifiers on the one cave generator (cheapest per hour of play); seeded "nights" whose Watches combine
existing events, foes and modifiers in new ways; Kept variants of every story boss as rotating depth bosses; and
content drops between major updates. The owner's rules still hold: no endless harder replay of the same rooms, nothing
that expires on a real-time clock.
