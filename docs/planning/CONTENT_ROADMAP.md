# Rimeblood: new tier, new content

> **ON HOLD until the story bible is done (owner, 2026-12-02):** "I really think the story bible needs to be fleshed out
> and planned deeply before any more quests and game content acts, etc are planned." A separate Narrative Lead thread is
> building the bible; §3 here is only one input to it. The acts, bosses and order below wait for the bible and will be
> revised against it before any further decisions.

**DRAFT for the owner's review.** Writer, 2026-12-01; revised 2026-12-02 after the studio review gate (Game Director,
Producer and Narrative Lead; §14). **D1 is owner-approved (2026-12-02): tiers become chapters.** Nothing else here is
approved. Every count, size, name and date is **PROPOSED**, a **Guess** or an **Estimate**. Planning only: no code,
data or save changes come with this doc, and `GAME_PLAN.md` is left as it is until the owner approves the updates in §1.

**Why this exists.** The owner, 2026-12-01:
- "we need way more content before Tier II lol farming what like 2 bosses over and over....We need wayyyyy more planning."
- "I dont like repeating the same content over on a different difficulty anyway, quests or not, which i think every ARPG
  gets wrong [...] I think it should be new tier, new content, new challenges, new foes and bosses (some stronger old foes
  too because why not, fit it in the story), and we also need the story to back up a huge game."

