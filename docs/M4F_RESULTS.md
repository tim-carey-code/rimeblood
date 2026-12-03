# M4f results: Act 1's quests and the talk panel

Date: 2026-12-02. Built on branch `claude/project-thread-inwz0p` from `main` at `34cff7b`, for one PR to Tim. Godot
4.7.2-stable. Built and checked by agents, **headless with dummy audio**: no gamepad in hand, no GPU numbers, no sound.
Not yet played by Tim. **Every line of dialogue is a placeholder** drafted from the story bible's voice guide (§7.5,
§12) and tagged DRAFT in the game: Tim writes the final words.

Scope: slices Q-1 to Q-5 of `docs/planning/QUESTS_PLAN.md` §9 (decisions Q1-Q9 and N1-N9, all approved), with the map
markers and the ember rune over people's heads (added the same night, owner's go: "start 1, 2, and 4"), on the story
bible v1 (`docs/story/STORY_BIBLE.md`, which wins where the two differ). Q-6 (Act 1's side quests and Tim's lines) is not
in this PR; see [Not done](#not-done).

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
  given its kit again (the wreck's coals, Brannoc's amber).
- **A new hero has no start chest** in the world: the same kit comes from the relief sledge's wreck (4 Soot, 1 Tallow)
  and Brannoc's first talk (3 Rough Amber). The M1 strip keeps its chest.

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
- **The ember rune** over a person with a quest conversation waiting: a billboard over their name that breathes slowly
  (`Overworld._update_npc_marks`); the name warms to ember too. It is `UiSkin`'s new `ember_rune` slot (a stave through a
  pointed ember, two feet like firedogs, a spark above; not "!" or "?"), drawn in code as a placeholder until the Art
  Director's PNG goes in `assets/ui/` (`assets/ui/README.md` lists it).

### 3b. The Journal and the map markers (Q-5)
- **The Journal tab** (`scripts/ui/journal_view.gd`): the menu's fifth tab, between Skills and Options; J opens and
  closes it, and on the pad it is Start then LB / RB. Three pages, turned by LT / RT or a click on their names:
  - **Quests**: the running main quests, the side quests ("None yet" until Q-6) and the done ones under a "Done (n)" fold
    (A or a click). The right side shows the chosen quest: who gave it, Running / Tracked / Done, the steps reached so
    far (ticked, the current one marked), never the steps ahead, and the reward.
  - **Recipes**: the Hearth-Pot recipes and the Forgings found, each with what it makes (a Forging: its order, the
    sockets and bases, the level it then needs), and how many are left to find.
  - **Lore**: the lore found. Empty until Tim's lore lines (Q-6).
  - Cards waits for C1 with the act cards.
- **Pinning**: A on a running quest tracks it (the tracker and the map marker follow); A again stops. Saved with the hero
  (`CharacterState.tracked`, already in save v7). With nothing pinned the tracker keeps the lowest main quest.
