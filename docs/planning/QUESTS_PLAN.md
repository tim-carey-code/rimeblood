# Rimeblood: quests, talk, the journal and recipe discovery

**Version 2, rewritten on story bible v1, 2026-12-02.** Narrative Lead and Systems & Balance Designer. Planning only:
no code, data or save changes come with this doc.

**Status.**
- **M4f built** (2026-12-02, `docs/M4F_RESULTS.md`): slices Q-1 to Q-5 (the quest book and save v7, the recipe groups,
  the talk panel with its voice slot and the tracker, Act 1's Q1-Q7 with DRAFT lines, the Journal tab), the map
  markers and the ember rune over a giver (a code-drawn placeholder until the Art Director's). Not built yet: Q-6 the
  side quests and Tim's lines.
- **Off hold** (owner, 2026-12-02: "Pr13 as well needs to be addressed now that the story bible is locked"). It was on
  hold until the story bible was done ("I really think the story bible needs to be fleshed out and planned deeply before
  any more quests and game content acts, etc are planned").
- **N1–N9 decided** (owner, 2026-12-02: "All as recommended"), §10.
- **Decisions Q1–Q9 stay approved** (owner, 2026-12-01: "questions 1-9 I agree with the recommendations"; recorded in
  `OWNER_BRIEF.md`). Q9 is refined by the bible's talk panel (§7; N4).
- **The story now comes from** [STORY_SPINE.md](../story/STORY_SPINE.md) (signed off) and
  [STORY_BIBLE.md](../story/STORY_BIBLE.md) (version 1). Where this plan and the bible differ, the bible wins. Version 1
  of this plan (the review of 2026-12-02 and the old story questions) is in this PR's history.
- **Scope (how many acts get built, and when) is the content roadmap's** (PR #15, being redone on the bible). This plan
  is written for the bible's ten acts with its fold points, so a smaller scope cuts quest files, not the system.
- **Reviewed 2026-12-02** (`review-gate`; an independent Narrative Lead and Systems & Balance Designer at `af493b2`):
  pass after fixes, folded in.

**Labels.** **Shipped**: in the code on `main`. **Bible**: the story bible says so (LOCKED or working draft there).
**Decided**: an owner decision (Q1–Q9). **PROPOSED**: my call, with a reason. **Owner writes**: every line, lore find
and act card; agents draft placeholders marked as drafts.

**Names.** This doc uses the bible's names: **the Leeched** (was the Hollowed), **the Widow of Varrow** (was Mother
Rime), the chapters **the Clamp, the Coal Road, the Red Sun** (were Dusk, the Long Night, Black Rime), **the Kept
Thane** (was the Hollow Reeve). The shown-text rename is PR #20, not this plan.

---

## 0. In short

- **One story, quest by quest.** The main questline *is* the bible's act beats: each act's main quests carry its
  question, its turn and its hook onward, and the last main quest of each act opens the next act's file. Ten acts in
  three chapters (bible §8); the fold points (Acts 2, 5, 9) merge into their neighbours' quest files if scope is cut.
- **Act 1 is locked by the bible:** The Quay Pot, The Relief Sledge, What the Ice Keeps, Tallow Then Soot, The Sledge
  Going North, The Kept Dead, Skarrow's Table (M4f), and The Drag Marks (with Weeping Falls, when it is built). It still
  **opens with the Hearth-Pot**, now Brannoc's quay pot (bible §3), and it still teaches one mechanic per quest.
- **People speak** (bible §11): a **talk panel** with pages, the words on screen and a recorded voice when one exists;
  town talk the Diablo II way (a greeting, what they think is happening this act, one thread of their own); short
  **barks** over the Leeched (their last words); an **act card** between acts in a Saltwick voice. This replaces
  version 1's "1 to 4 lines, then the service".
- **Recipes are found, not listed: Shipped** (the owner's playtest item 4, on `main`). M4f adds the two groups and the
  quest that teaches the pot. The story gives the pot a reason (the pot that sold the sun mends it), and the game's last
  act is a Forging of three Sun-shards in it (bible §8, Act 10).
- **Sun-shards are quest rewards** (bible §14.2): one per Chapter II act, kept in the Hearth-Pot, never in the backpack.
  The endgame's pinnacle hunts the missing fourth (bible §10).
- **Data-driven, one pure `QuestBook`, save v7** (unchanged in shape; now with chapter and act progress and class
  line variants). **M4f builds the system, the talk panel and Act 1's Q1–Q7**; C1 (Act 1 complete) adds Q8, barks and
  the act card; each later act milestone (C2–C10) adds its `act_N.json`. This matches the content roadmap's redo
  (PR #15, 2026-12-02).
- **Decided:** Q1–Q9 (2026-12-01) and N1–N9 (2026-12-02, "All as recommended"). What is left is the words: Tim writes
  the lines, the lore finds and the act cards, act by act.

---

## 1. What exists today (Shipped)

| Thing | Where | What it does |
|---|---|---|
| **Quest flags** | `systems/character_state.gd` `quests` (save v4+) | id → true. `sledge_hound_slain`, `skarrow_slain` (set in `overworld.gd` `_on_boss_died`) and `frostgate_relit` (`relight_mill()`) |
| **Frostgate relight** | `overworld.gd` `relight_mill()`; `data/world/zones.json` `relight` | Needs the hound dead; lights the fire, wakes the waypoint, brings Edda and the stash, gives **1 skill point** once |
| **Zone events** | `scripts/world/zone_events.gd`; `zones.json` `events` | **Keep the Cairn Lit** (Drift Road), **Free the Frozen** (Blackpine Wood). Once per area reset; not saved |
| **Barrow Door** | Frostgate Mill's yard | Opens once the hound is slain (not the relight) |
| **Town NPCs** | `systems/items/vendor.gd`, `healer.gd`, `gambler.gd`; `strings/world_en.json` | Brannoc, Tova, Old Hessa, Edda (Frostgate). Talking opens their service; **no lines yet** |
| **Hearth-Pot list** | `scripts/ui/inventory_view.gd` `recipe_rows()` | **Recipe discovery is Shipped** (owner's playtest item 4, merged to `main`): `CharacterState.recipes_known` (save v6), `learn_recipe()`, a recipe stoked is a recipe found, only found recipes listed, the list folds (View / Back, R or a click). A v6 save without the field defaults to the three base recipes. Forgings follow from `forgings_known` |
| **Messages** | `hud.show_message()` | One line at the top for a few seconds |
| **Caches** | `overworld.gd` (M4e D6) | Once per area reset. Lore lines are not in yet (M4e D11) |
| **Uniques with story** | `strings/world_en.json` | Mother Ninefrost, Mother Gravelid (hearth-witches who followed the Widow, bible §5) |

Not there: quest steps, a tracker, a journal, a talk panel, barks, act cards, voice playback, recipe groups (Hearth-Pot and Forgings) and a quest that teaches the pot.

---

## 2. Goals and limits

1. **The quest is the story's delivery.** Each act's main quests walk the bible's beats in order; a beat that needs the
   player to *do* something becomes a step, a beat that needs only words becomes talk. *Reason: bible pillar 3, "short
   words, heavy weight".*
2. **Teach by doing, once** (unchanged). Act 1 teaches the core mechanics; later acts teach their act's mechanic (bog
   water, embers, thin ice) in their first quest.
3. **Never stand between the player and the loot loop.** Every mechanic works without its quest (the pot stokes, the
   Whiteout blows, caches open). Quests gate *places* only where the bible needs it (the Barrow Door, the Bore in
   Chapter III).
4. **Once per character** (Decided Q5). With chapters, nothing replays: no quest ever repeats.
5. **One story for every class** (bible §7.2, round 3 Q7): the same quests, with a handful of class lines per act as
   string variants (§8.1).
6. **One home for everything** (AGENTS.md): quests in `data/quests/`, every shown word in `strings/`, voice files keyed
   by the same line ids.

**Not in scope.** Branching dialogue or choices with consequences (the bible has none); timed and escort quests; quest
items in the backpack (story items live in the journal or the Hearth-Pot); lip-sync; cutscenes beyond the act card.

---

## 3. Kinds of quest-like content

| Kind | Repeats | Saved | Shown in |
|---|---|---|---|
| **Main** (the act's beats) | Never | Step and counts | Tracker, journal, map marker, NPC mark |
| **Side** (an NPC's thread, a place's story) | Never | Yes | Tracker when pinned, journal |
| **Zone event** (Shipped) | Every area reset | First completion only (journal tick) | Journal, map marker |
| **Lore find** (one line, Tim's words) | Never | The id | Journal Lore page |
| **Return scene** (bible §8, after Act 3) | Never | Yes | A side quest per Saltwick NPC: "catch them in it" |

---

## 4. The main questline

### 4.1 Act 1, Saltwick Coast (Chapter I, the Clamp): titles LOCKED (bible round 3 Q4)

The act's question: *what is happening on the coast road?* Its turn: *the drag marks all lead north.* Lines: **Owner
writes**; the beat column is the bible's.

| # | Title | Teaches | Giver | Steps | Reward (PROPOSED) | Beat (bible §8) |
|---|---|---|---|---|---|---|
| **1** | **The Quay Pot** | The Hearth-Pot, recipe discovery (Kindle Up, Brighten) | Brannoc (Decided Q3; bible: he made it) | 1) Talk to Brannoc: he gives the pot's use and 4 Soot and 3 Rough Amber (backpack; at his feet if full). 2) Open the pot. 3) Put 3 Soot in, Stoke: **Kindle Up** (out comes Peat). 4) Take the Peat out, put in 3 Rough Amber, Stoke: **Brighten**. 5) Talk to Brannoc | The two recipes; 1 Tallow. **Replaces the shipped `start_chest`** (the same items) for new heroes; old saves keep what they have | One of his quay pots. He talks round where its coal went ("ask the witch") |
| **2** | **The Relief Sledge** | Waypoints, the map, the town portal | Tova | 1) Talk to Tova: the names aboard, "bring back whoever is alive". 2) Reach the wrecked sledges on Drift Road. 3) Touch the Drift Road waypoint. 4) Open a town portal and go back. 5) Tell Tova | 2 stat points (Decided Q6) | The act's hook: the sledge is wrecked and the dead are gone, dragged north. The job stays open (see N1) |
| **3** | **What the Ice Keeps** | Frozen drops and Thaw | First Frozen block picked up, or Hessa's word on reaching Blackpine Wood | 1) Pick up any Frozen block. 2) Buy or find Tinder. 3) Thaw it: **Thaw** learned | Thaw; 2 Tinder | The Rimeblood keeps whole what it closes over (bible §3); Hessa: "Ice keeps what you give it" |
| **4** | **Tallow, Then Soot** | Sockets and Forgings | Brannoc | 1) Buy the 2-socket lancet. 2) Socket Tallow then Soot: **Banked Fire**. 3) Show him | The lancet's price back | A smith's trick. The craft of setting coals in order, which the whole story ends on |
| **5** | **The Sledge Going North** | Strongholds, bosses, relighting | On reaching Frostgate Mill | 1) Reach the mill. 2) Slay the Sledge-Hound (`sledge_hound_slain`). 3) Relight the fire (`frostgate_relit`; Shipped **1 skill point**). 4) Talk to Edda | As Shipped | The first sight of the trade in bodies. The fire is a piece of the sun, though the hero doesn't know it yet. Edda, her frozen sons, the ledger |
| **6** | **The Kept Dead** | Dungeons, generated floors | Edda | 1) Open the Barrow Door. 2) Reach floor 3. 3) Slay the Kept Thane | Small XP | The barrows; the Rimeblood keeps the dead whole |
| **7** | **Skarrow's Table** | A boss with a counter (deny the corpses) | Edda | 1) Enter the Gnawing Hall. 2) Slay Skarrow (`skarrow_slain`). 3) Tell Tova | 1 skill point (Decided Q6) | He eats what the Red Sun is owed: not everything in the cold serves it |
| **8** | **The Drag Marks** | The road out of an act | Tova | 1) Follow the drag marks to Weeping Falls. 2) Reach the Mirewold edge | Opens Act 2's file | The turn: every trail leads north. Hook onward: the Falls Road |

