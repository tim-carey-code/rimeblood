# C1 layouts: the Falls Road and the Ice Mine

**SHAPES APPROVED (Tim, 2026-12-03: "C1-1 to C1-6 approved").** Proposed 2026-12-02. World & Level Designer, with the Game Director. Planning
only: nothing here is built, and no zone, data or save changes come with this doc. Building waits on Tim's word on the
shapes (PIPELINE §2, "A new zone or region's shape"). Since then both zones have been built and merged; this stays as
the proposal as approved. The milestone around it is [briefs/C1_BRIEF.md](briefs/C1_BRIEF.md).

**Sources.** The story bible (**SB**, [STORY_BIBLE.md](../story/STORY_BIBLE.md) §6 and §8, Act 1), the quest plan
([QUESTS_PLAN.md](QUESTS_PLAN.md) §4.1, quest 8), the content roadmap ([CONTENT_ROADMAP.md](CONTENT_ROADMAP.md) §4, §5,
§7), [GAME_PLAN.md](../GAME_PLAN.md) §2 and §7, the M4e plan's level-design rules
([M4E_REGION1_PLAN.md](roadmap/M4E_REGION1_PLAN.md) §2, cited as **rule n**), [PIPELINE.md](../studio/PIPELINE.md) §5,
and the shipped layouts (`frostgate_mill_layout.gd`, `barrow_layout.gd`, `data/world/zones.json`).

**Labels.** **Bible**: the story bible says so. **Shipped**: on `main`. **PROPOSED**: my call, with a reason.
**Estimate**: a guess at size or time. **Working name**: a placeholder; the Narrative Lead drafts, Tim writes the final
words, and each new name gets a web check before it ships (SB §13).

| Map | What it shows |
|---|---|
| [c1-maps/act1_route.png](c1-maps/act1_route.png) | How the new places join Act 1 |
| [c1-maps/falls_road.png](c1-maps/falls_road.png) | The Falls Road, part by part (north up, the M4e maps' style and legend) |
| [c1-maps/ice_mine.png](c1-maps/ice_mine.png) | The Ice Mine's room set and two illustrative floors |

The maps are drawn by hand (`tools/world/draw_c1_maps.py`, SVGs beside the PNGs). When the zones are built,
`tools/world/layout_map.gd` draws them as built and replaces these.

---

## 1. In short

- **The Falls Road** (outdoor, monster levels 11–12): the drag marks run on from Frostgate Mill's yard, along the
  Rimewater gorge, past the ice-cutters' yard and the Ice Mine's door, and down beside **Weeping Falls** to the
  **Mirewold edge**, where quest 8 ends and Act 1's card plays. About 520 m of main road, one loop, five spurs; 200
  trash, 4 champion packs, 1 named unique, 1 cellar and one event, **the Lowering**. A waypoint at the Cutters' Yard.
- **The Ice Mine** (generated dungeon, 2 floors, level 12): an **optional farming dungeon** (GAME_PLAN §2) off the Cutters'
  Yard, on the Thaw Barrows' generator with its own room set (cuttings, halls, block stores, shafts and, at floor 2's
  end, the Red Seam). 80 trash and a named unique per floor. A waypoint on floor 2.
- **How it joins** (Bible: "the drag marks from Frostgate run down the Falls Road into the bog"): one new gate in the
  mill's yard, which opens with quest 8, after Skarrow's Table. Nothing else in Act 1 moves.
- **Pacing (Estimate):** the Falls Road about 5–5.5 min on the main road, 7.5–8 min cleared; the Ice Mine about 6–7
  min. A hero leaves Act 1 at about level 12, or about 13 with the Ice Mine (§4).
- **Six calls for Tim** are in the brief (C1-1 to C1-6). The two that are about these drawings: the shapes (C1-1,
  C1-2), and whether the Descent gets real height (C1-4).

---

## 2. Where they sit (the story and the map)

**Bible.** Act 1's turn is "the drag marks all lead the same way: north, toward Varrow"; its hook onward is "the Falls
Road to the Mirewold", and Act 2's hook is "the drag marks from Frostgate run down the Falls Road into the bog". The
region list keeps "Weeping Falls and the Ice Mine later". GAME_PLAN §2 calls Weeping Falls "a climbing layout" and the
Ice Mine "an optional farming dungeon".