- **Map markers**: the ember rune on both maps marks the tracked quest's current step. Each step's `where` in
  `data/quests/act_1.json` says where it happens (a zone, and a place, an obstacle or a unique in it). In the step's
  zone the rune sits on the place (Brannoc, the nearest wrecked sledge, the waypoint, the hound's yard, the mill fire,
  the Kept Thane, Skarrow). From any other zone it sits on the edge or stair that leads there, labelled "the way on" on
  the full map (`Overworld.next_zone` walks every zone's edges and stairs). Off the corner map it rides the rim, pointing
  the way. Steps done in a screen (the pot, sockets, a portal) have no marker.

### 4. Act 1's quests 1-7 (Q-4)
Titles are the bible's (locked, round 3 Q4). Lines are drafts.

| # | Quest | Steps as built | Reward |
|---|---|---|---|
| 1 | The Relief Sledge | Tova's job, a wrecked sledge on Drift Road (its coals: 4 Soot, 1 Tallow), the Drift Road waypoint, a town portal home, tell Tova | 2 stat points |
| 2 | The Quay Pot | Brannoc (gives 3 Rough Amber), open the pot, stoke Kindle Up, stoke Brighten, show Brannoc | Kindle Up and Brighten |
| 3 | Tallow, Then Soot | Straight after: Brannoc (gives his 2-socket lancet), socket Tallow then Soot (Banked Fire), show him | The lancet |
| 4 | What the Ice Keeps | Starts on the first Frozen block or on reaching Blackpine Wood (Hessa's line); pick up a block, buy or find Tinder, thaw | Thaw, 2 Tinder |
| 5 | The Sledge Going North | Starts at Frostgate Mill; the hound, the relight, Edda | The relight's Shipped skill point |
| 6 | The Kept Dead | The Barrow Door, the third floor, the Kept Thane | 200 XP |
| 7 | Skarrow's Table | The Gnawing Hall, Skarrow, tell Tova | 1 skill point |

Act 1 thus gives 2 skill points (the relight, Skarrow's Table) and 2 of its 4 stat points (The Relief Sledge; the other 2
are The Miller's Ledger, a side quest in Q-6), as Decided Q6. Quest XP (N6) is carved out of the events line: The Kept
Dead's 200 XP came from Keep the Cairn Lit (260 to 160) and Free the Frozen (520 to 420), so Act 1's full-clear sum is
unchanged and quest XP is under 1% of the act's 23,100.

## Tests

Five new tests, and two existing ones updated (talking now opens the panel before the shop; the pot no longer names an
unknown recipe's result):

- `tools/tests/test_quests.tscn` (41 checks): the data and every rule above, each event kind, rewards, a full backpack.
- `tools/tests/test_saves_v7.tscn` (14 checks): the v6 fixtures (`tools/tests/fixtures/save_v6_*.json`, written by the
  v6 code), the v1-v5 chain, a migrated hero loaded in the world.
- `tools/tests/test_talk.tscn` (23 checks): the panel on the tests' private pad and with the mouse.
- `tools/tests/test_journal.tscn` (36 checks): the ember rune (its slot, who has it and when it moves), the map marker
  (a place here, none for a screen step, the way out to another zone, both maps, the walk between zones), and the
  Journal on keys, mouse and pad (J, the steps reached and never ahead, pin and unpin, the saved pin, the fold, Recipes,
  Lore).
- `tools/tests/test_act1.tscn` (40 checks): a new hero through all seven quests by the world's own hooks (foes fall at
  once; the fight tests fight them). This stands in for the plan's road bot: it does not walk the roads.
- `tools/tests/test_town_events.tscn` and `tools/tests/test_ui_check.tscn`: updated as above.

Full run (`tools/run_tests.sh`, cloud container): 2,313 checks in 54 steps. `test_perf`'s 140-enemy crowd CPU budget
failed (7.0 ms against 6), as it does on `main` in cloud containers (6.9 ms there before this work). `test_edge` once had
one frame of 38 ms on the way back under the full run's load; it passed twice on its own. Three save checks that pinned
version 6 or exact quest flags were updated for v7 (`test_saves_v6`, `test_saves_world`) and pass. The four new tests and
the touched ones were run again after the last change (179 checks, all pass).

After the Journal, the map markers and the rune (the same night): full run 2,353 checks in 55 steps, only `test_perf`'s
crowd CPU budget failing (7.3 ms against 6), as on `main` in the cloud. `test_ui_frame` now expects five tabs; `test_talk`
and `test_saves_v7` check the rune instead of the old ◆. Shots: `tools/capture/capture_m4f.tscn`.

## Not done
- **Q-6, Act 1's side quests** (The Drovers' Tally, The Miller's Ledger, Hessa's Ice, When the White Comes; working
  titles, N7) and the lore finds: they wait on Tim's words. The Miller's Ledger carries Act 1's other 2 stat points.
- **The Art Director's ember rune**: a code-drawn placeholder stands in (the `ember_rune` slot).
- **The Journal's Cards page**: C1, with the act cards.
- **Voices**: none recorded; the slot is there.
- **Class lines**: the lookup works (`<id>@<class>`), but only the Leechwright exists.
- **Q8 The Drag Marks, barks and the act card**: C1, with Weeping Falls (as planned).

## Deviations and open decisions
- **Owner playtest fixes (2026-12-02).** Quest news while the menu is open (a stoke in the pot) shows on the menu's own
  message line, one after another, instead of on the HUD's line behind it; every step reached now says the next step
  ("The Quay Pot: Stoke 3 Rough Amber..."). Tallow, Then Soot: a new hero has no gold, so Brannoc gives the 2-socket
  lancet in his talk (owner's choice) and the 150 gold refund is gone. A quest's `gives` can hold a piece of equipment
  (`["equip", base, rarity, level, sockets]`). Then Tim reordered the opening (owner, 2026-12-02): **the road first**.
  Tova's The Relief Sledge is quest 1; the relief sledge's wreck holds its coals (4 Soot, 1 Tallow); back in town
  Brannoc teaches the pot with them (The Quay Pot, adding 3 Rough Amber for Brighten) and gives the lancet straight
  after (Tallow, Then Soot), so the hero comes back about level 3-4 and Banked Fire (level 4, Tallow's) is wearable then
  or soon after. A stoke step whose recipe the hero already found (the pot is open from the start) is caught up. Gives
  say who gave them ("Brannoc the smith gives you...") or "In the wreck: ...".
- **Quest-line audit (2026-12-02, before the owner's full run).** Every step walked in order for reachability and for
  text that matches what happens. Fixed: (1) **The Sledge Going North starts when Tova closes The Relief Sledge**
  (her last words point up the road; giver Tova), not only on reaching the mill, so after the lancet the tracker and
  the map's rune lead north instead of "Nothing on the road for now"; reaching the mill still starts it. (2) **Home by
  any way**: The Relief Sledge's "go back" step takes a portal, the waystone or the road home (event `home`), and is
  `current_only` (going home early skips nothing); before, a hero who took the waystone home had to walk out and open a
  portal before Tova would talk. (3) **A Forging already made** counts for Tallow, Then Soot (a hero who bought
  Brannoc's stock lancet and socketed early was stuck). (4) **A named kill is kept** (`slain_<title>` in the quest
  flags), so the Kept Thane slain before Edda sent you down still counts (before, the hero had to reset the area and
  kill him again). Plan change for the owner: QUESTS_PLAN §4.1 has Q5 start on reaching the mill.
- **Owner's answers to the audit (2026-12-02).** Banked Fire and Tallow need **level 3** (were 4), so Brannoc's lancet is
  wearable when a hero comes home from the Whale Strand (the road bot: level 3-4 there); Tallow now drops from item
  level 1. The first Frozen block stays a 4% drop (no guarantee). Tova's view changes once The Relief Sledge is done
  (talk.json `town.<npc>.after`, `QuestBook.town_lines`). Hessa gives her quest in person (below).
- **Brannoc opens Tallow, Then Soot with a talk** (the plan's steps start at "buy the lancet"): he gives the lancet and
  says in what order to socket. Recommendation: keep.
- **The Kept Dead and Skarrow's Table have no opening talk.** Edda's last line in The Sledge Going North sends the hero to
  the barrows, and Skarrow's Table opens with a hero line ("Something deeper down is eating the dead.") when the Thane
  falls. Recommendation: keep; Tim may prefer Edda to give Skarrow's Table in person (one more walk back).
- **"Reach the wrecked sledges"** counts any of Drift Road's wrecked sledges (within 6 m): there is no single relief-sledge
  wreck on the road yet. A marked wreck can come with the Drift Road dressing (S3).
- **Step lines fit where you stand** (owner playtest, 2026-12-03: "I'm already at a waystone"). A step may have a
  `quest_<id>_<step>@waystone` line, which the tracker and the step news show while the hero stands within 12 m of a
  waystone he has found, out of town (`Overworld.step_line`). The Relief Sledge's way home: "use the waystone" there,
  "a found waystone or a town portal takes you" elsewhere.
- **Independent review fixes (2026-12-03).** The talk panel owns its buttons: Escape or Start closes it and opens nothing,
  and J, I, C, K and View open nothing over it (`GameMenu._talking`, the map's guard; `test_talk`). A saved step past a
  quest's end (Tallow, Then Soot lost a step and What the Ice Keeps gained two under save v7) goes to the last step,
  and a quest the act no longer has is dropped (`QuestBook._check_saved_steps`). Arriving at a waystone by travel
  counts as touching it. The playtest has its own slot, `tools/play.sh quests` (`user://saves/m4f/`), so it never
  shares `road`'s with PR 23's timed run. Not changed: the socket order is already in Brannoc's line and the tracker.
- **What the Ice Keeps: Hessa in person** (owner, 2026-12-02; was a message on reaching Blackpine). It runs once The
  Relief Sledge is done (or on a first block or Blackpine), opens with her talk and ends by showing her the thawed item.
  A block already in the pack counts when she asks. Finding the block is a `background` step: the tracker leads with
  the road north meanwhile (`QuestBook.tracked`). The block stays a 4% drop.
- **Pinning any running quest, main ones too** (the plan: "Y pins a side quest"): with no side quests yet, and Q2 and Q3
  often running at once, the player can choose which the tracker and the marker follow. A pins (the pad's Y is not a
  menu button yet). Recommendation: keep.
- **One marker, the tracked quest's**, not one per running quest: the map stays readable; the Journal switches it.
- **The marker leads by walking** (edges and stairs), not by waypoint or portal, even when a waypoint is quicker.
- **Event XP carved** (N6): the cairn 160, the frozen 420. Tell me if the events now feel thin.
- **The lines.** Every line is a placeholder in the bible's voice; four reuse the bible's own draft lines (Brannoc's "Nine
  winters", Hessa's "Ice keeps what you give it", Edda's "Why does she leave the fire?"). Tim rewrites them; once he
  signs a line off it goes in `data/quests/talk.json` "final" and loses its tag.
