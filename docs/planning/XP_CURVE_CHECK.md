# Rimeblood: the XP curve check

**DECIDED (owner, 2026-12-03): X1 yes, X2 9%, X3 yes, X4 no; the curve is in `Rules.xp_to_next`.** Written 2026-12-02. Systems & Balance Designer. The roadmap's D2 bench check on the XP curve
(`GAME_PLAN.md` §4.1 "Open"; `CONTENT_ROADMAP.md` §2). The owner's goal: **levelling must not feel like a slog.** Planning
only for the curve: no XP formula or data changes come with this doc (the play clock in §9 is the only code). The XP formula is the owner's call (X1 to X4, §7).

**Updated the same night** after the owner's two notes: "i think this also needs a playtest and i need an actual timer on
this time instead of just guessing 45 minutes" (the play clock and the timed playtest, §9) and "I do want up to level 99
like diablo 2. what i want to fix is the grind though" (the endgame to 99, §6).

## 1. The answer

- **Today's curve drags from Act 2, not from level 40.** XP to the next level grows with the square of the level
  (60 × L²) but a kill's XP grows only in a straight line (5 + 3 × L), so every level takes longer than the last. The
  ×(1 + 0.2 × (L − 40)) climb from 40 then multiplies that by up to 5.4 by level 62.
- **One act's content cannot carry its band.** Cleared once, an act like Act 1 gives about 93% of Act 1's levels, but
  only 21–38% of each later Chapter I act's band, and 7–10% by Acts 7–10. The rest is grinding.
- **The story to 62 is about 80–125 hours** (82 h at the owner's own pace, 123 h at the plan's first-time pace). Single
  levels reach about 2 h by the end of Act 5 and about 9 h in Act 10. That is far past the genre's story lengths (§4).
- **My pick, Option A:** keep levels 1–11 exactly as they are, then set each band's cost as *kills of your own level a
  level takes*. The story becomes about **18–27 hours** and no story level takes more than about 50 minutes. Saves are
  untouched.
- **The endgame to 99 (owner):** a curve with monsters topping out at 92 that takes about **115–120 hours at the
  owner's pace** of varied play from 62 to 99 (about 180 h of plain killing; §6); what you do there is the endgame design's.
- **The 45 minutes was a guess**, so every hour here hangs on it. The game now keeps a real play clock and a run log
  (§9); one timed run fixes the calibration.

## 2. How it was measured

No new game runs for the model: the recorded runs below are its calibration. The owner's run time was a guess (his
note), so the timed playtest in §9 replaces that row with a measured one.
The model is `tools/balance/xp_curve_model.py`: play minutes for a level = XP to next ÷ (effective kills a minute ×
XP of an own-level kill). The effective rate folds in walking, town, elites, events, cellars and bosses, and is
calibrated on recorded Act 1 runs:

| Run | Source | Result | Effective own-level kills a minute of play |
|---|---|---|---|
| The owner's full run, Saltwick to Skarrow | `owner-results/m4e_playtest_2026-12-01.md` | about 45 min (a guess, not timed), level 10–11 | **17.3** ("owner pace") |
| The plan's first-time run | `GAME_PLAN.md` §7, `PLAYTEST.md` | 60–75 min, about level 10.5 | 10.4–12.9; **11.5** used ("first-timer") |
| Road bot, Drift Road full clear | `M4E_RESULTS.md` §7 | 5.6 min, level 1 → 5 | 22.2 (a bot that never stops) |
| The owner's M4a bench, Drift Road | `owner-results/m4a_bench_pre_m4e_baseline_2026-11-30.txt` | 7.3 min, level 1 → 5; 34.7 kills a minute while fighting | 17.0 |

The model reproduces §4.1's killing times exactly (8.0 h to 40, 20.6 h to 52, 47.0 h to 62 at 30 kills a minute), so
the curve is read the same way the plan reads it. The play factor it implies (×1.7 owner, ×2.6 first-timer) matches
§4.1's ×1.7–2.5.

**One act's content (Estimate):** about 1,000 trash plus elites, about 1,150 own-level kills, cleared once. That is
`CONTENT_ROADMAP.md` §5's recipe (3 outdoor zones, a stronghold, a dungeon, cellars, events) and roughly Act 1 once the
Falls Road and Ice Mine are in (Act 1 today: 700 trash plus elites). It takes a first-timer about 1.7 h of fighting
plus talk and town.

Quest XP does not move any of this: N6 carves it out of the events line (at most 3% of an act), and PR #22's 200 XP
for The Kept Dead is a transfer, not new XP.

## 3. Where today's curve drags

