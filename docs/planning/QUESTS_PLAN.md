# Rimeblood: quests, the journal and recipe discovery

**ON HOLD until the story bible (owner, 2026-12-02):** "I really think the story bible needs to be fleshed out and
planned deeply before any more quests and game content acts, etc are planned." No more quest or act planning happens
here until the story bible is written. Decisions Q1–Q9 stay approved; Q10–Q13 and the story questions (§10) stay open
until then.

**Owner-reviewed 2026-12-01.** Writer. The owner read the plan and approved decisions Q1–Q9 (§10) as recommended
(owner, 2026-12-01: "questions 1-9 I agree with the recommendations"; "im on board with the document"). The story
questions in §10 are still open: the owner writes them. Planning only: no code, data or save changes come with this doc.

**Studio review, 2026-12-02** (`review-gate` skill; an independent reviewer as Narrative Lead, Game Director and Systems &
Balance Designer, at `32e6b88`): pass after fixes. The fixes are folded in below: the plan now follows
[CONTENT_ROADMAP.md](https://github.com/tim-carey-code/rimeblood/pull/15) (PR #15, still a draft; **its D1 is
owner-approved, 2026-12-02: world tiers become story chapters with their own regions**), the quest-1 gift and the save
migration are fixed, and the open points are in §10 "Needs Tim".

**Why this exists.** The owner, 2026-12-01 (playtest notes, item 4): show only the Hearth-Pot recipes the player has
found, introduce that mechanic with "a main quest or something", keep a place that stores the recipes found
(a collapsible list for now, its own journal tab later), and "I do not think [quests] were in the game plan at all? We
might want to start planning that."

