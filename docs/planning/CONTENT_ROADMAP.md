# Rimeblood: the content roadmap

**APPROVED (owner, 2026-12-02: "All as recommended" on D1–D9, §10).** Version 2, 2026-12-02: redone against the story
bible (Producer, Game Director, World & Level Designer). Version 1 (2026-12-01, reviewed 2026-12-02) proposed its own
acts and bosses; the story bible retired them (bible §13), and this version replaces them. Planning only: no code, data
or save changes come with this doc. `GAME_PLAN.md` carries the updates in §2 (same PR).

**Settled, not reopened here:**
- **Tiers are chapters** (owner, 2026-12-02: "yeah i think tiers become chapters"). Each brings new places, foes and
  bosses. The campaign is never replayed at a higher difficulty.
- **The story bible is version 1** ([STORY_BIBLE.md](../story/STORY_BIBLE.md), on the signed-off
  [STORY_SPINE.md](../story/STORY_SPINE.md)). It sets the chapters, the ten acts and their fold points, every act's
  bosses, the coal-lords, the pinnacle and the ending. This roadmap turns that into milestones; it does not change the
  story.
- The owner's other dated decisions are in [OWNER_BRIEF.md](OWNER_BRIEF.md) (**OB**).

**Inputs (on `main` at `5f0487f`):** the story bible (**SB §n**) and spine, [GAME_PLAN.md](../GAME_PLAN.md) (**§n**), OB,
[POST_M5_ROADMAP.md](roadmap/POST_M5_ROADMAP.md) (**Post-M5**), [M4E_RESULTS.md](../M4E_RESULTS.md),
[STUDIO.md](../studio/STUDIO.md), and the code and data. The quest plan (PR #13) is being redone on the same bible in
parallel; anything quest-shaped here follows it.

**Labels.** **Bible**: the story bible says so (LOCKED or working draft there). **Shipped**: on `main` (file cited).
**PROPOSED**: my call, with a reason. **Guess**: a placeholder. **Estimate**: a guess at size or time. Gameplay
sketches for bosses are PROPOSED; who a boss is and what its death means is the bible's.

---

## 0. In short

- **The game is three chapters and ten acts** (Bible): **I. the Clamp** (Acts 1–4, the Skarn), **II. the Coal Road**
  (Acts 5–7, across the frozen sea), **III. the Red Sun** (Acts 8–10, down the Bore and under the Skarn). Acts 2, 5 and
  9 are fold points: they can merge into a neighbour without rewriting the story.
- **Bosses: 20 in the story** (a mini-boss and an act boss per act; 2 Shipped), **3 of them returning** as the Kept,
  plus **the pinnacle** (what the fourth shard's heat woke under Saltwick) and the Bore's depth bosses after the dawn.
  §4 lists them by act.
- **Chapter III is the cheap chapter.** It runs under Chapter I's ground: its foes are the Kept versions of Chapter I's,
  its dungeons are the Bore's generated veins, and the same generator becomes the endgame's caves. Chapter II is the
  expensive one: three new lands with their own looks and crews.
- **The order (§7):** M4f quests and the talk panel → **C0 a creature spike** → **C1 Act 1 complete** → **C2 to C10**,
  one per act, art one act behind → **E1 the endgame after the dawn** (the old M5) → **E2 the pinnacle**.
- **Estimates (from M4f's sign-off):** Chapter I complete in **about 8–12 months**; the whole story in **about 22–34
  months** for ten acts, or **17–26** with all three folds taken. The bottleneck is creatures, bosses, the owner's
  reviews and now **voice lines**, not code (§8).
- **Nine decisions for the owner** (§10); four block the next work.

---

## 1. What exists (Shipped) against what the story needs

| Area | Shipped on `main` | The story needs (Bible) |
|---|---|---|
| Acts | Act 1, trimmed: Saltwick Hold, Drift Road, Blackpine Wood, Frostgate Mill, Thaw Barrows, the Gnawing Hall, 4 cellars | 10 acts; Act 1 still lacks the Falls Road and the Ice Mine |
| Bosses | 2: the Sledge-Hound (`sledge_hound.gd`), Skarrow (`skarrow.gd`) | 20, plus the pinnacle |
| Named unique monsters | 0 with fixed names in the field; one shipped unique item renamed the Kept Thane (SB §13) | 2–3 per act |
| Hostile families | 5: the Hollowed (to be renamed the Leeched), Frostjaw Hounds, Rime-Callers, Barrow-Kin, Rimelice | Each new land's crews (§4) |
| Loot | 13 bases, 20 affixes, 1 unique, 0 sets, 11 Cinders, 1 Forging, 3 recipes | The plan's 33 bases, 60+ affixes, sets and uniques per band, 30 Cinders to Dawn |
| Story telling | NPCs with services only; one-line HUD messages | A talk panel with recorded voice and per-act states, barks, act cards (SB §11) |
| Endgame | The Whiteout on one zone; the Bore's fenced plot | After the dawn: night and underground, the Bore's deep caves, the fourth shard |

The loot gap matters as much as the boss gap: without new uniques and sets per band, more bosses would still feel like
farming the same two.

---

## 2. What the story changes in `GAME_PLAN.md` (approved, applied in this PR)

The Systems & Balance Designer owns the numbers; each is checked on the bench before it goes in the plan.

| Where | Before | Now (approved) | Why |
|---|---|---|---|
| §2 regions, tiers | 4 regions × 3 tier bands (Dusk, Long Night, Black Rime) | **10 acts in 3 chapters** (Bible), one band each: **I 1–40, II 40–52, III 52–62**, then the endgame **62–70** (the pinnacle 72) | Chapter I's four regions keep the plan's own Tier I bands (§2: 1–12, 12–22, 22–32, 32–40). The bible's draft had III at 62–70; ending the story at 62 keeps §4.1's XP curve (62 needs about 12.9M XP against 1.23M at 40, so a story to 70 would be far longer) and leaves 62–70 to the endgame, where the bible puts the hero "out there every night" (D2) |
| §2, §8 tier names | Dusk, the Long Night, Black Rime | **The Clamp, the Coal Road, the Red Sun** (Bible, LOCKED) | — |
| §4.1 play time | Level 40 in 15–20 h; 70 in 140–180 h | Chapter I to 40 in about 15–20 h (unchanged); 52 and 62 rows added (20.6 h and 47 h of killing on §4.1's curve); the play estimate for Chapters II–III is set on the bench (D2) | Follows the bands. Corrected in review: this row first said 12–18 h more, but the curve gives about 39 h of killing from 40 to 62 (roughly 65–85 h of play) |
| §6 item tiers | Raider bases 22–30, Rimeforged 45–55 | **Raider 40–48, Rimeforged 52–60**, keeping §6's drop window, so each new chapter starts a new item tier | Otherwise Raider drops in Act 3 |
| §4.1 resistance penalty | −30 from Tier II, −60 from Tier III | −30 from Chapter II (40+), −60 from Chapter III (52+) | — |
| §8 Sun-shards | 1-in-8 drops from Tier III act bosses | **Three are story rewards** from the coal-lords (Acts 5–7); **the fourth is the pinnacle**, under Saltwick, reached by the Bore (Bible, LOCKED) | — |
| §8 the Bore and Ice Cores | The endgame's caves; Cores from Tier III | The Bore is Chapter III's way in (Act 8) and, after the dawn, the endgame's deep caves digging toward the fourth shard; Ice Cores from the endgame | Bible §3, §10 |
| §8 the Whiteout | Rotates over unlocked zones, clamped to the tier cap + 2 | **Until the dawn:** only the current chapter's zones, clamped to that chapter's cap + 2. **After the dawn:** any zone, at the hero's level + 2 (cap 72), as optional farming | No forced replay; old zones stay useful by choice |
| §8 after the ending | — | The endgame world (Bible, LOCKED): short grey days, play at night and underground, towns guarding ordinary fires | A town state and lighting change (E1) |
| §11 milestones, Post-M5 M10–M13 and the stage ladder | Regions 2–4, then tiers across them | §7 | — |
| **Shipped world tiers** | `Tuning.world_tier` replays Act 1's zones at higher monster levels (`overworld.gd` `monster_level(..., world_tier + 1)`, the Whiteout's tier cap; the character sheet shows the tier) | **Retire the replay**: monster levels come from the zone's act and band only; the chapter is story position (the quest plan's save field `chapter`), not a difficulty. **Done 2026-12-02:** `Tuning.world_tier` and the Tier II/III bands are gone; each zone has one band and a `chapter` (default 1) that sets the Whiteout's cap (40 / 52 / 62) and the death's XP loss (§4.1). The tier was never saved, so no save migration was needed | D3 ("no replay") |
| Names | The Hollowed, Mother Rime | The Leeched, the Widow of Varrow (OB, LOCKED) | Renaming is the "update docs and game text" thread's job, not this roadmap's |

---

## 3. Sizes: ten acts, or the folds

The bible is written for ten acts with three fold points, so scope is cut by folding, not by rewriting.

| | **Full: 10 acts (recommended plan)** | **Folded: 7 acts** (Acts 2, 5 and 9 merged into their neighbours) |
|---|---|---|
| Chapter I | Coast, Mirewold, Ashfell, Varrow | Coast with the Mirewold's road and Peatcrown folded in; Ashfell; Varrow |
| Chapter II | The Lashed Fleet, the Warm Dark, Gledeholm | The Warm Dark (with Wick's light at its shore), Gledeholm |
| Chapter III | The Undervein, the Kept Holds, the Heart | The Undervein (with the Climbers at its end), the Heart |
| Story bosses | 20 (3 returning) | 14 (3 returning) |
| New regions to build | 9 (Act 1 is Shipped) | 6 |
| New land looks (kits) | 9 | 6 |
| Story length (Estimate) | About 20–30 h to level 62, set by the acts' content (owner, 2026-12-03, XP_CURVE_CHECK X1 and X3: the curve from 12 is about 18–27 h of play); it was about 80–105 h on the old curve | Shorter by the folded acts' content, not their levels |
| Story complete, from M4f (Estimate) | **22–34 months** | **17–26 months** |

**Decided (D1): plan for ten, and decide each fold when its act is about to start** (before C2, C5 and C9), with what the
earlier acts actually cost in hand. *Reason:* folding later costs nothing, because the story already allows it; folding
now throws away acts the owner may want once the pipeline is fast.

---

## 4. The acts (Bible for who and why; PROPOSED for the build)

Each act's build follows one recipe (§5). Boss rules below are gameplay sketches (PROPOSED). Each boss gets its own rule,
phases and 6+ moves (Pillar 4), and its move list is signed off by the owner before any clip is made.

### Chapter I, the Clamp (levels 1–40): who took the sun?

| Act | Place (Bible) | New to build | Mini-boss · act boss (Bible) | A rule for each (PROPOSED) |
|---|---|---|---|---|
| **1** | Saltwick Coast (1–12) | The Falls Road (11–12) to the Mirewold; the Ice Mine (12, generated); quest 8, the Drag Marks | The Sledge-Hound · Skarrow (Shipped) | Shipped |
| **2** † | The Mirewold (12–22) | The stilt town (name open), 3 bog zones, a stronghold, a generated barrow under the bog | Old Peatcrown · **the Long Drover** | Peatcrown: a barrow-lord the vein kept whole; his armour regrows while he stands in red water. The Drover: walks a roped village north; cut the ropes to free the people (they run to the town) while his Leeched try to retie them |
| **3** | The Ashfell (22–32) | A town of refugees, 3 burnt-farm zones, a stronghold, a generated coal-store | The Ashwife · **Harl Soot** | The Ashwife: keeps a hearth of nothing; she draws your Warmth into it unless you smother it. Harl Soot: fights with Cinders, throwing socket effects the player knows (Banked Fire, the Cinder ladder), so reading him is reading your own gear |
| **4** | Varrow Glacier (32–40) | The Last Camp, Hessa's steps (3 ice zones), the Callers' frozen villages, the clamp | Brand the Unthawed · **the Widow of Varrow** | Brand: a man who asked to be frozen; he thaws in phases as you hit him. The Widow: fights to keep you off the clamp; halfway the ice cracks and the Leeched pour in, and you fight beside her for a phase; the fight ends with the clamp failing, not with her death |

Chapter I's families: the Shipped five (the Leeched, Frostjaw Hounds, Rime-Callers, Barrow-Kin, Rimelice) plus about
four new: **Mirewold crews** (bog Leeched that rope and drag), **ash-starved Leeched** (who burst into cinders),
**Ashfell Callers** (the Callers getting a voice, SB Act 2), and **Varrow's ice-kept** (Guess names; the Narrative Lead
names them).

### Chapter II, the Coal Road (levels 40–52): who will give their fire back?

| Act | Place (Bible) | New to build | Mini-boss · act boss (Bible) | A rule for each (PROPOSED) |
|---|---|---|---|---|
| **5** † | The Lashed Fleet (40–44) | The walk over the sea ice; a hundred roped ships round a lightship; ship-interior dungeons | The Under-Ice · **Wick, the wreckmaster** | The Under-Ice: comes up through holes it makes; the arena is the holes. Wick: fights from the lightship's beam; where the light falls the fleet's Leeched are strong, and dousing lamps changes the arena |
| **6** | The Warm Dark (44–48) | A valley with heat and no light: white wheat, steam, warmth paid as a wage | The Gleaner · **Tallow, lord of the valley** | The Gleaner: takes warmth back from whoever stops moving. Tallow: decides who stands near the warmth; warm ground moves round the arena and he pays his guards in it |
| **7** | Gledeholm (48–52) | A forge-city setting great coals in order | The Bellows-Wife · **Glede, the forgemaster** | The Bellows-Wife: fights with the forge's breath (wind that pushes). Glede: slots coals mid-fight, and each order is a move you can learn to read (the Forging system as a boss). Dying, he says where the fourth shard went |

Each act gives one Sun-shard to the Hearth-Pot (Bible). Chapter II's families: each land's own Leeched "in local dress"
(Bible) plus about two new crews per land: wreckers, the valley's workers and enforcers, the forge-city's smiths and
constructs (Guess). **Chapter II is the most new art in the game.**

### Chapter III, the Red Sun (levels 52–62): can it still be mended?

| Act | Place (Bible) | New to build | Mini-boss · act boss (Bible) | A rule for each (PROPOSED) |
|---|---|---|---|---|
| **8** | The Undervein (52–56), down the Bore | Generated red-ice veins under the coast and the wood; the Hollow Pine's roots; the barrows from below | The Sledge-Hound, Kept · **Skarrow, Filled** | The Hound, Kept: its sledge is now part of it, and the dead on it get up. Skarrow, Filled: no longer starving; he spills what he ate as adds, and the corpse rule turns round |
| **9** † | The Kept Holds (56–59) | Villages closed in red ice at supper, moving together when the Red Sun stirs | The Long Drover, Kept · **the Climbers** | The Drover, Kept: the ropes are veins now. The Climbers: the Widow's party, several fighters at once with her husband at their head; break the rope that ties them |
| **10** | The Heart (59–62) | The clamp from below; the Heart (sheet 08) | The Valve-Wardens · **the Red Sun** | The Wardens: open and close the vein's flow (safe and unsafe lanes). The Red Sun: the Leechwright's three tabs turned round (Vein drains the room, Clot raises red glaciers, Choir is a thousand throats); then the operation, a Forging in the Hearth-Pot (Bible, LOCKED) |

**Why Chapter III is cheaper:** its zones are the Bore's generated veins (one generator, three room sets); its foes are
the **Kept** versions of Chapter I families and bosses (new tint, an extra affix, one or two new moves on the same rig);
the only wholly new fights are the Climbers, the Valve-Wardens and the Red Sun.

### After the dawn: the endgame (levels 62–70)

The bible's endgame (LOCKED): the sun mended but weak, play at night and underground, towns guarding ordinary fires. The
Bore's deep caves dig toward **the fourth Sun-shard**, which Saltwick hid under the town; what its heat woke is the
**pinnacle**. Ice Cores, cave modifiers and depth bosses (reusing story rigs) are §8's endgame, now aimed at that shard.
The Whiteout lifts any zone to the hero's level (§2).

### Boss count

| | Chapter I | Chapter II | Chapter III | Endgame | Total |
|---|---|---|---|---|---|
| Story bosses (mini + act) | 8 (2 Shipped) | 6 | 6 (3 returning Kept) | — | **20** |
| New rigs and clip sets | 6 | 6 | 3 (the Climbers, the Wardens, the Red Sun) | 1 (the pinnacle) | **16** |
| Named unique monsters (PROPOSED) | 10 | 8 | 8 | — | 26 |

---

## 5. One act, one recipe

**Per act (PROPOSED):** a town and its fire, a stronghold, 3 outdoor zones (or generated veins in Chapter III), a
generated dungeon, a boss arena, the mini-boss and the act boss, 2–3 named uniques, 2 new families or Kept variants,
2 champion affixes, about 6 cellars, 3 events, the act's 4–6 main and 3–4 side quests (the quest plan's format, `data/quests/act_N.json`; the quest-point budget is the quest plan's §8.4, and fold-point acts carry no points, so a fold keeps the totals), NPC talk for
the act (each NPC's per-act state, SB §11), barks, the act card, lore finds, the act's loot band (about 10 uniques,
1–2 sets, a Cinder band, 3 Forgings), its skill gates, and its sound and voice slots.

| Part | Reuses (Shipped) | New per act | Size (Estimate) |
|---|---|---|---|
| Outdoor zones | The M4e layout engine (`ZoneLayout` paths, `merge_paths()`, drops, islands, `bake_ground()`), `tools/build_zones.gd`, `zones.json`, edges; `test_layout_paths`, `test_corners`, `test_solids`, `test_edge` | 3 layouts, ground variants (bog, ash, ice, sea ice, black fields, forge stone) | S–M |
| Generated dungeons | The Barrows generator (`barrow_layout.gd`, `generate(seed)`, pure). `PREFABS` and `FLOORS` are constants today: make the room set a parameter once (C1), still pure | A room set; in Chapter III the vein set, shared with the endgame | S |
| Families and the Kept | `EnemyDef`, the Crowd, the VAT far tier, corpses | 2–3 models, rigs and clips; Kept variants are a tint, an affix and a move | M–L; S for Kept |
| Bosses | `boss_leash.gd`, the fight and faint test pattern (`test_skarrow_fight`), tells, combat feel | A script per boss, 11–12 clips, a model, an arena | **L** |
| Talk, barks, cards | The talk panel and quest book (M4f) | The act's lines in `strings/` and their voice recordings | S code; **owner time** for the words and voices |
| Events | `zone_events.gd` (two hand-coded) | Templates once (defend, rescue, break, hunt; C1), then data | S |
| Loot | `loot.gd` (pure), treasure classes, `items.json`, the statistics test | The band's items; about 4 effect hooks; signature drops per boss | M |
| Art kit, sound | `tools/art/`, Meshy, K1/K2; the sound slots | 20–40 props, a landmark, the act's sounds | M–L (art track) |

---

## 6. Enemies, elites and loot depth

**Rig types.** Humanoid, quadruped, swarm and giant are Shipped. The bible's acts add, as Guesses: ships and rigid
constructs (Gledeholm, the Lashed Fleet's lightship, the Valve-Wardens), a burrower (the Under-Ice), a multi-fighter
boss (the Climbers), and the Red Sun itself. Each new rig type is costed by C0's spike before its act starts.

**Elites.** 9 champion affixes Shipped; 2 themed per act (about 29). Named unique monsters with fixed names, spots and
signature drops, 2–3 per act. Whiteout elites use each chapter's families.

**Loot (PROPOSED targets for the full story):** 33 bases (Homespun, Raider, Rimeforged; §2's shifted levels), 70
affixes, about 90 uniques, 12 sets, 24 Forgings, 30 Cinders to Dawn, 12 Hearth-Pot recipes. Rules: signature drops per
boss and named unique (the treasure-class step, still pure); about 60% of uniques are data only; the first slice (C1)
adds the plan's 7 missing first-playable uniques and 2 sets. Every Frozen item sits on the bible's timeline (SB §4):
the Narrative Lead names them.

---

## 7. The milestone order (PROPOSED)

Two tracks. **Content** builds each act in grey box with its real bosses, families, quests, talk and loot. **Art and
sound** follow one act behind, so the owner judges the look on an act that already plays. Gate sets are STUDIO.md's.

**Departures from earlier owner decisions, named:** Post-M5 §0's "after M5, go straight to Region 1's art and sound
polish" becomes A1 after C1, because M5 (the endgame) now comes after the story; Post-M5's "each region at final
quality" becomes grey box first (D5).

### Content track

| # | Milestone | Lead role | Size | Contents | Gate set, key tests |
|---|---|---|---|---|---|
| 1 | **M4f: quests, the journal and the talk panel** | Game Director, then Gameplay Engineer | M | As the redone quest plan says (PR #13): Act 1's eight quests, the talk panel with voice slots | Systems; `QuestBook` tests, the save migration |
| 2 | **C0: creature spike** | Technical Artist (Engine for the VAT) | S–M | One new family end to end (image → Meshy → Blender → rig → clips → `EnemyDef` → VAT) and one boss blockout. Records hours and Meshy credits per family; credits beyond the owner's plan come back to him | Art; the Crowd bench (`--quick`), a fight test |
| 3 | **C1: Act 1 complete** | World & Level Designer | L | The Falls Road, the Ice Mine (room sets become a parameter), 2–3 named uniques, the missing first-playable uniques and sets, event templates, barks and the act card, the Whiteout over Chapter I's zones, quest 8 | Content; the Barrows test, `test_solids`, `test_corners`, the statistics test, the road bot |
| 4 | **C2 to C4: the Mirewold, the Ashfell, Varrow** | World & Level Designer | XL each | Acts 2–4; Leechwright gates 12, 18, 24, 30 across them. **Chapter I complete** after C4 | Content; each boss's fight and faint test |
| 5 | **M9: the Hearthkeeper** (Post-M5), after C2 | Game Director, then Gameplay Engineer | L | Her 30-skill design, her skills to gate 18, class select, her class lines (SB §7.2) | Systems; her bench bands, a save fixture |
| 6 | **C5 to C7: the Coal Road** | World & Level Designer | XL each | Acts 5–7; Raider bases; Smithed items (§6); the three shards | Content |
| 7 | **C8 to C10: the Red Sun** | World & Level Designer | L–XL each | Acts 8–10; the Bore's vein generator (C8), the Kept variants, Rimeforged bases; the operation and the ending (C10) | Content |
| 8 | **E1: after the dawn** (the old M5) | Systems & Balance Designer | L | Levels 62–70: the endgame world state (ordinary fires, night lighting), the Bore's deep caves on C8's generator, Ice Cores, the Whiteout over every zone, the Rekindling Mark | Systems plus Performance; the generator test, Core statistics |
| 9 | **E2: the fourth shard** | Game Director | L | The pinnacle under Saltwick, depth bosses, the Bore to depth 12 | Content; the pinnacle's fight and faint tests |

Also on the content track: **K1 → K2**, the Rimeblood kit (M4e), waiting on the owner's K1 art review.

### Art and sound track (one act behind)

**A1** after C1 (Post-M5's M7 and M8 on a complete Act 1: the vertical slice), then **A2–A10**, each after its act.
Lead: Art Director with the Technical Artist. Voice recording follows the lines, act by act (D8).

After E2: Post-M5's M14 (the Rimebreaker; default after launch), M15 (performance), M16 (UI and accessibility), M17
(release prep).

### The stage ladder (replaces Post-M5 §2)

| Stage | After | Means |
|---|---|---|
| Vertical slice | A1 | Act 1 complete, at final art, sound and voice |
| Alpha | C4 and M9 | Chapter I playable start to finish with both classes |
| Beta | E2 and A10 | The whole story and the endgame at final quality |
| Release | M17 | As Post-M5 (D9 decides whether chapters ship together) |

### Calendar (Estimate, from M4f's sign-off)

Assumptions: the owner has about 6–10 hours a week; C0 finds a new family costs about a week of agent time plus a
review; no paid animator; voice recording keeps pace with the act being built. C0 re-estimates this table.

| Point | Full (10 acts) | Folded (7 acts) |
|---|---|---|
| C0 done | ~2–3 weeks | ~2–3 weeks |
| Act 1 complete (C1) | ~2–3 months | ~2–3 months |
| Chapter I complete (C4) | ~8–12 months | ~6–9 months |
| Chapter II complete (C7) | ~14–22 months | ~11–17 months |
| The story complete (C10) | ~19–29 months | ~15–22 months |
| The endgame and pinnacle (E2), art one act behind | ~22–34 months | ~17–26 months |

---

## 8. Scope, honestly

- **Fast (agents):** zones, generators, loot data, quests and talk as data, tests, bots, saves.
- **Slow:** 16 new boss rigs and clip sets (each clip reviewed by eye, §7), about 15 new families, 9 land kits, 90
  uniques' icons and effects, and **every line of dialogue**, which the owner writes and may record himself.
- **The owner's time (Estimate):** per act about 15–25 h of reviews and playtests plus about 4–8 h of writing and
  recording lines: 10 acts × 19–33 h ≈ 190–330 h, plus the Hearthkeeper's design. At 6–10 hours a week that is about
  5–12 months of the owner's time spread over the build. This is the real limit, and why the folds exist.
- **Where it saves:** Chapter III's Kept foes and vein generator; the endgame on the same generator; Kept bosses on
  their old rigs; grey box before art.
- **Where it costs most:** Chapter II (three new lands, the most new art) and the dialogue for ten acts.

---

## 9. Studio docs

The story bible now exists (`docs/story/`, the Narrative Lead's). **The content pipeline is `docs/studio/PIPELINE.md`** (the
Producer's, written under D7): one checklist per content type (zone, family, boss, unique or set, event, NPC and their talk, quest, voice
line), from concept to grey box to tests to art to sound to the owner's sign-off. The pillars
stay in `GAME_PLAN.md` §1.

---

## 10. Owner decisions

**Decided (owner, 2026-12-02): "All as recommended."** Every row below stands as its recommendation; recorded in
`OWNER_BRIEF.md`. Version 1's nineteen decisions were redone here: the story bible answered the story ones, and the rest
are merged. In the order they block work:

| # | Question | Decided | Needed by |
|---|---|---|---|
| **D1** | **Scope:** plan for all ten acts, and decide each fold (Acts 2, 5, 9) when its act is about to start? | **Yes** | Now |
| **D2** | **Level bands:** Chapter I 1–40, II 40–52, III 52–62, then the endgame to 70 (keeps the XP formula and the plan's Chapter I bands)? | **Yes**; the Systems Designer checks the bench | Now |
| **D3** | **Order:** the endgame (old M5) after the story as E1 and E2; drop the temporary Tier II; Region 1's art after C1? | **Yes** | Now |
| **D4** | **C0 now:** one new creature through Meshy to measure the cost per family, and decide where the far-tier animation files live (bake on import if it works, else Git LFS)? | **Yes**; Meshy credits beyond your plan come back to you | Now |
| **D5** | **Grey box first,** art and sound one act behind? | **Yes** | Before C2 |
| **D6** | **Bosses:** each with its own rule and 6+ moves (§4's sketches), move lists signed off by you before clips; 2–3 named uniques per act with signature drops? | **Yes** | Before C1 |
| **D7** | **PIPELINE.md** before C0 (the content checklist)? | **Yes** | Before C0 |
| **D8** | **Voices:** lines written per act as it's built, recorded per act (by you or someone you choose)? | **Yes, per act**; who voices whom stays your call | Before A1 |
| **D9** | **Release shape:** one release with all three chapters, or Early Access chapter by chapter? | **Decide at alpha** (Chapter I complete), with real numbers | Alpha |

Already settled and not asked again: tiers are chapters; the chapters, acts, bosses, Sun-shards, pinnacle and ending
(Bible); the Hearthkeeper after Act 2 and the Rimebreaker after launch stay as recommended in version 1 unless you say
otherwise.

---

## 11. Risks

| Risk | Guard |
|---|---|
| A new creature or rig costs far more than a week | C0 before any act |
| Ten acts outrun the owner's hours | Folds decided per act (D1); grey box first; Kept reuse in Chapter III |
| Dialogue and voice lag the build | Placeholder lines ship marked; lines per act (D8) |
| Bosses feel alike | Each has its own rule; move lists signed off before clips |
| Chapter II's three lands blow the art budget | A per-land kit review; one style family (AD) |
| Crowd headroom with more families | The bench at every act; the VAT far tier |
| Bands and XP drift | D2; the bench's level checks per act |
| Saves across chapters | A chapter field, a migration and a fixture (agents never touch the owner's save) |

---

## 12. Version 1 and its review

Version 1 (2026-12-01) proposed six acts with its own regions, bosses and story spine. The studio review (Game Director,
Producer and Narrative Lead, 2026-12-02, at `9686edd`) passed it after fixes; its findings that still apply are kept
here: the XP-curve reason for ending the story at 62 (§2), shifted item-tier base levels (§2), the Whiteout's scope
(§2), Sun-shards without refights (now the bible's), a rule per boss (§4), lead roles and gates per milestone (§7), the
M6 departure named (§7) and the stage ladder (§7). Its acts, bosses, names and spine were retired by the story bible
(SB §13) and are not carried over.

---

*Draft. Every size and date is an Estimate; every boss rule is PROPOSED; the story is the bible's.*
