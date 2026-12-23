# C1 results: the first act, walked end to end

Date: 2026-12-22/23. Built on the combined branch `c1/combined` (`main` `3f2868c` plus every C1 PR below; the runs
below are at the code head `eb1f98b`, this doc committed on top of it), Godot 4.7.2-stable. Built and checked by agents, **headless with dummy audio**: no gamepad in hand, no
GPU numbers, no sound, and nobody has judged the feel. Those are Tim's checks ([PLAYTEST.md](PLAYTEST.md)). Nothing
here is merged to `main` yet. All shown dialogue stays DRAFT until Tim writes the final words (`strings/talk_en.json`).

Scope: the C1 pipeline [brief](planning/briefs/C1_BRIEF.md) — the world events framework and The Sealed Cutters
redesign, the Skarrow balance pass, the signature drop rates, the Cutters side quest, the Falls Road bench, the
Act 1 road bot and the docs refresh. Every piece ships as its own reviewed PR; this doc is the record of the whole.

## What shipped (the PRs)

| PR | Branch | What |
|---|---|---|
| #3 | `fix/godot-env` | `tools/setup_mixamo.sh` works without a Godot on PATH in both import modes (a `need_godot` guard), so a builder with only Blender can fetch and split clips. `tools/play.sh` and `tools/run_tests.sh` honour `GODOT=`. Tools only. |
| #4 | `claude/project-thread-suufgj` | The world events framework (the event box, prompts that follow the device, the ice click fix, freed cutters who fight beside the hero, the Rime-Warden) and The Sealed Cutters redesign; the cairn, Free the Frozen and The Lowering on the same framework. M1 and M2's rescues each have a visible start, and an event started by a hit counts as struck. |
| #5 | `claude/project-thread-7tmqfc` | The Skarrow balance pass: every cold number x0.9, the Small Blood Draught 40 -> 60, the practice hero's real 55 Defence, the sweeps and [SKARROW_BALANCE_PASS.md](planning/SKARROW_BALANCE_PASS.md). **Numbers PENDING Tim; recommendation: approve as proposed.** |
| #6 | docs/c1-pipeline | The C1 docs refresh: the brief's sections truthed against what was built, the pipeline's sign-off rows, the Mixamo rule's raw-or-retargeted wording, the TRELLIS image sign-off. |
| #7 | docs/cutters-side-quest (stacked on #6) | The Cutters becomes the Ice Mine's side quest: Tova hears of it after Skarrow's Table, Hessa's marks lead there, the reward sits at the side-quest scale (150 gold placeholder, 2 Tinder). Quest tests join the Act 1 list. |
| #8 | docs/signature-drops | The signature drop table, how the roll works, and **the rate recommendation, PENDING Tim**: keep 10% named uniques / 20% bosses (15%/25% if the playtest reads thin). |
| #9 | `c1/falls-bench` | The Falls Road's agent bench mode (`--falls`: both sides of the mill-head gate, edge fades counted, joy-pads erased, no owner file touched) and the route/edge text the bot reads. |
| #10 | `fix/thrall-freed-guards` | `Crowd`: guard freed foes and bolt sources before typed checks (found by road bot runs 6-7; also merged into the road bot branch). |
| #11 | `c1/roadbot` | The Act 1 road bot (`tools/act1_bot.sh`, `tools/tests/act1_bot.gd`): both journeys, the quest chain, every boss, the cellars and road events; "it can die". |