| Act | Band | XP needed | First-timer | Owner pace | Last level of the band (first-timer) | One clear of the act covers |
|---|---|---|---|---|---|---|
| 1 | 1–12 | 30k | 1.5 h | 1.0 h | 17 min | 93% |
| 2 | 12–22 | 168k | 4.3 h | 2.9 h | 34 min | 38% |
| 3 | 22–32 | 426k | 7.2 h | 4.8 h | 51 min | 23% |
| 4 | 32–40 | 607k | 7.9 h | 5.2 h | 65 min | 21% |
| 5 | 40–44 | 543k | 6.0 h | 4.0 h | 115 min | 28% |
| 6 | 44–48 | 1,049k | 10.7 h | 7.1 h | 189 min | 16% |
| 7 | 48–52 | 1,712k | 16.1 h | 10.7 h | 275 min | 10% |
| 8 | 52–56 | 2,549k | 22.3 h | 14.8 h | 371 min | 8% |
| 9 | 56–59 | 2,576k | 21.2 h | 14.1 h | 451 min | 8% |
| 10 | 59–62 | 3,243k | 25.4 h | 16.9 h | 537 min | 7% |
| **Story** | **1–62** | **12.9M** | **123 h** | **82 h** | | |
| Endgame | 62–70 | 12.6M | 91 h | 60 h | 797 min | — |

Three drags, in the order a player meets them:
1. **Acts 2–4 (levels 12–40):** levels go from 17 to 65 minutes, and each act needs 3–5 times its own content.
2. **The climb from 40:** level 41 costs 1.26× level 40, and by 44 a level takes over 2 hours.
3. **Chapter III:** 6–9 hours a level, and each act needs 12–15 times its content. Nobody finishes the story at
   this rate without hours of farming the same zones, which the owner has ruled out as a design (D3, "no replay").

## 4. Genre norms (approximate, from general knowledge, not measured)

| Game | Story | Level at the end | Feel |
|---|---|---|---|
| Diablo II | Normal about 12–20 h; all three difficulties about 40–60 h | about 30–35 after Normal, 75–85 after Hell | Levels in the 90s are the famous slog, but outside the story |
| Path of Exile | 10 acts, about 12–25 h first time | about 65–70 | Campaign levels rarely above 30–40 min |
| Diablo IV | Campaign about 25–35 h | about 45–55 | 1–100 at launch drew slog complaints; later seasons cut it hard |
| Grim Dawn | Normal about 30–40 h | about 50–60 | Steady; a long post-story chase |

The shape they share: **a 15–40 h story where a level takes minutes to well under an hour, then a long, optional chase
after it.** Rimeblood's 10 acts at about 2–3 h each land at 20–30 h, in the middle of that range.

## 5. The options

