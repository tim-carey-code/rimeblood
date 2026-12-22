# C1 brief: Act 1 complete

**APPROVED (Tim, 2026-12-03: "C1-1 to C1-6 approved").** Written 2026-12-02 by the Game Director and World & Level Designer, for the Producer's milestone list (the studio
status's first "now" item: "write the C1 brief and draw the Falls Road and Ice Mine layouts for your sign-off"). Planning
only: no code, data, save or zone changes come with this brief. The layouts are in [C1_LAYOUTS.md](../C1_LAYOUTS.md)
with their maps.

**What C1 is** (content roadmap §7, approved D1–D9): the third milestone on the content track, after M4f (quests and the
talk panel, PR #22) and C0 (the creature spike, done). Lead role: World & Level Designer. Size: L. Gate set: a content
milestone's (STUDIO.md: Design, World, Numbers, Narrative, Art, Performance, QA, Milestone). It ends with **grey-box
done** (PIPELINE §1): everything plays with real numbers and placeholder text; art and voice come in A1, one act behind.

**Sources.** [CONTENT_ROADMAP.md](../CONTENT_ROADMAP.md) §4–§7, [QUESTS_PLAN.md](../QUESTS_PLAN.md) §4.1, §7, §8,
[STORY_BIBLE.md](../../story/STORY_BIBLE.md) §3, §7–§8, §11–§13, [GAME_PLAN.md](../../GAME_PLAN.md) §2, §6, §7, §8,
[PIPELINE.md](../../studio/PIPELINE.md), [OWNER_BRIEF.md](../OWNER_BRIEF.md), the studio status ([STATUS.md](../../studio/STATUS.md)),
and Act 1's quest data (`data/quests/act_1.json`, from #22).

**Labels.** **Bible**, **Shipped**, **Decided** (an owner decision, dated), **PROPOSED** (my call, with a reason),
**Estimate**, **DRAFT** (words for Tim to rewrite), **Working name**.

---

## 0. For Tim (one minute)

C1 finishes Act 1: **the Falls Road** (with **Weeping Falls** as its landmark) and **the Ice Mine**, **quest 8, The Drag
Marks**, **the act card**, **barks** for the Leeched, the event templates and one new event, signature drops for Act 1's
named uniques, the plan's missing uniques and two sets, and the Whiteout over Chapter I. (The old world-tier replay is
already retired, PR #40.)

**Look at the two maps** ([Falls Road](../c1-maps/falls_road.png), [Ice Mine](../c1-maps/ice_mine.png)), then answer
six calls (§2). "All as recommended" works. The first two unblock building; the rest can wait a week.

**What it costs you later (Estimate):** the words (quest 8's talk, about 8 lines; the act card, about 5; 12 barks; 2
lore lines; the locked-gate message), the drop rates for the signature drops (the Systems Designer brings a table), and
one feel playtest of about 1.5 hours at the end.

---

## 1. Scope

| # | Item | Lead (then builds) | Depends on | PIPELINE checklist |
|---|---|---|---|---|
| 1 | **The Falls Road** (levels 11–12): layout, the Mill Head gate, the Mirewold edge (closed), the Undercliff cellar, the waypoint | World & Level Designer | C1-1, C1-3, C1-4 | §5 zone; a cellar |
| 2 | **The Ice Mine** (2 floors, level 12): the room set, two fixed floors, a waypoint on floor 2 | World & Level Designer; Engine for the generator | C1-2, C1-5, item 9 | §5 "a generated dungeon" |
| 3 | **Quest 8, The Drag Marks**, and **the act card** (with the Journal's Cards page) | Game Director, then Gameplay Engineer | — (#22 is merged) | §6 quest |
| 4 | **One Act 1 side quest** for the Ice Mine (title working, N7) | Narrative Lead, then Gameplay | — (#22 is merged) | §6 quest |
| 5 | **Barks** for the Leeched | Game Director, then Gameplay | — | §6 (data on code) |
| 6 | **Event templates** (defend, rescue, break, hunt) and **the Lowering** | Game Director, then Gameplay | — | §6 event |
| 7 | **Two champion affixes**, Kin-Called and Rime-Trail (GAME_PLAN §7's, unbuilt) | Systems, then Gameplay | — | §6 |
| 8 | **Loot:** the plan's 7 missing first-playable uniques and its 2 sets as data; **signature drops** for Act 1's named uniques; the 3 new named unique monsters | Systems & Balance Designer; Narrative names | C1-6; rates from Tim | §6 unique, named unique |
| 9 | **The Barrows generator's room set as a parameter** (still pure, the Barrows byte-identical) | Engine & Performance Engineer | — | — |
| 10 | **The Whiteout over Chapter I** (the storm rotates over Chapter I's outdoor zones) | Game Director, then Gameplay | — (item 11 is Shipped) | — |
| 11 | ~~Retire the world-tier replay~~ **Shipped** (PR #40, 2026-12-02): one level band per zone; the chapter sets the Whiteout cap (`chapter_caps`) | — | — | — |
| 12 | Tests, the road bot's route, PLAYTEST steps, `C1_RESULTS.md`, the review gates, Tim's feel playtest | QA Lead, Producer | all | §1 grey-box done |

**Not in C1:** new monster families (the Mirewold's crews are C2's), new bosses, any art or Meshy spend (A1), voice
recordings (D8: after the words are final), Act 2's zones, Pierce and Recast (N5: Acts 2 and 3), the XP curve (#23, merged),
the endgame (#25). The Frostjaw wolf body and the Leeched's Meshy body are art-track work that can land during C1 but
are not part of it.

---

## 2. Tim's calls

**Decided (Tim, 2026-12-03: "C1-1 to C1-6 approved"):** every call below stands as its recommendation; recorded in
OWNER_BRIEF.

| # | Question | Recommendation | Why | Blocks |
|---|---|---|---|---|
| **C1-1** | Sign off the **Falls Road's shape** ([map](../c1-maps/falls_road.png), [layouts §3](../C1_LAYOUTS.md)) | **Yes** | It keeps every M4e rule but one (a fifth spur, the mine's adit); every dead end pays; the falls sit on the up-left where the camera can see them | Item 1 |
| **C1-2** | Sign off the **Ice Mine's shape**: its room set, 2 floors at level 12, a waypoint on floor 2 ([map](../c1-maps/ice_mine.png), [layouts §4](../C1_LAYOUTS.md)) | **Yes** | One generator, a new room set: small work, and the same parameter later carries the Bore's veins (Chapter III) and the endgame's caves | Item 2 |
| **C1-3** | **When does the Mill Head gate open?** A: with quest 8, after Skarrow's Table. B: when the mill's fire is relit | **A** | The Falls Road is level 11–12; at the relight a hero is about level 8. A keeps the act in order and makes the gate the act's last door, as the Barrow Door is the hound's | Item 1, 3 |
| **C1-4** | **Real height on the Descent** (the switchbacks down beside the falls)? | **Try it**, as a spike in the Falls Road's first slice; fall back to flat ground with drops if the navmesh, edge, ground or camera tests fight it | The M4e plan's D3 kept the world flat and said "try them later on Weeping Falls". A drop you walk down sells the falls; flat ground with drops still reads | Item 1 |
| **C1-5** | **Ice Mine floors fixed** (built once from a seed, like the Barrows) now, rerolled per visit later? | **Fixed now**; rerolling waits for E1, where the Bore's caves need a run-time navmesh bake anyway | Rerolling needs a navmesh bake at run time: real Engine work, for one optional dungeon | Item 2 |
| **C1-6** | **Signature drops:** which named unique carries which plan unique (§4.4), including **The Millstone at level 7** (from 8) so the Sledge-Hound, the mill's own boss, can carry it | **As §4.4.** The rates come to you later as a table from the Systems Designer | Every Act 1 named unique then has a reason to hunt it, using items the plan already has (no new uniques invented); a drop can't roll below its item level, so the Millstone at 8 can't drop from a level-7 hound | Item 8 |

The Lowering's story meaning (the dead dropped into the falls' ice, out of the Red Sun's reach) is a PROPOSAL for Tim to
keep, change or drop when he writes the event's words; it does not block the build.

---

## 3. The order of work (slices)

Each slice ends with its tests green, a push and the review gate on its PR. **Now** means it starts without Tim.

| Slice | What | When | Size (Estimate) |
|---|---|---|---|
| **S0 groundwork** | Item 9 (room-set parameter); item 6 (the templates, with the two shipped events moved onto them at today's numbers); item 7 (two affixes); item 5 (barks, with DRAFT lines); item 8's data drafts (uniques and sets as rows, no rates) | **Now** | M |
| **S1 the Falls Road** | Item 1 with the Lowering, Old Windlass and the Undercliff; the height spike first (C1-4) | After C1-1 (and C1-3, C1-4) | M |
| **S2 the Ice Mine** | Item 2: the room set as data, the two floors, `test_ice_mine`, Splitmaul and Mother Seamfast | After C1-2, C1-5 and S0's parameter | S–M |
| **S3 the story** | Items 3 and 4: quest 8, the act card, the Cards page, the side quest | **Now** (#22 is merged) | S–M |
| **S4 the world** | Item 10 (item 11 is Shipped) | **Now** | S |
| **S5 the drops** | Item 8's signature drops wired | After C1-6 and Tim's rates | S |
| **S6 sign-off** | Item 12: the full review gates, PLAYTEST steps, the results doc, the road bot over all of Act 1, Tim's playtest | Last | S, plus Tim's ~1.5 h |

S0, S1 and S2 can run in parallel threads (different files: the generator, the layouts, `zone_events.gd`). S3 and S4
can start now: #22 (quests, save v7), #23 (the XP curve) and #40 (the world tiers retired) are all merged.

---

## 4. The items

### 4.1 The Falls Road and the Ice Mine

In [C1_LAYOUTS.md](../C1_LAYOUTS.md): the one-paragraph briefs, part tables, encounter beats, pacing, how they join,
the room set, the tests and the XP a hero leaves with. In short: the Falls Road is 200 trash, 4 champion packs, 1 named
unique, 1 cellar and one event over about 520 m (5–8 minutes); the Ice Mine is 2 × 80 trash and 2 named uniques (about
6–7 minutes); a hero leaves Act 1 at about level 12, or 13 with the mine.

### 4.2 Quest 8, The Drag Marks, and the act card

**Built (S3, 2026-12-03; branch `claude/project-thread-pbta40`):** quest 8 in `data/quests/act_1.json` as tabled below
(the gate step's marker is the Mill Head gate's edge marker), Tova's give and the hero's falls line (DRAFT), the reward
(150 XP, `act` 2, card `act_1`), the act card (`scripts/ui/act_card.gd`, data in `data/quests/talk.json` "cards": five
DRAFT **beats** for Tim to write over, and a code-drawn stand-in picture until A1's `assets/ui/cards/act_1.png`) and the
Journal's Cards page; `test_drag_marks`. No save change was needed (v7 already holds `act` and `cards_seen`). The zone,
the gate's `opens` check and the Windlass Head and Mirewold edge markers come with S1 (the Falls Road). Not yet: the side
quest (§4.3), which waits on the Ice Mine's Mother Seamfast and Tim's title.

**Quest 8** (title LOCKED, Bible round 3; steps from QUESTS_PLAN §4.1, PROPOSED in `act_1.json`'s format):

| Step | On | Where (map marker) | Notes |
|---|---|---|---|
| `talk` | talk to Tova (`drag_marks_give`) | Saltwick, Tova | Opens when Skarrow's Table is done; it can play straight after that quest's last talk. The gate opens now (C1-3) |
| `gate` | reach `falls_road` | Frostgate Mill, the Mill Head gate | Through the gate: the drag marks begin |
| `falls` | near the windlass (`windlass`) | the Falls Road, Windlass Head | "Follow the drag marks to Weeping Falls." A short hero line on arrival (DRAFT) |
| `edge` | near `mirewold_edge` | the Falls Road, the Mirewold edge | "Reach the Mirewold edge." Completes the quest; the act card plays |

- **Reward (PROPOSED):** 150 XP, carved from the events line like M4f's (N6: quest XP at most 3% of the act's: 693 for
  Act 1, 200 already used), taken from the Lowering's line; the save's `act` becomes 2 (chapter stays 1), which opens
  Act 2's file in C2 and moves the town's per-act talk on. No points: Act 1's are spent (Decided Q6, N2).
- **Talk (DRAFT, Owner writes):** Tova's give (she has the names from the relief sledge and nobody to bring home; the
  marks go north past the mill), a hero line at the falls, and nothing at the edge but the card. About 8 lines.
- **The act card** (Bible §11; QUESTS_PLAN §7): a still picture and a few lines **in an unnamed Saltwick voice telling
  its own version**, shading the truth (it talks round things: "the witch", "the trade"; never "we sold"). Shown when
  quest 8 completes; skippable; replayable from the Journal's **Cards** page (the page M4f left for C1). **Picture:**
  the Art Director's, made in A1; until then a capture from the Windlass Head (the falls going down into the fog, the
  wound's glow on the skyline). **Lines: Tim writes them**; the Narrative Lead drafts beats only, marked DRAFT.

### 4.3 The Ice Mine's side quest

**"The Cutters" (working title; N7: Tim approves titles).** PROPOSED: Old Hessa, once quest 8 is active, asks whether
the cutters' adit off the Falls Road is still sealed (she cut ice for the quay; SB §7.5: she would rather talk about
what is in the ice). Done when Mother Seamfast is slain at the Red Seam. Reward: gold and 2 Tinder (QUESTS_PLAN §5.1's
side-quest scale; never a Frozen block). It makes the optional dungeon findable without making it required. Talk DRAFT.

### 4.4 Loot: uniques, sets, signature drops

**Data drafts (Systems, now):** the plan's 7 missing first-playable uniques (Grandmother's Mitten, Skarrow's Tooth,
Saltwife's Bargain, Weeping Hood, The Millstone, Sunless Path, Throat-Torc) and its 2 sets (the Saltwick Watch, Varn's
Letting Kit) as rows in `data/items/items.json` with their GAME_PLAN §6 stats, names in `strings/items_en.json`, each
effect hook with a test in `test_items`, `test_loot_stats` still passing. Their item levels stand except the Millstone's
(C1-6). Icons are the code fallback until A1.

**Signature drops (PROPOSED, C1-6; rates Tim's):** each named unique carries one plan item at or under its level, in
the treasure-class step, so the roll stays a pure function of its seed.

| Named unique (Shipped unless new) | Where, level | Signature drop (item level) |
|---|---|---|
| Gnawer Saltbrow | Drift Road, ~2 | None (nothing in the plan rolls this low) |
| Hask the Hollow Woodsman | Blackpine, ~5–7 | Grandmother's Mitten (5) (swapped, Tim 2026-12-03: Hask is level 5) |
| Mother Ninefrost | Blackpine, ~5–7 | The Last Wick (6), Shipped |
| **The Sledge-Hound** (mini-boss) | Frostgate Mill, 7 | The Millstone (**7**, from 8: C1-6) |
| Mother Gravelid | Barrows 1, 8 | A piece of Varn's Letting Kit (6–8) |
| Old Cairnjaw | Barrows 2, 9 | Saltwife's Bargain (9) |
| The Kept Thane | Barrows 3, 10 | Sunless Path (10) |
| **Skarrow** (act boss) | the Gnawing Hall, 11 | Skarrow's Tooth (11) (GAME_PLAN §6 names him) |
| **Old Windlass** (new; working name) | the Falls Road, 12 | Weeping Hood (7): Weeping Falls' own |
| **Splitmaul** (new; working name) | Ice Mine 1, 12 | A piece of the Saltwick Watch (4–6) |
| **Mother Seamfast** (new; working name) | Ice Mine 2, 12 | Throat-Torc (9): the mine's chase item |

The roadmap asks 2–3 named uniques per act with signature drops; Act 1 already has six named uniques, so this gives
all nine a drop rather than leaving six as plain uniques. Every Frozen item still sits on the bible's timeline (SB §4)
and the Narrative Lead names any new one (none here).

### 4.5 Events and affixes

**Event templates (PROPOSED spec):** `zones.json` "events" rows gain a `template` and that template's fields; the code
in `scripts/world/zone_events.gd` becomes one routine per template, reading data. The two shipped events move onto the
templates **at today's numbers** (`test_town_events` stays green). Each event still runs once per area reset, rewards
through a treasure class and gives XP from the events line.

| Template | The player | Fails when | Shipped / C1 / later |
|---|---|---|---|
| **defend** | Holds a radius for a time against waves | Away from the radius for 6 s | Keep the Cairn Lit (Shipped) |
| **rescue** | Stands by each of N targets for a thaw time; enemies undo them on a tell | (no fail; restart) | Free the Frozen (Shipped) |
| **break** | Destroys N objects with life within a time while waves defend; a defender re-stakes a broken one after a tell | The timer runs out | **The Lowering** (C1, the Falls Road) |
| **hunt** | Follows a named elite between K marked spots; a map marker after a delay; kill it before its last spot | It reaches the last spot | Template and a test fixture in C1; first used in Act 2 (its roped village fits it) |

Act 1 then has three events, the roadmap's number per act.

**Affixes (PROPOSED, item 7):** GAME_PLAN §7 lists nine champion affixes; four are built (`affixes_built`). C1 builds
**Kin-Called** (3 Leeched every 10 s) and **Rime-Trail** (a slowing trail), the roadmap's two per act, at the plan's
numbers, each with a test, and adds them to the Whiteout's elite list.

### 4.6 The Whiteout over Chapter I, and the world tier

**The Whiteout (PROPOSED spec; roadmap §2, approved):** until the dawn the storm covers only the current chapter's
zones, clamped to the chapter's cap + 2 (42 in Chapter I). C1's rule: each storm (20 minutes on, 10 off, Shipped)
falls on one Chapter I outdoor zone the hero has reached, in a fixed order (Blackpine Wood, the Falls Road, Drift Road,
then round). Each storm advances from the last target, skipping unreached zones. The map shows where it is. Each zone's
storm elites use its own families. Towns, strongholds, cellars and dungeons are never in it. "When the White Comes"
(QUESTS_PLAN §5.1) works in whichever zone the storm is.

**The world tier (item 11): Shipped** (PR #40): one level band per zone, and the Whiteout's cap comes from the
chapter (`chapter_caps` in `zones.json`), so the rotation above only adds the zone order.

### 4.7 Barks

**PROPOSED spec** (QUESTS_PLAN §7 and §8.1; Bible §3: the Leeched speak only their own last words, ordinary, never
threats):
- `EnemyDef` gets a `barks` list of line ids (the one change to it); in Act 1 only the Leeched have barks.
- A Leeched within 16 m of the hero says one now and then: at most **one bark on screen**, shown **2 s** over its head
  as a pooled label (no per-node `_process`: the Crowd's tick picks the speaker), **12 s** between barks per family,
  never during a boss fight, never in town. Text from `strings/` (`bark_*`), a voice slot per line for later (missing
  file, silence).
- **Owner check in C1** (QUESTS_PLAN's risk: barks becoming noise).
- **DRAFT lines** (Tim rewrites; the first three are the bible's): "Shut the door." · "I'm not cold." · "Is that you?"
  · "Leave the lamp lit." · "Wake me at first light." · "Count the nets." · "Tell her I'm coming." · "Not yet." · "Is
  it morning?" · "Hold my hand." · "Who's at the fire?" · "Mind the step."

---

## 5. Tests and checks

New: `test_ice_mine` (40+ seeds, as `test_barrows`), an event-template test (the four templates, the Lowering end to
end), the barks test (one on screen, the cooldown, silent in town and at bosses), a quest 8 test on `QuestBook`
(the gate opens, the steps, the card, the save's `act`), the affixes' tests and the Whiteout rotation test. Extended: `test_world` (new zones, waypoints, stairs), `test_edge` (the two new edges),
`test_solids`, `test_corners`, `test_navmesh`, `test_layout_paths`, `test_loot_stats`, `test_items`, `test_saves_v6`
(the mill's layout changes), the road bot's routes, `test_barrows` (byte-identical after the parameter). Engine:
`tools/bench/run_m4a_bench.sh --headless --quick` on the Falls Road. Every new test is listed in the `test-and-bench`
skill.

## 6. Done when

Every item in §1 is grey-box done (PIPELINE §1): it plays with real numbers and placeholder text, its tests pass, the
content gate set passes, `docs/C1_RESULTS.md` and the PLAYTEST steps (a `tools/play.sh` start at the Mill Head gate and
one at the Ice Mine) are written, and Tim has played from Skarrow to the Mirewold edge and signed off the feel.

## 7. Risks

| Risk | Guard |
|---|---|
| Real height on the Descent fights the ground, splats, navmesh or camera | C1-4: a spike first, a flat fallback with drops |
| Quest 8's `act` field and the new zones change the save | One save change in S3, with a fixture (#22's v7 is the base) |
| Barks become noise | One on screen, a cooldown, Tim's check |
| Nine signature drops dilute the chase | Rates are Tim's; the table can drop the shipped six to plain uniques |
| The Falls Road runs long at 520 m | The main road alone is 5–5.5 minutes; the bench and the road bot measure it |
| Words lag the build | Placeholders ship marked DRAFT; the build never waits on words |

## 8. Owner time (Estimate)

Shapes and calls: about 15 minutes now. Words: quest 8's talk (~8 lines), the card (~5), 12 barks, 2 lore lines, the
gate's message and the side quest's talk, over C1, at his pace. Rates: one table. Playtest: about 1.5 hours at S6.
