# Review: Rimeblood Game Plan (DRAFT)

**Reviewer, 2026-11-28.** A read-only review. Nothing in the plan was changed.

**Reviewed file:** `plan/GAME_PLAN.md`, mtime 2026-11-28 13:35:04, sha256 `2bfe2643…61ca`, 1,006 lines. `wc` counts 12,698 words, not the 10,400 in the brief; table markup may explain the gap. If the writer edited the file after 13:35, line numbers may have moved.

**Checked against:** `OWNER_BRIEF.md` (OB), `research/ARPG_SYSTEMS_BRIEF.md` (Sys), `research/RIMEBLOOD_3D_BRIEF.md` (3D), `pitches/PITCHES.md`.

**How I checked:**
- I read all five files in full.
- I re-ran every sum the plan shows (XP curve, time to level, life and Warmth, hits and time to kill, drop tables, Cinder weights, magic find table, gold, Frozen and Cinder economy, Ice Cores) with a short Python calculation. The script was run inline, and no files were written.
- I traced every skill's prerequisites and gates, and cross-checked numbers between sections.
- I ran four web searches to confirm name collisions (sources at the end).
- No game code exists yet, so nothing was run or play-tested.

---

## Verdict: **ready after fixes**

The plan is faithful to the owner in its big lines:
- The D2 item ladder, Cinders and Forgings in plain socketed bases, 3 × 10 skill trees, free point spending, potions and belt.
- A blood-and-evil theme, PoE pace tools, a connected world with strongholds, and endless replay.
- The owner's decisions in §0 match OB exactly, and the PROPOSED labels are used honestly almost everywhere.
- The Forging rule matches the systems brief exactly.
- Most of the arithmetic is right.

It is not ready to show the owner as-is, for three reasons:
- Two rules make the M1 build sheet unbuildable or unplayable as written (B1, B2).
- Several economy numbers are off by a factor of 3–7, or break the plan's own intent.
- A handful of departures from D2 are justified with reasons the owner never gave, and some are missing from the owner questions.

None of this needs a rework. All of it is fixable in the text.

**Counts: 2 Blocker, 15 Major, 27 Minor.**

---

## Blocker

### B1. The level-1 Leechwright has no usable attack (§4 L149, L168; §5 L241; §11 L855, L892)
- **What's wrong:** skill points come "one per level-up (69) plus 6 from quests". A new character therefore has **0 skill points** and no basic or weapon attack (none is defined anywhere). Every Leechwright skill, including the free Leech Bolt, needs a point. M1 owner check 3 ("Leech Bolt kills level-1 trash in about 3 hits") can't happen, and the first minute of play has nothing to press. The 3-hit figure itself is right (T(1) = 24 ÷ 8 average).
- **Fix:** either grant 1 skill point at level 1 (giving 76 total, and update L168), or give Leech Bolt one free, unremovable rank. Say which, and update the level-10 build ("10 points") and the bench to match.

### B2. The damage model is undefined, and the plan stacks bonuses two ways (§4 L153–154; §6 affixes, Cinders, Forgings; §7 L625, L628)
- **Which bonuses apply to spells?** The only class is a caster with no weapon attack. Yet Strength gives "+1% weapon damage". Keen (+% weapon damage), Smouldering and Rimed (adds fire or cold "to weapons"), Soot (+10% damage), Flint (+20% physical) and Banked Fire (+40–60% damage) are all defined as weapon or generic "damage". The plan never says whether any of them affect Leech Bolt. If they don't, most weapon affixes and the first Forging are dead for the first class. If they do, the bench's "+20% gear" has no source.
- **Additive or multiplicative?** The trash row (L625) writes "× (1 + 0.24 synergy + 0.20 gear) = 22.6", but additive gives **21.9**; 22.6 is the multiplicative result (15.2 × 1.24 × 1.20). At 21.9, trash at level 10 takes 66.6 ÷ 21.9 = **3.04**, so 4 hits on an average roll, which is at the edge of the 2–4 band. The Sledge-Hound row (L628) uses additive (14.5). The bench can't be built to the §7 bands until this is fixed.
- **Fix:**
  - Add a "damage formula" paragraph: base skill damage × (1 + sum of skill-level and synergy %) × (1 + sum of "+% Blood/spell damage" from gear) × other multipliers. Pick one and say whether synergies and gear add or multiply.
  - Define which affixes are "spell" and which are "attack".
  - Either give the Leechwright a weapon-scaled skill, or re-word Keen, Soot, Flint and Banked Fire as "+% damage" (all skills). Smouldering and Rimed should become "adds X to skills", or be marked melee-only and kept off Leechwright drops.

---

## Major