**He is right.** `GAME_PLAN.md` has no quest section. It mentions quests only in passing: 6 skill points and 10 stat
points come "from quests" (§4.1), the Frostgate relight gives "the first quest point" (§2, §4.1), a socketing quest was
weighed and dropped for the Pierce recipe (§13 #11), and "no planned cutscenes" (§2) with "voice and cinematics" left out
(§12). `POST_M5_ROADMAP.md` has no quest work in any phase, and the M4e roadmap only promises that saves keep their
quests (§5.4) and that lore props carry one line of text (D11).

**Inputs (read-only, on `main` at `52380ab`):** [GAME_PLAN.md](../GAME_PLAN.md) (cited as §n),
[OWNER_BRIEF.md](OWNER_BRIEF.md) (**OB**), [M4E_REGION1_PLAN.md](roadmap/M4E_REGION1_PLAN.md) (**M4e §n / Dn**),
[POST_M5_ROADMAP.md](roadmap/POST_M5_ROADMAP.md) (**Post-M5**), [UI_OVERHAUL_SPEC.md](UI_OVERHAUL_SPEC.md) (**UI §n**),
[M4E_RESULTS.md](../M4E_RESULTS.md), and the code.

**Labels.** **Shipped**: in the code on `main` (file cited). **Plan**: an approved doc says so. **PROPOSED**: my call,
with a reason. **Guess**: my reading or a placeholder, not stated anywhere; the owner should confirm or replace it.
**Owner writes**: story and lore the owner writes himself; this doc only marks where it goes.

---

## 0. In short

- **Four kinds of quest-like content**, one tracker for all of them: the **main questline** (once per character, carries
  the story and teaches each core mechanic), **side quests** (once per character, optional, small rewards), **zone
  events** (Shipped; repeat every area reset), and **lore finds** (one line of text on a prop; M4e D11).
- **Act 1's main questline (Chapter I, Dusk): seven quests from Saltwick to Skarrow in M4f**, each teaching one mechanic
  in the order the first hour needs it, then an eighth in C1 that crosses Weeping Falls toward the Mirewold (Act 2). It
  **opens with the Hearth-Pot**, which is where recipe discovery is introduced. Each later act (C2–C6) adds its own quest
  file, and every act's last main quest leads into the next act, so the chapters read as one story.
- **Recipes are found, not listed.** The Hearth-Pot shows only recipes this character knows, in collapsible groups;
  later the list moves to a **Journal** tab with Quests, Recipes and Lore pages. Stoking a correct mix you have not been
  taught still works and teaches the recipe (owner decision Q2, 2026-12-01).
- **Data-driven.** Quests are JSON in `data/quests/`, their text in `strings/quests_en.json`, the logic in one pure,
  unit-tested `QuestBook` that turns game events into quest progress. No per-quest scripts.
- **Save v7.** Adds quest step progress, the tracked quest, recipes known and lore found. Old heroes migrate without
  losing anything: they keep every recipe the old list showed them and every quest flag they had.
- **Milestone: its own, "M4f: quests and the journal"**, after the M4e playtest fixes and first in the content track,
  before C0 (owner decision Q1, 2026-12-01; the content roadmap moved M5 to E1, after the last act). The
  recipe-list part of the owner's item 4 can land earlier in the playtest fixes; this plan builds on it.
- **No story text is invented here.** Quest names are working names; every line a character says is **Owner writes**.

---

## 1. What exists today

| Thing | Where | What it does | Quest-like? |
|---|---|---|---|
| **Quest flags** | `systems/character_state.gd` `quests` (save v4+) | A dictionary of id → true. Three ids are used: `sledge_hound_slain` and `skarrow_slain` (set in `overworld.gd` `_on_boss_died`), and `frostgate_relit` (set in `relight_mill()`) | Yes: the only saved quest state |
| **Frostgate relight** | `overworld.gd` `relight_mill()`; `data/world/zones.json` `relight` | Needs the hound dead; lights the fire, wakes the waypoint, brings Edda and the stash, gives **1 skill point** once | Yes: the one quest reward that exists |
| **Zone events** | `scripts/world/zone_events.gd`; `zones.json` `events` | **Keep the Cairn Lit** (Drift Road) and **Free the Frozen** (Blackpine Wood). Started at a marker, success drops the cellar treasure class and XP. Once per area reset; state is not saved | Repeatable objectives |
| **Barrow Door** | Frostgate Mill's yard | Opens once the hound is slain | A gate on a flag |
| **Town NPCs** | `systems/items/vendor.gd`, `healer.gd`, `gambler.gd`; names in `strings/world_en.json` | **Brannoc** the smith (shop, Tinder), **Tova** the healer (heal, draughts, respec), **Old Hessa** the ice-cutter (gambling), **Edda** the miller (Frostgate: heal, draughts). Talking opens their service; **they have no lines of their own** | No: services only |
| **Hearth-Pot recipe list** | `scripts/ui/inventory_view.gd` `recipe_rows()` | Always shows all five recipes (Pierce and Recast greyed as "later"), then each Forging in `forgings_known` | Half: Forgings are already "found" by making them (Plan §6: "each Forging appears once you've made it") |
| **Messages** | `hud.show_message()` | One line at the top for a few seconds (events, boss kills, relight) | The only quest feedback |
| **Caches and lore** | M4e D6 / D11 | Caches Shipped (`overworld.gd`, once per area reset). Lore lines **not done** (M4E_RESULTS "Not done") | Lore finds slot in here |
| **The M1a start chest** | `scripts/world/strip.gd` | 1 Tallow, 4 Soot, 3 Rough Amber, once per save, on the old strip only. **The overworld has no seeding chest** (Guess from the code: Saltwick never hands out Hearth-Pot ingredients) | A natural first Hearth-Pot step |

What is **not** there: quest givers, quest steps, a tracker, a journal, NPC dialogue, map quest markers, recipe
discovery, and any quest reward besides the relight point.

---

## 2. Goals and limits

**Goals (PROPOSED).**
1. **Teach by doing, once.** Each core mechanic gets one main-quest step that makes the player use it, in the order the
   first hour needs it. No tutorial pop-ups that stop play. *Reason: the owner learns D2 by playing it; a quest step is a
   hint the player can ignore.*
2. **Never stand between the player and the loot loop.** Quests unlock places and give points, but every mechanic works
   without them (the pot stokes, the Whiteout blows, caches open). *Reason: Pillar 1, "the item hunt never ends".*
3. **Once per character.** Decided (owner, Q5, 2026-12-01). Each world tier is now a **new chapter with its own
   regions** (content roadmap §1, owner D1, 2026-12-02): Chapter I Dusk = Acts 1–3 (Saltwick Coast, the Mirewold, the
   Ashfell), Chapter II the Long Night = Acts 4–5, Chapter III Black Rime = Act 6. Nothing replays, so no quest ever
   repeats. Crossing into a new chapter is a story event at the last act boss of the chapter before (roadmap §1, a
   Guess), carried by that act's last main quest. Optional endgame farming of old zones goes through the Whiteout
   (roadmap D4), never a quest.
4. **Short words.** A step's tracker line is under 60 characters. An NPC speaks 1 to 4 short lines, then the service
   opens. Matches §2's tone: "hard, hungry and quiet". No voice, no cutscenes (§2, §12).
5. **One home for everything** (AGENTS.md): quest data in `data/quests/`, every shown word in `strings/`, the logic pure
   and tested.

**Not in scope.** Branching dialogue or choices with consequences; timed quests; escort quests (a pathing cost the crowd
was not built for); quest-only items that clutter the backpack (quest items live in the journal, not the grid);
multiplayer quest sharing (§12 leaves co-op out); quests for Acts 2–6 (each act milestone, C1–C6, writes its own act
file, §8 below).

---

## 3. The four kinds

| Kind | Repeats | Saved | Reward | Shown in |
|---|---|---|---|---|
| **Main** | Never (once per character) | Yes: step and counts | Skill or stat points, recipes, an unlock (waypoint, door, town), small XP, sometimes an item | Tracker (always the main step unless the player pins a side quest), journal, map marker, NPC mark |
| **Side** | Never | Yes | Gold, an item, a recipe, sometimes a point | Tracker when pinned, journal, map marker once known |
| **Zone event** (Shipped) | Every area reset | **First completion only** (new, for the journal's tally); the running state stays unsaved as now | As now (cellar treasure class + XP); the **first** success may add a one-time bonus (PROPOSED: no, keep it simple) | Journal "Events" list with a done tick; map marker (Shipped) |
| **Lore find** | Never | Yes: the id | None, or a step in a side quest | Journal "Lore" page; one line on screen when read |

**How a quest starts.** By talking to a giver (A / F / click, as now), by picking something up (a Frozen block, a note),
or by entering a place. A side quest that starts by pickup is the way to make the world teach without an NPC.

---

## 4. Act 1 main questline (PROPOSED shape; **Owner writes** the story)

Act 1 (Saltwick Coast, Chapter I) in two parts. **Part one (M4f)** follows what is Shipped: Saltwick Hold → Drift Road →
Blackpine Wood → Frostgate Mill → Thaw Barrows → the Gnawing Hall (Q1–Q7). **Part two (C1)** adds what the content
roadmap gives Act 1: Weeping Falls (11–12), the road from the Gnawing Hall to the Mirewold edge (Q8), and the Ice Mine
with the Pit-Warden (a side quest, §5). Each part below names the mechanic it teaches, who gives it (a **Guess** unless it is
Shipped), what completes it (all from events the game already raises or nearly does), and the reward.

Working names only. The beat column says *what happens*, not what anyone says.

| # | Working name | Teaches | Giver (Guess) | Steps (what completes each) | Reward (PROPOSED) | Story beat |
|---|---|---|---|---|---|---|
| **1** | **Banked Coals** | **The Hearth-Pot and recipe discovery** (Kindle Up; Brighten) | **Brannoc** (decided, Q3) | 1) Talk to Brannoc. He gives 4 Soot and 3 Rough Amber into the backpack (dropped at his feet if it is full). 2) Open the pot (Y from the inventory, or its own button, §6). 3) Put 3 Soot in the pot and Stoke: **Kindle Up learned**. 4) Put 3 Rough Amber in and Stoke: **Brighten learned**. 5) Talk to Brannoc | The two recipes; 1 Tallow. With the spare Soot it sets up Q4's Forging (Tallow then Soot) | **Owner writes.** Why the hero carries a pot of banked coals at all, and what a Cinder is |
| **2** | **The Road Out** | Waypoints, the map, the town portal | Tova (Guess) | 1) Leave by the gate. 2) Touch the Whale Strand waypoint. 3) Hold d-pad up (T) to open a town portal and step through. 4) Talk to Tova | 2 stat points? (Guess; see §8 budget) | **Owner writes.** What happened on the coast road |
| **3** | **Ice That Holds Something** | **Frozen drops and Thaw** | Starts on picking up the first Frozen block, or on reaching Blackpine Wood without one (Brannoc's word; Frozen is only 4% per equipment roll) | 1) Pick up any Frozen block. 2) Buy or find Tinder (Brannoc sells it; Plan §6). 3) Stoke block + Tinder: **Thaw learned** | Thaw; 2 Tinder | **Owner writes.** What the ice keeps |
| **4** | **Tallow, Then Soot** (main, decided Q4) | Sockets and **Forgings** (order matters) | Brannoc | 1) Buy the 2-socket lancet he stocks (Shipped stock). 2) Socket Tallow then Soot: **Banked Fire** forms (already marks the Forging known). 3) Show him | Gold back (the lancet's price), or nothing: the Forging is the reward | Light: a smith's trick, no lore needed |
| **5** | **The Hound at the Mill** | Strongholds, bosses, relighting | Starts on reaching Frostgate Mill (Edda only arrives after the relight) | 1) Reach Frostgate Mill. 2) Slay the Sledge-Hound (Shipped flag `sledge_hound_slain`). 3) Relight the fire (Shipped flag `frostgate_relit`; Shipped reward **1 skill point**) 4) Talk to Edda | As Shipped: the skill point, the waypoint, the second town | **Owner writes.** Who the hound was; why the mill matters |
| **6** | **Under the Mounds** | Dungeons, generated floors | Edda (Guess) | 1) Open the Barrow Door. 2) Reach floor 3's waypoint | Small XP | **Owner writes.** What lies in the barrows |
| **7** | **Hollowbelly** | Boss with a counter (deny the corpses) | Edda | 1) Enter the Gnawing Hall. 2) Slay Skarrow (Shipped flag `skarrow_slain`). 3) Return to Saltwick's fire (or Edda) | 1 skill point (PROPOSED: the second of §4.1's six) | **Owner writes.** The end of part one; the first hint of Mother Rime (a suggestion) |
| **8** (C1) | **Working name: the Falls Road** | The road out of an act (edges to a new region) | Edda or Saltwick (Guess) | 1) Cross Weeping Falls. 2) Reach the Mirewold edge (Act 2's first waypoint) | Small XP; opens Act 2's quest file | **Owner writes.** Act 1's close and the hook into the Mirewold |

**Placement note on Q1.** The owner asked for the Hearth-Pot to be introduced first. It sits before the road, so the
player has two recipes before the first Cinder drops. *Reason:* the first drops on Drift Road are Soot and Rough gems
(M1b items), and the pot must already make sense when they land. A player who skips Brannoc can still stoke: the pot
teaches the recipe on a correct stoke (decision Q2, §10), so skipping costs only the tracker hint.

**Pierce and Recast** stay "later" as now (Shipped: greyed rows). PROPOSED, **pending the content roadmap's D13**: they
arrive with the roadmap's town services, Pierce in Act 2's town (C2) and Recast in Act 3's (C3), each taught by that
act's quest. Act 1 teaches only Kindle Up, Brighten, Thaw and the Forgings.

**Main quests per act.** The roadmap's act recipe (§6) has 5–7 main quests an act. Act 1 has 8 because it teaches every
mechanic (Needs Tim, §10).

**Mechanics not given a main step, and why.** Skill and stat points (the badge already teaches them; M1a check 4), potions
(the belt refills on kills), target lock (the owner already loves R3), the dodge, the loot filter, the Whiteout (gets a
side step, §5), respec (Tova's service names it; a side mention).

---

## 5. Act 1 side quests and events (Guess: a starter list to cut or replace)

Each uses something already built or already planned in M4e. All names are working names.

| Working name | Where | Giver / start | Done when | Reward | Builds on |
|---|---|---|---|---|---|
| **The Drovers' Tally** | Drift Road, Drovers' Camp | Reading the tally board (a lore find) | Slay the unique in the camp | Gold, a Magic belt | M4e §3.2 (the camp, its unique and the tally-board lore line) |
| **The Miller's Ledger** | Frostgate Mill, the sluice spur | Edda, after the relight | Bring back the ledger from the sluice cache | 1 stat point? (Guess) | M4e §3.4 (the spur, its cache and the ledger lore line) |
| **What the Ice Took** | Old Hessa | Talk to her after Q3 | Gamble once (any item) | Gold and 2 Tinder | Gambling (Shipped `gambler.gd`) |
| **When the White Comes** | Blackpine Wood (C1: any zone the Whiteout reaches) | First time the Whiteout reaches the zone you are in | Kill one Whiteout elite | 3 Tinder and gold (never a Frozen block: AGENTS.md's Frozen rates stand; the elite's own 8% roll applies) | The Whiteout clock (Shipped, M4d) |
| **The Pit-Warden** (C1) | The Ice Mine, off the Falls Road | Reaching the mine | Slay the Pit-Warden | Gold; the mine stays as Act 1's farming dungeon | Content roadmap §5 (Act 1) |
| **Keep the Cairn Lit** | Drift Road | The cairn (Shipped) | As Shipped | As Shipped | Zone event |
| **Free the Frozen** | Blackpine Wood, the Hollow Pine | The stone (Shipped) | As Shipped | As Shipped | Zone event |

The **cellar rooms** (four, M4e §3.5) need no quest: the map's door markers already draw players in. C1 may add a third
Act 1 event from the roadmap's event templates (§8: defend, rescue, break, hunt).

---

## 6. Recipe discovery and the recipe book

**The rule (PROPOSED).**
1. A character knows a list of recipe ids. A **new** character knows none.
2. A recipe is learned by (a) a quest reward, (b) **stoking a correct mix you did not know** ("You found a recipe:
   Brighten"), or (c) for Forgings, as now, by making it in a socketed item. *Reason for (b): D2's Cube never refused a
   right mix; hiding a working recipe behind a quest would punish the player who skips talk.* If the owner wants
   stoking to refuse unknown recipes, (b) becomes "nothing happens"; that is decision Q2.
3. The pot's **Stoke gives** preview (UI §5.7, D12) only names results for **known** recipes. An unknown but valid mix
   shows "Stoke to find out" (PROPOSED wording; strings file).
4. **Forgings already work this way** (Shipped `forgings_known`). They join the same book as a group.

**Where the book is shown.**
- **Now (the owner's "collapsible at least for now"):** the Hearth-Pot panel's recipe list (UI §5.7, Shipped
  `inventory_view.gd` `recipe_rows()`), split into **collapsible groups**: *Hearth-Pot* (Kindle Up, Brighten, Thaw,
  later Pierce, Recast, the Rekindling Mark) and *Forgings* (one row each, with the Cinder order). A group header shows
  "3 known". A collapsed group is one row; the open/closed state is a per-save UI setting. Unknown recipes are not shown
  at all, not even as "???" (the owner: "show only recipes found"). Today the list is read-only and not a cursor stop
  (UI §5.7), and R3 (drop) and L3 (compare) are taken, so folding needs the list to become a cursor stop with **X on a
  group header** (Guess). Decision Q7.
- **Later: the Journal tab** (§7). The same rows, with a short "how found" line under each and a search-free list grouped
  the same way. The pot panel then shows only the recipes that match the current contents plus a "Journal: Y" hint.

**Data.** The five recipes are code today (`systems/items/hearth_pot.gd` `match_recipe`). PROPOSED: a small
`data/items/recipes.json` lists each recipe's id, its name key, its group and its order in the list. The matcher stays
code (it is pure and tested), and reads only ids from the data. Forgings stay in `items.json` as now.

**Overlap with the playtest-fixes work.** The owner's item 4 is also on the M4e playtest-fixes branch. If that branch
lands a `recipes_known` list and the collapsible list first, this plan uses its field and UI as they are; the save
section (§8) is written so either order works.

---

## 7. Tracking UI and the journal

All screens follow the menu frame (UI §2–§3), the input rules (`input-and-ui` skill) and `Player.input_locked`.

**The tracker (HUD).** Top right, under the corner map: the quest name (small caps) and the current step (one line, with
a count "2 / 3" where there is one). Shows the **main** quest unless a side quest is pinned. Fades to 40% after 10 s
without change; flashes on progress. On step completion: the existing `hud.show_message()` line plus a short sound
(new slot `quest_step`; `SOUNDS.md` gets the row). A setting hides it (Options tab).

**Map.** A quest marker on the full map and the corner map for the current step's place when it has one (a waypoint, an
NPC, the Barrow Door). Events already have map markers (Shipped). Off-map targets point with an edge arrow on the corner
map. (Guess at cost: the map already draws NPC and door marks, `scripts/ui/world_map.gd`.)

**NPCs.** A mark over a giver's head: a gold ember-rune for a new quest, a grey one while a quest of theirs is in
progress, a lit one when you can hand in. Not "!" or "?" shapes, which are a common MMO convention (the Art Director
designs the glyph).
**Talking:** a small text box at the bottom, 1 to 4 lines, A / click to continue, B to skip. Then the service opens as now.
Needs a new `dialogue_box.gd` in the menu frame's style. A press that closes the box must not act in the shop it opens
(AGENTS.md menus rule).

**The Journal tab.** A new top-bar tab after Skills (key **J**, Guess; added through `tools/setup_input.gd` with a pad
equivalent, and the frame's LT / RT checked free on this tab), with three pages switched by LT / RT:
- **Quests:** Main and Side groups, each quest collapsible to its steps; done ones under a "Done" fold. Y pins a side
  quest to the tracker. Events listed under their zone with a tick for "done at least once".
- **Recipes:** §6's book.
- **Lore:** each lore line found, grouped by zone, in the order found.

*Reason for a tab, not a separate screen:* the frame already handles tabs, badges and LB / RB (Shipped
`menu_top_bar.gd`). A red badge on the tab marks an unread entry, as skill points do.

---

## 8. Data, code and saves

### 8.1 Quest definitions (PROPOSED)

One file per act, `data/quests/act_1.json` (the content roadmap's `data/quests/act_N.json`). Ids snake_case. Every shown word is a key into
`strings/quests_en.json`. Sketch (Guess at exact fields; the real schema is the first slice's job):

```json
{
  "banked_coals": {
    "kind": "main", "act": 1, "order": 1,
    "giver": "brannoc", "requires": [],
    "steps": [
      {"id": "talk",   "on": "talk",  "target": "brannoc", "gives": [{"item": "cinder:soot", "n": 3}, {"item": "gem:amber_rough", "n": 3}]},
      {"id": "open",   "on": "open_panel", "target": "pot"},
      {"id": "kindle", "on": "stoke", "target": "kindle_up"},
      {"id": "bright", "on": "stoke", "target": "brighten"},
      {"id": "back",   "on": "talk",  "target": "brannoc"}
    ],
    "reward": {"recipes": ["kindle_up", "brighten"], "items": [{"item": "cinder:tallow", "n": 1}], "xp": 0},
    "flag": ""
  }
}
```

- **`on` is one of a short list of game events**, each raised in one place: `talk` (NPC id), `reach` (zone or place id),
  `waypoint` (zone id), `kill` (boss id, family, or `unique` / `champion` in a zone), `pickup` (item kind or id),
  `stoke` (recipe id), `forge` (Forging id), `event_done` (event id), `lore` (lore id), `portal` (opened / used),
  `open_panel` (pot, stash, map), `flag` (an existing quest flag set). Adding a kind means one hook in code and one row
  in the test.
- **`flag`**: a quest or step may set a flag in the old `quests` dictionary, so the Shipped ids keep their meaning:
  Q5's steps complete on `flag: sledge_hound_slain` and `flag: frostgate_relit`, and Q7 on `flag: skarrow_slain`. The
  relight's skill point stays where it is Shipped (`zones.json` `relight`) so nothing is paid twice.
- **Rewards** use the existing kinds only: XP, gold, skill points, stat points, items (by the `Item.make` kind and id),
  recipes, and a flag. Quest rewards are **never Frozen and never roll on the drop table** (Plan §6's rule is about drops;
  a quest gift is a fixed item; PROPOSED).

### 8.2 Code (PROPOSED)

- **`systems/quests/quest_book.gd`**, `class_name QuestBook`: pure, no nodes. `handle(state, event, arg) -> Array` of
  changes (step done, quest done, rewards). Unit-tested like `Rules`. *Reason:* AGENTS.md wants rules pure and tested;
  a quest bug that eats a skill point is a save bug.
- **The Overworld raises events** at the points it already handles them (`_on_boss_died`, `relight_mill`, `touch_waypoint`,
  the NPC talk handlers, the pot's Stoke, `zone_events.finished`, pickups). One `quest_event(kind, arg)` call each.
- **The tracker, the dialogue box and the Journal tab** are UI only; they read `CharacterState`.
- **Nothing in combat or loot changes.** The drop roll, the Forging matcher and the Barrows generator stay pure functions
  of their seed (AGENTS.md).

### 8.3 Save format: v6 → v7 (PROPOSED)

| Field | Today (v6) | v7 |
|---|---|---|
| `quests` | id → true (three flags) | **Unchanged.** Still the flags; quest-done ids join it (`banked_coals: true`) |
| `quest_steps` | — | quest id → {"step": index, "counts": {step id: n}} for quests in progress |
| `tracked` | — | The pinned side-quest id, or "" (main) |
| `recipes_known` | — (all five shown) | Recipe ids. **Forgings stay in `forgings_known`** (Shipped) |
| `lore_found` | — | Lore ids, in the order found |
| `events_done` | — | Event ids completed at least once (the journal's tick) |
| `ui_folds` | — | Folded group ids in the recipe list and journal (a UI setting; could also live in the settings file) |

**Migration v6 → v7 (PROPOSED).** An existing hero loses nothing:
- `recipes_known` = **every recipe the old list showed as usable**: Kindle Up, Brighten, Thaw. *Reason:* the owner's own
  save has used them; hiding them now would read as a bug.
- Main-quest progress is **inferred per flag** (Skarrow can be slain before the mill is relit, since the Barrow Door
  needs only the hound):
  - `sledge_hound_slain` → Q1–Q4 done, Q5 at step 3 (relight);
  - `frostgate_relit` → Q5 done;
  - `skarrow_slain` → Q6 and Q7 done.
  A hero with none of them starts at Q1 (Banked Coals), which pays its items again; harmless.
- **Points are paid for inferred quests; items and XP are not.** Every quest inferred done pays its skill and stat
  points (except the relight point, already paid by `zones.json`), so an old hero is never short of §4.1's points.
- Fixtures (new; the existing ones stop at v5): a fresh v6 hero, the hound slain but not relit, relit, Skarrow slain but
  not relit, and Skarrow slain and relit; a new `test_saves_v7`. Agent runs never touch `user://saves/` (AGENTS.md).
- If the playtest-fixes branch already adds `recipes_known` in a v7, this becomes **v8** with the same rules for the
  other fields.

### 8.4 Point budget (Plan §4.1: 6 skill and 10 stat points from quests, whole game)

Q6 (Act 1: 2 skill, 4 stat) is decided. The rest is PROPOSED for six acts, keeping §4.1's totals (Needs Tim, §10):

| Act | Skill points | Stat points |
|---|---|---|
| 1 (this plan) | 2: Frostgate relight (Shipped), Hollowbelly | 4: The Road Out 2, The Miller's Ledger 2 |
| 2–5 | 1 each (the act boss's quest) | Acts 2–4: 2 each |
| 6 | 0 (its rewards are items) | 0 |

**XP.** Plan §7's sum puts "cellars and events about 1,500" before Skarrow at level 10, and Skarrow's kill takes the
hero to about 23,300, crossing level 11 (23,100) "only on a full clear". About 500 quest XP on top would cross it
without the full clear. PROPOSED: keep the total, by counting quest XP inside that 1,500 line (cellar and event XP drops
by 500); the other choice, accepting +500 and changing §7's line, is a plan number and Tim's call (§10). For later acts:
quest XP stays at or under 3% of an act's XP sum, set in each act's quest file and checked by the bench (the chapter
re-tune in roadmap §1 re-sets §4.1's curve anyway).

---

## 9. Which milestone

**Decided (owner, Q1, 2026-12-01): its own milestone, "M4f: quests and the journal", after the M4e playtest fixes.**
In the content roadmap's order (§9) it is first in the content track: M4f → C0 → S0 → C1 → C2 …

*Reasons:*
- **Not M4e.** M4e is layouts and dressing (M4e §3.7: "no new systems except caches and lore props"). Its lore props are
  the only overlap, and this plan reuses them.
- **Everything after builds on it.** C1 adds Act 1's part two (Q8, the Pit-Warden side quest) and C2–C6 add each act's
  quests as data on `QuestBook`. A1 (art and sound on a complete Act 1, the old M7/M8) dresses the quest marks and the
  dialogue box. E1 (the endgame, the old M5) adds the endgame's opening quest (the Bore at Saltwick).
- **Size (Guess):** about the size of M4d. Six slices:

| Slice | Scope | Tests | Owner check |
|---|---|---|---|
| **Q-1** | `QuestBook`, the event list, `data/quests/` schema, strings file, save v7 and migration | Unit tests for every event kind; `test_saves_v7` with fixtures | None (nothing visible) |
| **Q-2** | Recipe discovery and the collapsible recipe book in the pot panel (if the playtest fixes have not already) | Stoke an unknown recipe learns it; the preview hides unknown results | Open the pot on a new hero: no recipes. Stoke 3 Soot: Kindle Up appears |
| **Q-3** | The tracker, NPC marks, map markers, the dialogue box | Input-lock test: closing the box never buys or stokes | Talk to Brannoc on a pad and with the mouse; B skips |
| **Q-4** | Act 1's main questline Q1–Q7 as data, with placeholder lines | A road bot run from a new hero to Skarrow completes every main step | The full run: does each step teach what it says? Time it |
| **Q-5** | The Journal tab: Quests, Recipes, Lore | Tab and fold navigation by pad | Find a recipe and a lore line in the journal |
| **Q-6** | Side quests (§5) and the owner's lines in place of placeholders | Each side quest completes in a test | Do two side quests; are they worth the walk? |

**Cut order:** side quests beyond two → NPC marks (keep the tracker) → the Lore page → the Journal tab (keep the
collapsible pot list). **Never cut:** the main questline's Hearth-Pot step, recipe discovery, save migration.

---

## 10. Owner decisions and questions

**Decisions: all approved by the owner as recommended, 2026-12-01.**

| # | Question | Decision (owner, 2026-12-01) |
|---|---|---|
| **Q1** | A milestone of its own (M4f) before M5, or fold into M5? | **M4f, before M5** (§9). Since the content roadmap: first in the content track, before C0 |
| **Q2** | Does stoking a correct but **unknown** recipe work (and teach it), or do nothing? | **It works and teaches it** (§6) |
| **Q3** | Who hands over the pot and teaches it: Brannoc, Tova, or someone new? | **Brannoc** (the smith knows fire). A new NPC means a new model |
| **Q4** | Is "Tallow, Then Soot" (Forgings) part of the main line or a side quest? | **Main**, because Forgings are Pillar 1's long chase (Barrow-Song) |
| **Q5** | Do quests repeat per world tier (as D2 does per difficulty)? | **No, once per character** (§2.3); with tiers as chapters nothing replays |
| **Q6** | Act 1's (was Region 1's) share of quest points: 2 skill, 4 stat? | **Yes** (§8.4) |
| **Q7** | Folding a recipe group: a button on the header (the list becomes a cursor stop), or always open until the Journal tab? | **X on the header** |
| **Q8** | Do old saves keep all three base recipes known? | **Yes** (§8.3) |
| **Q9** | NPC talk: 1–4 lines before the service, or none (marks and the tracker only)? | **1–4 lines**, skippable |

**Needs Tim (from the 2026-12-02 review), each with a recommendation:**

| # | Question | Recommendation |
|---|---|---|
| **Q10** | Quest points over six acts, keeping §4.1's totals (6 skill, 10 stat): Acts 2–5 one skill point each, Acts 2–4 two stat points each, Act 6 none (§8.4)? Or raise the totals to about 1 skill and 2 stat per act (changes §4.1)? | **Keep the totals** as in §8.4 |
| **Q11** | Act 1 with 8 main quests (Q8 added in C1) against the roadmap's 5–7 per act? | **Allow 8 for Act 1**, since it teaches every mechanic |
| **Q12** | Pierce and Recast: Act 1 side-quest rewards, or the Act 2 and Act 3 town services (roadmap D13)? | **The roadmap's town services** (§4) |
| **Q13** | Quest XP in Act 1: inside §7's 1,500 cellars-and-events line (event XP drops by 500), or on top (§7's "level 11 only on a full clear" changes)? | **Inside the line** (§8.4) |

**Story questions only the owner can answer (Owner writes).** Answers go in the story bible (the content roadmap's S0,
CANON.md); Act 1's lines can ship as marked placeholders, and quest lines from C2 onwards wait on S0.
1. Who is the hero to Saltwick when the game starts: stranger, exile, returning? (Plan §2: "an outcast".) This sets every
   first line.
2. Why does the hero carry the Hearth-Pot, and where did it come from? Is it tied to the Leechwright, or does every class
   carry one?
3. What is each NPC's one-line want? Brannoc, Tova, Old Hessa, Edda. (They have names and jobs only.)
4. What was the Sledge-Hound before it froze, and whose corpses are on its sledge?
5. What is in the Thaw Barrows, and why is Skarrow Hollowbelly there? Is he linked to Mother Rime?
6. How much of Mother Rime does Act 1 reveal: a rumour, a sign (the glacier's red wound, M4e §3.1), or a voice?
7. What do Skarrow's fall (end of part one) and the Falls Road (end of Act 1) say: do the Gnawing Hall's fire bowls mean something?
8. The lore lines (M4e D11): the beacon, the drovers' tally board, the miller's ledger, the Hollow Pine's post. The owner
   writes the words; agents only place them.
9. The quest titles: keep the working names above, or rename? ("Banked Coals" sits close to the Forging "Banked Fire".)
10. What is the Act 2 hook on the Falls Road (Q8) pointing to the Mirewold (C2)?
11. Why does the chapter turn (Dusk to the Long Night) happen, and which quest carries it? (Roadmap §3's Guess: the last
    light goes out when Act 3's boss falls.)

---

## 11. Risks

| Risk | Early test |
|---|---|
| A quest bug eats or doubles a skill point | `QuestBook` unit tests; the relight point stays where it is Shipped |
| The migration hides recipes from the owner's save | `test_saves_v7` on a copy of a relit-mill fixture; the owner's real save is never touched by agents |
| Quest XP shifts the level curve | Inside §7's events line (Q13); at most 3% of an act's XP later; the bench's level checks per act |
| The tracker and marks clutter a screen the owner wants dark and quiet (§2 tone, §9 readability) | The M2 readability rules; the tracker fades; a setting hides it |
| Writing waits on the owner | Placeholder lines ship marked as placeholders (like M4e's lore lines); slices Q-1 to Q-5 need no final words |
| Naming too close to other games (marks, terms like "quest log") | Original rune shapes from AD; "Journal" is a plain word |
