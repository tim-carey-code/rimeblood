# M4f results: Act 1's quests and the talk panel

Date: 2026-12-02. Built on branch `claude/project-thread-inwz0p` from `main` at `34cff7b`, for one PR to Tim. Godot
4.7.2-stable. Built and checked by agents, **headless with dummy audio**: no gamepad in hand, no GPU numbers, no sound.
Not yet played by Tim. **Every line of dialogue is a placeholder** drafted from the story bible's voice guide (§7.5,
§12) and tagged DRAFT in the game: Tim writes the final words.

Scope: slices Q-1 to Q-4 of `docs/planning/QUESTS_PLAN.md` §9 (decisions Q1-Q9 and N1-N9, all approved), on the story
bible v1 (`docs/story/STORY_BIBLE.md`, which wins where the two differ). Q-5 (the Journal tab) and Q-6 (Act 1's side
quests and Tim's lines) are not in this PR; see [Not done](#not-done).

## What was built

### 1. The quest book and save v7 (Q-1)
- **Quests are data**: `data/quests/act_1.json`, one file per act. Each quest has a giver, `requires`, an optional
  `start` (events that begin it), ordered steps (`on` an event kind, a `target`, a `talk` conversation, `gives` items)
  and a reward. Shown text: titles and the tracker's step lines in `strings/quests_en.json`.
- **`QuestBook`** (`systems/quests/quest_book.gd`) is pure: `handle(state, kind, tags)` takes one event, moves the
  hero's quests on, pays rewards and returns the changes; `refresh(state)` starts what should be running. The event
  kinds: talk, reach, near, waypoint, portal, kill, pickup, buy, stoke, forge, open_panel, event_done, flag.
- **Rules.** A later step's event completes the steps before it (a thaw means you had the block and the Tinder). A talk
  step is never skipped, and counts only when it is the current step. A flag step is done if the flag was set before
  the quest began (so killing Skarrow before the Kept Thane still counts once Skarrow's Table opens). Once per character
  (Decided Q5): a done quest never starts again. Rewards never give a Frozen block or a drop roll.
- **The Overworld raises the events** where it already handles each thing (`Overworld.quest_event`): zones entered,
  waypoints touched, the town portal home, kills (a unique's title id), pick-ups and buys (`QuestBook.item_tags`), the
  pot's stoke, a Forging formed, the pot opened, a zone event won, and one flag event for each Shipped flag
  (`sledge_hound_slain`, `frostgate_relit`, `skarrow_slain`). Quest messages queue on the message line.
- **Save version 7** (`CharacterState`): `quest_steps`, `chapter` and `act` (1 and 1: they choose each person's view of
  the act), `tracked`, `story_items`, `lore_found`, `cards_seen`, `events_done`, `ui_folds`. The v6 to v7 migration
  infers Act 1 from the flags (QUESTS_PLAN §8.3): the hound slain means Q1-Q4 are done and Q5 waits at the relight; the
  relight means Q5 is done; Skarrow slain means Q6 and Q7 are done. Inferred quests pay their points (2 stat for The
  Relief Sledge, 1 skill for Skarrow's Table), never items, gold, XP or recipes. A hero who opened the start chest is not
  given Brannoc's kit again.
- **A new hero has no start chest** in the world: The Quay Pot's first talk gives the same kit (4 Soot, 3 Rough Amber;
  the Tallow comes as its reward). The M1 strip keeps its chest.

### 2. The recipe book's groups (Q-2)
- `data/items/recipes.json` holds each Hearth-Pot recipe's name key, group and order; the matcher stays code.
- Open, the pot's recipe book shows two groups, **Hearth-Pot** and **Forgings**, each under a header that X or A on it
  (it is a cursor stop) or a click folds (Decided Q7). Folds are saved with the hero.
- The "Stoke gives" line names a result only for a recipe the hero has found; a mix that makes one not found yet says
  "Stoke to find out" and lights nothing (QUESTS_PLAN §6 rule 3).

### 3. The talk panel, its voice slot and the tracker (Q-3)
- **`TalkPanel`** (`scripts/ui/talk_panel.gd`): the speaker's name, the words, a page count and a DRAFT tag for any line
  Tim has not signed off (`data/quests/talk.json` "final", empty for now). A quest conversation plays first; then the
  person's greeting over **Talk** (what they think is happening in the save's act), **their service** (Trade, Rest and
  trade, Gamble) and **Leave**: Diablo II's way (N4). When one quest conversation ends and the same person has the next
  one (Brannoc's "show me" then his lancet), it follows at once. The hero speaks his own short lines.
- **Buttons.** A turns the page or chooses, the d-pad picks, B closes; a click turns the page or chooses, a click
  outside closes. The panel locks the hero, and gives the buttons back only once every button is let go, so its B never
  dodges and the A that chooses Trade buys nothing (`Player.input_locked`).
- **Voice slot.** A page plays `assets/voice/<line id>.ogg` when that file exists and is silent when it does not
  (`assets/voice/README.md`, `docs/SOUNDS.md` "Voices"). A class line `<id>@<class>` replaces a line when it exists.
- **The tracker** (`scripts/ui/quest_tracker.gd`): the tracked main quest's title and step under the corner map; it
  shows when the step changes or a zone is entered, fades after 10 s, and the map button shows it again.
- **The ember mark**: a placeholder ◆ before the name of a person with a quest conversation waiting, until the Art
  Director's rune.

### 4. Act 1's quests 1-7 (Q-4)
Titles are the bible's (locked, round 3 Q4). Lines are drafts.

| # | Quest | Steps as built | Reward |
|---|---|---|---|
| 1 | The Quay Pot | Brannoc (gives 4 Soot, 3 Rough Amber), open the pot, stoke Kindle Up, stoke Brighten, show Brannoc | Kindle Up and Brighten, 1 Tallow |
| 2 | The Relief Sledge | Tova's job, a wrecked sledge on Drift Road, the Drift Road waypoint, a town portal home, tell Tova | 2 stat points |
| 3 | What the Ice Keeps | Starts on the first Frozen block or on reaching Blackpine Wood (Hessa's line); pick up a block, buy or find Tinder, thaw | Thaw, 2 Tinder |
| 4 | Tallow, Then Soot | Brannoc, buy his 2-socket lancet, socket Tallow then Soot (Banked Fire), show him | 150 gold (the lancet's price) |
| 5 | The Sledge Going North | Starts at Frostgate Mill; the hound, the relight, Edda | The relight's Shipped skill point |
| 6 | The Kept Dead | The Barrow Door, the third floor, the Kept Thane | 200 XP |
| 7 | Skarrow's Table | The Gnawing Hall, Skarrow, tell Tova | 1 skill point |

Act 1 thus gives 2 skill points (the relight, Skarrow's Table) and 2 of its 4 stat points (The Relief Sledge; the other 2
are The Miller's Ledger, a side quest in Q-6), as Decided Q6. Quest XP (N6) is carved out of the events line: The Kept
Dead's 200 XP came from Keep the Cairn Lit (260 to 160) and Free the Frozen (520 to 420), so Act 1's full-clear sum is
unchanged and quest XP is under 1% of the act's 23,100.

## Tests

Four new tests, and two existing ones updated (talking now opens the panel before the shop; the pot no longer names an
unknown recipe's result):

- `tools/tests/test_quests.tscn` (41 checks): the data and every rule above, each event kind, rewards, a full backpack.
- `tools/tests/test_saves_v7.tscn` (14 checks): the v6 fixtures (`tools/tests/fixtures/save_v6_*.json`, written by the
  v6 code), the v1-v5 chain, a migrated hero loaded in the world.
- `tools/tests/test_talk.tscn` (23 checks): the panel on the tests' private pad and with the mouse.
- `tools/tests/test_act1.tscn` (40 checks): a new hero through all seven quests by the world's own hooks (foes fall at
  once; the fight tests fight them). This stands in for the plan's road bot: it does not walk the roads.
- `tools/tests/test_town_events.tscn` and `tools/tests/test_ui_check.tscn`: updated as above.

Full run (`tools/run_tests.sh`, cloud container): 2,313 checks in 54 steps. `test_perf`'s 140-enemy crowd CPU budget
failed (7.0 ms against 6), as it does on `main` in cloud containers (6.9 ms there before this work). `test_edge` once had
one frame of 38 ms on the way back under the full run's load; it passed twice on its own. Three save checks that pinned
version 6 or exact quest flags were updated for v7 (`test_saves_v6`, `test_saves_world`) and pass. The four new tests and
the touched ones were run again after the last change (179 checks, all pass).

## Not done
- **Q-5, the Journal tab** (Quests, Recipes, Lore; Cards in C1): next, before or with the side quests. The pot's book
  holds the recipes meanwhile.
- **Q-6, Act 1's side quests** (The Drovers' Tally, The Miller's Ledger, Hessa's Ice, When the White Comes; working
  titles, N7) and the lore finds: they wait on Tim's words. The Miller's Ledger carries Act 1's other 2 stat points.
- **Map markers** for the current step, and the Art Director's ember rune (a ◆ stands in).
- **Voices**: none recorded; the slot is there.
- **Class lines**: the lookup works (`<id>@<class>`), but only the Leechwright exists.
- **Q8 The Drag Marks, barks and the act card**: C1, with Weeping Falls (as planned).

## Deviations and open decisions
- **Brannoc opens Tallow, Then Soot with a talk** (the plan's steps start at "buy the lancet"): the player needs to be
  told to buy it and in what order to socket. Recommendation: keep.
- **The Kept Dead and Skarrow's Table have no opening talk.** Edda's last line in The Sledge Going North sends the hero to
  the barrows, and Skarrow's Table opens with a hero line ("Something deeper down is eating the dead.") when the Thane
  falls. Recommendation: keep; Tim may prefer Edda to give Skarrow's Table in person (one more walk back).
- **"Reach the wrecked sledges"** counts any of Drift Road's wrecked sledges (within 6 m): there is no single relief-sledge
  wreck on the road yet. A marked wreck can come with the Drift Road dressing (S3).
- **What the Ice Keeps** starts with Hessa's line as a message, not a talk in town (the plan: "Hessa's word on reaching
  Blackpine Wood").
- **Event XP carved** (N6): the cairn 160, the frozen 420. Tell me if the events now feel thin.
- **The lines.** Every line is a placeholder in the bible's voice; four reuse the bible's own draft lines (Brannoc's "Nine
  winters", Hessa's "Ice keeps what you give it", Edda's "Why does she leave the fire?"). Tim rewrites them; once he
  signs a line off it goes in `data/quests/talk.json` "final" and loses its tag.