### M1. Kill refill clones the best potion, including Full Hearthdraught (§4 L210)
- **What's wrong:** "every 10 kills add one copy of each column's top potion". With Full Hearthdraughts (100% life and Warmth, instant) in all 4 columns, every 10 kills gives 4 full instant heals. At 30 kills a minute, that is 12 potions a minute. Boss adds (Hollow Call, Howl of the Pack, Kin-Called) feed it too. This defeats the owner's "bosses must fight" and the damage ladder, and makes potion drops (10% of trash picks, about 84 per 30 minutes) and potion purchases, a stated gold sink, pointless.
- **Fix:** refill only Blood and Ember Draughts, at the smallest size you hold or at a fixed "Small" size. Never refill Hearthdraught. Use a per-column charge counter (for example 15 kills per charge, bosses count as 5). Also add kill refill to the owner questions; it is a departure (see the list at the end).

### M2. Arithmetic errors (each with the corrected figure)

| Where | Plan says | Correct | Note |
|---|---|---|---|
| §8 L716 (farming session) | "1–2 Ice Cores" in 13 min | **≈ 6.8** (400 × 0.2% = 0.8, plus 6 Whiteout elites × 1) | The rule "1 per Whiteout elite" (L696) floods the Core economy. That is about 30 Cores an hour against about 1 used per 6–10 min Bore run, so the "sustaining at about 1.3 per run" check (M5) means nothing. Fix: about 15% per Whiteout elite, or Cores only from the Bore end chest and Tier III bosses |
| §6 L475 (Whiteout) | 16.7 Frozen, 10.7 Cinders | **≈ 21.7 Frozen, ≈ 14.0 Cinders** | §7 L596 and §8 L686 say the Whiteout adds 30% density; the sum leaves it out (139 × 1.3 × 12%; 7.2 × 1.5 × 1.3). The deficit grows from 6 to about 8 Cinders. Elites every 2 min add more |
| §6 L474, L523 | Cinders 5.0 + 1.6 + 0.5 = 7.1 | **7.2** (5.04 + 1.62 + 0.54) | Rounding before summing |
| §6 L524 | "roughly one unique per 75 minutes" | **≈ one per 115 min** in the first playable | 0.42 unique rolls per 30 min is right (≈ 72 min). But step 6 (L517) turns a unique roll into a Rare when the base has no unique. Only 8 of the 13 Hearth bases (11 types plus ring and amulet) have one, so about 62% of rolls survive (assuming equal base weights). In M1 (1 unique, 11 bases) it is about one per 13 h |
| §4 L180 | Level 70 "≈ 85–90 h in total" | **≈ 82 h of pure killing** at 30 kills a minute against same-level monsters | "In total" suggests play time. The plan's own first-playable ratio (about 33 min of fighting in a 60–75 min run) puts play time at about 150–180 h. State which one you mean. Level 40 is ≈ 8.0 h (plan: 9 h; fine as an estimate) |
| §4 L182, §7 L605 | 23,100 after Skarrow, so you leave at 11 | 20,800 + 2,280 = **23,080 < 23,100** | It is a knife edge, and a slightly low roll means he leaves at level 10. Give Skarrow a ×65 multiplier, or say "near 11" |
| §4 L161 | Warmth 61 at level 1 | **61.5** | Say whether it rounds down |
| §7 L611–617 (hits from full to dead) | Champion 8–16, Unique 7–12, Skarrow 3–4 heavy and 2–3 biggest | **Champion 9–17, Unique 7–13, Skarrow 4 heavy and 3 biggest**; trash 15–29 | You need to reach 0, so round up: ceil(100 ÷ %). The Sledge-Hound's "4–5 heavy" should be 5 |
| §7 L656 (Skarrow stagger) | Deal 5% of his life during the 2.5 s channel | 5% = **335 damage**. The reference build does 45.2 × 2.5 = **113** (1.7%) | One of the three advertised denial methods can't be done by the reference build. See M7 |

Checked and **correct**:
- XP to level 10 (17,100) and to level 11 (23,100), and the last level (1.94 M, multiplier 6.8).
- Level-1 life (76).
- Defence example (33%).
- T(L) and R(L) values.
- Champion and unique time to kill (4.4 s and 8.9 s).
- Sledge-Hound time to kill (70 s) and Skarrow's (212 s).
- The swarm check (24 against 16.6).
- Cinder weights and shares (they sum to 3,239), and "Bale about 1 in 81, about 6 h" (given ilvl ≥ 10; see M4).
- All 6 treasure-class rows sum to 100.
- Equipment per 30 min (138.6) and Frozen (5.6).
- All 9 magic-find table cells.
- Gold (≈ 7,840) and gamble price (1,800 / 2,700).
- The first-playable XP sum (≈ 16,300 + 2,400 + 650 + 1,500).
- Bore levels (69–80) and ilvl 83.
- Average Cores per run (1.3) and depth drift (+0.15).
- Skill points (75) and stat points (345).