| | **A: kills a level per band** (pick) | B: soften from 40 | C: no climb until 62 | D: keep the curve |
|---|---|---|---|---|
| The change | Levels 1–11 as today (60 L²). From 12, XP to next = K × (5 + 3 L), where K (own-level kills a level) is 210 + 4 (L − 12) in Chapter I, 360 + 10 (L − 40) in II, 480 + 12 (L − 52) in III, after the dawn 700 × 1.09^(L − 62) to 99 (§6, X2) | The climb from 40 becomes ×(1 + 0.05 (L − 40)) | 60 L² to 61; the ×(1 + 0.2 (L − 62)) climb only after the dawn | No change; acts get bigger, or more XP per kill |
| Story 1–62 (first-timer / owner) | **27 h / 18 h** | 70 h / 46 h | 52 h / 35 h | 123 h / 82 h |
| Slowest story level (first-timer) | **51 min** (level 61) | 212 min | 103 min | 537 min |
| Chapter I level times | 17 → 28 min | 17 → 65 min | 17 → 65 min | 17 → 65 min |
| One clear covers, Acts 2–4 / 5–10 | 43–51% / 58–77% | 21–38% / 17–34% | 21–38% / 28–36% | 21–38% / 7–28% |
| Endgame 62–70 (first-timer) | 11 h, levels 1 → 1.7 h | 34 h | 25 h | 91 h |
| Saves | Untouched (no hero is past 11; level 12's total is the same) | Untouched | Untouched | — |

**Why A.** It is the only option that fixes Chapter I as well as II and III, it reads as one rule a designer can
check ("a level in Act 3 is about 230 kills"), and it keeps time per level always rising: 17 minutes at the end of
Act 1, about 30 at 40, about 50 at 61, then a chase. Every level is a skill point and five stat points, so a new level
every 20–50 minutes keeps builds moving.

**What A asks of the acts.** One clear still covers only about half of a Chapter I band, so a player tops up with side
content, the Whiteout (+25% XP, monsters at your level + 2) or the act's optional dungeon. As a target for the World &
Level Designer: **Chapter I acts about 1.5–2× Act 1's fighting, Chapter II–III acts about 1.3×.** If acts come out
bigger, the hero just runs a little over the band; the level-gap rule (−15% XP a level beyond 5 below) stops that
running away. Erring fast is safe; erring slow is the slog.

**B and C** are smaller edits to today's formula, but both leave Acts 2–4 at 3–5 times their content and levels up to
an hour, and B leaves Chapter III at 3 hours a level. **D** would need acts 5–15 times bigger than the recipe, which no
roadmap size supports.

## 6. The endgame to 99: the curve

The owner wants a level cap of 99 like Diablo II, but not its grind. This doc owns only the curve for 62–99 and the
death penalty; **what the player does after the dawn** (where XP and loot come from, catch-up, goals per level band)
is the endgame design's, `docs/planning/ENDGAME_DESIGN.md` (its own PR), which quotes these numbers.

- **The curve first proposed (Option A after the dawn):** K = 700 × 1.065^(L − 62) own-level kills a level, so each level takes about
  6.5% longer than the last. 62 → 99 takes about **96 h at the owner's pace, 145 h first-time**. A level takes about
  1.7 h at 70, 3.2 h at 80, 5.9 h at 90 and 9.8 h at 98 (first-time pace; the owner's pace is two thirds of that).
  Alternatives: ×1.05 (69 h / 103 h; 98 takes 5.9 h) or ×1.08 (137 h / 206 h; 98 takes 16.2 h).
- **The owner's later answer (2026-12-02, in the endgame design's thread, PR #25):** 65 h to 99 is too short ("a grind
  but not the extreme that D2 is"), and monsters should stop at about level 90. With monsters capped at 90, a hero
  above 90 kills level 90 monsters (less XP a kill), and from 96 the level-gap rule cuts it further (85%, 70%, 55% at
  96, 97, 98). Plain killing at the owner's pace, from the model:

  | Growth a level | 62 → 99, monsters to 99 | 62 → 99, monsters stop at 90 | Level 90 | Level 96 | Level 98 |
  |---|---|---|---|---|---|
  | ×1.065 | 96 h | 108 h | 3.9 h | 7.2 h | 12.9 h |
  | **×1.08** | 137 h | **156 h** | 5.8 h | 11.6 h | 21.3 h |

  The owner then raised the ceiling (2026-12-03, same thread: "the ceiling should be a bit higher"): monsters now reach
  99 at the deep caves' depth 12 and the pinnacle is 100 (PR #25), so every level pays full XP, and ×1.08 comes out
  shorter (137 h plain). To keep his "grind but not D2" length, the growth goes up a step:

  | Growth a level, monsters to 99 | 62 → 99 plain (owner / first time) | Level 70 | Level 80 | Level 90 | Level 98 |
  |---|---|---|---|---|---|
  | ×1.08 | 137 h / 206 h | 1.2 h | 2.7 h | 5.8 h | 10.8 h |
  | **×1.09** | **174 h / 262 h** | 1.3 h | 3.2 h | 7.5 h | 15.0 h |

  (Level times at the owner's pace.) The endgame design's Feats and Embers make varied play about a third shorter
  than plain killing, so **×1.09 with monsters to 99 gives about 110–115 h at the owner's pace for varied play**;
  plain repetition takes about 174 h. The model's `endgame_hours(growth, rate, monster_cap)` reproduces these.

  **Settled (owner, 2026-12-03, endgame design E8, PR #25): monsters top out at about level 92**, the pinnacle at 100.
  A hero gets full XP from level 92 monsters up to his level 97; at 98 the level-gap rule gives 85%. Plain killing:

  | Growth a level, monsters to 92 | 62 → 99 plain (owner / first time) | Level 70 | Level 80 | Level 90 | Level 97 | Level 98 |
  |---|---|---|---|---|---|---|
  | ×1.08 | 141 h / 212 h | 1.2 h | 2.7 h | 5.8 h | 10.5 h | 13.5 h |
  | ×1.085 | 159 h / 240 h | 1.3 h | 2.9 h | 6.6 h | 12.3 h | 15.9 h |
  | **×1.09** | **180 h / 271 h** | 1.3 h | 3.2 h | 7.5 h | 14.5 h | 18.8 h |

  (Level times at the owner's pace.) **×1.09 with monsters to 92 is about 115–120 h at the owner's pace for varied
  play**, about 180 h of plain repetition.
- **Death costs minutes, not hours:** today's loss is a share of the next level (8% from Chapter III), which late on
  is most of an hour of play. Proposed: the smaller of that share and about 5 minutes of play at your level.
- **What 99 costs elsewhere (for E1, not now).** `Rules.LEVEL_CAP` goes from 70 to 99. Trash life T(L) = 24 ×
  1.12^(L − 1) is about 60,000 at 70 and 1.6 million at 99, so life, damage and item levels need a Systems pass past 70
  before E1 is built. Skill points are fine: 98 from levels plus quest points, against 30 skills × 20 ranks. Levels
  62–70 come out about the same on every growth rate (about 7–11 h), so nothing before E1 waits on this choice.

## 7. Decisions for the owner

| # | Question | Recommendation |
|---|---|---|
| **X1** | Replace the curve from level 12 with Option A (kills a level per band)? | **Yes.** Story about 18–27 h, no story level over about 50 min |
| **X2** | The endgame to 99: each level about 8%, 8.5% or 9% longer than the last, with monsters topping out at 92 (62 → 99 in about 141, 159 or 180 h of plain killing at your pace; about two thirds of that with the endgame design's varied play)? | **9%**: about 115–120 h at your pace for varied play; the last level alone is about 19 h of plain killing |
| **X3** | The story's target length: about 20–30 h, set by the acts' content, not by slower levels? | **Yes.** A longer story comes from bigger acts; the World & Level Designer sizes each act against §5's target |
| **X4** | Cap the death XP loss at about 5 minutes of play at your level? | **Yes.** Late levels take hours; a death should cost minutes |

**The owner's answers (2026-12-03):** X1 **yes**; X2 **9%**, monsters top out at 92 (PR #50); X3 **yes**; X4 **no**:
"Keep that cap for late game deaths like that especially at higher levels it shouldnt be super easy to get that xp
back". A death keeps today's loss, 4% of the next level in Chapter II and 8% in Chapter III with no time cap (none in
Chapter I), so on the new curve a late death costs about 4–8% of a level's play: a few minutes in the story, up to
about 1.5 h on the last levels before 99.

## 8. If X1 is yes (the work, one small PR)

- `Rules.xp_to_next` (systems/rules.gd) and its unit test: the new curve, levels 1–11 unchanged. Nothing else reads
  the curve directly; the HUD bar, the character sheet and the death penalty use `xp_to_next` and `xp_for_level`.
  The death penalty (4% / 8% of the next level in Chapters II–III) gets smaller in XP because levels are cheaper; its
  felt cost (minutes of play lost) is about the same as Chapter I's levels.
- `GAME_PLAN.md` §4.1's time table (§7's Act 1 XP sums do not change), and `CONTENT_ROADMAP.md`'s story-length rows.
- **The check per act:** as each act ships (C1–C10), the road bot's full clear reports level in and out against the
  band, and the act's playtest asks the owner for time and level. If an act comes in more than one level under its band
  end after one clear plus its side content, raise that band's K, not the act's monster XP.

## 9. The play clock and the timed playtest

The game now keeps a real play clock (`PlayLog`, `systems/play_log.gd`, saved with the hero). It counts real seconds
(hit-stop does not slow it), keeps counting with the Inventory, Character or Skills tab open (filed apart as menu time),
and stops only on the Options tab (the pause menu) and while the game is shut. It shows on the HUD's top line and the
character sheet, and logs the time of every level, each zone's first visit, each boss kill and each death, the kills,
and the time spent in each zone. Every save also writes it as text next to the save. The timed run has its own save
slot (`tools/play.sh timed`), so its file is
`~/.local/share/godot/app_userdata/Rimeblood/saves/timed/character_play_log.txt`. The steps are in
[PLAYTEST.md](../PLAYTEST.md) ("Timed run for the XP curve"). With that file, §2's owner row is measured instead of
guessed, and every table here is re-run on it.

## 10. What this does not know

- Later families, skills and gear may change the kill rate. The model assumes Act 1's effective rate holds (§7 keeps
  time-to-kill bands the same, so it should); the per-act bot check above is what verifies it.
- The act size is an Estimate from the roadmap's recipe, not a built act. Act 1 complete (C1) is the first real data
  point.
- The model fights monsters at the hero's own level. Fixed area levels mean a hero slightly over the band gets the
  same XP until 5 levels over, so being a little ahead costs nothing.
- Players' pace varies more than the two rates here; the owner's own run (17.3) sits between the plan (11.5) and the
  bot (22.2).

Reproduce every table: `python3 tools/balance/xp_curve_model.py`.
