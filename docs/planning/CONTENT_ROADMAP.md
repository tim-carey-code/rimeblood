# Rimeblood: new tier, new content

**DRAFT for the owner's review, 2026-12-01.** Writer. **On hold** until PR #16 (the studio roles) merges; then this
roadmap is reviewed through those roles before the remaining decisions. **D1 is owner-approved (2026-12-02): tiers become
chapters.** Nothing else here is approved. Every count, size, name and date is
**PROPOSED**, a **Guess** or an **Estimate**. Planning only: no code, data or save changes come with this doc, and
`GAME_PLAN.md` is left as it is until the owner approves the plan change in §1.

**Why this exists.** The owner, 2026-12-01:
- "we need way more content before Tier II lol farming what like 2 bosses over and over....We need wayyyyy more planning."
- "I dont like repeating the same content over on a different difficulty anyway, quests or not, which i think every ARPG
  gets wrong [...] I think it should be new tier, new content, new challenges, new foes and bosses (some stronger old foes
  too because why not, fit it in the story), and we also need the story to back up a huge game."

**Inputs (read-only, on `main` at `52380ab`):** [GAME_PLAN.md](../GAME_PLAN.md) (cited as §n),
[OWNER_BRIEF.md](OWNER_BRIEF.md) (**OB**), [POST_M5_ROADMAP.md](roadmap/POST_M5_ROADMAP.md) (**Post-M5**),
[M4E_REGION1_PLAN.md](roadmap/M4E_REGION1_PLAN.md) (**M4e**), [M4E_RESULTS.md](../M4E_RESULTS.md),
[ART_DIRECTION.md](ART_DIRECTION.md) (**AD**), `QUESTS_PLAN.md` on PR #13 (**Quests**, owner-approved 2026-12-01), and
the code and data (`data/items/items.json`, `data/enemies/`, `data/world/zones.json`, `scripts/`).

**Labels.** **Shipped**: in the code or data on `main` (file cited). **Plan**: an approved doc says so. **PROPOSED**: my
call, with a reason. **Guess**: a placeholder or my reading; the owner should confirm or replace it. **Estimate**: a guess
at size or time, not a promise. **Owner writes**: story and lore. Every region, boss and place name below that is not in
`GAME_PLAN.md` is a working name I made up; who anyone was and why they are there is the owner's to write (Quests §10).

---

## 0. In short

- **The owner's rule, as a design rule (Decided, owner, 2026-12-02):** *a world tier is a new chapter of the story, not a replay.* Each
  tier opens **new regions** with new zones, new families, new bosses and new mechanics. Old foes come back stronger only
  where the story puts them there. Nothing forces a player through the same campaign twice.
- **This is a plan change** (§1): `GAME_PLAN.md` §2 and §8 run the same four regions three times at higher levels (Dusk,
  Long Night, Black Rime). **The owner approved the change on 2026-12-02**; GAME_PLAN.md is updated later, and §1 lists every line it touches.
- **What Shipped today:** 2 bosses, Region 1 (trimmed), 5 hostile families, **1 unique, 0 sets, 1 Forging, 20 affixes,
  13 bases**. Thinner than even the plan's first playable (8 uniques, 2 sets). §2 has the table.