**Inputs (read-only, on `main` at `cec00d5`):** [GAME_PLAN.md](../GAME_PLAN.md) (cited as §n),
[OWNER_BRIEF.md](OWNER_BRIEF.md) (**OB**), [POST_M5_ROADMAP.md](roadmap/POST_M5_ROADMAP.md) (**Post-M5**),
[M4E_REGION1_PLAN.md](roadmap/M4E_REGION1_PLAN.md) (**M4e**), [M4E_RESULTS.md](../M4E_RESULTS.md),
[ART_DIRECTION.md](ART_DIRECTION.md) (**AD**), [STUDIO.md](../studio/STUDIO.md) and its role docs, and the code and data
(`data/items/items.json`, `data/enemies/`, `data/world/zones.json`, `scripts/`). Also `QUESTS_PLAN.md` (**Quests**),
which the owner approved on 2026-12-01 (Q1–Q9) but which is still on its own unmerged branch (PR #13).

**Labels.** **Shipped**: in the code or data on `main` (file cited). **Plan**: an approved doc says so. **Decided**: the
owner said so (dated). **PROPOSED**: my call, with a reason. **Guess**: a placeholder or my reading; the owner should
confirm or replace it. **Estimate**: a guess at size or time. **Owner writes**: story and lore. Every region, boss and
place name not in `GAME_PLAN.md` is a working name; who anyone was and why they are there is the owner's to write.

---

## 0. In short

- **The owner's rule (Decided, owner, 2026-12-02):** *a world tier is a new chapter of the story, not a replay.* Each
  tier opens **new regions** with new zones, families, bosses and mechanics. Old foes return stronger only where the
  story puts them. Nothing makes the player go through the same campaign twice.
- **What that changes in `GAME_PLAN.md`** (§1): the regions and level bands, the XP curve's targets, the item-tier base
  levels, the Whiteout's scope, the Ice Core and Sun-shard sources. Each line is listed for the owner; the plan is edited
  only once he approves them.
- **What Shipped today:** 2 bosses, Region 1 (trimmed), 5 hostile families, **1 unique, 0 sets, 1 Forging, 20 affixes,
  13 bases**, no named unique monsters. Thinner than the plan's first playable (8 uniques, 2 sets). §2.
- **Three sizes (§4):** Lean, 4 acts and 12 bosses; **Medium (recommended), 6 acts and 18 bosses** (2–4 of them old foes
  returning stronger) plus Mother Rime; Ambitious, 9 acts. The campaign ends near **level 62**; the endgame carries the
  hero to 70.
- **Revised order (§9):** M4f quests → **C0 creature spike** → **S0 story bible outline** → **C1 Act 1 complete** → **C2
  the Mirewold** → the Hearthkeeper → **C3 Act 3** (Chapter I done; Tier II opens) → **C4, C5** (Chapter II) → **C6
  Varrow Glacier** (Chapter III) → **E1 the endgame** (the old M5) → **E2 the pinnacle**. Art and sound trail by one act.
- **Move M5 to the end: yes.** The Bore and Ice Cores are the level 62–70 game now. The Whiteout rotation (cheap) moves
  forward to C1, over the current chapter's zones.
- **Estimates (counted from M4f's sign-off):** Medium opens Tier II in about **8–12 months** and finishes in about
  **17–27**. The bottleneck is creatures, bosses and the owner's hours, not code (§10).
- **The studio set:** STUDIO.md now covers roles and gates; two docs are still missing, the story bible (CANON.md) and
  the content pipeline (PIPELINE.md). §11.
- **Owner decisions** are in §12, in the order they block work.

---

## 1. The plan change: tiers become chapters (D1 Decided, owner, 2026-12-02)

**Today (Plan, §2 and §8):** four regions, each with three level bands (Tier I Dusk, Tier II Long Night, Tier III Black
Rime): all four in Dusk to level 40, then the same four at 38–62, then again at 60–70.

**Decided:** the three tiers are three **chapters** of one campaign, each with its own regions and **one** level band per
region. Crossing into the next chapter is a story event (§3). The tier names and the resistance penalties (0 / −30 / −60)
stay and now step with the chapter.

**The plan updates this needs** (PROPOSED; `GAME_PLAN.md` unchanged until the owner approves each; the Systems & Balance
Designer owns the numbers):

| Where | Today | PROPOSED | Why |
|---|---|---|---|
| §2 regions and bands | 4 regions × 3 bands; caps 40 / 62 / 70 | 6 regions (Medium), one band each (§4); chapters end at about 32 / 52 / 62, then the endgame to 70 | D1 |
| §4.1 XP and play time | Level 40 in 15–20 h; 70 in 140–180 h | **The campaign ends near level 52–62** (about 20–28 h; Chapter III's one act is 52–62), and the endgame (E1) carries the hero to 70. By §4.1's curve level 62 needs about 12.9M XP against 1.23M for 40, so the campaign's last act must lean on the endgame's pace or the monster XP must rise there; the Systems Designer sets which on the bench, keeping the formula | Keeps the formula; "endless replay" lives in the endgame |
| §6 item tiers | Raider bases at levels 22–30, Rimeforged at 45–55, with the §6 window (ilvl − 25 ≤ base level ≤ ilvl) | **Shift the base levels** to about 32–40 (Raider) and 52–60 (Rimeforged) and keep §6's window, so a new chapter starts a new item tier | Without it Raider drops in Act 3 and Rimeforged in Act 5 |
| §6, §7 per-tier rules | Cinders ×1.5 / ×2, unique monster affixes 2 / 3 / 4, by tier | The same, by the zone's chapter | Consistency |
| §4.1 resistance penalty | −30 at Tier II (38+), −60 at Tier III (60+) | −30 from Chapter II (32+), −60 from Chapter III (52+); the Systems Designer checks the bench | Earlier than today by 6–8 levels |
| §4.1 death | XP loss "in Tiers II and III" | In Chapters II and III (same numbers) | Wording |
| §8 the Whiteout | Rotates over unlocked zones; level = hero + 2, clamped to the tier cap + 2 | **Until E1: it rotates only through the current chapter's zones**, clamped to that chapter's cap + 2. **From E1:** it may lift any zone to the hero's level + 2 (cap 72), as optional farming (D5) | A Chapter III hero gets nothing from an Act 1 Whiteout capped at 34; lifting old zones before the endgame would be the replay D1 rejects |
| §8 Ice Cores | From Tier III Whiteout kills, elites and act bosses | From Chapter III and endgame Whiteout kills and elites, and the Chapter III bosses | No Tier III act bosses in Chapters I–II any more |
| §8 Sun-shards | 1-in-8 from each Tier III act boss | **From the Bore's depth bosses** (depth 6+), one shard kind per depth band (Guess). No required refight of earlier chapters' bosses | A forced second pass would break D1 |
| §8 world tiers; M5's temporary Tier II (13–20) | "Each unlocks the next"; replay at higher levels | Chapters unlock by story; the temporary table dropped (or kept as a debug start) | D1 |
| §11 M5, Post-M5 M10–M13 and the stage ladder | Regions 2–4 in Tier I, then Tiers II–III across them | §9's order and stage gates | D1 |
| Quests Q5 (once per character) | Decided (on PR #13) | Unchanged | Already fits |

**Farming stays a choice.** A player reruns the boss whose drop they want; the story never sends them back.

---

## 2. Where things stand (Shipped vs. the plan)

| Area | Shipped on `main` | Plan's first playable (§0) |
|---|---|---|
| Regions | Region 1, trimmed: Saltwick Hold, Drift Road, Blackpine Wood, Frostgate Mill, Thaw Barrows (3 floors), the Gnawing Hall, 4 cellars (`zones.json`) | Same |
| Hand-made bosses | **2**: the Sledge-Hound (`sledge_hound.gd`), Skarrow (`skarrow.gd`) | 2 |
| Named unique monsters | **0**: Drift Road's and Blackpine's uniques are generic unique packs, not fixed-name monsters | — |
| Hostile families | 5: Hollowed, Frostjaw Hounds, Rime-Callers, Barrow-Kin, Rimelice (`data/enemies/`) | 5 |
| Champion affixes | 9 (§7) | 9 |
| Bases / affixes | 13 / **20** | 13 / 30 |
| Uniques / sets | **1** (The Last Wick) / **0** | 8 / 2 |
| Cinders / Forgings | 11 / **1** (Banked Fire) | 10 / 4 |
| Hearth-Pot recipes | 3 working (Kindle Up, Brighten, Thaw) | 5 |
| Events | 2, hand-coded in `zone_events.gd` | 2 |
| Classes | The Leechwright, 10 of 30 skills | Same |
| Campaign | About 60–75 min to Skarrow at level 10–11 | Same |

**The bigger gap is loot, not bosses.** After the first night every drop is a Magic or rare item from a 20-line affix
pool, with one unique to find. More bosses with nothing new to drop would still feel like farming the same two.

---

## 3. The story spine (a shape for S0; **Owner writes** the canon)

Nothing in this section is canon. It is a shape the Narrative Lead offers for the owner to accept, change or replace in
S0 (§9), with the gaps a story bible must fill.

**One rule to carry it (Guess):** *the dead that are not burned can be remade.* Mother Rime froze the dead hollow once;
she can freeze them again, harder. It explains the returning foes, ties into Skarrow's corpse-eating, the Leechwright's
corpse skills and why the one-fire towns burn their dead, and makes the hero's choice of what to burn matter.

| Chapter (tier) | The story turn (Guess) | Where it goes | Who comes back stronger (Guess) |
|---|---|---|---|
| **I. Dusk** (1–32) | The hero relights the one-fire towns of the Skarn and learns the cold has a will. The chapter ends when Mother Rime answers: **every relit fire in the Skarn goes out at once** (the sky has been black for nine years, §2; what dies now is the last firelight). The Long Night | Plan regions 1–3: Saltwick Coast, the Mirewold, the Ashfell | — |
| **II. The Long Night** (32–52) | With the fires out, the remade dead march on the towns. The hero follows them to where they muster, at the Skarn's frozen edges | Two new regions: **the Greyfast**, the frozen sea off the Skarn's coast and its ice-locked fleets; **the Cold Holds**, the first Skarn towns that fell, now the remade dead's own halls | Chapter I bosses whose corpses were not burned, remade by Mother Rime (two in Medium) |
| **III. Black Rime** (52–70) | The road into the ice, to the stolen sun and **the Rimeblood**: the red wound on the glacier (AD sheets 08–09), the game's title and its mystery | Plan region 4: **Varrow Glacier**; then the endgame and Mother Rime's heart-chamber (level 72) | Her oldest servants; the Herald |

**How Mother Rime reaches the player without cutscenes (§2, Guess):** through **the Herald**, her voice, who first speaks
when the fires go out at the end of Chapter I, taunts through Chapter II, and is fought at the end of Chapter III; and
through lore finds. The owner decides who the Herald is.

**What the story bible must answer before C2 (for S0; the Narrative Lead drafts questions, the owner writes):**
1. Who the hero is and why they go on; how the Hearthkeeper's story differs.
2. Mother Rime's arc across the three chapters; what she wants.
3. What the Rimeblood is.
4. Who the Herald is.
5. What happens to Chapter I's towns and people in the Long Night; which NPCs travel with the hero.
6. The rule for the remade dead (accept, change or drop the Guess above).
7. A timeline of the nine years.
8. The ending, and why the endgame goes on after the sun.
9. A name registry: every proper name, its status (working or final) and its originality check.

---

## 4. Three sizes

| | **Lean** | **Medium (recommended)** | **Ambitious** |
|---|---|---|---|
| Acts per chapter (I / II / III) | 2 / 1 / 1 | **3 / 2 / 1** | 3 / 3 / 3 |
| Regions | Coast, Mirewold / Greyfast / Varrow | Coast, Mirewold, Ashfell / Greyfast, Cold Holds / Varrow | Medium + 3 more (Guess) |
| Chapter bands | I 1–24 (Mirewold 12–24), II 24–40, III 40–52, endgame to 70 | **I 1–32, II 32–52, III 52–62, endgame to 70** | As Medium, smaller bands per act |
| Hand-made bosses | 12 (1 returning) | **18 (2–4 returning)** | 27 (6–9 returning) |
| Pinnacle | Mother Rime | Mother Rime | Mother Rime + upgraded pinnacles |
| Named unique monsters | 12 | 18 | 27 |
| Outdoor zones / generated dungeons | 12 / 4 | **18 / 6** | 27 / 9 |
| Hostile families | 13 | **about 20** | 28 |
| Champion affixes | 17 | **21** | 27 |
| Bases / affixes | 33 / 50 | **33 / 70** | 45 / 100 |
| Uniques / sets | 45 / 6 | **80 / 12** | 120+ / 18 |
| Forgings / Cinders | 14 / 30 | **24 / 30** | 36 / 30 |
| Classes | 1 (all 30 skills) | **2** (+ the Hearthkeeper) | 3 (+ the Rimebreaker) |
| Campaign to the endgame | About 12–16 h | **About 20–28 h** | About 35–45 h |
| **Tier II opens** (from M4f) | **5–7 months** | **8–12 months** | **8–12 months** |
| **Whole game** (from M4f) | 10–15 months | **17–27 months** | 30–45 months |

**Trade-offs.**
- **Lean** keeps the owner's rule with the fewest acts, but each act carries 10–16 levels and Chapter II is one region.
- **Medium** gives every chapter more than one place, uses the four regions the plan named and adds two for the Long
  Night. It is the size the systems were built for (33 bases, 30 Cinders, 3 item tiers).
- **Ambitious** matches a full commercial ARPG. One owner reviewing art, clips and playtests can't keep up with it before
  a first release (Post-M5 §4); its extra acts fit better as post-launch chapters on top of Medium.

**Cut lines inside Medium.** Ship Chapter II with one act (Lean's shape) and add the second in an update, or ship the
Hearthkeeper after launch. Both keep the owner's rule.

---

## 5. The acts (Medium; working names, **Owner writes** the story)

Boss concepts are gameplay sketches. **Each has one rule no other boss uses** and must meet Pillar 4 (phases, 6+ moves,
clear tells; a mid-boss hits harder than trash); the full move lists come in each act's design pass, signed off by the
owner before any clip is made. Every rule works on the pad and with the mouse.

### Chapter I, Dusk

**Act 1: Saltwick Coast (1–12): finish what exists.** Shipped: Saltwick Hold, Drift Road (1–3), Blackpine Wood (4–7),
Frostgate Mill (7), the Thaw Barrows (8–10), the Gnawing Hall (11). New: **Weeping Falls** (11–12), the road out from the
Gnawing Hall to the Mirewold edge (moves the plan's "9–11"), and **the Ice Mine** (12, generated, 2 floors), Act 1's
farming dungeon (§2 names both).
- Bosses: the Sledge-Hound and Skarrow (Shipped); **the Pit-Warden**: a foreman chained to an ore cart that rides rail
  lines you can see coming. *Rule:* you fight between the rails. Reuses the humanoid rig and, if it fits, the
  Sledge-Hound's spring-joint sledge (the Gameplay Engineer checks).
- New family: **Shaft-Hollowed** (a Hollowed variant with picks that throws ice).

**Act 2: the Mirewold (12–22).** Bog, half-sunk longhouses, steam vents, marsh-lights (§2). Town **Tarnstead** on stilts;
the Sunk Fields, the Steaming Fens, the Longhouse Shallows; stronghold **the Reed Hall**; **the Peat Sinks** (generated).
Mechanic: bog water slows; steam vents give back Warmth.
- **The Fen-Lamp Crone** (the Reed Hall): hides among her marsh-lights; the real one casts with a visible tell, and any
  hit on a decoy bursts it. *Rule:* find and hold the real target.
- **Gullet** (the Peat Sinks): a bog-toad that swallows its own bloated spawn and spits them as bombs. *Rule:* pop the
  spawn before it eats them. (No corpse or Thrall eating: that is Skarrow's rule, and eating Thralls would punish one
  build path.)
- **The Drowned Jarl** (act boss): on a sunken longship; the hull breaks and the arena floods ring by ring. *Rule:* the
  arena shrinks in rings you must read.
- Families: **Peat-Drowned** (pull you a step), **Marsh-Wisps** (light casters; a shader, no skeleton), **Bog-Ticks**
  (a swarm that drinks Warmth; the Rimelice rig).

**Act 3: the Ashfell (22–32).** Farms whose fires were stolen (§2). Town **Kilnward**; the Burnt Acres, the Char Orchard,
the Smoke Road; stronghold **the Granary Hold**; **the Coal Warrens** (generated). Mechanic: embers flare when you pass;
burning ground hurts both sides.
- **The Lantern-Yoke** (the Granary Hold): carries stolen town fires in lanterns on a yoke. *Rule:* break a lantern and
  its fire becomes your ground.
- **Scaldmouth** (the Coal Warrens): a kiln that walked. *Rule:* a rotating heat cone with a blind arc you keep to.
- **The Hearth-Eater** (act boss): a giant that swallowed a town's fire. *Rule:* the embers it sheds relight the
  arena's braziers, and only lit ground shelters you from its frost breath. **Chapter I ends here** (§3).
- Families: **Cinder-Starved** (burst on death), **Ash-Crows** (a flock that swoops in lines; the first flyer rig),
  **Plough-Brutes** (armoured chargers).

### Chapter II, the Long Night (new regions; Guess)

**Act 4: the Greyfast (32–42).** The frozen sea off the Skarn's coast. A camp on a locked ship for a town; pack ice, a
fleet frozen mid-battle, a lighthouse isle; a stronghold in a whaling station; **the Hulls** (generated ship interiors).
Mechanic: thin ice cracks under heavy fights (tells, never instant falls).
- **The Ice-Pilot**: steers a frozen ship along a set track through the arena. *Rule:* the ship is a moving wall and a
  ram you dodge and use as cover.
- **The remade Sledge-Hound** (returning): the hound and its whole dead pack, harnessed. *Rule:* break the harness lines
  to split the pack.
- **The Whale-Caller** (act boss): calls a dead whale up through the ice. *Rule:* the whale breaks the ice in sections,
  so the arena changes shape each phase.
- Families: **Drowned crews**, **Storm-Skuas** (the flyer rig), **Ice-Crabs** (a low quadruped rig).

**Act 5: the Cold Holds (42–52).** The first Skarn towns that fell, now the remade dead's halls: windows that look warm,
with no heat inside. A free hold for a town; three outdoor zones; a stronghold; **the Undercroft** (generated,
multi-level). Mechanic: false hearths that drain your Warmth until you douse them.
- **The Black Thane**: behind a shield-wall of Kin-Guard. *Rule:* break the wall to reach him; it reforms each phase.
- **The remade Skarrow** (returning): now with a brood. *Rule:* he feeds the brood, not himself; kill the brood to
  starve him.
- **The Bell-Dead** (act boss): a choir of the dead around a frozen bell. *Rule:* the bell's toll marks safe and unsafe
  rings. **Chapter II ends here.**
- Families: **Kin-Guard** (armoured), **Cold-Hands** (fast, strip a buff), **Frost-Hags** (casters).

### Chapter III, Black Rime

**Act 6: Varrow Glacier (52–62).** Blue ice canyons lit gold from below by the trapped sun (§2). The Last Camp; the
Moraine, the Blue Canyons, the Gold Seam; stronghold **the Varrow Gate**; **the Melt-Ways** (generated ice caves).
- **The Glacier Warden**: *Rule:* rebuilds its armour from pillars you break first.
- **The Sunmoth Queen**: *Rule:* lands only when you stand in the dark.
- **The Rime-Herald** (act boss; the campaign's last fight): *Rule:* carries a whiteout with him; the warm light around
  the hero is the arena, and it shrinks each phase.
- Families: **Rime-Wardens** (shielded constructs), **Sunmoths** (Warmth-drinking flyers), **Varrow Hollowed** (the
  oldest).
- **The Melt-Ways matter twice:** their generator and room set become the Bore's ice caves (E1). Build them once.

### Boss count (Medium)

| Chapter | Act | Hand-made bosses | Of which returning | Named uniques |
|---|---|---|---|---|
| I | 1 Saltwick Coast | 3 (2 Shipped) | — | 3 |
| I | 2 the Mirewold | 3 | — | 3 |
| I | 3 the Ashfell | 3 | — | 3 |
| II | 4 the Greyfast | 3 | 1 (the Sledge-Hound) | 3 |
| II | 5 the Cold Holds | 3 | 1 (Skarrow) | 3 |
| III | 6 Varrow Glacier | 3 | 0–2 (Guess) | 3 |
| Endgame | Mother Rime | 1 | — | — |
| | **Total** | **19**: 2 Shipped, 15 with new rigs and clip sets, 2 returning on reused rigs | | **18** |

Bore depth bosses (E1) reuse these rigs and don't count.

---

## 6. One act, one recipe

**The recipe (Medium; PROPOSED):** 1 town, 1 stronghold, 3 outdoor zones, 1 generated dungeon, 1 boss arena, 3 bosses,
3 named uniques, 2–3 families plus variants, 2 champion affixes, 6 cellars, 3 events, 5–7 main and 3–4 side quests, 4–6
lore finds, the act's loot band (about 13 uniques, 2 sets, a Cinder band, 4 Forgings), its skill gates and sound slots.

| Part | Reuses (Shipped) | New work per act | Size (Estimate) |
|---|---|---|---|
| Outdoor zones | The M4e layout engine (`ZoneLayout` paths, `merge_paths()`, drops, islands, `bake_ground()`), `tools/build_zones.gd`, `zones.json`, edges; `test_layout_paths`, `test_corners`, `test_solids`, `test_edge` | 3 layouts, map SVGs, ground variants (bog water, ash, sea ice, blue ice) | S–M |
| Generated dungeon | The Barrows generator (`barrow_layout.gd`, `generate(seed)`, pure) | A room set per act. **`PREFABS` and `FLOORS` are constants today**: make the room set a parameter once, still a pure function of the seed | S |
| Cellars | M4e's cellars as Barrows prefabs | 6 themed rooms | S |
| Town and NPCs | `vendor.gd`, `healer.gd`, `gambler.gd`, the stash, waypoints, `Player.in_town`, relighting | 3–4 NPCs (**Owner writes** them) | S + models |
| Families | `EnemyDef`, the Crowd (`crowd.gd`), the VAT far tier (`bake_vat.gd`), static corpses | 2–3 models, rigs, 5–6 clips, one behaviour each | **M–L** |
| Bosses | `boss_leash.gd`, the fight and faint test pattern (`test_skarrow_fight`), tells, combat feel | A script per boss, 11–12 clips, a model, an arena | **L (the biggest)** |
| Events | `zone_events.gd` (two events hand-coded) | Templates once (defend, rescue, break, hunt), then events are data | S |
| Loot | `loot.gd` (pure), treasure classes, `items.json`, the statistics test | The band's items; about 5 effect hooks | M |
| Quests | `QuestBook`, `data/quests/` (M4f) | `data/quests/act_N.json` | S |
| Art kit | `tools/art/`, Meshy (`build_ai_props.py`), K1/K2 | 20–40 props, a landmark, materials | M–L (art track) |
| Skills, sound | `data/skills/leechwright.json`; the slot system (`SOUNDS.md`) | The act's gates; family, boss and ambience slots | S–M |

**An act is XL** (Post-M5's sizes): 3 bosses and 2–3 families. Code is not the limit: M0 to M4b took about two days of
agent work (Post-M5 §0), and M4e's results are dated 2026-12-01, three days after M0's approval on 2026-11-28.

---

## 7. Enemies, elites and loot depth

### 7.1 Families and rigs

| Rig type | Shipped on | New on it (Medium; Guess) | Risk |
|---|---|---|---|
| Humanoid (UAL, Mixamo) | Hollowed, Rime-Callers, Barrow-Kin, Thralls | Shaft-Hollowed, Peat-Drowned, Cinder-Starved, Drowned crews, Kin-Guard, Cold-Hands, Frost-Hags, Varrow Hollowed; most bosses | Low |
| Quadruped (the hound) | Frostjaw Hounds, the Sledge-Hound | Plough-Brutes; the remade hound pack | Low |
| Swarm | Rimelice | Bog-Ticks | Low |
| Giant (humanoid at 2.5×) | Skarrow | The Hearth-Eater; the remade Skarrow | Low–medium |
| No skeleton | — | Marsh-Wisps | Low |
| **Small flyer** | — | Ash-Crows, Storm-Skuas, Sunmoths, the Sunmoth Queen | **Medium**: hover height over the navmesh, tells, the lock |
| **Low quadruped** | — | Gullet, Ice-Crabs | Medium |
| **Construct** | — | Scaldmouth, Rime-Wardens, the Glacier Warden | Medium: rigid parts on joints, code-animated like the Sledge-Hound's chain |

**Medium: 5 Shipped + 15 new = about 20 hostile families**, 3 new rig types, each used in two acts or more. Each family
keeps one clear pressure (§7). Chapters II–III packs also mix in **remade** Chapter I families (a tint, an extra affix,
one new move).

**VAT storage.** AGENTS.md says to revisit it past about three baked enemy types. C0 bakes the fourth, so decide before
C0 (D11).

### 7.2 Elites

- **Champion affixes:** 9 Shipped; 2 themed per act (Guess: Bog-Bound, Steam-Veiled, Ember-Blooded, Draught-Thief,
  Ice-Cracker, Buff-Stripper, Sun-Touched, Ice-Mended…). Medium: 21.
- **Named unique monsters:** fixed name, affixes, spot and a signature drop. 3 per act; none Shipped yet.
- **Whiteout elites** (Shipped, M4d) use each act's families as the rotation reaches its zones.

### 7.3 Loot depth (the bigger gap)

| | Shipped | Lean | **Medium** | Ambitious |
|---|---|---|---|---|
| Bases | 13 | 33 | **33** (Homespun Ch. I, Raider Ch. II, Rimeforged Ch. III, §1) | 45 |
| Affixes | 20 | 50 | **70** | 100 |
| Uniques | 1 | 45 | **80** | 120+ |
| Sets | 0 | 6 | **12** | 18 |
| Forgings | 1 | 14 | **24** | 36 |
| Cinders | 11 | 30 | **30** (to Dawn, §6) | 30 |
| Hearth-Pot recipes | 3 | 8 | **12** (incl. Pierce, Recast, Smithed) | 20 |

**PROPOSED rules.**
1. **Signature drops.** Each boss and named unique drops 2–3 items at a raised weight (the treasure-class step, still a
   pure function of the seed). Boss choice becomes a farming choice.
2. **Each chapter starts an item tier** (the base-level shift in §1).
3. **Effects cost code; stats don't.** About 60% of uniques are data only; about 5 effect hooks per act.
4. **Frozen drops** stay as AGENTS.md says (4% / 8% / 10%).
5. **First slice (C1):** the 7 missing first-playable uniques and 2 sets.

---

## 8. Side content, towns and NPCs

**Per act (Medium):** 6 cellars, 3 events, 1 generated dungeon, 3–4 side quests, 4–6 lore finds, 1–2 caches per zone.

**Event templates (PROPOSED):** **defend** (Keep the Cairn Lit), **rescue** (Free the Frozen), **break** (destroy N
things while waves come), **hunt** (a roaming named elite). No escorts (Quests §2).

**Towns.** One town and one stronghold per act; the roles repeat (smith, healer, gambler, stash, waypoint) with new
people (**Owner writes**). **Pierce and Recast stay Hearth-Pot recipes** (§6, §13 #11): a town's NPC teaches one as a
quest reward (Quests §4 already has Pierce from Old Hessa), so no system hides behind a later act. **Smithed items**
(§6, "after M5") arrive with Act 4's town. The Bore stays at Saltwick (the Shipped plot).

**NPC models:** one shared townsfolk body with swappable heads, coats and props, plus Meshy for a few; masked or hooded
faces (AD's no-face rule).

---

## 9. Revised milestone order (PROPOSED)

Two tracks. **Content** builds each act in grey box with real bosses, families and loot. **Art and sound** follow one act
behind. *Reason:* grey box shows in weeks whether an act is fun; final art on a dull act is the costliest thing to throw
away.

**Departures from earlier owner decisions, named for the owner:**
- **The M6 decision (Post-M5 §0, 2026-12-01):** "after M5, go straight to the remaining Region 1 art and sound
  polish." With M5 at the end, Region 1's polish (A1) comes **after C1** instead, on a complete Act 1 (D3).
- **Post-M5 "each region built to the vertical slice's bar":** replaced by grey box first (D7).

### Content track

Gate sets are STUDIO.md's ("A content milestone": Design, World, Numbers, Narrative, Art, Performance, QA, Milestone).

| # | Milestone | Lead role | Size | Contents | Gate set and key tests |
|---|---|---|---|---|---|
| 1 | **M4f: quests and the journal** | Game Director, then Gameplay Engineer | M | As approved (Quests §9), after the M4e playtest fixes | Systems set; `QuestBook` unit tests, `test_saves_v7` |
| 2 | **C0: creature and boss pipeline spike** | Technical Artist (Engine for the VAT and bench) | S–M | One new family end to end (ChatGPT image → Meshy → Blender → rig → UAL/Mixamo clips → `EnemyDef` → VAT) and a flyer test (hover, tells, lock). Records hours and Meshy credits per family; anything beyond the owner's plan is spending and needs him. Pulls the Meshy creature forward from M7 (D10) | Art set; the family in the Crowd bench (`--quick`), a fight test, the art build |
| 3 | **S0: the story bible outline** | Narrative Lead drafts; **the owner writes** | — | One page per chapter and the §3 questions, into CANON.md (§11) | Narrative gate; the owner's sign-off |
| 4 | **C1: Act 1 complete** | World & Level Designer | **L** | Weeping Falls, the Ice Mine (room sets as a parameter), the Pit-Warden, 3 named uniques, Shaft-Hollowed, the 7 missing uniques and 2 sets, 3 Forgings, 10 affixes, event templates, **the Whiteout rotation over Chapter I's zones**, Act 1 side quests as data | Content set; the Barrows test on the new room set, `test_solids`, `test_corners`, a Pit-Warden fight and faint test, the statistics test, the road bot |
| 5 | **C2: the Mirewold** | World & Level Designer | XL | Act 2; Leechwright gates 12 and 18 | Content set; three boss fight and faint tests, the M4a-style bench on Act 2 |
| 6 | **M9: the Hearthkeeper** (Post-M5) | Game Director (her 30-skill design), then Gameplay Engineer | L | Her skills to gate 18; class select; a save migration | Systems set; her bench bands, a save fixture |
| 7 | **C3: the Ashfell** | World & Level Designer | XL | Act 3; gate 24. **Chapter I complete: Tier II opens** | Content set |
| 8 | **C4: the Greyfast** | World & Level Designer | XL | Act 4; Raider bases; Smithed; the first returning boss | Content set |
| 9 | **C5: the Cold Holds** | World & Level Designer | XL | Act 5; gate 30; the second returning boss. **Chapter II complete** | Content set |
| 10 | **C6: Varrow Glacier** | World & Level Designer | XL | Act 6; Rimeforged bases; the Melt-Ways cave generator | Content set |
| 11 | **E1: the endgame** (the old M5) | Systems & Balance Designer | L | Up to level 70: Ice Cores and the Bore on the Melt-Ways generator, the Whiteout lifting any zone (D5), the Rekindling Mark, the endgame bench | Systems set plus Performance; the generator test, Core economy statistics |
| 12 | **E2: the pinnacle** (part of the old M13) | Game Director | L | Sun-shards from depth bosses, Mother Rime, the Bore to depth 12 | Content set; her fight and faint tests |

Also on the content track: **K1 → K2**, the Rimeblood kit (M4e), which waits on the owner's K1 art review.

### Art and sound track (owner-bound, one act behind)

**A1** after C1 (Post-M5's M7 and M8 on a complete Act 1: the vertical slice), then **A2–A6**, each after its act. Lead:
Art Director, with the Technical Artist; gate set: STUDIO.md's art milestone.

After E2: Post-M5's M14 (the Rimebreaker; default after launch), M15 (performance), M16 (UI and accessibility), M17
(release prep), as they are.

### The stage ladder, restated (replaces Post-M5 §2's gates)

| Stage | After | Now means |
|---|---|---|
| Vertical slice | A1 | Act 1 complete at final art and sound |
| Alpha | C3 and M9 | Chapter I playable start to finish with both classes; Tier II about to open |
| Beta | E2 and A6 | All three chapters and the endgame, at final art and sound |
| Release | M17 | As Post-M5 |

### Calendar (Estimate, counted from M4f's sign-off)

Assumptions: the owner has about 6–10 hours a week (Post-M5 §4); C0 shows a creature costs about a week of agent time
plus a review; no paid animator. If C0 finds otherwise, C0 re-estimates this table.

| Point | Lean | Medium | Ambitious |
|---|---|---|---|
| C0 done | ~2–3 weeks | ~2–3 weeks | ~2–3 weeks |
| Act 1 complete (C1) | ~2–3 months | ~2–3 months | ~2–3 months |
| Tier II opens | ~5–7 months | ~8–12 months | ~8–12 months |
| Whole game (E2, art one act behind) | ~10–15 months | ~17–27 months | ~30–45 months |

---

## 10. Scope, honestly

- **Fast (agents):** zones, generators, loot data, quests as data, tests, bots, saves.
- **Slow:** 15 new bosses with their own rigs and clips (11–12 each, reviewed by eye, §7), about 15 new families on 3 new
  rig types, 6 kits, 80 uniques' icons and effects, and every word of story.
- **The owner is the bottleneck.** About 15–25 hours per act (boss and creature reviews, the kit review, the act's
  lines, a 2–3 hour pad playtest): 6 acts × 15–25 h = 90–150 h, plus S0 (about 10–20 h) and the Hearthkeeper's design
  (about 10 h): **about 110–180 hours**. At 6–10 hours a week that is **about 11–30 weeks, roughly 3–7 months** of the
  owner's time spread across the whole Medium build, before art spend.
- **"New tier, new content" roughly doubles the world** compared with four regions replayed three times. It is the
  right call for the game the owner wants, and the reason Medium stops at six acts.
- **Keeping it sane:** grey box first; returning foes on reused rigs; variants before new families; each new rig used in
  two acts; the Bore on Act 6's caves; the Rimebreaker after launch; Chapter II at one act as the cut line.

---

## 11. The studio docs (after STUDIO.md)

PR #16 put `docs/studio/STUDIO.md` on `main`: ten roles, the coordinator, approval rules and review gates per
discipline. Owner decisions are recorded in `OWNER_BRIEF.md` by the Producer. So no README, gates or decision-log file is
needed. **Still missing (PROPOSED, not created; D14):**

| Doc | Owner role | What's in it | Needed by |
|---|---|---|---|
| `docs/studio/CANON.md` (story bible) | Narrative Lead keeps it; **the owner writes** the canon | The world, the timeline, Mother Rime, the chapters, the remade-dead rule, factions, characters and NPCs, places, the name registry with each name's status and originality check, and an "open" list. Agents never write canon there; guesses stay in plan docs | S0 |
| `docs/studio/PIPELINE.md` (content pipeline) | Producer | One checklist per content type (zone, family, boss, unique or set, event, NPC, quest): concept → grey box → tests → art → sound → review → shipped, with each step's lead role, tools, tests and the owner's sign-off moments (concept, every clip by eye, art, lore words) | C0 |

**Pillars:** they stay in `GAME_PLAN.md` §1, and the Game Director's "planned doc" points there, unless the owner wants
them on their own page. The two new docs join their roles' "read first" lists when they land.

---

## 12. Owner decisions, in the order they block work

**Settled:** D1, tiers become chapters (owner, 2026-12-02).

| # | Question | Recommendation | Needed by |
|---|---|---|---|
| **D2** | Size: Lean, Medium or Ambitious? | **Medium**, with Chapter II at one act as the cut line | Now |
| **D3** | Move the endgame (M5) to the end as E1, drop the temporary Tier II, and do Region 1's art after C1 instead of right after M5? | **Yes** to all three | Now |
| **D6** | Milestone names C0–C6, S0, A1–A6, E1–E2? | **Yes**, so Post-M5's numbers still point at the same work | Now |
| **D10** | Pull the Meshy creature forward into C0 now? Any Meshy credits beyond your plan come back to you | **Yes** | Now |
| **D11** | VAT bakes past three enemy types: bake-on-import, Git LFS, or no far tier for new families? | **Bake-on-import** if it works on 4.7.2, else LFS | Before C0 |
| **D14** | Create CANON.md and PIPELINE.md (§11)? | **Yes**: PIPELINE before C0, CANON's skeleton before S0 | Before C0 |
| **D4** | The campaign ends at about 62 and the endgame carries the hero to 70, keeping §4.1's XP formula (the Systems Designer tunes monster XP on the bench)? | **Yes** | Before C1 |
| **D8** | 3 bosses and 3 named uniques per act, each boss with its own rule and 6+ moves, and two remade returning bosses in Chapter II? | **Yes**, each act's move lists signed off before clips | Before C1 |
| **D12** | Signature drops per boss and named unique? | **Yes** | Before C1 |
| **D13** | Weeping Falls at 11–12 as Act 1's road out; Pierce and Recast stay Pot recipes taught by town NPCs; the four event templates? | **Yes** | Before C1 |
| **D16** | The story shape (§3) and the remade-dead rule as S0's starting point? | **Yes, as a working shape**; you rewrite it in S0 | S0 |
| **D7** | Grey-box acts first, art one act behind? | **Yes** | Before C2 |
| **D9** | The Hearthkeeper after Act 2, so both classes reach Tier II? | **Yes** | Before C2 ends |
| **D17** | Names: rename "the Wisp-Mother" (an Elder Scrolls creature) and drop the tithe words (from the unchosen pitch)? Keep "the Ashfell" (one letter from For Honor's Ashfeld; also a real fell in Cumbria)? | **Yes and yes** (done here as working names); **check Ashfell before anything ships** | Before C3 |
| **D15** | Shift Raider bases to about 32–40 and Rimeforged to 52–60, and move the resistance penalty to the chapter start? | **Yes**; the Systems Designer checks the bench | Before C3 |
| **D18** | The Rimebreaker after launch (Post-M5 D9)? | **Yes** for Medium | Alpha (after C3) |
| **D5** | The Whiteout: the current chapter's zones until E1; from E1, any zone lifted to your level as optional farming? | **Yes** | Before E1 |
| **D19** | Sun-shards from the Bore's depth bosses, not from refights of old act bosses? | **Yes** | Before E1 |

---

## 13. Risks

| Risk | Guard |
|---|---|
| A Meshy creature or new rig costs far more than a week | C0 measures it before any act starts |
| The story isn't ready when an act starts | S0 before C2; one page per chapter is enough to start; placeholder lines ship marked |
| Bosses feel alike (15 new) | Each has a written rule; the owner signs off move lists before clips |
| Flyers break the navmesh, the lock or the tells | C0's flyer test; a fixed hover height |
| Crowd CPU headroom shrinks with 15 new families (Post-M5 risk 13) | The bench at every act; the VAT far tier |
| XP and bands drift as chapters land | D4 fixes the target; the bench's level checks per act |
| Grey-box acts look unfinished for months | A1 lands early as the slice to show |
| Too many uniques to balance by hand | The statistics test per band; effect hooks budgeted per act |
| Names clash with other games | The name registry in CANON.md; a search per name before it ships (the Narrative Lead) |
| Saves: chapters change what a tier means | Save fields for chapter progress, a migration and a fixture (agents never touch the owner's save) |

---

## 14. Review gate (2026-12-02, at `9686edd`)

Three role reviews, each by an agent that did not write the doc (`review-gate` skill). QA: `check_docs.py` passes; no
tests, because nothing but this doc changed.

| Role | Verdict | Folded in |
|---|---|---|
| **Game Director** | Pass after fixes | XP vs. play time (§1, D4); item-tier base levels (§1, D15); the Whiteout's scope under chapters (§1, D5); Sun-shards without refights (§1, D19); every boss given its own rule, Gullet no longer eats corpses or Thralls, the Crone no longer needs R3 (§5); counts made consistent; named uniques corrected to 0 Shipped (§2); Pierce and Recast kept as recipes (§8); §11 rewritten |
| **Producer** | Pass after fixes | Header and inputs updated; lead role, gate set and tests per milestone (§9); C1 sized L; the calendar counts from M4f; the M6 departure named (§9, D3); the stage ladder restated (§9); §11 rewritten against STUDIO.md; decisions reordered; the owner-time arithmetic shown (§10); D1 recorded in OWNER_BRIEF |
| **Narrative Lead** | Pass after fixes | Renamed: the Wisp-Mother → the Fen-Lamp Crone, the Tithe-Reeve → the Lantern-Yoke, the Tithe Barn → the Granary Hold, Tithe-Taker → Draught-Thief, the Hollow Holds → the Cold Holds, the Hollow Thane → the Black Thane, the Heatless Choir → the Bell-Dead, Gull-Harpies → Storm-Skuas, Heat-Thieves → Cold-Hands; the spine's holes (what goes out, where Chapter II goes, the Herald, the Rimeblood, Mother Rime's voice) and the remade-dead rule (§3); the story-bible list (§3, §11); the Ashfell check (D17) |

**Not changed, on purpose:** "Rime-Herald" (the Game Director flagged it as close to another game's skill names; the
Narrative Lead's search found no clash; it stays a working name for S0). "The Drowned Jarl" (clean, though it leans
Nordic; the owner's call). The Q1–Q9 quest decisions belong in OWNER_BRIEF with PR #13.

---

*Draft. Every count, size and date is PROPOSED or an Estimate; every name not in GAME_PLAN.md is a working name; every
number from the plan is still a test value (§0).*