### M3. Cinders become mandatory thaw fuel, and the 0.7 ladder can't stretch to 30 (§6 L402–404, L464–475)
- **Thawing eats the Forging supply.** Outside the Whiteout, thawing everything leaves about 1.5 Cinders per 30 min; in the Whiteout the deficit is about 8 (M2). "Any Cinder thaws", so the dominant play is to burn every Soot, Peat and Tallow on ice blocks. Frozen items are strictly better drops (+3 ilvl; whites become Fine with a 50% top-half socket roll). So common Cinders aren't "given a use"; they are taxed away from Kindle Up and from Banked Fire, Snowblind and Longhouse, which are built from exactly those Cinders.
- **Frozen loses the source bonus.** Only "ilvl + 3 and your magic find" is stored (L468). A Frozen drop from a boss therefore loses the ×4 Rare/Set/Unique bonus and, possibly, the first-kill guaranteed Rare. Players will learn that Frozen boss drops are worse.
- **The ladder breaks at 30.** "Each Cinder is 0.7 times as common as the one below", applied to the planned 30, makes the top Cinder (Dawn) **1 in about 103,500 Cinders**. At about 14 Cinders an hour, that is about 7,400 hours. Kindle Up at 3:1 can't bridge it (Bale alone costs 3⁹ = 19,683 Soot).
- **Fix:**
  - Thaw with a dedicated cheap item, or with Soot only. Or lower the Frozen rate (2% / 6% / 5%).
  - Store the source bonus (and any guarantee) on the Frozen block.
  - Use per-band ratios for the planned 30 (for example 0.7 within the common band, a fixed step between bands) and extend Kindle Up to the upper bands with an added ingredient, as D2 does with gems. Show the resulting hours-to-top-Cinder in the plan.

### M4. The Bore recipe makes sockets nearly free, and the Default filter hides the bases it makes valuable (§6 L459, L552)
- **What's wrong:** Bore costs a Rough gem plus Peat (21.6% of Cinders) and socket-rolls any unsocketed Plain or Fine item, from 1 to its cap. It is uniform, and because the item must be unsocketed it can't be rerolled. That is far cheaper than D2's one-per-difficulty quest or its Cube recipe. Every unsocketed Fine base becomes a socket lottery ticket, which shrinks the "socketed white drop" moment the owner loves. Meanwhile the Default filter hides "unsocketed Plain items after level 10", which are exactly the Bore inputs, while Fine and higher-tier ones are not singled out.
- **Fix:** give Bore a real cost (an uncommon Cinder plus a Cut gem, or gold that scales with ilvl). Optionally let it roll only the base's lower half. Make the Default filter keep Fine bases and bases of the current or a higher tier, even when unsocketed.

### M5. The first-playable kit delivers its area clear and 3 of its 10 skills only in the last ~15 minutes (§5 L286–292; §7 L577)
- **When things unlock:** the run reaches level 10 at 17,100 XP, around Barrows floor 9–10 (about 80% of the way to Skarrow). Heartburst (the only real area clear), Spine Wall and Raise Wailer are all gate 10. For about 50 of the 60–75 minutes, the area options are Red Thaw (it needs corpses, and a 50-life corpse bursts for about 15) and Red Slush (4 damage per second). That cuts against "PoE pace" (OB) and pillar 3.
- **Two of the "three builds" have no damage skill of their own.** The slush-and-wall controller's damage in the kit is Red Slush (4/s) and Spine Wall (about 20/s). Clot Shards is not in the 10. The corpse army at level 10 does about 20/s (3 Thralls at +75% plus 1 Wailer) against about 45/s for Leech Bolt. Both lean on Leech Bolt, so only "drain caster" is a standalone build.
- **Open Vein trails the free skill.** Open Vein at level 1 does 14/s and costs 6 Warmth a second. Leech Bolt does 16/s for free. With the reference points, Open Vein does about 25/s against 45/s. Its points go in for the synergy only, which nudges players towards a skill they don't use: the owner's dislike.
- **Fix:**
  - Move Boil (gate 5) into the first-playable 10, or lower Heartburst's gate to 5.
  - Swap Clot Shards in for Spine Wall, or raise Spine Wall's damage, so Clot has its own damage skill.
  - Make Open Vein out-damage Leech Bolt per second for its cost (for example 22/s).
  - Have the bench check "each tab's best kit clears trash within 1.5× of the Vein kit".