Every PR passed its review gate (an independent agent's verdict, posted as a PR comment) at its reviewed head:
#3 at `e4be942`, #4 at `cdb2a4b`, #5 at `e227b3c`, #6 at `1b98776`, #7 at `4e678eb`, #8 at `44ed25b`, #9 at
`ec482de`, #10 at `d36c0bc`, #11 at `6b00d95` (the one non-blocking minor from the `98b741e` re-review — the boss
override ignoring the ignore-list expiry — fixed in `6b00d95` and confirmed). The review's own checks are in the PR
comments. The lead's full-suite runs at those heads: #3 3243 checks, 0 of 72 failed (`e4be942`); #4 3310 checks, 0 of
73 (`cdb2a4b`); #5 3243 checks, 0 of 72 (`e227b3c`); #6 3243 checks, 0 of 72 (`1b98776`); #9 3259 checks, 0 of 72
(`ec482de`); #11 3248 checks, 0 of 72 (`98b741e`); #10's head was checked by its targeted suites (131 checks,
0 failed) plus the combined suite; #7 (data and one test) and #8 (docs only) are covered by the combined suite and
`check_docs.py` respectively. Under parallel Godot instances several PR-branch runs hit timing-sensitive flakes
(whiteout reload, barrows quit-and-reload, `test_feel`'s pool check), each green when rerun alone; the combined
suite below is the single-instance run.

## The combined build: tests

`tools/run_tests.sh` on the combined branch `c1/combined` at `eb1f98b` (all ten PRs merged: docs/c1-pipeline then
docs/cutters-side-quest, the rest from main): **3349 checks passed, 0 of 74 steps failed, exit 0** (headless, Godot
4.7.2, isolated `user://`, single instance). `tools/check_docs.py`: 0 problems (run on every docs PR and on the
combined branch). `tools/check_scripts.gd`: 227 scripts, 0 broken.

## The bots: Act 1 walked end to end

The Act 1 road bot (`tools/act1_bot.sh`, headless `--fixed-fps 60`, dummy audio, isolated `user://`) walks Act 1
twice with a new level 1 hero through click-to-move and the real skills: the full clear and the main road only:

```
ACT1 BOT, both styles side by side (full clear | main road only):
  game minutes  70.6 |  35.2
  final level     14 |    10  (50524 | 22857 XP)
  kills         1347 |   731
  deaths           0 |     0   refills 31 | 23
  dungeons        10 |     3   road events kept 2 | 0
  quests done      8 |     8
38 checks passed, 0 failed
```

- Full clear (at `6b00d95`): 70.6 game-min, level 14, 1,347 kills, 0 deaths, 31 refills, 21 zone re-entries, all 10
  dungeons (5 cellars, the 3 Barrows floors, both Ice Mine floors), both road events kept (`keep_the_cairn_lit`,
  `the_lowering`), 8 quests done (Q1-Q8, including the mill-head gate crossed while The Drag Marks runs and the
  Mirewold edge reached); §7's level floors met on 5 / 11 / 12 / 14.
- Main road only (at `6b00d95`): 35.2 game-min, level 10, 731 kills, 0 deaths, 23 refills, 11 zone re-entries,
  Barrows 1-3, 8 quests done, no road events; §7's level floors met on 4 / 7 / 9 / 10.
- The run is deterministic enough for a report, not a benchmark: the same bot on `98b741e` gave 67.6 / 35.5
  game-min, level 14 / 11, 1,333 / 742 kills; the earlier `ab70f2e` gave 73.2 / 37.1. Route and pack draws differ by
  head. The bot's own deaths, refills and timings are its measurements, never a balance tuning source.

The bot's own iteration, kept as evidence: **run 4** died at the mill-head gate spur; **run 5** broke the quest chain
at the Sledge-Hound (a zone's road skipped while still streamed out; the bot channelled the boss while a pack
free-hit it); **runs 6-14** stuck on a woken pack behind a wall (fixed: `_foe()` reachability via navmesh path +
chest-height clear ray, 8 s ignore on a 3 s stall); **run 15** broke on `break_targets()` null entries; **run 16-17**
froze in `cellar_falls_1` (pin treated a cellar over a pinned road as straying). The fixes sit in PR #11's history.
The deaths the bot records are its own; the hound duel is tuned for a cleared yard (`test_hound_fight` erases the
trash), and a boss resets in full when the hero dies.

## The benches

- **The Falls Road bench** (`tools/bench/run_m4a_bench.sh --falls`, owner-only, real 1920x1080, about 8 minutes,
  one window, no sound, writes `bench_falls.*`): **not run** (no GPU numbers from agents). The agent check
  `--headless --quick --falls` was clean end to end: crossed the mill-head gate, edge PASS, 0 fades, 4 kills, 0
  script errors, all three files written under the scratch home; `test_m4a_bench` 66 checks, 0 failed.
- **The Skarrow sweeps** (PR #5): 40 paired runs per cell at the practice hero's real 55 Defence and at 70 above it
  (the full table in PR #5's body and comment; the corrected full sweep is posted there).
- The M4a bench itself is untouched: no owner bench file was overwritten (`--falls` writes `bench_falls.*`;
  `--stress --falls` writes `bench_falls_stress.*`).

## The playtest (bot-driven, 8 passes used; no human tester involved)

The game-loop pass drove the combined branch through **real input actions only** (synthesized mouse clicks and
`InputEventAction` skills, potions, dodge, interact, menu keys) in a scratch harness (`bot_play.gd`, extending
`act1_bot.gd`; uncommitted scratch, in `~/.cache/rimeblood-agents/scratch/c1/playtest/`). **Budget: 8 passes, all
used**, most of them bringing up the harness. It is bot playtest material, not a human verdict.

Covered (avg profile): Saltwick (fire, gate, Tova's town chain), Drift Road (route, the cairn event kept, cellars
1-2), Blackpine Wood (route, cellars 1-2, `cellar_blackpine_1`), Barrows floors 1-3 (the Kept Thane fight after the
harness fix), The Drag Marks accepted. Best full run: 41.8 game-min, level 8 (11,006 XP), 502 kills, 0 deaths,
through Barrows 1-3. Final run: 26.8 game-min, level 6, 220 kills, 0 deaths, through `cellar_blackpine_1`, then a
clean stall-abort at Drift Road (57, -108).

**Not covered** (honest gaps): the Skarrow fight, the Ice Mine 1-2 + Mother Seamfast, the Falls Road /
the_lowering, the mill-fire relight and Sledge-Hound stretch in a completed run, quests 5-8 turn-ins, the whole
gamepad leg, and the screenshot / readability pass. New and skilled profiles never completed a full journey.

Findings (no game code changed — everything found was either a harness defect or a recommendation):
1. **Dead clicks are silent**: `walkable_point_toward_player` (`scripts/player/player.gd`, line 544) drops an
   off-navmesh click with no feedback (25,441 dead clicks in one avg run at the bot's aim, 24 in another). A small
   "can't walk there" cue would help a human clicking a snowbank; not changed in C1.
2. **Quest Q1-Q4 through real-input talk chains**: two runs failed `the_quay_pot` / `the_relief_sledge` /
   `tallow_then_soot` at the town chain (talks opened and closed in menu mode; some pages not confirmed at the bot's
   pacing, 16 `inv_select` presses), while `what_the_ice_keeps` passed every run. Treated as a lead, not a bug: it
   needs a human-paced talk check (logged as a bench/test idea).
3. **Spot-dependent click deadness**: from Drift Road (57, -108) clicks toward the bridge never built a path while
   clicks elsewhere in the zone worked (log `avg_full8.log`). Unresolved; could be the harness's aim unprojection
   hitting off-road ground — worth a human check (`tools/play.sh road`, stand at Drift Road and click toward the
   bridge).
4. The "hero bounced back to town" suspicion was withdrawn: the hero had died and the game respawns at the town
   start with full life (`scripts/world/game_world.gd`, line 423 → `respawn_hero()`); confirmed as designed.
5. A real harness bug fixed in the scratch harness: `act1_bot.gd` calls `fight_step()` unawaited at `:798`/`:837`
   (the coroutine check short-circuited and floor loops never walked to the uniques); bot-play overrides await it.

The bot cannot judge feel, readability, art or wording; its reaction model overstates dead-click counts; talk-panel
checks at bot pacing cannot separate a UI bug from a timing effect.

## PENDING Tim's decisions

| Decision | Recommendation | Where the evidence lives |
|---|---|---|
| Skarrow's numbers and the draught size (PR #5) | Approve as proposed | [SKARROW_BALANCE_PASS.md](planning/SKARROW_BALANCE_PASS.md); the 40-run sweep table in PR #5's body |
| Signature drop rates (PR #8) | Keep 10% named uniques / 20% bosses (15%/25% if the playtest reads thin) | [SIGNATURE_DROPS.md](planning/SIGNATURE_DROPS.md); the data's placeholders stay until the answer |
| The Cutters' bonus chest (PR #4) | Keep +2 picks for the first playtest | PR #4's comment thread |
| The cairn's pace (PR #4) | 4x5 within 15 s reads right on the bench | PR #4's comment thread |
| The side quest's 150 gold (PR #7) | A placeholder at the side-quest scale | PR #7's body |
| TRELLIS source images (PR #6, T11) | Pending Tim's answer in the pipeline doc | [C1_BRIEF.md](planning/briefs/C1_BRIEF.md) / `docs/studio/PIPELINE.md` |
| Hask's level-5 words (PR #6) | Confirm at merge | `docs/story/` |

All shown dialogue (Hessa's Cutters lines, Skarrow's Table talk, quest 8's talk, the act card, the 12 barks, the
lore finds, the gate message) is DRAFT placeholder in `strings/talk_en.json` until Tim writes it.

## Tested and not tested

Tested (headless, dummy audio, isolated `user://`): every PR's full suite at its reviewed head; the combined branch's
full suite; the Act 1 road bot's two journeys; the Falls Road bench's agent quick check and `test_m4a_bench`; the
Skarrow 40-run sweeps; `check_docs.py` 0 problems; the bot playtest (8 passes, real input, avg profile, the coverage
above).

Not tested: a human's hands on a gamepad or mouse (no C1 item has human sign-off — that is Tim's playtest); GPU
frame times (the real `--falls` bench and every owner bench were not run); the sound mix (dummy audio everywhere);
the Ice Mine, Skarrow, Falls Road and quests 5-8 through the bot playtest; new/skilled bot profiles to the edge.

## The merge order

1. #3, #4, #5, #6 — independent, any order; then #7 (docs/cutters-side-quest, stacked on #6's branch).
2. #8, #9, #10, #11 — independent of the docs PRs and of each other, any order after #6.
3. After all are merged, `c1/combined` only carries the results doc and the bot-playtest scratch.

## Tim's ≤20-minute playtest

Two starts and about 15-18 minutes total; every command uses the 4.7.2 build explicitly (a plain `tools/play.sh`
uses `godot` on PATH, which is 4.8 on this machine):

```
cd ~/Projects/rimeblood-wt/c1-combined
export GODOT=$HOME/.local/opt/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64

# 1. Skarrow, once: about 5 minutes. Level 10 Drain hero, plain armour (55 Defence), at the Gnawing Hall's door.
$GODOT --headless --audio-driver Dummy --path . --import     # once, after checking the branch out
tools/play.sh skarrow_fight
#   Judge: do his blows and a Small Blood Draught (60, was 40) feel right? Still an act boss, too soft, too hard?
#   (The numbers are in docs/planning/SKARROW_BALANCE_PASS.md; the 40-run sweeps are in PR #5.)

# 2. The Falls Road from the mill fire to the Mirewold edge: about 8-12 minutes.
tools/play.sh falls_road
#   Walk out the gate behind the mill fire (it is open), down the road to the falls lip at Windlass Head, start
#   The Lowering (use the windlass / A, break the three rope anchors within 60 s), then the Descent to the closed
#   Mirewold edge. Judge: does the 565 m road read as one road with the gorge on the left, is it too long, did
#   the gate and the Lowering read, is the flat Descent acceptable for now?
```

Optional third start (10 minutes on top, if you want to judge the Sealed Cutters redesign and the Ice Mine):
`tools/play.sh ice_mine` — walk floor 1 to the far dead-end cutting, start the lantern event and free the three
cutters, kill the Rime-Warden for the chest; then floor 2's Red Seam and Mother Seamfast. The Cutters side quest's
offer (Hessa after Tova in a normal save) needs a hero past Skarrow who has not had the quest marked done; the
practice starts mark it done.

The benchmark command (real GPU, about 8 minutes, one window, no sound, owner-only):
`GODOT=$HOME/.local/opt/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64 tools/bench/run_m4a_bench.sh --falls`
