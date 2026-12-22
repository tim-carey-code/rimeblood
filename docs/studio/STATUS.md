# Studio status and next steps

**2026-12-02, the Producer, with each role's check-in.** Planning only: nothing here builds a feature, changes a
number or spends Meshy credits. Inputs: `main` at `f046e38`, [GAME_PLAN.md](../GAME_PLAN.md),
[CONTENT_ROADMAP.md](../planning/CONTENT_ROADMAP.md), [PIPELINE.md](PIPELINE.md), the
[story bible](../story/STORY_BIBLE.md), the open PRs (#22, #23, #25, #27, #32, #33, #34) and the day's asset decisions.
This is the December 2 snapshot. For current C1 progress, see the [C1 brief](../planning/briefs/C1_BRIEF.md#3-the-order-of-work-slices);
for the current asset routes, see the [content pipeline](PIPELINE.md#2a-which-tool-makes-what-owner-2026-12-02).

---

## For Tim (one minute)

**Where we are.** M4 and C0 are done. Act 1 plays from Saltwick to Skarrow; its quests, talk panel and Journal are
built (#22) and wait on your playtest. The next milestone is **C1, Act 1 complete**: the Falls Road, the Ice Mine,
quest 8, Act 1's named uniques, events and barks, and the world-tier replay retired.

**What the team does while you're away** (no calls from you needed):
1. Write the C1 brief and draw the Falls Road and Ice Mine layouts for your sign-off.
2. Retire the old world-tier replay (you decided it, D3) and give the Barrows generator a room-set parameter for the
   Ice Mine.
3. Fix the Leeched's Meshy body's eye glow so it can become the default (you said yes).
4. Bring PIPELINE.md up to today's asset route (TRELLIS, Mixamo, Rigify).
5. Draft, for your sign-off later: the Act 2 bosses' move lists, the Act 1 uniques, and the Frostjaw wolf's source brief.
6. Fix the flaky tests (the crowd CPU budget in the cloud, the road bot's Drift Road timer).

**What waits on you**, quickest first (details in §2):
- **Merge #27 and #33** (both ready, tests green).
- **Two words on Mixamo**: "Mixamo approved", and which rig (all-Mixamo, or keep Meshy's).
- **Playtest #22** (Act 1 quests) and say if the Leeched's 1.6 m/s shamble feels right (#34). Act 2 waits on this.
- **#23's four XP calls** (X1-X4) and **#25's eight endgame calls** (E1-E8). All have recommendations; "all as
  recommended" works.
- **Look at #32** (your Meshy hero in game) and **K1**, the art kit branch.

**Biggest risk:** your review time, not ours. Seven PRs are open and two of them (#22, #23) both change the save
format; merging #22 first keeps that tidy (§3).

---

## 1. The roles' check-in

Each role: where it stands, then its top items, in order. **Now** means an agent can start it today without you.
**Tim** means it waits on a decision or a sign-off.

### Producer
Seven PRs open; four of them wait only on Tim. No C1 brief exists yet, and PIPELINE.md predates today's asset route.
1. **Now:** the C1 brief (a new `C1_BRIEF.md` in `docs/planning/briefs/`): scope from the roadmap §7, slices, each item's PIPELINE
   checklist, the gate set, and what Tim signs off and when.
2. **Now:** PIPELINE.md §3 and §4 updated for the settled route: Meshy for heroes, NPCs, bosses and landmarks; local
   TRELLIS for trash monsters and props; Mixamo for humanoid clips (licence pending); Rigify and Blender for
   quadrupeds. Record C0's cost (55-65 credits a family) in §8.
3. **Now:** record today's asset route in OWNER_BRIEF (Tim's words, dated) and keep this file current.

### Game Director
C1's design is mostly the roadmap's. Act 2's bosses (Old Peatcrown, the Long Drover) have only one-line sketches, and
D6 needs their move lists signed off before any clip.
1. **Now:** C1's feature specs: the event templates (defend, rescue, break, hunt), quest 8 "The Drag Marks" as
   gameplay, and how the Whiteout covers Chapter I once the replay goes.
2. **Now, for Tim later:** Old Peatcrown's and the Long Drover's move lists (rule, 6+ moves, tells, damage on the §7
   ladder, arenas), so Act 2's grey box can start the day Tim's Act 1 playtest is in.
3. **Later:** the pinnacle boss (E2). It is two years out on the calendar; a one-page concept is enough until E1.

### Narrative Lead
The bible is v1 and Act 1's lines are drafted (all DRAFT in `strings/talk_en.json`). The open items are words Tim
writes.
1. **Now:** draft names and one-line histories for Act 1's 2-3 named uniques and named unique monsters, on the bible's
   timeline (SB §4).
2. **Now:** draft quest 8, Act 1's barks, the Act 1 card (the Saltwick voice), and the M4e lore lines (beacon, tally
   board, miller's ledger, the Hollow Pine's post), all marked DRAFT.
3. **Tim:** sign-off of #22's dialogue, a line at a time (the "final" list in #22's quest talk data). The bible's small open
   items (the stilt town's name, the coal-lords' given names, dated years) are needed only before C2.

### World & Level Designer
Act 1 has six zones and four cellars on M4e's engine. The Falls Road and the Ice Mine are missing.
1. **Now:** draw the Falls Road (levels 11-12, toward the Mirewold) and the Ice Mine (level 12, generated) as M4e-style
   SVGs with a one-paragraph brief each. Building them waits on Tim's sign-off of the shape (PIPELINE §2).
2. **Now:** the Ice Mine's room set as data for the generator (the Engine work below makes it a parameter).
3. **Now, for Tim later:** Act 2's zone briefs and the stilt town's layout sketch, ready for the C2 start.

### Systems & Balance Designer
The XP curve (#23) and the endgame (#25) are written and wait on Tim. Act 1's loot is 1 unique and 0 sets against the
plan's first-playable 8 uniques and 2 sets.
1. **Now:** the missing first-playable uniques and the two sets as data drafts (stats inside the plan's bands;
   signature drops and their rates go to Tim, E6).
2. **Now:** once X1 is answered, the one small PR in XP_CURVE_CHECK §8 (`Rules.xp_to_next` and its test).
3. **Tim:** X1-X4 and E1-E8. Cap 99 also needs monster levels past 80, items past ilvl 83 and the pinnacle moved
   (#25 flags them); that work follows E8.

### Art Director
The look is locked (sheet 13, the beaked mask) and the hero is Tim's Meshy model (#32, open). The Frostjaw Hounds are
still a stand-in, K1 is a first pass, and S3/S5 are not dressed.
1. **Now:** the Frostjaw wolf's look brief and source-image prompt (Rigify route, so no Meshy rig needed). Tim approves
   the image before anything is generated.
2. **Now:** S3 (Drift Road) and S5 (Blackpine) dressing lists split by route: TRELLIS props (local, no credits) versus
   Meshy landmarks (the Hollow Pine). Source images go to Tim first.
3. **Tim:** the K1 kit review (branch `m4e/k1-kit`) and #32's in-game look.

### Technical Artist
Meshy humanoids are one JSON row and a Blender run (C0). TRELLIS runs locally on Tim's PC (about 70 s a model) but has
no step in `tools/art/` yet; Rigify is untried here.
1. **Now:** the Leeched Meshy body's night eyes (an emissive mask or a socketed glow instead of the KayKit atlas cell),
   so the Meshy body can become the default (#34's follow-up, Tim's yes).
2. **Now:** a TRELLIS prop route in `tools/art/` (a creatures.json-style row: source sha256, triangle budget, texture,
   collider), tried on one existing prop. It runs through Remote Control on Tim's PC; Firefox closed first.
3. **After Tim's Mixamo answer:** the rig choice wired into `build_hero_meshy.py` and `build_creature.py`, and a Rigify
   quadruped test for the wolf.

### Gameplay Engineer
Free after #34. C1's code is small and mostly data-driven.
1. **Now:** the event templates (from the Game Director's spec) as data, replacing `zone_events.gd`'s two hand-coded events.
2. **Now:** quest 8 in Act 1's quest data (builds on #22, so it starts once #22 merges or on its branch).
3. **Now:** #34's swap to the Meshy body once the eyes are fixed.

### Engine & Performance Engineer
Saves are v6 on `main`; #22 makes v7 and #23 also changes the save. The world-tier replay is still live
(`Tuning.world_tier` in `overworld.gd`), though D3 retired it.
1. **Now:** retire the replay: monster levels from the zone's act and band only, the character sheet's tier line gone,
   a save migration and fixture. Waits on #22's v7 so the two don't fight over the version number.
2. **Now:** make `barrow_layout.gd`'s room set (`PREFABS`, `FLOORS`) a parameter, still pure; the Barrows test stays
   byte-identical.
3. **Now:** the crowd bench (`--headless --quick`) with the Meshy Leeched body as default, before the swap ships.

### QA Lead
The suite is 2,247 checks. Two known failures are noise: `test_perf`'s crowd CPU budget fails in cloud containers even
on `main`, and the road bot's Drift Road timer is flaky.
1. **Now:** make `test_perf`'s CPU budget report "skipped: machine" when it is not running on a known machine, instead
   of failing, so a red run means something. Find the road-bot timer's cause.
2. **Now:** the review gate on #32 and #34 so they reach Tim with a verdict.
3. **Tim:** triage his #22 and #34 playtest notes with the `playtest-triage` skill when they come in.

---

## 2. Waiting on Tim

Quickest first. Each has a recommendation; one word is enough.

| # | What | Where | Recommendation | Unblocks |
|---|---|---|---|---|
| T1 | Merge #27 (Skarrow test) and #33 (wheel zoom) | GitHub | Merge | Green tests; one less open PR |
| T2 | "Mixamo approved"? | Here | Yes, after you've read Adobe's terms yourself (you download; raw files never committed) | Humanoid clips beyond Meshy's library |
| T3 | Rig: all-Mixamo, or keep Meshy's rig and add Mixamo clips? | Here | **Keep Meshy's rig.** It is already Mixamo-named, so Mixamo clips fit without a retarget, and no model is re-rigged | The Technical Artist's rig work |
| T4 | Playtest #22 (Act 1 quests) and #34 (the shamble) | `tools/play.sh road -- fresh` | — | C1's quest 8, Act 2's grey box |
| T5 | #22's five small calls (event XP carve, Q4 opens with Brannoc, any wreck counts for Q2, pin any quest, one marker) | #22 | As recommended | #22's merge |
| T6 | X1-X4, the XP curve | #23 | **Decided 2026-12-03:** X1 yes, X2 9% a level (monsters top out at 92), X3 yes, X4 no (death loss stays 4% / 8%, uncapped) | The curve PR; band checks per act |
| T7 | E1-E8, the endgame to 99 | #25 | All as recommended | E1's brief; the cap-99 data work |
| T8 | Look at your Meshy hero in game | #32 | — | #32's merge |
| T9 | The K1 art kit review | branch `m4e/k1-kit` | — | S3/S5 dressing, A1 |
| T10 | Source images for the Frostjaw wolf and any TRELLIS props (when drafted) | Art Director's sheet | — | The wolf body, S3/S5 |
| T11 | Does the source-image sign-off cover TRELLIS props, or only Meshy? | Here | **Props in batches**: one contact sheet per batch, not per prop | How fast props move |

---

## 3. Risks

| Risk | Guard |
|---|---|
| **Tim's review time** is the bottleneck: seven open PRs, about 15-25 h of reviews per act | Batch asks (§2); review gates before PRs reach him; "as recommended" answers welcome |
| **Save versions collide:** #22 makes v7, #23 also edits `character_state.gd` and already conflicts with `main`, and the replay retirement needs one more | Merge #22 first; #23 rebuilds its save change on v7; the replay retirement goes after both |
| **Six PRs touch `docs/PLAYTEST.md` or the test skill** | Small doc conflicts; each thread merges `main` in after the one before it lands |
| **Mixamo undecided** | Meshy's own clips and the code flinch cover C1; only new humanoid clips wait |
| **TRELLIS runs only on Tim's PC** (16 GB cap, Firefox closed) | Batch prop runs through Remote Control when he is away from the PC; the Hugging Face fallback with his free login |
| **Noisy tests hide real failures** | QA item 1 |
| **Act 2 slips** while the Act 1 playtest waits | Act 2's briefs, layouts and boss move lists are drafted now, so grey box starts the day the playtest is in |
| **Meshy credits** (55-65 a family, about 15 families and 16 bosses to come) | Meshy only for heroes, NPCs, bosses, landmarks; TRELLIS for the rest; credits past the plan go to Tim first |

---

## 4. The order of work (now, without Tim)

1. QA's test noise fix and the review gates on #32 and #34 (fast, and every later PR depends on a clean signal).
2. The C1 brief and the PIPELINE.md asset-route update (Producer).
3. The Leeched's night eyes, then the Meshy body as default (Technical Artist, Gameplay, Engine bench).
4. The Barrows room-set parameter (Engine).
5. The Falls Road and Ice Mine drawings, the Act 1 uniques and sets, quest 8 and the Act 1 text drafts (World,
   Systems, Narrative, Game Director), for Tim's sign-off in one batch.
6. Act 2's boss move lists and zone briefs (Game Director, World), ready for after the Act 1 playtest.
7. After #22 merges: the world-tier replay retirement and quest 8's data.

Not started without Tim: anything that spends Meshy credits, Act 2's grey box, the XP curve change, drop-rate or boss
numbers, and final words.