- **Three sizes (§4).** Acts are spread over the three tiers; Tier II opens when the Tier I acts are done.
  - **Lean:** 4 acts (2 + 1 + 1), **12 bosses**, about 45 uniques, 1 class. Tier II in **about 4–6 months**; the whole
    game in about 9–14 (Estimates).
  - **Medium (recommended):** 6 acts (3 + 2 + 1), **18 hand-made bosses** (2–4 of them old foes returning stronger) plus the pinnacle, about 80 uniques and
    12 sets, 2 classes. Tier II in **about 7–11 months**; the whole game in about 16–26.
  - **Ambitious:** 9 acts (3 + 3 + 3), 27+ bosses, 120+ uniques, 3 classes. Tier II in about 7–11 months too (its first
    tier is Medium's); the whole game in about 30–45. Honest for a studio, not before a first release for one person.
- **Revised order (§9):** M4f quests (approved) → **C0 creature and boss pipeline spike** → **S0 the story bible
  outline** (owner) → **C1 Act 1 complete** → **C2 the Mirewold** → the Hearthkeeper → **C3 the Ashfell** (Tier I done;
  Tier II opens) → **C4, C5** (Tier II) → **C6 Varrow Glacier** (Tier III) → **E1 the endgame** (the old M5) → **E2 the
  pinnacle**. Art and sound trail by one act.
- **Move M5 later: yes.** The Bore and Ice Cores are the level 60–70 game; they belong after the last act. The cheap part
  (the Whiteout rotating across every zone) moves *forward* to C1, because it gives farming variety now.
- **The story has to come first now.** "New tier, new content" means the story is the spine that decides what each tier
  is. §3 is the shape; the owner writes the canon (S0). §11 answers the owner's question about a studio-style doc set.
- **The real bottleneck is creatures, bosses and owner hours, not code** (§10). Decisions are in §12.

---

## 1. The plan change: tiers become chapters (owner-approved, 2026-12-02)

**Decided (owner, 2026-12-02):** "yeah i think tiers become chapters" (D1). `GAME_PLAN.md` is not changed yet; the
lines below are what a later plan update will touch.

**Today (Plan, §2 and §8):** four regions, each with three level bands (Tier I Dusk, Tier II Long Night, Tier III Black
Rime). You play all four regions in Dusk to level 40, then the same four again in the Long Night at 38–62, then again in
Black Rime at 60–70. "World tiers: Dusk, Long Night, Black Rime; each unlocks the next." That is the Diablo model the
owner says every ARPG gets wrong.

**Proposed:** the three tiers are three **chapters** of one campaign, each with its own regions. Each region has **one**
level band. Crossing from one chapter to the next is a story event (Guess: the Long Night falls when Tier I's last act
boss dies; Black Rime when Tier II's does). The tier names, the resistance penalties (0 / −30 / −60) and the item tiers
(Homespun, Raider, Rimeforged) stay, and now line up with chapters.

**What it touches if approved** (kept as is until then):

| Where | Today | After the change |
|---|---|---|
| §0 "In short", §2 "Regions and level bands" | 4 regions × 3 bands; tier caps 40 / 62 / 70 | 6 regions (Medium), one band each (§4); chapter caps about 32 / 52 / 70 (Guess) |
| §2 "Tier caps" and the Whiteout clamp (§8: tier cap + 2) | 42 / 64 / 72 | The chapter's cap + 2 (in the endgame: 72) |
| §4.1 XP and play time | Level 40 in 15–20 h; 70 in 140–180 h | Re-tuned: the campaign carries the hero to about 62, the endgame to 70 (bench) |
| §4.1 Death | XP loss "in Tiers II and III" | In chapters II and III (same numbers) |
| §8 "World tiers … each unlocks the next"; M5's "temporary Tier II (region 1 at 13–20)" | Replay the world at higher levels | No replay; the temporary table dropped (or kept as a debug start) |
| §8 Ice Cores, Sun-shards | Tier III act bosses (four regions) | Endgame versions of four act bosses (§7), Guess |
| §11 M5 and Post-M5 M10–M13 | Regions 2–4 in Tier I, then Tiers II–III across them | §9's order |
| Quests Q5 (once per character) | Decided | Unchanged, and now natural: no tier repeats anything |

**What still repeats, by the player's choice only.** Farming is repeating by nature: a player runs the boss whose drop
they want. PROPOSED: in the endgame the **Whiteout can lift any zone of any chapter** to the hero's level + 2 (cap 72), so
early regions become optional farming grounds with endgame drops, never a required second pass. Decision D4.

---

## 2. Where things stand (Shipped vs. the plan)

| Area | Shipped on `main` | Plan's first playable (§0) |
|---|---|---|
| Regions | Region 1, trimmed: Saltwick Hold, Drift Road, Blackpine Wood, Frostgate Mill, Thaw Barrows (3 floors), the Gnawing Hall, 4 cellars (`zones.json`) | Same |
| Hand-made bosses | **2**: the Sledge-Hound (`sledge_hound.gd`), Skarrow (`skarrow.gd`) | 2 |
| Hostile families | 5: Hollowed, Frostjaw Hounds, Rime-Callers, Barrow-Kin, Rimelice (`data/enemies/`) | 5 |
| Champion affixes | 9 (§7) | 9 |
| Bases / affixes | 13 / **20** | 13 / 30 |
| Uniques / sets | **1** (The Last Wick) / **0** | 8 / 2 |
| Cinders / Forgings | 11 / **1** (Banked Fire) | 10 / 4 |
| Hearth-Pot recipes | 3 working | 5 |
| Events / towns | 2 / Saltwick, plus Frostgate once relit | Same |
| Classes | The Leechwright, 10 of 30 skills | Same |
| Campaign | About 60–75 min to Skarrow at level 10–11 | Same |

**The bigger gap is loot, not bosses.** After the first night every drop is a Magic or rare item from a 20-line affix
pool, with one unique to find. More bosses with nothing new to drop would still feel like farming the same two (Pillar 1:
"the item hunt never ends").

---

## 3. The story spine (shape only; **Owner writes** the canon)

"New tier, new content" only works if the story says why each chapter goes somewhere new and why some old foes return.
This is a **shape** for the owner to accept, change or replace. Nothing here is canon until the owner writes it.

| Chapter (tier) | The story turn (Guess) | Where it goes | Who comes back stronger (Guess) |
|---|---|---|---|
| **I. Dusk** (1–32) | The hero relights the one-fire towns of the Skarn and learns the cold has a will. Ends when the act boss of Act 3 falls and **the last light goes out**: the Long Night | Plan regions 1–3: Saltwick Coast, the Mirewold, the Ashfell | — |
| **II. The Long Night** (32–52) | With no dusk left, the Hollowed march. The hero follows them **out of the Skarn** to where they come from | Two new regions (Guess): **the Greyfast**, the frozen sea and its ice-locked fleets; **the Hollow Holds**, the first towns that fell, now the Hollowed's own halls | Mother Rime **remakes the fallen** (Guess): Rime-made versions of Act 1–3 bosses guard her roads, with new moves |
| **III. Black Rime** (52–70) | The road into the ice and the stolen sun | Plan region 4: **Varrow Glacier**; then the endgame and **Mother Rime's heart-chamber** (level 72) | Her oldest servants; the Herald |

**Why this shape (PROPOSED):** it keeps every region the plan already named and its look (§2, §9, AD), puts Varrow last
where the plan's story already points (the frozen sun, sheets 08 and 09), and gives "stronger old foes" a reason that is
the villain's own power (she freezes the dead hollow; she can freeze them again). The owner may prefer other reasons:
survivors, a curse, a cult. That is S0's job.

**What the owner needs to write before each chapter's build (S0, §9):** one page per chapter: what happened there, who
rules it, the act bosses' names and pasts, the town people and what they want, and the turn that ends it. Agents need
only that page to start the grey box; lines can arrive later, as M4e's lore lines did.

---

## 4. Three sizes

| | **Lean** | **Medium (recommended)** | **Ambitious** |
|---|---|---|---|
| Acts per chapter (I / II / III) | 2 / 1 / 1 | **3 / 2 / 1** | 3 / 3 / 3 |
| Regions | Coast, Mirewold / Greyfast / Varrow | Coast, Mirewold, Ashfell / Greyfast, Hollow Holds / Varrow | Medium + 3 more (Guess) |
| Chapter level caps | 24 / 44 / 70 | **32 / 52 / 70** | 32 / 52 / 70 (smaller bands per act) |
| Hand-made bosses | 12 | **18** (2 Shipped) | 27 |
| Of which returning, stronger | 1 | **2–4** | 6–9 |
| Pinnacle | Mother Rime | Mother Rime | Mother Rime + upgraded pinnacles |
| Named unique monsters | 12 | 18 | 27 |
| Outdoor zones / generated dungeons | 12 / 4 | **18 / 6** | 27 / 9 |
| Hostile families | 12 | **18–20** | 28 |
| Champion affixes | 15 | 21 | 27 |
| Bases / affixes | 33 / 50 | **33 / 70** | 45 / 100 |
| Uniques / sets | 45 / 6 | **80 / 12** | 120+ / 18 |
| Forgings / Cinders | 14 / 30 | **24 / 30** | 36 / 30 |
| Classes | 1 (all 30 skills) | **2** (+ the Hearthkeeper) | 3 (+ the Rimebreaker) |
| Campaign to the endgame | About 12–16 h | About 20–28 h | About 35–45 h |
| **Tier II opens** (Estimate) | **4–6 months** | **7–11 months** | **7–11 months** |
| **Whole game** (Estimate) | 9–14 months | **16–26 months** | 30–45 months |

**Trade-offs.**
- **Lean** keeps the owner's rule with the fewest acts, but each act carries 10–25 levels, so acts are long or the
  endgame carries more of the climb. Tier II is a single region.
- **Medium** gives every chapter more than one place, uses all four regions the plan named, and adds two new ones for the
  Long Night. It is the size the systems were built for (33 bases, 30 Cinders, 3 item tiers).
- **Ambitious** matches a full commercial ARPG. One owner reviewing art, clips and playtests can't keep up with it before
  a first release (Post-M5 §4); its extra acts work better as post-launch chapters on top of Medium.

**Cut lines inside Medium.** Ship with Chapter II at one act (Lean's shape), and add the Hollow Holds in an update. Or ship
the Hearthkeeper after launch. Both keep the owner's rule.

---

## 5. The acts (Medium; PROPOSED shapes, working names, **Owner writes** the story)

Boss concepts are gameplay sketches only. Each has one rule no other boss uses (Pillar 4: bosses that fight, with
variety).

### Chapter I, Dusk

**Act 1: Saltwick Coast (1–12): finish what exists.** Shipped: Saltwick Hold, Drift Road (1–3), Blackpine Wood (4–7),
Frostgate Mill (7), the Thaw Barrows (8–10), the Gnawing Hall (11). New: **Weeping Falls** (11–12), the road out of Act 1
from the Gnawing Hall to the Mirewold edge (moves the plan's "9–11"), and **the Ice Mine** (12, generated, 2 floors) off
it as Act 1's farming dungeon (§2 names both).
- Bosses: the Sledge-Hound, Skarrow Hollowbelly (Shipped), **the Pit-Warden** (Guess): a Hollowed foreman chained to an
  ore cart that rides rail lines you see coming. Reuses the humanoid rig and the Sledge-Hound's spring-joint sledge code.
- New family: **Shaft-Hollowed** (a Hollowed variant with picks that throws ice).

**Act 2: the Mirewold (12–22).** Bog, half-sunk longhouses, steam vents, marsh-lights (§2). Town **Tarnstead** on stilts;
the Sunk Fields, the Steaming Fens, the Longhouse Shallows; stronghold **the Reed Hall**; **the Peat Sinks** (generated,
3 floors). Mechanic: bog water slows; steam vents give back Warmth.
- Bosses: **the Wisp-Mother** (hides among her marsh-lights; R3 finds the real one), **Gullet** (a bog-toad that swallows
  corpses *and Thralls*; you deny it with ground, not corpses), **the Drowned Jarl** (act boss on a sunken longship; the
  hull breaks and the arena floods in rings).
- Families: **Peat-Drowned** (pull you a step), **Marsh-Wisps** (light casters; a shader, no skeleton), **Bog-Ticks**
  (a swarm that drinks Warmth; the Rimelice rig).

**Act 3: the Ashfell (22–32).** Farms whose fires were stolen (§2). Town **Kilnward**; the Burnt Acres, the Char Orchard,
the Smoke Road; stronghold **the Tithe Barn**; **the Coal Warrens** (generated). Mechanic: embers flare when you pass;
burning ground hurts both sides.
- Bosses: **the Tithe-Reeve** (carries stolen fires in lanterns; break one and its fire is yours), **Scaldmouth** (a kiln
  that walked; a rotating heat cone with a blind arc), **the Hearth-Eater** (act boss; a giant that swallowed a town's
  fire). **Chapter I ends here** (§3).
- Families: **Cinder-Starved** (burst on death), **Ash-Crows** (a flock that swoops in lines; the first flyer rig),
  **Plough-Brutes** (armoured chargers).

### Chapter II, the Long Night (new regions; Guess)

**Act 4: the Greyfast (32–42).** The frozen sea beyond Saltwick (the plan's "grey sea ice, whale ribs, salt-crusted
boats" pushed out to sea). A camp on a locked ship for a town; three outdoor zones across pack ice, a fleet frozen
mid-battle and a lighthouse isle; a stronghold in a whaling station; **the Hulls** (generated, ship interiors).
Mechanic: thin ice cracks under heavy fights (tells, not instant falls).
- Bosses: **the Ice-Pilot** (Guess; steers a frozen ship that moves through the arena), **a Rime-made Sledge-Hound pack
  leader** (returning, stronger, new moves), **the Whale-Caller** (act boss; Guess).
- Families (3, Guess): **Drowned crews**, **Gull-Harpies** (the flyer rig), **Ice-Crabs** (the low quadruped rig).

**Act 5: the Hollow Holds (42–52).** The first towns that fell, now the Hollowed's own halls: warm-looking windows with
no heat inside (Guess). A free hold for a town; three outdoor zones; a stronghold; **the Undercroft** (generated, a
multi-level dungeon). Mechanic: hearths that steal your Warmth unless you douse them.
- Bosses: **the Hollow Thane** (Guess), **a Rime-made Skarrow** (returning, now with a brood), **the Heatless Choir**
  (act boss; Guess: a summoner fight that mirrors the Leechwright's own Choir). **Chapter II ends here.**
- Families (3, Guess): **Hollowed Kin-Guard** (armoured), **Heat-Thieves** (fast, steal buffs), **Frost-Hags** (casters).

### Chapter III, Black Rime

**Act 6: Varrow Glacier (52–62).** Blue ice canyons lit gold from below by the trapped sun (§2). The Last Camp at the
glacier's foot; the Moraine, the Blue Canyons, the Gold Seam; stronghold **the Varrow Gate**; **the Melt-Ways**
(generated ice caves).
- Bosses: **the Glacier Warden** (rebuilds its armour from pillars you break; the construct rig), **the Sunmoth Queen**
  (lands only when you stand in the dark), **the Rime-Herald** (act boss; the campaign finale before the endgame).
- Families: **Rime-Wardens** (shielded constructs), **Sunmoths** (Warmth-drinking flyers), **Varrow Hollowed** (the
  oldest).
- **The Melt-Ways matter twice:** their generator and room set become the Bore's ice caves (E1). Build them once.

### Boss count per act (Medium)

| Chapter | Act | Hand-made bosses | Of which returning | Named uniques |
|---|---|---|---|---|
| I | 1 Saltwick Coast | 3 (2 Shipped) | — | 3 (1 Shipped) |
| I | 2 the Mirewold | 3 | — | 3 |
| I | 3 the Ashfell | 3 | — | 3 |
| II | 4 the Greyfast | 3 | 1 (Rime-made Sledge-Hound) | 3 |
| II | 5 the Hollow Holds | 3 | 1 (Rime-made Skarrow) | 3 |
| III | 6 Varrow Glacier | 3 | 0–2 (Guess) | 3 |
| Endgame | Mother Rime's heart-chamber | 1 | — | — |
| | **Total** | **19** (17 new; 2–4 of them returning on reused rigs) | | **18** |

**Returning bosses are cheap:** same rig and most clips, 2–3 new moves, a new arena. **Endgame Sun-shards (Guess):** the
endgame versions of four act bosses (the Drowned Jarl, the Hearth-Eater, the Heatless Choir, the Rime-Herald) each have a
chance to drop one; four open the heart-chamber (§8's rule, new sources).

---

## 6. One act, one recipe (what each act milestone contains)

**The recipe (Medium; PROPOSED):** 1 town, 1 stronghold, 3 outdoor zones, 1 generated dungeon (3 floors), 1 boss arena,
3 bosses, 3 named uniques, 3 families plus variants, 3 champion affixes, 6 cellars, 3 events, 5–7 main quests and 3–4
side quests, 4–6 lore finds, the act's loot band (bases, about 13 uniques, 2 sets, a Cinder band, 4 Forgings), the class
skill gates its levels open, and its sound slots.

| Part | Reuses (Shipped) | New work per act | Size (Estimate) |
|---|---|---|---|
| Outdoor zones | The M4e layout engine: `ZoneLayout` paths, `merge_paths()`, drops, islands, `bake_ground()`; `tools/build_zones.gd`; `zones.json`; edges; `test_layout_paths`, `test_corners`, `test_solids`, `test_edge` | 3 layout files, map SVGs, the act's ground variants (bog water, ash, sea ice, blue ice) | S–M |
| Generated dungeon | The Barrows generator (`barrow_layout.gd`, `generate(seed)`, pure) and its test | A room set per act. **`PREFABS` and `FLOORS` are constants today**: the first act makes the room set a parameter, still a pure function of the seed (one-time S) | S |
| Cellars | M4e's cellars as Barrows prefabs | 6 themed rooms | S |
| Town and NPCs | `vendor.gd`, `healer.gd`, `gambler.gd`, the stash, waypoints, `Player.in_town`, relighting | 3–4 NPCs and one new service (§8); lines (**Owner writes**) | S + models |
| Families | `EnemyDef` `.tres`, the Crowd (`crowd.gd`), the VAT far tier (`bake_vat.gd`), static corpses | 3 models, rigs, 5–6 clips each, one behaviour each | **M–L** |
| Bosses | `boss_leash.gd`, the fight and faint test pattern (`test_skarrow_fight`), tells, combat feel | One script per boss (like `skarrow.gd`), 11–12 clips, a model, an arena | **L (the biggest)** |
| Events | `zone_events.gd` | **Two events are hand-coded in one script today.** PROPOSED: templates once (defend, rescue, break, hunt), then events are data (one-time S–M) | S |
| Loot | `loot.gd` (pure), treasure classes, `items.json`, the statistics test, tints, icons | The band's bases, uniques, sets, affixes, Forgings, Cinders; effect hooks (§7) | M |
| Quests | `QuestBook` and `data/quests/` (M4f) | `data/quests/act_N.json` | S |
| Art kit | `tools/art/` headless Blender, Meshy (`build_ai_props.py`), the K1/K2 kit | 20–40 props, a landmark, materials | M–L (art track) |
| Skills | `data/skills/leechwright.json` | The gates the act opens | S–M |
| Sound | The slot system (`SOUNDS.md`) | Family, boss, ambience, drone slots | S–M (art track) |

**An act is XL** (Post-M5's sizes: more than a full M4, with heavy owner time), because of 3 bosses and 3 families. Code
is not the limit: M0 to M4e took about four days of agent work (2026-11-28 to 2026-12-01).

---

## 7. Enemies, elites and loot depth

### 7.1 Families and rigs

A new family on an existing rig is cheap (a model, a tint, 2–3 clips); a new rig type is expensive.

| Rig type | Shipped on | New on it (Medium; Guess) | Risk |
|---|---|---|---|
| Humanoid (UAL, Mixamo) | Hollowed, Rime-Callers, Barrow-Kin, Thralls | Shaft-Hollowed, Peat-Drowned, Cinder-Starved, Drowned crews, Kin-Guard, Heat-Thieves, Frost-Hags; most bosses | Low |
| Quadruped (the hound) | Frostjaw Hounds, the Sledge-Hound | Plough-Brutes, the Rime-made pack leader | Low |
| Swarm | Rimelice | Bog-Ticks | Low |
| Giant (humanoid at 2.5×) | Skarrow | The Hearth-Eater, the Rime-made Skarrow | Low–medium |
| No skeleton (shader, particles) | — | Marsh-Wisps | Low |
| **Small flyer** | — | Ash-Crows, Gull-Harpies, Sunmoths, the Sunmoth Queen | **Medium**: a hover height over the navmesh, a tell rule |
| **Low quadruped** | — | Gullet, Ice-Crabs | Medium |
| **Construct** (rigid parts) | — | Scaldmouth, Rime-Wardens, the Glacier Warden | Medium: can be code-animated, like the Sledge-Hound's chain |

**Medium: 5 Shipped + about 15 new = 18–20 hostile families, 3 new rig types**, each new rig used in at least two acts.
Each family keeps §7's rule: one clear pressure.

**Returning foes, not just bosses.** Chapter II and III packs can include **Rime-made** versions of Chapter I families
(new tint, an extra affix, one new move), placed where the story says (S0). Cheap, and it is what the owner asked for.

**VAT warning.** AGENTS.md: revisit the VAT bake's storage "when more than about three enemy types have bakes". Medium
passes that in Act 2. Decide before C2 (D12).

### 7.2 Elites

- **Champion affixes:** 9 Shipped; 2 themed per act (Guess: Bog-Bound, Steam-Veiled, Ember-Blooded, Tithe-Taker,
  Ice-Cracker, Heat-Thief, Sun-Touched, Ice-Mended…). Medium: 21.
- **Named unique monsters:** hand-placed, fixed name, fixed affixes, a signature drop. Cheap identity for farm spots. 3
  per act.
- **Whiteout elites** (Shipped, M4d) gain each act's families as the rotation reaches new zones.

### 7.3 Loot depth (the bigger gap)

| | Shipped | Lean | **Medium** | Ambitious |
|---|---|---|---|---|
| Bases | 13 | 33 | **33** (Homespun Ch. I, Raider Ch. II, Rimeforged Ch. III) | 45 |
| Affixes | 20 | 50 | **70** | 100 |
| Uniques | 1 | 45 | **80** (about 13 per act + endgame) | 120+ |
| Sets | 0 | 6 | **12** (2 per act) | 18 |
| Forgings | 1 | 14 | **24** | 36 |
| Cinders | 11 | 30 | **30** (to Dawn, §6) | 30 |
| Hearth-Pot recipes | 3 | 8 | **12** (incl. Pierce, Recast, Smithed) | 20 |

**PROPOSED rules.**
1. **Signature drops.** Each boss and named unique drops 2–3 items at a raised weight (the treasure-class step, still a
   pure function of the seed). Boss choice becomes a farming choice.
2. **Each chapter's item tier is its own.** Raider bases first drop in the Long Night, Rimeforged in Black Rime, so a new
   chapter is also a new item hunt.
3. **Effects cost code; stats don't.** About 60% of uniques are data only; about 40% carry an effect hook. Budget about 5
   hooks per act.
4. **Frozen drops** stay as AGENTS.md says (4% / 8% / 10%).
5. **First slice:** the 7 missing first-playable uniques and 2 sets (§6) go in C1. The Last Wick shows the cost: one data
   row and one skill hook.

---

## 8. Side content, towns and NPCs

**Per act (Medium):** 6 cellars, 3 events, 1 generated dungeon, 3–4 side quests, 4–6 lore finds, 1–2 caches per zone (M4e
D6). The Whiteout rotates through every zone the hero has reached (C1).

**Event templates (PROPOSED):** **defend** (Keep the Cairn Lit), **rescue** (Free the Frozen), **break** (destroy N
things while waves come), **hunt** (a roaming named elite). Escorts stay out (Quests §2).

**Towns.** One town and one stronghold per act; the roles repeat (smith, healer, gambler, stash, waypoint) with new
people (**Owner writes**). Each act's town adds **one new service** (PROPOSED): Act 2 **Pierce** (sockets, §13 #11);
Act 3 **Recast**; Act 4 **Smithed items** (§6); Act 5 the Rime-made trophies (Guess: turn in a returning boss's token for
a choice of its uniques); Act 6 the **Sun-shard keeper**. The Bore stays at Saltwick (the Shipped plot), and the story
calls the hero back to it in the endgame.

**NPC models:** 3–4 per act from one shared townsfolk body with swappable heads, coats and props, plus Meshy for a few;
masked or hooded faces (AD's no-face rule).

---

## 9. Revised milestone order (PROPOSED)

Two tracks. **Content** builds each act in grey box with real bosses, families and loot. **Art and sound** follow one
act behind, so the owner judges looks on content that already plays. *Reason:* grey box shows in weeks whether an act is
fun; final art on an act that turns out dull is the costliest thing to throw away. This departs from Post-M5's "each
region built to the vertical slice's bar" (D7).

### Content track

| # | Milestone | Size | Contents | Reuses |
|---|---|---|---|---|
| 1 | **M4f: quests and the journal** | M | As approved (Quests §9) | — |
| 2 | **C0: creature and boss pipeline spike** | S–M | One new family end to end (ChatGPT image → Meshy → Blender clean-up → rig → UAL/Mixamo clips → `EnemyDef` → VAT), plus a flyer test (hover, tells, lock). Records hours and money per family. **Pulls the Meshy creature forward from M7** (D10) | `tools/art/`, Meshy, `bake_vat.gd`, the Crowd |
| 3 | **S0: the story bible outline** | Owner | One page per chapter (§3): the turn, the regions, the act bosses' names and pasts, the returning foes' reason. Agents draft the questions and file the answers (§11) | — |
| 4 | **C1: Act 1 complete** | M | Weeping Falls, the Ice Mine (generator room sets as a parameter), the Pit-Warden, 2 named uniques, Shaft-Hollowed, the 7 missing uniques and 2 sets, 3 Forgings, 10 affixes, event templates, **the Whiteout rotation across every reached zone** (moved forward from M5) | Layout engine, Barrows generator, `boss_leash.gd`, `zone_events.gd`, `loot.gd`, the Whiteout clock, `QuestBook` |
| 5 | **C2: the Mirewold** | XL | Act 2; Leechwright gates 12 and 18 | All of the above, C0's creature route |
| 6 | **M9: the Hearthkeeper** (Post-M5) | L | Her 30-skill design pass, then skills to gate 18 | Caster clips (§5), class select, a save migration |
| 7 | **C3: the Ashfell** | XL | Act 3; gate 24; Recast. **Chapter I complete: Tier II opens** | As C2; the flyer and construct rigs |
| 8 | **C4: the Greyfast** | XL | Act 4; Raider bases; Smithed; the first returning boss | As C3 |
| 9 | **C5: the Hollow Holds** | XL | Act 5; gate 30; the second returning boss. **Chapter II complete** | As C4 |
| 10 | **C6: Varrow Glacier** | XL | Act 6; Rimeforged bases; the Melt-Ways cave generator | As C5 |
| 11 | **E1: the endgame** (the old M5) | L | Levels 62–70: Ice Cores and the Bore **on the Melt-Ways generator**, the Whiteout lifting any zone (D4), the Rekindling Mark, the endgame bench | Everything; M5's planned tests |
| 12 | **E2: the pinnacle** (part of the old M13) | L | Sun-shards from four endgame act bosses, Mother Rime, Bore to depth 12 | E1 |

### Art and sound track (owner-bound, one act behind)

K1 → K2, the Rimeblood kit (M4e; K1 waits on the owner's review), now and in parallel. Then **A1** after C1 (Post-M5's
M7 and M8 on a complete Act 1: the vertical slice), and **A2–A6** each after its act.

Then Post-M5's M14 (the Rimebreaker; default after launch), M15 (performance), M16 (UI and accessibility) and M17
(release prep) stay as they are.

### What moves

| Before | After | Why |
|---|---|---|
| M5 endgame right after M4f | **E1, after the last act** | It is the 62–70 game now; it reuses the Melt-Ways |
| Tier II = the same regions at 38–62; temporary Tier II at 13–20 | **Tier II = new regions (C4, C5)**; the temporary table dropped | The owner's rule (§1) |
| Whiteout rotation in M5 | **C1** | Cheap, and gives farming variety now |
| Meshy creature in M7 | **C0** | Every act depends on its cost |
| M7/M8 art and sound on Region 1 after M5 | **A1, after C1** | Polish a finished Act 1 |
| M10–M12 regions at final quality | **C2–C6 grey box; A2–A6 one act behind** | Fun first, looks second (D7) |
| No story milestone | **S0 before C2** | The story now decides what each tier is |

### Calendar (Estimate, not a commitment)

Assumptions as Post-M5 §4 (the owner has about 6–10 hours a week; no paid animator), plus: C0 finds a creature costs
about a week of agent time and a review. If C0 finds it costs much more, every number stretches, and C0 re-estimates
this table.

| Point | Lean | Medium | Ambitious |
|---|---|---|---|
| C0 done | ~2–3 weeks | ~2–3 weeks | ~2–3 weeks |
| Act 1 complete (C1) | ~1–2 months | ~1–2 months | ~1–2 months |
| Tier II opens | ~4–6 months | ~7–11 months | ~7–11 months |
| Whole game (E2 done, art one act behind) | ~9–14 months | ~16–26 months | ~30–45 months |

---

## 10. Scope, honestly

- **Fast (agents):** zones, generators, loot data, quests as data, tests, bots, saves. Most of what's left for agents is
  data on systems that exist.
- **Slow:** 17 new bosses (11–12 clips each, reviewed by eye, §7), about 15 new families on 3 new rig types, 6 kits, 80
  uniques' icons and effects, and every word of story, which the owner writes.
- **The owner is the bottleneck.** About 15–25 hours of owner time per act (boss and creature reviews, the kit review,
  the act's lines, a 2–3 hour pad playtest), times six acts, plus S0 and the Hearthkeeper. At 6–10 hours a week that is
  about 4–6 months of owner time for Medium before art spend.
- **"New tier, new content" roughly doubles the world** compared with the plan's four regions replayed three times. It is
  the right call for the game the owner wants, and the reason Medium stops at six acts.
- **Ways to keep it sane:** grey box first; returning foes on reused rigs; variants before new families; each new rig
  used in two acts; the Bore on Act 6's caves; the Rimebreaker after launch; Chapter II at one act as the cut line.

---

## 11. Is the project run like a studio? (the owner's question)

**What exists today, mapped to studio roles:**

| Studio document | Rimeblood today | Verdict |
|---|---|---|
| Creative director's decisions | `OWNER_BRIEF.md` (the owner's words and decisions, dated) | Good, but decisions also live in AGENTS.md, ART_DIRECTION, M4e, Quests and memory: no single log |
| Game design document | `GAME_PLAN.md` (pillars §1, systems, numbers, milestones) | Strong on systems; its world part is one page (§2) |
| Design pillars | `GAME_PLAN.md` §1 (five pillars and the guiding line) | Exists; fine where it is |
| Technical rules | `AGENTS.md` and the four skills (test-and-bench, art-and-audio, world-and-bosses, input-and-ui) | Strong |
| Art bible | `ART_DIRECTION.md`, `UI_OVERHAUL_SPEC.md`, `UI_STYLE_SHEET.md` | Good for the hero, UI and Region 1; nothing for later regions |
| Audio direction | `SOUNDS.md` (a slot list) | A list, not a direction |
| Production plan | `POST_M5_ROADMAP.md`, `roadmap/M4E_REGION1_PLAN.md`, `briefs/`, this doc | Scattered: no one page says what is next and what is approved |
| Milestone reports | `docs/M*_RESULTS.md` | Good |
| QA and playtest guide | `PLAYTEST.md`, the test-and-bench skill | Good |
| Legal and credits | `assets/CREDITS.md`, `assets/AI_ASSETS.md` | Good |
| **Story bible / world canon** | **Missing.** Lore lives in §2's five bullets and the pitches; Quests §10 lists ten unanswered story questions | **The biggest gap** for a game whose tiers are now chapters |
| **Content pipeline** | **Missing.** How a family, boss, zone or unique goes from idea to shipped is spread across skills and results docs | Needed before C0 |
| **Review gates per discipline** | **Partial.** Post-M5 §2 has stage gates; who signs off art, clips, lore and balance is implied ("the owner checks every clip by eye", §7) | Needs one page |
| Name registry | Rules in AGENTS.md ("Names"), names spread over docs and `strings/` | Fold into the story bible |

**PROPOSED lean set (not created yet; decision D14).** Five files in a new `docs/studio/`, plus one line in AGENTS.md
pointing at its README. AGENTS.md stays the engineering rulebook and doesn't grow.

| File | Studio role it plays | Owner | What's in it |
|---|---|---|---|
| `docs/studio/README.md` | The studio's front door | Agents keep it | Who does what (the owner: creative director, narrative lead, final sign-off on art, sound and feel; agents: design writer, engineer, technical artist, QA, producer), which doc answers which question, and the current milestone with links |
| `docs/studio/CANON.md` | Story bible and world canon | **The owner writes; agents only file and index** | The world, the timeline, Mother Rime, the chapters (§3), factions, characters and NPCs, places, the name registry and glossary (the Hollowed, the Hearthkeeper, the Hearth-Pot…), and a "not yet decided" list. Agents never invent canon; a guess stays in plan docs marked Guess |
| `docs/studio/PIPELINE.md` | The content pipeline | Agents, owner approves | One checklist per content type (zone, family, boss, unique or set, event, NPC, quest): concept → grey box → tests → art → sound → review → shipped, with the tools and tests each step uses |
| `docs/studio/GATES.md` | Review gates per discipline | Owner approves | Who signs off what, and when: design (concept), narrative (canon), art (look vs. sheets), animation (every clip by eye), audio (by ear), feel (pad playtest), balance (bench), tech (tests and perf). Folds in Post-M5 §2's stage gates |
| `docs/studio/DECISIONS.md` | The decision log | Agents keep it | One row per owner decision: date, decision, the doc it changed. `OWNER_BRIEF.md` stays as the owner's own words |

An audio direction page can wait for the sound pass (A1). Pillars stay in `GAME_PLAN.md` §1.

---

## 12. Owner decisions

| # | Question | Recommendation | Needed by |
|---|---|---|---|
| **D1** | **Tiers become chapters** with their own regions; nothing replays (§1)? | **Decided (owner, 2026-12-02): yes** | Done |
| **D2** | Which size: Lean, Medium or Ambitious? | **Medium**, with Chapter II at one act as the cut line | Before C1 |
| **D3** | The story shape in §3 (Dusk ends when the last light goes out; the Long Night leaves the Skarn for the Greyfast and the Hollow Holds; Black Rime is Varrow), or your own? | **Your call**; §3 is only a starting point | S0 |
| **D4** | In the endgame, may the Whiteout lift any earlier zone to your level as optional farming? | **Yes**: farming by choice, never a required replay | Before E1 |
| **D5** | Move the endgame (M5) to after the last act, as E1, and drop the temporary Tier II 13–20? | **Yes and yes** (a debug start only) | Now |
| **D6** | Milestone names C0–C6, S0, A1–A6, E1–E2, or renumber after M4f? | **The letters**, so Post-M5's numbers still point at the same work | Now |
| **D7** | Grey-box acts first with art one act behind, or each act at final quality? | **Grey box first** | Before C2 |
| **D8** | 3 bosses and 3 named uniques per act; returning Rime-made bosses in Chapters II–III? | **Yes** | Before C1 |
| **D9** | The Hearthkeeper after Act 2, so both classes reach Tier II? | **Yes** | Before C2 ends |
| **D10** | Pull the Meshy creature forward from M7 into C0 now? | **Yes** | Now |
| **D11** | Signature drops per boss and named unique? | **Yes** | Before C1 |
| **D12** | VAT bakes beyond three enemy types: Git LFS, bake-on-import, or no far tier for new families? | **Bake-on-import** if it works on 4.7.2, else LFS | Before C2 |
| **D13** | Weeping Falls moves to 11–12 as Act 1's road out; one new town service per act (§8); the four event templates? | **Yes** | Before C1 |
| **D14** | Create the five `docs/studio/` files (§11)? | **Yes**, starting with CANON.md's skeleton and GATES.md | Before S0 |
| **D15** | The Rimebreaker after launch (Post-M5 D9)? | **Yes** for Medium | Alpha |

---

## 13. Risks

| Risk | Guard |
|---|---|
| A Meshy creature or new rig costs far more than a week | C0 measures it before any act starts |
| The story isn't ready when an act starts | S0 before C2; one page per chapter is enough to start; placeholder lines ship marked |
| Bosses feel alike (17 new) | Each concept has one rule no other boss uses; the owner signs off concepts before clips |
| Flyers break the navmesh, the lock or the tells | C0's flyer test; a fixed hover height |
| Crowd CPU headroom shrinks with 15 new families (Post-M5 risk 13) | The bench at every act; the VAT far tier |
| VAT storage grows past three types | D12 before C2 |
| Level bands and XP drift as chapters land | The bench's level checks per act; bands fixed per region once D2 is chosen |
| Grey-box acts look unfinished for months | A1 lands early as the slice to show |
| Too many uniques to balance by hand | The statistics test per band; effect hooks budgeted per act |
| Saves: chapters change what a tier means | Save fields for chapter progress; a migration and fixture when the tier model changes (the owner's save is never touched by agents) |

---

*Draft. Every count, size and date is PROPOSED or an Estimate; every name not in GAME_PLAN.md is a working name; every
number from the plan is still a test value (§0).*