### M6. Minion and crowd risk is deferred to M4, though the minion class is built first (§10 Crowds; §11 M0 L838–844, M1 L857; §12 risk 5 L957)
- **Nothing tests it until M4.** M0 stress-tests 150 *enemies* with no allied AI, and M1 has no minion skill. The only minion test is a spike in "early M4" with 6 Thralls, 2 Wailers and 60 enemies.
- **The real ceiling is higher.** It is 7 Thralls (6 plus Throat-Charm), 4 Wailers, 4 Gravehounds (5 with +skills) and the Choirmaster: **about 16–17 minions** among 30–45 on-screen enemies, or more in the Whiteout.
- **Corpses are an unbudgeted cost.** Corpses are a core resource (Raise Thrall, Red Thaw, Gorge, Offering, Skarrow, Hungering), yet the plan sets no corpse cap, lifetime or render method. Skinned corpses would count against the skeleton budget. Hollowborn also have a "shatter" death clip, and the plan doesn't say whether shattered enemies leave a corpse.
- **Fix:**
  - Add 8 allied agents to the M0 stress scene, since allies share NavigationServer3D avoidance.
  - Move the minion spike to the end of M1, at 16 minions and 100 enemies.
  - Specify corpses as static (non-skinned) meshes, capped at about 40 with the oldest removed first, plus which deaths leave one.

### M7. Boss specs: a ladder violation, an unreachable mechanic and unstated tell rules (§7 L607–617, L642–671)
- **The Sledge-Hound breaks the plan's own ladder.** The ladder says "hit for hit" trash < champion < unique < mini-boss < boss. But the Sledge-Hound's normal bite (12%) is below a unique Barrow-Kin or Rime-Caller (7% × 2.2 = **15.4%**) and roughly equal to a champion of them (11.9%). The owner's minimum (mid-boss above trash) holds; the plan's stated rule doesn't.
- **The stagger option can't be done** (see M2: 335 needed, 113 available).
- **Speed may shorten tells.** Phase 3 adds "+20% speed". If animation speed also shortens tells, Triple Slam's 0.9 s tell drops to 0.75 s, under rule 1's 0.9 s for 25%+ hits.
- **Belly Roar breaks the 50% cap.** It deals 10% every 0.5 s for 3 s, 60% in total, with a 50% slow while you are inside, which exceeds the "no Tier I hit over 50%" spirit.
- **Fix:**
  - Raise the Sledge-Hound's normal hit to 16% (or cap unique monsters at ×2.0 damage).
  - Set the stagger threshold at about 1.5% of max life (≈ 100), or use a stagger meter.
  - State that speed buffs never shorten tells.
  - Cap Belly Roar at 4 ticks, or put "a channel's total also obeys the 50% cap" in the telegraph rules.
  - Add the fight test "every denial method succeeds with the reference build".

### M8. The 3D art cost for the two bosses and the hound family is not stated (§5 L229–233; §7 boss tables; §12 risk 2)
- **What's wrong:** the plan honestly lists the hero's 12 clips and each skill's effect. The bosses need bespoke animation that no CC0 humanoid library provides:
  - **Sledge-Hound** (a quadruped harnessed to a sledge): bite pair, chain lash, sledge drag, snapping the harness, pounce, howl, circle-rush, plus a sledge prop with its own physics or animation.
  - **Skarrow** (an oversized humanoid): swipe, two-fist slam, hurl, belly roar, a walk-to-corpse feast channel, triple slam, a grab with the hero held (a paired animation), and a stagger.
- **Risk 2 only says "import and animate one CC0 quadruped and one oversized humanoid".** The plan never says who authors these 15–20 clips. 3D §3 says agents can't judge or sculpt by eye, so this is hand work in Blender, and that is where the owner's time or money goes.
- **Fix:**
  - Add a "boss animation budget" line per boss (number of clips, source: CC0, retargeted, or hand-keyed in Blender, and who checks them).
  - Plan a fallback: a grab without a paired clip (the hero simply locked and hidden), and a feast as a loop on the existing crouch-eat clip.
  - Bring the M0/M1 quadruped check forward as a hard gate before M4 boss work.