**So (PROPOSED):**
- **Weeping Falls is the Falls Road's landmark, not a zone of its own.** The road is named for it; quest 8's first step
  ("follow the drag marks to Weeping Falls") and second ("reach the Mirewold edge") both happen on it. One zone, not
  two, keeps C1 the size the roadmap gave it, and puts the escarpment where Chapter I drops from the coast's high
  ground into the bog.
- **The Ice Mine is entered from the Falls Road**, at the Cutters' Yard beside the waypoint, so a farming run is a
  waypoint and 30 m of walking. Its story tie (DRAFT, Tim's words): the ice-cutters' workings, where Saltwick cut ice
  (Old Hessa's trade, SB §7.5) until the cutters struck a red seam and the Callers sealed them in. Rimeblood keeps whole
  what it closes over (SB §3), which is why a mine of old ice is worth farming.

**The world's frame (Shipped):** the camera looks along world −x −z, so −z is up and to the right on screen and vistas
only work below the road on the −x (up-left) side (rule 2). The coast road runs −z from Saltwick (z ≈ −40) to the
mill's yard (z ≈ −1095). The Falls Road continues −z from the yard, z ≈ −1100 to −1606, x ≈ −140 to −50, so its gorge
and falls lie on the left, below the road.

**Levels (PROPOSED):** the roadmap's 11–12 for the Falls Road (packs rise along the road, as every zone does) and 12 for
the Ice Mine. GAME_PLAN §2's older row (Weeping Falls 9–11, Ice Mine 11–12) predates the Gnawing Hall at 11; the
roadmap's numbers follow Skarrow and hand Act 2 (12–22) a hero at 12.

---

## 3. The Falls Road ([map](c1-maps/falls_road.png))

**One-paragraph brief.** The road out of Act 1. The hound's drag marks leave Frostgate Mill's yard by a new gate and
run north along the lip of the Rimewater gorge, the coast's high ground giving way to ice-glazed rock. Halfway is the
ice-cutters' yard, a waypoint among sledges of cut ice, with the Ice Mine's adit in the rock face beside it. Past the
Narrows the road reaches the escarpment, where the Leeched lower their sledges of the dead down the frozen cascades of
**Weeping Falls** on a windlass, and switchbacks down beside the falls to peat, steam and the Mirewold's fog. Levels
11–12; the Leeched, Frostjaw Hounds and Rime-Callers (the coast's families, Shipped; C1 adds no family); 200 trash, 4
champion packs, 1 named unique; 1 cellar; one event; one lore find; the waypoint; the landmark. Ground: the M4e snow,
rock and ice splats, with peat at the foot (a ground variant, art track, or the rock splat until then). Quest 8 runs
its length.

### 3.1 Part by part (bottom to top on the map)

| Part (z, m) | What (PROPOSED) | Trash (of 200) |
|---|---|---|
| **Mill Head gate** (−1096) | The new edge from the mill's yard: a gate in a timber palisade behind the great fire, west of the Barrow Door, about 45 m from the yard's middle (outside the hound's 30 m yard and its keep-clear rings). Shut until quest 8 opens (§5) | — |
| **Gate road** (−1100 to −1210) | 14–16 m between pines on the right and the gorge's rock lip on the left. The drag marks start here: twin sledge furrows down the trodden road. A champion pack at the first bend | Main |
| **Drovers' Post spur** (right, ~30 m) | A drovers' weigh-post where the dead were tallied before the falls (**lore find**, Tim's line); a cache | ~5 |
| **Rimewater Fork** (−1212) | A warm lantern. **Gorge Rim** (main, left): along the lip with the frozen river 20–30 m below (the first vista). **Cutters' Track** (loop, right, ~130 m): ice-cutters' sheds and stacked blocks, a champion pack, a cache. A rock bluff and block stacks between them make the loop (an island, rule 9). They rejoin at the yard | Track ~30 |
| **Cutters' Yard** (−1325 to −1355) | A ~28 m clearing: **the waypoint**, a lantern, the cutters' ice sledges, a lore post. **The Ice Mine's door** 30 m to the right, an adit in the rock face with a cold lantern (the dead end pays: the dungeon) | Main |
| **The Narrows** (−1360 to −1425) | 13 m between ice-glazed rock walls: a choke with a champion pack. Rule 6's 12 m of fight room holds; the walls are rock ribs with a visible lip (rule 3) | Main |
| **Haul Camp spur** (right, ~48 m) | Sledges of the dead waiting to be lowered, roped in a ring. **The named unique** (Old Windlass, working name) and minions. A detour that shows the act's question (where are the dead going?) | ~15 + the unique |
| **Windlass Head** (left, ~35 m) | A ledge on the falls' lip: the windlass and its rope anchors, the drag marks running to the edge. **The Lowering** (event, §3.3). **The vista:** Weeping Falls below on the up-left, and the bog's fog beyond | Event waves |
| **The Descent** (−1450 to −1585) | Two switchbacks round rock ribs beside the falls (rule 5's 40° turns; bends wider than 8 m). Height: C1-4. Packs on both bends | Main |
| **Undercliff spur** (left at the foot, ~35 m) | Behind the lowest ice curtain: **the cellar's door** (the Undercliff), a champion pack before it | ~10 |
| **Falls Foot and the Mirewold edge** (−1585 to −1606) | Peat under thin snow, steam, the first black water. The drag marks run on into the fog. **The edge** (kind `gate`, closed until C2): quest 8's last step and the act card | Main ~140 in all |

- **Size (Estimate):** main road about 520 m (GAME_PLAN §2's 400–500 m, plus the Descent's switchbacks); side ground
  about 250 m. Walkable area about Blackpine's.
- **Rule checks.** One loop, five spurs, one fork (rule 9's "at most 2 loops, 3–4 spurs and 1 fork": **one spur over**;
  the mine's 30 m adit is a door more than a path, and cutting the Drovers' Post folds its lore into the yard if Tim
  wants it tighter). Dead ends 30–48 m deep (rule 8's 60 m). Every dead end pays. Main road about 70% of the trash;
  side paths carry the unique, two of the four champions, the cellar, the event and the lore (rule 7).
- **Lighting (rule 11, 13):** warm lanterns at the fork, the yard and the windlass junction; the windlass's brazier
  (warm) while the event runs; the mine adit's cold lantern; everything else cold. No red: the falls are pale
  white-blue ice, never cyan.
- **The Whiteout (rule 13):** the Falls Road is in Chapter I's storm rotation (brief §4.6). The trodden main road, the
  junction lanterns and the drag marks carry a hero through it; no guide ropes here (they are Blackpine's).
- **Edges:** the Mill Head gate shares one line with Frostgate Mill's new edge (`test_edge`); the Mirewold edge is a
  closed hook like the M4a edges were (`zones.json`'s "closed").

### 3.2 Encounter beats (what a first walk feels like, Estimate at §7's 30 kills a minute)

| Minute | Beat |
|---|---|
| 0:00 | Through the gate: the drag marks under your feet, the gorge opening on the left. First pack and the gate road's champions |
| 1:30 | The fork: the rim's view, or the cutters' sheds and a champion pack among the block stacks |
| 2:30 | The Cutters' Yard: the waypoint lights; the mine's adit glows cold on the right (optional; most first walks pass it) |
| 3:30 | The Narrows' champions in a 13 m choke |
| 4:00 | The windlass junction: right to the Haul Camp's unique, left to the Lowering on the falls' lip, with the falls below |
| 5:00 | The Descent's switchbacks: packs on each bend, the falls beside you |
| 6:00 | The foot: the Undercliff cellar on the left, then the bog's edge. Quest 8 completes; the act card |

A main-road-only walk skips the track, the camp, the event and the cellar: about 5–5.5 minutes. A full clear with the
event and the cellar: about 7.5–8 minutes.

### 3.3 The Lowering (event, PROPOSED; the "break" template)

**What.** At the falls' lip the Leeched have a windlass lowering a sledge of the dead down the cascade on three rope
anchors. Start it (A at the windlass). Break the three anchors (each has life; any damage counts) within 60 s while the
Leeched climb up the ropes in waves to defend them; a hauler that reaches a broken anchor re-stakes it after a 1.5 s
tell. All three down: the sledge drops into the falls' ice, and the ice closes over it. **Story (PROPOSAL, Tim's
call):** out of the Red Sun's reach, as the Widow would want, which Act 4 can name or not. **Reward:** the cellar
treasure class, 2 picks (as the shipped events); XP from the events line (N6).

**Why "break".** Act 1 then has one of each of the first three templates: defend (Keep the Cairn Lit), rescue (Free the
Frozen) and break (the Lowering), the roadmap's three events per act. It also points at Act 2's Long Drover (cut the
ropes) without spending his rule: here the ropes hold the dead, not the living.

### 3.4 The named unique: Old Windlass (working name)

A big Leeched who worked the windlass, with 4–6 Leeched minions (GAME_PLAN §7: ×6 life, ×2.0 damage, 2 affixes in
Chapter I). Affixes: **Kin-Called** (3 Leeched every 10 s: the haul crew) and **Iceskin** (PROPOSED; Kin-Called is one of
the two affixes C1 builds, brief §4.5). Fixed spot: the Haul Camp. Signature drop: brief §4.4.

### 3.5 The cellar: the Undercliff

A cave behind the lowest ice curtain at the falls' foot (cellar kind, M4e's four-shape set gets a fifth: a cave with an
ice-curtain mouth). One pack (Frostjaw Hounds and the Leeched) and one chest, 30–60 s (Plan §8), level 12. Id
`cellar_falls_1` (PROPOSED).

---

## 4. The Ice Mine ([map](c1-maps/ice_mine.png))

**One-paragraph brief.** The ice-cutters' workings under the escarpment, entered by an adit off the Falls Road's
Cutters' Yard. Two generated floors of cut galleries, cutting halls with roof-ice pillars, block stores and hoist
shafts, joined by sledge-run passages. Cold, pale and quiet: the cutters' lanterns, the ice white-blue, the one red
thing the seam at the bottom of floor 2. Level 12 on both floors; the Leeched in cutters' dress (a tint), Rimelice in
the cold seams and Rime-Callers (the Shipped families: no new family in C1). 80 trash and 1 named unique a floor; a
chest at the Red Seam. **Optional** (GAME_PLAN §2: "an optional farming dungeon"): no main quest goes through it; a side
quest can (brief §4.3).

### 4.1 The room set (the generator's parameter)

The Barrows generator (`barrow_layout.gd`, `generate(seed)`, pure) lays a random tree of rooms on a 5 × 4 grid of 32 m
cells, each room a prefab, joined by straight 5 m passages. C1 makes its room set a parameter (the Engine item in the
brief), still pure, the Barrows byte-identical. The Ice Mine's set (PROPOSED):

| Prefab | Size, shape | Inside | Use |
|---|---|---|---|
| **cutting** | 26 × 12 m, rect | 4 block stacks 2.5 m off the long walls | A long gallery; packs string out along it |
| **hall** | 24 × 20 m, rect | 4 pillars of roof-ice left standing | The fight rooms; the floor's unique stands in one |
| **store** | 14 × 14 m, rect | Empty: blocks stacked at the walls (dressing) | Each floor's first room (the stair) |
| **shaft** | 20 × 20 m, octagon | 4 timber props round a hoist's foot | Junctions |
| **seam** | 26 × 24 m, cross | 2 pillars; the red seam in the far wall | Floor 2's last room only (the generator's "end prefab", new) |

Pillars stay off the passage axes, 2.5 m from walls and each other (the collider rule); every big room keeps 12 m of
fight room (rule 6). Passages carry sledge-runner ruts down the middle (dressing).

### 4.2 The floors

| Floor | Level | Rooms | Stairs | Waypoint | Unique | Seed |
|---|---|---|---|---|---|---|
| `ice_mine_1` | 12 | 10 | Up to the Falls Road (the adit); down to floor 2 | No: the yard's waypoint is 30 m from the door | **Splitmaul** (working name), a Leeched cutter with a maul, in a hall halfway down the tree | Fixed (PROPOSED 9101) |
| `ice_mine_2` | 12 | 12 | Up to floor 1 | **Yes**, at the stair, so farming runs start here | **Mother Seamfast** (working name), a Rime-Caller hearth-witch ("Mother" is their title, SB §5) at the Red Seam, with a chest | Fixed (PROPOSED 9202) |

- **Fixed floors** (PROPOSED, decision C1-5): like the Barrows, each floor is built once from its seed and committed
  (navmesh baked by `tools/build_zones.gd`). Rerolling a floor on every visit needs a navmesh bake at run time; that is
  the endgame's Bore caves' problem (E1), solved once there.
- **Density:** 80 trash a floor (the Barrows' number), 1 named unique a floor, no champion packs (the Barrows have
  none); Rimelice packs of 15–25 count as swarms.
- **Uniques' affixes (PROPOSED):** Splitmaul **Swift** and **Shattering**; Mother Seamfast **Iceskin** and **Rime-Trail**
  (the second affix C1 builds).
- **Tests:** `test_ice_mine` in `test_barrows`' pattern (40+ seeds: one polygon, every room, pack and stair reachable,
  the end prefab is the deepest room, a seed rebuilds byte-identical), and `test_barrows` unchanged.

### 4.3 Why farm it

Diablo II's optional dungeons pay in two ways and the Ice Mine copies neither number, only the shape: a short walk from
a waypoint to a known named unique with a signature drop (Mother Seamfast's, brief §4.4), and a level-12 floor of dense
trash that rolls item level 12 (the top of Act 1's band). The rates are Tim's. Frozen drops stay at the AGENTS.md rates
(4% per equipment roll, 10% from bosses): the mine gets no bonus, and its name does not imply one.

---

## 5. How they connect, and what changes in shipped places

| Change | Where | Tests |
|---|---|---|
| A new edge, `mill_head`, kind `gate`, from Frostgate Mill to the Falls Road, **shut until quest 8 is active** (an "opens" field on the edge, PROPOSED; a locked message like the Barrow Door's, Tim's words) | `frostgate_mill_layout.gd` edges and keep-clear, `zones.json` | `test_edge`, `test_world`, the boss tests (the yard and its leash unchanged), `test_saves_v6` (the mill's layout changes, so explored cells move by world position) |
| A closed edge, `mirewold_edge`, from the Falls Road to Act 2 | `zones.json` | `test_edge` (a closed hook) |
| The Ice Mine's door on the Falls Road, its stairs, floor 2's waypoint | the new layouts, `zones.json` | `test_world` (every place, edge and stair reachable) |
| The road bot's route: on through the gate to the Mirewold edge (the "main" and "full" styles), and the mine on "full" | the road bot | The road bot |
| Waypoints: two new (the Cutters' Yard, Ice Mine floor 2) | the waypoint menu's list | `test_world` |

**Saves.** New zones only add rows; a save from before C1 sees the gate shut until its quest 8 is active (a hero past
Skarrow gets quest 8 on load, and the gate opens). The world tiers are already retired (PR #40), so the new zones carry one level band each.

---

## 6. XP and the level a hero leaves Act 1 (Estimate, on today's curve)

On `Rules` today (`xp_to_next(L) = 60 L²`; a monster gives (5 + 3 × level) × family × variant): reaching level 12 takes
30,360 XP in all and level 13 takes 39,000. A hero leaves the Gnawing Hall at about 23,300 (GAME_PLAN §7).

| | XP (Estimate) | Running total | Level |
|---|---|---|---|
| After Skarrow | — | ~23,300 | 11 |
| The Falls Road, full (200 trash at ~39.5, elites, the unique, the event, the cellar) | ~9,500–10,500 | ~33,300 | 12 (crossed in the Narrows) |
| The Falls Road, main road only | ~6,500 | ~29,800 | 11, near 12 |
| The Ice Mine, both floors (mixed families; Rimelice give 0.25×) | ~5,000–5,500 | ~38,500 | about 13 |

Act 2 starts at 12, so a hero who walks the main road arrives a little under the band, as Diablo II's road-only players
do (rule 10). #23's curve work left `xp_to_next` unchanged below 40, so this table stands; the Systems Designer reruns it on the bench in S6.

---

## 7. What I could not settle

- **Height on the Descent** is decision C1-4. The M4e plan (D3) kept the world flat and said "try them later on
  Weeping Falls"; this is that later. A real slope touches the ground shader, splats, drops, the navmesh bake and the
  camera at once, so I propose trying it as a spike in the Falls Road's first slice and falling back to flat ground
  with drops (the M4e way) if any of those tests fight it.
- **The palisade gate's exact spot** in the mill's yard is set at build, inside the stated limits (outside the 30 m
  yard, 14 m clear of the fire, the door and the waypoint).
- **Peat ground** wants a ground variant (the roadmap's "bog" for Act 2). Until the art track makes it, the foot uses
  the rock splat with dark decals.
- **Names.** Old Windlass, Splitmaul, Mother Seamfast, the Cutters' Yard, the Drovers' Post, the Undercliff, the
  Rimewater, the Lowering and the Red Seam are working names, not yet web-checked. The Ice Mine and Weeping Falls are
  GAME_PLAN's working names.
