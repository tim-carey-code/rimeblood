# Skarrow balance pass (2026-12-04)

Systems & Balance and QA. **Status: PROPOSED, waiting on Tim** (boss numbers and the draught size are his).

## Why

PR 60 made the Ice Hurl, the Split Hurl and the Ceiling Fall cold hits, so they now skip Defence (Chapter I has 0%
resistance unless gear gives some). The question was whether that made the fight too hard, and how the fight plays.

## How it was measured

`tools/balance/skarrow_sweep.sh N [knobs]` runs `test_skarrow_fight`'s level 10 Drain reference bot over seeds 1..N (the
same seeds for every config, so configs are paired) and sums the result and the life each source took. The bot is a
near-perfect dodger; `miss=P` makes it ignore a whole move's tell with chance P, which stands in for a player who misses
some tells. `armour=N` adds gear Defence on top of his Agility's 30 (`armour=25` is the committed practice hero's 55 total;
`armour=40` is 70, above it). Knobs: `test_skarrow_fight.gd` "Balance sweeps" (`blood=40` and
`moves=<id>:1.111111,...` restore the pre-pass numbers). The bot takes one Grab and the first Roar on purpose,
so about a third of the life a win costs comes from those two. 40 or 60 runs a config; a win rate is good to about ±8 points.

## What we found

1. **PR 60 changed almost nothing you can measure.** The perfect bot steps out of every hurl and ceiling marker, so it
   takes the same 191 life a fight either way (40/40 wins both). After PR 60 a bot that misses 3 tells in 10 won 22% at 70 Defence (`armour=40`) and 50% at the practice
   hero's 55; before PR 60 it was 17% and 15% — this pass roughly triples the sloppy win rate at both armours. The three cold moves are 17-20% of what a sloppy player takes; Defence
   at level 10 only took 8-20% off them, so the change costs a few life a hit.
2. **The fight is a cliff.** A perfect player takes about 190 life and wins every time. Missing 2 tells in 10 already
   loses about 4 fights in 10; missing 3 loses nearly 4 in 5, almost always in the last 10-20% (phase 3, belt empty).
   Damage taken by a sloppy player: Belly Roar 21%, Two-Fist Slam 17%, Grab 15%, Triple Slam 10%, Swipe 9%, the hurls
   15%, the Leeched only 6% (the bot kills each wave at once, so the Leeched stay a small share).
3. **The plan's life budget assumed draughts the hero does not have.** §4.1 budgets 4 Medium Blood Draughts (400) at
   Skarrow, but below level 12 every draught is Small (40), so the belt holds 160.
4. The practice start (`tools/play.sh skarrow_fight`) wore no armour, so Defence did nothing there.

| Config (bot misses P of his tells) | P = 0 | P = 0.2 | P = 0.3 |
|---|---|---|---|
*Rows marked 70 Defence were measured at `armour=40`, above the practice hero's 55; the 55-Defence rows are a
separate 40-run sweep at the committed practice armour. All rows are 40 paired runs, so a win rate is good to about
±8 points.*

| After PR 60, before this pass, 55 Defence (the practice hero) | 100% | 50% | 15% |
| After PR 60, before this pass, 70 Defence (`armour=40`) | 100% | 58% | 22% |
| Before PR 60, 70 Defence (`blood=40`, blows x1.1111) | — | — | 17% |
| Cold moves x0.85 only | — | — | 25% |
| Grab x0.78 and cold moves x0.85 | — | — | 32% |
| Belly Roar slow 50% → 25% | — | — | 25% |
| Every blow x0.9 | 100% | 67% | 37% |
| Every blow x0.85 (breaks the damage ladder) | — | — | 47% |
| Small Blood Draught 60 (blows x1.1111, 70 Defence) | — | — | 40% |
| Small Blood Draught 100 (the plan's budget; blows x1.1111, 70 Defence) | — | — | 53% |
| **This pass, 55 Defence (the practice hero)** | **100%** | **85%** | **50%** |
| This pass, 70 Defence (`armour=40`) | 100% | 92% | 58% |

Fight length does not change (the hero's damage is untouched): about 4 minutes for the perfect bot (it steps out a
quarter of the time), 3.3-3.5 min on a sloppy win. The plan's band is 2.5-4 min.

## The proposal (for Tim)

| Number | Was | Proposed |
|---|---|---|
| Swipe | 18% of R(11) | 16.2% |
| Two-Fist Slam | 30% | 27% |
| Ice Hurl (cold) | 18% | 16.2% |
| Belly Roar, a tick (4 ticks) | 10% (40%) | 9% (36%) |
| Split Hurl (cold) | 18% | 16.2% |
| Triple Slam, each (50% cap kept) | 25% | 22.5% |
| Ceiling Fall (cold) | 20% | 18% |
| Grab | 45% | 40.5% |
| Small Blood Draught (`Tuning.small_blood`; there is no Medium in the item data, so this is every Blood Draught the game builds) | 40 | 60 |

- x0.9 keeps Pillar 4's ladder: his normal hit (16.2%) stays above the Sledge-Hound's (16%). x0.85 would not.
- Tells, phases, the Hollow Call, the feast and his life are unchanged. No move takes over 50% in all.
- A Small Blood Draught at 60 heals 79% of a level 1 hero's life and a third of a level 10's. If that makes the early road
  too easy, the other way to the same budget at Skarrow is Medium draughts (100) dropping from item level 8 (the Barrows)
  rather than 12, which needs the Medium size built.
- No change for the cold moves on their own: PR 60's effect is inside the noise once the whole fight is eased.

Also done (an agent's call, not a boss number): the practice hero wears plain hood, coat, mittens and boots (55 Defence).

## What Tim should feel

`tools/play.sh skarrow_fight`: if you step out of most tells he should fall in 3-4 minutes with a draught or two to
spare; a fight where you eat several slams and roars should come down to the last tenth with an empty belt.