### M9. M1 is too big for one pass, and owner check 6 can't be reached through play (§11 M1 L846–902)
- **The scope is much larger than 3D §8's M1** ("3 skills, 2 monster types, R3 lock, drops, grid inventory, potions, one attachment slot"). On top of that it adds: a 3-tab skill-tree UI, character sheet, stash, Ember Pot UI and recipe, a Forging, 5 Cinders, gold, a vendor and selling, the filter presets, a map overlay, champion and unique affixes, auto-pickup, kill refill, damage numbers, decals, placeholder sounds for every §9 slot, versioned saves, statistics tests, the bench and a fight test. A cut order exists, but "one pass" is unrealistic.
- **Owner check 6 depends on luck.** The 200 × 60 m strip has about 32 trash, 3 champions and 1 unique with 4 minions, so about 40 kills. That gives about **7 equipment drops and 0.4 Cinders per clear**. A 2-socket Plain lancet or dagger turns up about 0.08 times per clear, and Peat and Tallow each need several clears. The owner can't make Banked Fire in a 20-minute session.
- **Levelling won't happen either.** "Levels 1–8" are unreachable: a clear gives about 480 XP, against 8,400 to reach level 8. Monster respawn on re-entry isn't specified.
- **Fix:**
  - Split M1 into **M1a, combat feel** (camera, lock, 3 skills, dodge, 2 families, belt, hit feedback, save) and **M1b, the loot loop** (drop roll, grid, filter, Cinders, Forging, vendor, stash, Ember Pot).
  - For check 6, have the vendor stock a 2-socket Plain lancet and have a start-square chest give Peat and Tallow. Or state the debug kit explicitly.
  - Specify area respawn on returning to the fire.