**Q1–Q7 are M4f** (what is Shipped). **Q8 waits for Weeping Falls**, which the content roadmap schedules (the bible
keeps Weeping Falls and the Ice Mine as "later" in Act 1's region, §6). Until then Act 1 ends at Q7 with Tova's word.

**Free the Frozen** (the Blackpine event) stays as the bible has it: freeing the villagers is right, and in Act 4 the
Widow names what it cost. Whether her line changes for a player who never freed them (read from `events_done`) is N8.

### 4.2 Acts 2 to 10: the shape each act's file follows (bible §8; working drafts there)

Each act file has **4 to 6 main quests** (PROPOSED; Act 1 has 8 because it teaches everything): the hook, the act's
mechanic, the town (its fire, its people), the mini boss, the act boss, and the turn that opens the next file. Titles and
lines are drafted when the act is built, from the bible's beats, and go to Tim.

| Chapter | Act | Question (bible) | Main-line spine (PROPOSED steps from the bible's beats) | Story reward |
|---|---|---|---|---|
| I. The Clamp | **2 the Mirewold** † | Where are the dead going? | The roped village on the road; the stilt town's fire; the first Rime-Caller who talks; Old Peatcrown; cut the ropes on the Long Drover | The freed go to the stilt town's fire |
| | **3 the Ashfell** | Why were the Ashfell's fires taken? | The coal-box in a burnt farm; the Ashwife; Harl Soot and his ledger ("We did") | Harl's ledger matches Edda's. Then the four **return scenes** in Saltwick (side quests, §5) |
| | **4 Varrow Glacier** | What is she holding? | Hessa's steps; the Callers' last villages; Brand the Unthawed; **the Widow** (back to back for one phase) | The clamp fails. **Act card; Chapter I ends** |
| II. The Coal Road | **5 the Lashed Fleet** † | Who will give their fire back? | Over the sea ice from the quay; the lightship; the Under-Ice; **Wick** | **Sun-shard 1** |
| | **6 the Warm Dark** | (same) | The buried shard; the Gleaner; **Tallow** | **Sun-shard 2**; the valley's people follow or stay |
| | **7 Gledeholm** | (same) | The forge-city; the Bellows-Wife; **Glede**, who dying says where the fourth went | **Sun-shard 3. Act card; Chapter II ends** |
| III. The Red Sun | **8 the Undervein** | Can it still be mended? | Saltwick's fire burns red; down the Bore; the Sledge-Hound, Kept; **Skarrow, Filled** | |
| | **9 the Kept Holds** † | (same) | The villages at supper; the Long Drover, Kept; **the Climbers** | The Widow found, still holding |
| | **10 the Heart** | (same) | The Valve-Wardens; **the Red Sun**; the operation: a Forging of the three shards in the Hearth-Pot | **The ending; last act card** |
| Endgame | — | — | The missing fourth shard under Saltwick; the Bore's deep caves | The pinnacle (bible §10) |

† A fold point (bible §8): if scope is cut, its quests merge into the neighbouring act's file.

**The finale is a quest step on the recipe system** (PROPOSED): Act 10's last step is `forge: sun_mend`, a Forging of
the three shards in the Hearth-Pot. It appears in the recipe book only when the step opens, so the book that started
with Kindle Up ends with it.

**Chapter turns.** Each chapter's last quest ends on an **act card** and sets the chapter flag (`chapter` in the save,
§8.3). Crossing into the next chapter is that quest, not a menu.

---

## 5. Side quests (PROPOSED; built from the bible's people and places)

### 5.1 Act 1

The side-quest titles below are **working titles**: each gets a web check before it ships (bible §13), and Tim approves
them (N7).

| Working title | Giver / start | Done when | Reward | From the bible |
|---|---|---|---|---|
| **The Drovers' Tally** | Reading the tally board (lore find) | Slay the unique at Drovers' Camp | Gold, a Magic belt | The tally boards are the trade's paper trail (§6) |
| **The Miller's Ledger** | Edda, after the relight (PROPOSED: she sends the hero for it; the shipped sluice cache is where "the miller's ledger waits") | Bring the ledger back to her | 2 stat points (Decided Q6) | Her husband's sales ledger. Nobody reads it aloud until Act 3: Edda keeps it, and the player sees only that it is a list of coal and ships |
| **Hessa's Ice** | Hessa, after Q3 | Gamble once | Gold and 2 Tinder | She would rather talk about what is in the ice (§7.5) |
| **When the White Comes** | First time the Whiteout reaches your zone | Kill a Whiteout elite | 3 Tinder and gold (never a Frozen block: AGENTS.md's rates stand) | The Whiteout is the Widow's ice coming down (§3) |
| **Edda's Sons** (needs Tim, N3) | Edda, after the ledger | Find her sons in the ice | Owner writes | "The Callers froze her sons. She wants her dead" (§7.5) |

### 5.2 Return scenes (after Act 3; bible §8 Act 3)

One short side quest per Saltwick NPC, "caught in it": **Brannoc's tongs, Hessa's steps, Edda's ledger, Tova's first
patients.** Each is a talk step and one find; optional but rewarded (2 stat points across the four, §8.4 and N2).

### 5.3 Per act

3 to 4 side quests per act (PROPOSED), built the same way: an NPC's thread, a place's story, one per act tied to its lore
finds. Two events per act from the event templates (the content roadmap's call).

---

## 6. Recipe discovery and the recipe book

Unchanged rules (Decided Q2, Q7, Q8):
1. A new character knows no recipes.
2. A recipe is learned by a quest reward, by **stoking a correct mix you did not know**, or for Forgings by making one.
3. The **Stoke gives** preview names results for known recipes only; an unknown valid mix says "Stoke to find out".
4. Forgings join the same book as a group.

**Where it is shown.** Shipped: the pot panel's found-recipe list, folded until opened (View / Back, R or a click).
M4f adds two groups (*Hearth-Pot*, *Forgings*), each folded by **X on its header** (Decided Q7). Later: the Journal's
Recipes page.

**Data.** PROPOSED `data/items/recipes.json`: each recipe's id, name key, group and order. The matcher stays code
(`systems/items/hearth_pot.gd`, pure and tested). **Story recipes** (the finale's `sun_mend`) are rows with
`"quest_only": true`: they never discover by stoking, only by their quest step.

**Pierce and Recast.** The bible does not place them. PROPOSED: Pierce is taught in Act 2's stilt town and Recast in Act
3's town, each by that act's first town quest (N5).

---

## 7. Talk, barks, act cards, tracking and the journal

All screens follow the menu frame (`docs/planning/UI_OVERHAUL_SPEC.md` §2–§3), the input rules (`input-and-ui` skill) and
`Player.input_locked`.

**The talk panel** (bible §11; replaces version 1's text box). The NPC's name, the words, a page count. A / click turns
the page, B closes. A recorded line plays if its file exists, and the panel works without one (lines ship before
voices). A town NPC's panel shows (Diablo II's way): **the greeting**, **what they think is happening this act** (one
entry per act, chosen by the save's act), **their own thread** (a side quest's talk), and their **service** (shop, heal,
gamble). A press that closes the panel must not act in the shop it opens.
- **The hero speaks** short lines in the panel too (bible §12: dry, through the mask). Class lines replace the hero's
  where a class variant exists (§8.1).
- **Voice:** files keyed by line id, `assets/voice/<line_id>.ogg` (PROPOSED); a missing file is silence. Who voices whom
  is open (Tim may record). Sound pipeline: the Technical Artist; `SOUNDS.md` gets a voice section.

**Barks** (bible §3, §11). A Leeched in sight now and then says one of its last words over its head ("Shut the door.",
"I'm not cold."): one line, 2 s, at most one on screen, data-driven per family. Cheap, and it carries the story from the
first minute. In **C1** (with the content roadmap), so M4f stays the panel and Act 1's quests.

**Act cards** (bible §11). A still picture and a few lines in an unnamed Saltwick voice, between acts; the last blames the
hero. Shown when an act's last quest completes; skippable; replayable from the Journal. Built in **C1** with Q8, which
ends Act 1.

**Tracker, map markers, NPC marks** (unchanged): the main step top right under the corner map, fading after 10 s; map
markers for the current step; an ember-rune over a giver (not "!" or "?"), designed by the Art Director.

**The Journal tab** (unchanged; key J through `tools/setup_input.gd`, with a pad equivalent): Quests (main and side,
done under a fold, Y pins a side quest), Recipes, Lore, and **Cards** (each act card seen).

---

## 8. Data, code and saves

### 8.1 Quest and line data (PROPOSED)

- **One file per act**, `data/quests/act_1.json` … `act_10.json`, plus `endgame.json`. Ids snake_case. Sketch for Q1:

```json
{
  "the_quay_pot": {
    "kind": "main", "act": 1, "order": 1, "giver": "brannoc", "requires": [],
    "steps": [
      {"id": "talk",   "on": "talk", "target": "brannoc", "lines": "quay_pot_give",
       "gives": [{"item": "cinder:soot", "n": 4}, {"item": "gem:amber_rough", "n": 3}]},
      {"id": "open",   "on": "open_panel", "target": "pot"},
      {"id": "kindle", "on": "stoke", "target": "kindle_up"},
      {"id": "bright", "on": "stoke", "target": "brighten"},
      {"id": "back",   "on": "talk", "target": "brannoc", "lines": "quay_pot_done"}
    ],
    "reward": {"recipes": ["kindle_up", "brighten"], "items": [{"item": "cinder:tallow", "n": 1}]}
  }
}
```

- **Events (`on`)**: `talk`, `reach`, `waypoint`, `kill`, `pickup`, `stoke`, `forge`, `event_done`, `lore`, `portal`,
  `open_panel`, `flag`. Shipped flags keep their meaning (Q5 completes on `flag: sledge_hound_slain` and
  `frostgate_relit`, Q7 on `skarrow_slain`); the relight point stays in `zones.json`.
- **Lines**: `strings/talk_en.json` holds every line by id; a talk entry is an ordered list of ids
  (`quay_pot_give: [brannoc_qp_1, hero_qp_1, brannoc_qp_2]`). **Class variants**: `hero_qp_1@hearthkeeper` replaces
  `hero_qp_1` for that class when it exists. **Per-act town talk**: `brannoc_act_1`, `brannoc_act_2` … chosen by the
  save's act.
- **Barks**: `data/enemies/*.tres` gets a `barks` list of line ids (Systems: the only change to `EnemyDef`).
- **Rewards**: XP, gold, skill and stat points, fixed items, recipes, flags, and **story items** (Sun-shards), which go
  to `CharacterState.story_items`, never the backpack. Never Frozen, never a drop-table roll.

### 8.2 Code (PROPOSED)

- **`systems/quests/quest_book.gd`** (`class_name QuestBook`): pure, no nodes; `handle(state, event, arg)` returns the
  changes. Unit-tested like `Rules`.
- The Overworld raises one `quest_event(kind, arg)` at each place it already handles that thing.
- **`talk_panel.gd`**, **`act_card.gd`**, the tracker and the Journal tab are UI; barks are a pooled label in the
  combat-feel style (visual only).
- Nothing in combat or loot changes. The drop roll, the Forging matcher and the Barrows generator stay pure.

### 8.3 Save v6 → v7 (PROPOSED)

| Field | v7 |
|---|---|
| `quests` | Unchanged flags; quest-done ids join it |
| `quest_steps` | quest id → {"step", "counts"} for quests in progress |
| `chapter`, `act` | The story position (1, 1 for a new hero); drives town talk and the act cards. **Not** `Tuning.world_tier` (N9) |
| `tracked` | The pinned side quest, or "" |
| `story_items` | Sun-shards and other story items, by id |
| `lore_found`, `cards_seen`, `events_done` | Ids |
| `ui_folds` | Folded group ids (or the settings file) |

**Migration** (from the 2026-12-02 review, with the new ids): recipes as v6 already has them (Shipped default); progress
inferred **per flag** (`sledge_hound_slain` → Q1–Q4 done, Q5 at the relight; `frostgate_relit` → Q5 done;
`skarrow_slain` → Q6 and Q7 done); inferred quests pay their **points**, not items or XP (the relight point is already
paid); `chapter` 1, `act` 1. New fixtures for each flag case; a new `test_saves_v7`. Agent runs never touch
`user://saves/`. If PR #20 or another branch takes v7 first, this is v8 with the same rules.

### 8.4 Points and XP (Systems & Balance)

Plan §4.1: 6 skill and 10 stat points from quests in the whole game. Act 1's share is Decided (Q6): 2 skill, 4 stat. Over
ten acts (Decided N2), keeping §4.1's totals and putting points on the story's big turns:

| Act | Skill | Stat |
|---|---|---|
| 1 | 2 (the relight, Skarrow's Table) | 4 (The Relief Sledge, The Miller's Ledger) |
| 3 | 1 (Harl Soot: "We did") | 2 (the return scenes) |
| 4 | 1 (the Widow) | — |
| 6 | — | 2 (Tallow) |
| 7 | 1 (Glede: Chapter II ends) | 2 |
| 8 | 1 (Skarrow, Filled) | — |
| **Total** | **6** | **10** |

Acts 2, 5, 9 (the fold points †) and 10 give items and recipes, not points (Act 10's reward is the ending), so a cut
scope keeps the totals.

**XP** (N6): quest XP is **carved out of** the plan's events line (§7's sum is unchanged), at most 3% of an act's XP sum, set in each act file and
checked by the bench. In Act 1 that keeps §7's "level 11 only on a full clear". The level bands are the content
roadmap's (its redo proposes Chapter I 1–40, II 40–52, III 52–62, endgame 62–70), not this plan's.

---

## 9. Milestones

**M4f: quests, talk and the journal** (Decided Q1: its own milestone, first in the content track). Slices:

| Slice | Scope | Tests | Owner check |
|---|---|---|---|
| **Q-1** | `QuestBook`, the event list, `data/quests/` schema, `strings/talk_en.json` and quest strings, save v7 and migration | Unit tests per event kind; `test_saves_v7` | None (nothing visible) |
| **Q-2** | The recipe groups (Hearth-Pot, Forgings) with X on a header, the "Stoke to find out" preview, `recipes.json` (discovery itself is Shipped) | The preview hides unknown results | Open the pot: two groups; fold one with X |
| **Q-3** | The talk panel (pages, per-act town talk, voice slot), the tracker, NPC marks, map markers | Input-lock: closing the panel never buys or stokes; a missing voice file is silence | Talk to Brannoc and Tova on a pad and with the mouse |
| **Q-4** | Act 1 Q1–Q7 as data, with **placeholder lines marked as drafts** until Tim writes them | A road bot from a new hero to Skarrow completes every main step | The full run: does each quest teach what it says? Time it |
| **Q-5** | The Journal tab (Quests, Recipes, Lore; the Cards page waits for C1) | Tab and fold navigation by pad | Find a recipe and a lore line |
| **Q-6** | Act 1 side quests and Tim's lines in place of placeholders | Each side quest completes in a test | Are the side quests worth the walk? |

**Cut order:** side quests beyond two → NPC marks → the Journal tab (keep the pot's collapsible list). **Never cut:** The
Quay Pot, recipe discovery, the talk panel, save migration.

**After M4f** (the content roadmap's order, PR #15): C0 (one new creature) → **C1, Act 1 complete**: Weeping Falls, the
Ice Mine, Q8 The Drag Marks, **barks** for the Leeched (at most one on screen, data per family) and **the act card** →
C2–C10, one per bible act, each adding `act_N.json`, its town talk, its barks and its card → E1, E2, the endgame and the
missing shard's quest.

---

## 10. What's decided and what's open

**Decided (owner, 2026-12-01), kept:** Q1 M4f its own milestone, first; Q2 unknown recipes stoke and teach; Q3 Brannoc
gives the pot; Q4 Tallow Then Soot is main-line; Q5 once per character; Q6 Act 1 gives 2 skill and 4 stat points; Q7 X
folds a recipe group; Q8 old saves keep the three base recipes; Q9 NPCs speak before their service (refined by N4).

**The old story questions** (version 1's eleven) are answered by the bible: who the hero is to Saltwick (§7.1), why
they carry the pot (§3), each NPC's want (§7.5), the hound, the barrows and Skarrow (§7.6), how much of the Widow Act 1
shows (§8), the act's end and hook (§8), the quest titles (round 3 Q4), the hook into Act 2 (§8), and the chapter turn
(§8). Dropped. Version 1's Q10–Q13 are replaced by N2, N5 and N6.

**Decided (owner, 2026-12-02): N1–N9 "All as recommended".**

| # | Question | Decision (owner, 2026-12-02) |
|---|---|---|
| **N1** | The relief sledge: is anyone aboard alive, and when does Tova's job close? | **Nobody alive in Act 1; the job closes in Act 2** when the hero cuts the roped village free and finds one name from Tova's list among them. Keeps "bring back whoever is alive" a promise the story keeps |
| **N2** | Quest points over ten acts (§8.4): keep §4.1's totals of 6 skill and 10 stat on the big turns, as in the table? | **Yes, as the table** |
| **N3** | Add "Edda's Sons" (find her frozen sons) as an Act 1 side quest, or keep her sons for later? | **Keep them for Act 4**, where the Callers' frozen villages are; in Act 1 she only asks. It pays off the Widow's cost |
| **N4** | Q9 refined: town NPCs talk the Diablo II way (greeting, this act's view, their thread, then the service) in a paged panel with voice, instead of "1–4 lines then the service"? | **Yes** (the bible's §11) |
| **N5** | Pierce in Act 2's stilt town and Recast in Act 3's, each taught by a town quest? | **Yes** |
| **N6** | Quest XP carved out of the events line, at most 3% of an act's XP? | **Yes** |
| **N7** | The Act 1 side quests as working titles (The Drovers' Tally, The Miller's Ledger, Hessa's Ice, When the White Comes), each web-checked before it ships? | **Yes** |
| **N8** | Does the Widow's Act 4 line change for a player who never did Free the Frozen? | **No**: she names the cost either way (it is the Callers' work she means); no story branches |
| **N9** | The shipped world tiers (`Tuning.world_tier` replays Act 1's zones at levels 39+ and 60+): retire the replay from the story path now that chapters are new lands? | **Yes, retire it**; the content roadmap (PR #15) owns the change and whether it survives as an endgame difficulty |

**Owner writes** (not questions, but waiting on Tim): Act 1's lines for Q1–Q7 and the four NPCs' Act 1 town talk; the
lore finds (the beacon, the drovers' tally board, the miller's ledger, the Hollow Pine's post); the act cards when their
acts come; who voices whom. Agents draft placeholders from the bible's voice guide, marked as drafts.

---

## 11. Risks

| Risk | Guard |
|---|---|
| A quest bug eats or doubles a skill point | `QuestBook` unit tests; the relight point stays in `zones.json` |
| The migration hides recipes or points from the owner's save | `test_saves_v7` on every flag fixture; the owner's save is never touched |
| Lines lag the build | Placeholders marked as drafts; the panel and voice slots work without final lines or audio |
| Voice files grow the repo | Ogg, short lines; revisit storage with the VAT question (AGENTS.md) |
| Barks become noise (C1) | One on screen, a cooldown per family, an owner check in C1 |
| The act count changes under the quest files | One file per act; fold points carry no points |
| Names drift from the bible | The Narrative Lead's review gate; PR #20 does the rename |