### M10. D2 departures are justified with reasons the owner didn't give, and not all of them are asked (§4 L165; §6 L547; §13)
- **No hit chance.** "No hit-chance rolls" is backed with "damage that makes sense (OB)". In OB, that phrase is about the damage ladder (a mid-boss must hit harder than trash), not about misses. Removing attack rating also removes one of D2's core item stats (the attack-rating affix line). This choice is **not** among the 21 questions.
- **No durability.** "No durability… the owner never asked for it." The owner said D2's "whole item balancing is perfect", and durability is part of that: it is what limits ethereal items, which Sys §1 lists as rule 3 of "why whites stay valuable". Ethereal items vanish from the plan without mention, and "Why white bases stay valuable" (L444–448) quietly drops rules 3 and 5.
- **Not asked at all:** kill-refill potions (L210), Magic and Rare socket caps (2 and 1 against D2's 4 and 2, L317–318), and the free i-frame dodge for all classes (L294–297).
- **Fix:** change the reasons to the plan's own ("PROPOSED: our call, because…"). Add owner questions for hit chance and attack rating, ethereal items, kill refill and the socket caps. See the departures list below.

### M11. The "D4-style continuous world" is never specified (§0 L13; §2; §8; §10)
- **What's wrong:** OB's world wish is "combine the world aspect of D4". The plan says "the world is connected" and lists strongholds, cellars and events. It never says whether the outdoor zones join seamlessly (D4, streamed) or through load transitions (D2 acts and zones). In Godot 3D this is a real tech and scope decision: streaming, navmesh per chunk, occlusion, and whether Drift Road → Blackpine → Frostgate is one scene. There is no test for it and no owner question.
- **Fix:** add a PROPOSED line (for example "outdoor zones join without loading screens through streamed chunks; dungeons, cellars and the Bore load"), a performance test for a zone seam, and owner question 22.

### M12. Shipped names taken from, or close to, other games (§0 L13 says "Every name… is our own")
- **Exsanguinate** (Vein, gate 23, L249) is a Path of Exile skill gem (PoE 1 since 3.14, and PoE 2): a blood-tendril, life-cost physical spell. It is the same fantasy and the same name. Rename it.
- **Plated Belt** (L202, L347) is a Diablo II base item, and in D2 it also gives the top belt capacity (16 slots = 4 rows). Rename it (for example "Iron-Ring Belt").
- **Ember family against Torchlight.** Torchlight's socketable gems are "Ember" gems, and Torchlight II's fire and elemental caster class is the **Embermage**. Rimeblood combines Cinders (coals) set into sockets, the **Ember Pot**, **Ember Draught** and the **Emberkeeper**, a fire caster. That reads as Torchlight-adjacent. The class name came from the pitch and the owner liked the world, so this is an owner question, not a silent rename. The Ember Draught and Ember Pot could move to a "Coal-" or "Hearth-" stem.
- **"Tempered" (orange crafted)** is close to Diablo IV's Tempering crafting system. **"Forging"** sits near Last Epoch's forge and "Forging Potential". Both of these are from memory, not web-checked; they are lower risk but worth the trademark pass.
- **Hollowborn** is the title of a 2026 Steam game (*Hollowborn: The Military Incident*) and several itch.io projects. Add it to the trademark check (question 21).
- D2-style colours (blue magic, yellow rare, green set, gold unique, orange crafted; blue champions, gold unique-monster names) and the 10 × 4 inventory are genre conventions. They are fine, but they add up to D2's look and feel (Sys §8, *Tetris v. Xio*); note them for the trademark and originality pass.
- **Fix:** rename Exsanguinate and Plated Belt now. Add Ember/Emberkeeper and Hollowborn to question 21 with a recommendation. Change L13 to "intended to be our own; trademark check pending".

### M13. Item-roll rules have gaps an implementer must guess (§6 L332, L351–357, L508–520)
- "The treasure class picks the tier", but the TC table has no tier column. Base levels are not defined per base (step 3 says "base level ≤ ilvl"), and overlap weights for Hearth and Raider (ilvl 22–30) are missing.
- The Frozen rule conflicts with step 3: step 3 picks a base "from the allowed tiers" before the Frozen roll, while Frozen rule 4 says "tier … rolls only then".
- Quality chances are listed as one-by-one in order, but the plan doesn't say whether each chance is absolute or applies to what's left. The plan's "41.7 Magic" assumes absolute, while one-by-one-of-what's-left gives about 38.9.
- Magic find "× (1 + effective MF)" isn't restricted, so as written it raises Fine and Worn too.
- Uniques and sets have no item level, so "none exists for that base and ilvl" can't be checked.
- There is no gold-per-drop formula (the "40" at level 10 has no source), and no rule for potion size or gem grade by ilvl.
- **Fix:** add base `level` and tier weights to `bases`. Say "Frozen picks the type at drop, and the tier at thaw using ilvl + 3". Define the quality roll exactly (D2's one-by-one-of-what's-left), and that MF applies to Magic, Rare, Set and Unique only. Add `level` to uniques and sets, plus gold, potion and gem tables. Without these the statistics test (±5%) has no reference.

### M14. The Whiteout scales to the player, contradicting two non-goals (§1 L49; §8 L685; §12 L974)
- **What's wrong:** "No monster scaling to the player's level" and "Level scaling: deliberately left out" sit beside "Whiteout monster level = your level + 2". The Whiteout behaviour is fine and D2R-faithful (terror zones do this, clamped). But the non-goals as worded are false, and Sys §4 flags scaling as the thing the owner should be wary of.
- **Fix:** re-word the non-goal to "no scaling in normal areas; only the Whiteout lifts monsters to your level + 2, clamped", and include it in question 8.

### M15. M5 has no source for its first Ice Cores (§8 L680, L696; §11 M5 L939–945)
- **What's wrong:** Cores drop "in Tier III Whiteout zones … and from Bore caves". M5 only has a temporary Tier II table, so there is no Tier III and no way to get the first Core. The M5 owner check ("farm for 30 minutes with Cores sustaining") can't start.
- **Fix:** in M5, Cores drop from the Tier II Whiteout and from Skarrow, at rates from the corrected M2 row.

---

## Minor

1. **§4 L165 / §6 L414, L491. Random blocking.** "Every hit lands", but shields have block chance (Brand +8% block, The Millstone +20% block). It's fine to keep block, but define it (base block per shield, its cap, whether it works against spells) and drop "every".
2. **§4 L165. Damage-reduction stacking.** Hardened Blood's "+1% physical reduction per point" and Carapace's "+40–60% damage reduction": how do they stack with the 75% Defence cap? Add the order and an overall cap.
3. **§4 L154. A dead stat.** Agility "+1% ranged weapon damage", but no ranged weapon bases exist. Remove it, or say it's for a future class.
4. **§4 L174. XP penalty direction.** The penalty for monsters *above* you isn't stated. It matters for Bore depths (a level-64 player in a level-74 cave loses 75% XP as written).
5. **§3 L106–113. More skills than buttons.** The gamepad has 8 skill slots, but the first-playable kit is 10 active skills. Say that's a deliberate choice, or add LB + RB and LB + RT.
6. **§3 L116. L3 hold.** "L3 (hold) shows labels" means pressing the stick you're moving with. Make it a toggle, or put it on View (tap).
7. **§3 L137. Missing grid sizes.** No inventory size for the hand axe or the Vessel.
8. **§5 L274. Gorge has no prerequisite** but does nothing without Thralls. Have it need Raise Thrall.
9. **§5 L273, L277, L279. Ambiguous minion counts.** "+1 per 4 points" etc.: does the count start at point 1 (giving 3 at level 5) or after the first? Give the level of each step.
10. **§5. Minion targeting.** Nothing says whether minions follow the R3 lock, attack the nearest enemy, or follow commands.
11. **§5 L292. "Every gate is level 10 or lower"** is true, but the kit needs all 10 points by level 10 just to unlock it. Say so.
12. **§6 L31, L332. "33 bases" in the first playable.** Raider (ilvl 22+) and Rimeforged (45+) can't drop there (max ilvl about 16). Only 11 bases plus ring and amulet are reachable, so the "higher-tier base is best" incentive can't be shown. List 13 for the first playable, or add a Raider drop window.
13. **§6 L355. Top-rank weighting.** The highest eligible rank gets weight 3, so top ranks are common the moment ilvl allows them. Check this in the statistics test, or flip it so lower ranks are commoner.
14. **§6 L442. Bale isn't universal.** It drops only at ilvl ≥ 10, so the "1 in 80, ≈ 6 h" figure holds in the Barrows, Gnawing Hall and Whiteout only, not in normal Blackpine farming. Say so.
15. **§6 L470. Top-half sockets vs low counts.** The Frozen-white top-half socket roll can never give 2 sockets once the cap is 4 or more, so Banked Fire and Snowblind bases never come from thawing at higher ilvl. Probably fine, but state it.
16. **§6 L506. Frozen boss guarantee.** Does the guaranteed boss Rare survive a Frozen roll? Specify.
17. **§6 L313 vs §4 L156, L161. Warmth vs mana.** Spirit says "other classes call it mana", but the Ember Draught and the Banked affix say Warmth. Say which word the shared potion and affix show for each class.
18. **§7 L571, L575. Assumes M0 passes.** Rimelice "vertex-animation crowd from day one" presumes the M0 result. Write "if M0's VAT path passes; otherwise a smaller swarm".
19. **§7 L664. Ice Hurl shards.** Can the 3 split shards (18% each) hit together for 54%? If so, rule 4 and the 50% cap apply. Space the shards.
20. **§11 M1 L881. Hit-stop frequency.** Hit-stop "on hits over 10% of the target's life" fires on nearly every Leech Bolt hit (22 against 66). Specify once per cast and capped per second, or the game freezes about 10% of the time.
21. **§11 M1 L869. Affix list doesn't match its own rule.** The "those that can roll at ilvl 1–4" list leaves out #5 Rimed (alvl 2), #16–17 (alvl 4) and #28 Brambles (alvl 1). Add them, or say why they're excluded.
22. **§10 L813 vs §11 M0 L841. Pass rule.** The test is "slowest 5% under 16.6 ms" while the owner check is "holds 60 fps". Use the same pass rule in both (95th percentile plus no frame over 33 ms).
23. **§9 / §11. Mixamo account.** Mixamo needs an Adobe ID. Creating an account is an owner action, so add it to the M0 checklist.
24. **Overloaded names.**
    - "Brand" is both Cinder #7 and the Rekindling Brand.
    - "Bore" is both an Ember Pot recipe and the drill rig.
    - "Heatless" is a monster affix and a Core modifier with different effects; so are "Cold Heart" and "Cold Hearts".
    - "Thaw" names a recipe, a dungeon, an event, a Forging and a Rimebreaker tab.
    - "Throat-Charm" sits beside "charms: left out".
    - The Sledge-Hound is "a Hollowborn hound" while Hollowborn is the humanoid family.
    - Rename the recipe to "Pierce" and the respec item to "Rekindling Mark", and so on.
25. **§13 L996. Undefined term.** Question 13 refers to "its scroll", but Forging scrolls are defined nowhere. Define them in §6, or drop the phrase.
26. **§7 L656. Fire-bowl burning.** "Corpses within 2 m of a fire bowl burn after 3 s" while Skarrow's feast channel is 2.5 s. Say whether a feast in progress is interrupted.
27. **§13. Partly answered by OB.** Question 7 asks "Camera: 55° pitch, 45° diagonal, one zoom?". OB already decided a fixed angle; only the numbers are open, so word it that way. None of the 21 is fully answered in OB. Questions 3, 9, 10 and 16 are the right ones to ask. Add the missing ones: hit chance and attack rating, ethereal items, kill refill, Magic and Rare socket caps, how the world joins (M11), the name collisions (M12), and the starting skill point (B1, a design call the owner may want to see).

---

## Checked and fine (short)

- **§0 "Decided (OB)" items** all match OB: world, Godot 4.7.2 Forward+ with the reopen condition, stylised look, fixed camera, classes, Leechwright first, the project path and Blender, and no spending. There are no invented owner decisions.
- **The Forging rule (L421–431)** matches Sys §1 exactly: Plain or Fine only, type, exact socket count, empty sockets, order, base stats kept, and wrong order gives the Cinders' own bonuses.
- **Skill trees:**
  - All 30 prerequisites point to lower gates.
  - The 2/2/2/2/1/1 layout holds in each tab.
  - Each tab is viable as an endgame build: Vein drain, Clot physical with Brittle Mark and Red Glacier, Choir summoner.
  - "Points ≤ level − gate + 1" and the cap of 20 follow D2.
- **Owner playtest lessons:**
  - Bosses have 6 and 10 moves across phases, with no move three times in a row and no idle gap over 2.5 s.
  - The damage ladder exists (apart from M7).
  - No skill prompts; R3 lock rules are specified in detail; gamepad first.
- **Tests:** headless, a bench budget under 5 minutes, fight tests against the real boss scenes, faint tests during every boss move with reset, stuck-state, respawn and save checks, and the statistics test. All good, once M13 gives the statistics test exact tables.
- **The M0 crowd result is treated as pending** (§10 "Crowds (pending M0)", the reopen clause). The exceptions are Minor 18 and M6.
- **Money and AI art** are correctly gated: no paid kit without approval, and AI art logged for the Steam disclosure.

---

## Departures from Diablo II the owner should explicitly approve

1. **No hit chance or attack rating.** Every attack lands, and Defence reduces damage instead. D2 has attack rating against defence, and items roll attack rating. *Not in the questions yet.*
2. **No durability, repairs or ethereal items.** D2's ethereal trade-off (+50% base stats, no repair) disappears with them (question 3; ethereal not asked).
3. **Level cap 70** instead of 99, with three world tiers across 70 levels (question 10).
4. **Resistance penalties 0 / −30 / −60** instead of 0 / −40 / −100 (question 16).
5. **Death costs 10% of carried gold**, plus a small XP loss in Tiers II and III, and there is **no corpse run**. In D2 your gear stays on your corpse and XP is partly recoverable (question 5).
6. **Potions refill from kills** (PoE-style) on top of drops and the shop (*not asked*; see M1 for the exploit).
7. **Mana is called "Warmth"** for the Leechwright, and the potions are renamed (question 2).
8. **A free dodge roll** with a short invulnerability window for every class, with 2 charges. D2 has none (part of question 1).
9. **Magic items take at most 2 sockets and Rares 1** (D2: 4 and 2). Socket caps also depend on item level (*not asked*).
10. **Frozen drops:** some items drop unidentifiable and unusable until you thaw them with a Cinder (question 9).
11. **A cheap socketing recipe (Bore)** that any plain or fine item can use. D2 limited this to one quest per difficulty or an expensive Cube recipe (*not asked*; see M4).
12. **Respec free until level 15**, then one per tier, then a craftable token (question 6).
13. **Skill tiers unlock at levels 1/5/10/16/23/30** instead of 1/6/12/18/24/30 (*not asked*; low stakes).
14. **No hirelings, charms or weapon swap for now** (questions 15 and 19).
15. **Crafted items** (Tempered, D2's orange crafts) deferred until after M5 (*not asked*).
16. **The rotating zone (Whiteout)** moves every 20 minutes of play time and scales to your level + 2 (question 8; D2R's terror zones are similar).
17. **Auto-pickup** of gold and potions (question 4).

---

## What I could not check

- **Play feel and real numbers.** No game code exists, so nothing was run. Every arithmetic finding is a paper check of the plan's own formulas.
- **Asset availability.** Whether Quaternius UAL or Mixamo have usable casting clips, whether a CC0 quadruped exists, and whether giant or boss clips can be retargeted. The plan also leaves this to M0 and M1.
- **Godot 4.7.2 performance** for 150 enemies plus minions on the RTX 2070. That is M0's job.
- **Trademarks.** I only spot-checked four names on the web (Exsanguinate, Plated Belt, Torchlight's Ember and Embermage, Hollowborn). "Tempered" (D4) and "Forging" (Last Epoch) are from memory. The other names were not searched. A proper trademark check is still question 21.
- **D2 facts** beyond those in the systems brief (for example, D2's exact starting skill points) were not re-verified at source.
- **The file's state.** It was modified at 13:35:04, when this review started. If it changed afterwards, re-check the line numbers against the hash above.

### Web sources used for the name checks
- [poewiki: Exsanguinate](https://www.poewiki.net/wiki/Exsanguinate), [poewiki: Version 3.14.0](https://www.poewiki.net:443/wiki/Version_3.14.0), [poe2db: Exsanguinate](https://poe2db.tw/Exsanguinate)
- [Classic Battle.net: D2 Normal Belts](https://classic.battle.net/diablo2exp/items/normal/belts.shtml), [Fextralife: Plated Belt](https://diablo2.wiki.fextralife.com/Plated+Belt)
- [Torchlight Wiki: Gems (T1)](https://torchlight.fandom.com/wiki/Gems_(T1)), [Giant Bomb: The Embermage](https://giantbomb.com/wiki/Characters/The_Embermage)
- [Steam: Hollowborn: The Military Incident](https://store.steampowered.com/app/4436270), [itch.io: Hollowborn](https://famouspizza.itch.io/hollowborn)
