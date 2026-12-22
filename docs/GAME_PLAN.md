# Rimeblood: Game Plan

**Owner-approved for M1a on 2026-11-28; later milestones' open questions listed in §14.** Writer, revision 3 (after the independent review in `plan/REVIEW_GAME_PLAN.md` and the owner's answers in OB).

**World structure revised 2026-12-02 (owner: "All as recommended" to `planning/CONTENT_ROADMAP.md` D1–D9):** the three world tiers are now three story chapters with their own acts, one level band per act, and nothing is replayed at a higher difficulty. The sections below are updated to match: §2 (chapters and bands), §4.1 (death, respec, penalty), §6 (item tiers), §7, §8 and §11. The story itself is `story/STORY_BIBLE.md`; names in this plan are renamed by their own change.

**Inputs:** `OWNER_BRIEF.md` (**OB**), `pitches/PITCHES.md` (**Pitches**), `research/ARPG_SYSTEMS_BRIEF.md` (**Systems §n**), `research/RIMEBLOOD_3D_BRIEF.md` (**3D §n**).

**Labels.** **Decided (OB)**: the owner chose it ("OB 2026-11-28" = the section "Decisions … the plan's departures from Diablo II, and the gamepad"). **PROPOSED**: my call, with a one-line reason; the owner can overrule it. **Every number is a test value** for the bench (§10). Names are intended to be our own; none is trademark-checked yet (§14). Every departure from Diablo II is in §13.

---

## 0. In short

**What it is.** A single-player 3D action RPG, gamepad first: Path of Exile's pace, Diablo II's items and builds (§13 lists every difference), and a Diablo IV-style connected world. Nine winters ago the Skarn's towns cut their fires out of the sun's heart; the dying sun drinks the warmth of everything near it, and the Leeched it sends out hunt the living for heat, and heat is blood. The story is `docs/story/STORY_SPINE.md` (signed off by the owner, 2026-12-02).

**Pillars:** (1) the item hunt never ends; (2) your build, your choice; (3) fast hands, loud kills; (4) fights that make sense; (5) blood is heat.

**Decided (OB):**
- Rimeblood's world, all new. Godot 4.7.2, 3D, Forward+. **M0 passed** on the RTX 2070 (150 enemies about 280 fps, 250 about 185 fps at 1080p, placeholder models); the decision stands.
- **Guiding line:** D2's systems plus PoE's pace, but its own game, not a clone of either.
- Stylised look carried by lighting, fog, snow, firelight and blood. Fixed camera angle.
- Classes Hearthkeeper, Rimebreaker and Leechwright; **the Leechwright first**. The Leeched (first the Hollowborn, then the Hollowed), the Widow of Varrow (was Mother Rime), the Hearthkeeper and the Hearth-Pot are the owner's renames.
- **The D2 departures and gamepad (OB 2026-11-28):** no misses; no durability, repairs or ethereal items; level cap 70 for now; D2-style potions with a small kill refill; a dodge roll for every class; death costs some gold plus a little XP in later chapters, no corpse run; mana is called Warmth; no hirelings, charms or weapon swap for now; the §3 gamepad layout as a start.
- Project at `~/Projects/rimeblood`, private repo. Blender 5.3.0 installed (Flatpak; `blender` runs headless).
- **No spending:** free CC0 kits and free animation libraries until the owner sees the look test and approves a budget. AI art in the shipped game: **allowed for any asset** (owner, 2026-11-30), logged in `assets/AI_ASSETS.md` for the Steam disclosure.

**First playable:**
- **Class:** the Leechwright with a basic attack, a free Leech Bolt rank, 10 skills (all unlocked by level 6), a movement skill and a dodge.
- **World:** Saltwick Hold, Drift Road, Blackpine Wood, the Frostgate Mill stronghold (the Sledge-Hound), and the generated Thaw Barrows with Skarrow Hollowbelly at the bottom.
- **Content:** 5 families; 13 droppable bases, 30 example affixes, 8 uniques, 2 sets; 10 Cinders, 4 Forgings, 5 Hearth-Pot recipes, Frozen drops; the Whiteout on one zone.
- **Length:** 60–75 minutes; you meet Skarrow at level 10 and leave at 11.

**Order of work:** M0 engine spike (done, passed) → M1a combat feel → M1b loot loop → M2 look test → M3 art route trial → M4 first playable; then M4f quests and the talk panel → C0 creature spike → C1–C10, one per act (art one act behind) → E1 the endgame after the dawn (the old M5) → E2 the fourth shard (owner, 2026-12-02; `planning/CONTENT_ROADMAP.md` §7).

---

## 1. Pillars and non-goals

**The owner's guiding line (OB 2026-11-28):** *D2's systems plus PoE's pace, but its own game, not a clone of either.* Every design call below is checked against it.

| # | Pillar | From the owner (OB) | In practice |
|---|---|---|---|
| 1 | **The item hunt never ends** | "The whole item balancing is perfect"; runes and their recipes; "endless replay with loot chasing" | The full quality ladder, socketed plain bases, Cinders and Forgings, fixed area levels; farming, the Whiteout, Ice Cores |
| 2 | **Your build, your choice** | Skill trees; dislikes being pushed into skills he isn't using | 3 tabs of 10, free points, synergies; no prompts or auto-spend; a respec from day one |
| 3 | **Fast hands, loud kills** | Path of Exile and Torchlight pace; "art and sounds will go a long way" | Dense packs, an area clear by level 6, a movement skill and dodge, a loot filter, strong hit and drop feedback |
| 4 | **Fights that make sense** | Bosses that fight; a mid-boss hits harder than trash; R3 target lock | Bosses with phases and 6+ moves. A strict damage ladder (§7). Readable tells. R3 lock is core |
| 5 | **Blood is heat** | The theme of blood and evil | Every system uses the world's language. The Leechwright drinks warmth, Cinders are coals, loot comes Frozen, and every town fire is a piece cut from the sun's heart |

**Non-goals:** no multiplayer or online play (owner 2026-11-30: single-player confirmed; co-op may be revisited after the core game, not planned now); no "AAA" detail (3D §1 rules it out; we aim for dark, moody and readable); no monster scaling in normal areas (only the Whiteout lifts monsters to your level + 2, clamped, §8); no rotating camera. More in §12.

---

## 2. World and story frame

The story is the owner's signed-off spine, `docs/story/STORY_SPINE.md` (2026-12-02), and the story bible built on it,
`docs/story/STORY_BIBLE.md`. Those files win over this summary; nothing here adds lore beyond them.

- **The Skarn:** the country, the cold north where the game is set: pine, peat bog, grey sea and longhouses.
- **The sun and its heart:** the sun is a living thing with a heart of burning coal. Nine winters ago, in the worst winter
  anyone remembered, a party of hearth-witches climbed the Varrow glacier to cut one small coal from it; the whole
  heart-coal came away. They broke it up: each town's one great fire is a piece, and the largest pieces, the
  **Sun-shards**, were sold abroad from Saltwick's quay. Heartless, the sun fell into the glacier, dying, and pulls the
  warmth out of everything near it. That is the cold and the night.
- **The Leeched:** people the sun has drained, relit with a spark and sent out to bring back more warmth, and their dead.
- **The Widow of Varrow:** the hearth-witch who led the climb and packed the sun in ice to slow its drinking (the Skarn
  says she smothered it). Chapter I's villain and by the end the hero's ally: right about the danger, wrong about the cure
  (her Rime-Callers freeze living people whole so the thing in the ice has nothing to drink).
- **The Red Sun:** the great evil, a hungry mind grown in the sun's wound and waking. **The coal-lords**, who bought the
  Sun-shards, are the human evil.
- **The one-fire towns:** each keeps one great fire, a piece of the sun's heart, and every fire is a target. Relight a
  stronghold's fire and it becomes a waypoint or town.
- **The Leechwright:** a surgeon who draws warmth from the living and the dead, behind a beaked mask. The craft is the
  Red Sun's own craft in small, which is why the Skarn fears the mask. Pitch 1's blood mage; here blood magic is heat magic.
- **Three chapters:** I. The Clamp (the Skarn, ending at Varrow and the Widow), II. The Coal Road (new lands across the
  frozen sea, the Sun-shards), III. The Red Sun (down the Bore at Saltwick and inside the sun's veins). The ending, and
  why the endgame exists (the hero survives, cold), are in the spine.
- **People speak:** a talk panel with the words and a recorded voice, no lip-sync; the hero speaks through the mask and
  the Leeched repeat their own last words. Lines are written first (spine, "How it is told").

**Tone:** hard, hungry and quiet (quiet means sparse, not silent: people speak). Red blood steams on white snow under a black sky. No planned cutscenes.

### Chapters, acts and level bands (Decided, owner, 2026-12-02)

Three chapters of one campaign, ten acts, one level band per act; nothing is replayed at a higher difficulty. Fixed monster levels per area (Systems §6, structure A). *Reason: "item level = monster level" holds, and out-levelling an area feels real.* Who and why: `story/STORY_BIBLE.md` §8; the build: `planning/CONTENT_ROADMAP.md` §4. Acts 2, 5 and 9 are fold points, decided when each is about to start.

| Chapter | Act | Region | Levels | Its own look |
|---|---|---|---|---|
| **I. The Clamp** | 1 | **Saltwick Coast** | 1–12 | Grey sea ice, black rock, whale ribs, salt-crusted boats, amber windows |
| | 2 | **The Mirewold** | 12–22 | Black peat bog, half-sunk longhouses, steam vents, yellow-green marsh-lights |
| | 3 | **The Ashfell** | 22–32 | Farms whose fires were stolen: ash in the snow, charred beams, embers that flare |
| | 4 | **Varrow Glacier** | 32–40 | Blue ice canyons, the clamp of ice and chain round a red heart |
| **II. The Coal Road** | 5 | **The Lashed Fleet** | 40–44 | A hundred ships frozen and roped round a lightship |
| | 6 | **The Warm Dark** | 44–48 | Heat without light: black sky, steam, white wheat |
| | 7 | **Gledeholm** | 48–52 | A forge-city setting great coals in order |
| **III. The Red Sun** | 8 | **The Undervein** (down the Bore) | 52–56 | Red-ice capillaries under the coast and the wood |
| | 9 | **The Kept Holds** | 56–59 | Villages closed in red ice at supper |
| | 10 | **The Heart** | 59–62 | The heart in the ice (sheet 08) |
| **After the dawn** | — | The endgame: the Bore's deep caves, the Whiteout over every zone | Hero 62–70 (the caves 69–80, below) | Short grey days; play at night and underground |
| | — | **The fourth shard** (the pinnacle, under Saltwick) | 72 | — |

**Chapter caps:** 40 / 52 / 62; the hero's endgame to the level cap of 70 (the Bore's caves run above it, monster level 69–80).

### How the world joins (PROPOSED)

- **Each outdoor zone is its own hand-built scene** (3D §6), about 400–500 m long. Zones meet at narrow edges (a pass, a bridge, a gate). Near an edge the next zone loads in the background and swaps in as you cross; a short fade covers it if loading isn't ready.
- **Dungeons, cellars and Bore caves** load as instances.
- *Reason:* it reads as one connected world while each zone keeps its own navmesh, lighting and tests; full streaming costs far more. Revisit after M4.
- **Test (M4):** crossing Drift Road → Blackpine Wood shows no frame over 33 ms.

### Region 1, trimmed to the first playable

| Place | Kind | Level | First playable? | Notes |
|---|---|---|---|---|
| **Saltwick Hold** | Town | — | Yes (small) | One great fire; smith, healer, ice-cutter (gambling), stash, waypoint. The Bore later |
| **Drift Road** | Outdoor | 1–3 | Yes | Coast road of drifts and wrecked sledges. 2 cellars, 1 event |
| **Blackpine Wood** | Outdoor | 4–7 | Yes | Black pines, frozen streams, woodcutter huts. 2 cellars, 1 event. The M4 Whiteout zone |
| **Frostgate Mill** | Stronghold | 7 | Yes | A frozen watermill. Boss: **the Sledge-Hound**. Relighting gives a waypoint, a second town and a quest skill point |
| **Thaw Barrows** | Generated dungeon | Floors 8 / 9 / 10 | Yes | Burial mounds. 3 floors of prefab rooms. Barrow-Kin and Rimelice |
| **The Gnawing Hall** | Fixed arena | 11 | Yes | **Skarrow Hollowbelly's** lair, with four fire bowls |
| **Weeping Falls**, **Ice Mine** | Outdoor, dungeon | 9–11, 11–12 | Later | A climbing layout; an optional farming dungeon |

**Bosses:** **the Sledge-Hound**, a huge frozen hound still harnessed to an iron sledge of corpses; **Skarrow Hollowbelly**, a starved giant who slams, throws ice and eats corpses to heal unless you deny him.

---

## 3. Controls and camera

**Camera.** Fixed angle (Decided, OB). **PROPOSED numbers:** 55° pitch, 45° diagonal yaw, about 16 m away, field of view 45°, one zoom. *Reason: the diagonal shows two faces of each building.* Anything between camera and hero dithers out.

**Gamepad (Decided, OB 2026-11-28, as a start; remappable; PlayStation in brackets). Updated 2026-11-30 to the shipped
bindings (UI overhaul decision D11; `tools/setup_input.gd` is the source):**

| Input | Action |
|---|---|
| Left stick / right stick | Move / aim. A firm flick while locked switches target |
| **R3** | **Target lock on/off** |
| A (✕) | Pick up or talk if something is highlighted; otherwise the **Basic** slot (the basic attack) |
| X, Y, RB, LT, RT | The other five of the **six skill slots** (owner decision 2026-11-28): Core, then slots 1–4. Assigned on the Skills tab |
| B (○) | Dodge |
| LB (L1) | Drink the next draught in the belt |
| D-pad up (hold 2 s) | **Town portal** (owner 2026-11-30, below). The rest of the d-pad is not bound in play (the belt is drunk with LB) |
| View | Full map (open / close; M4a owner playtest). Item labels: Options tab, L on the keyboard. A corner map is always shown |
| Start | Menu (LB/RB switch tabs) |

**In menus** (UI overhaul, `docs/planning/UI_OVERHAUL_SPEC.md` §4): d-pad / left stick move the cursor, A select, X quick
move, Y use or Stoke, B back, R3 drop (twice), LB / RB tabs, LT / RT side panel (in a shop: backpack / stock), **L3
compare on / off**, the right stick scrolls the detail card (up / down) and picks the ring to compare (left / right).

**Town portal (Decided, owner 2026-11-30; Diablo IV's).** Free and unlimited, no scroll. Hold d-pad up (T) for 2 s: a
ring fills over the hero; moving, dodging, casting, a hit or letting go cancels it. A portal opens where he stands and
takes him at once to the last town he visited (Saltwick Hold; Frostgate Mill once relit), where a second portal stands.
Either portal can be used (A or a click): the field one goes to town, the town one back to the exact spot and closes
both (in a cellar too). A new portal replaces the old. Refused in a town, inside a boss's room while it lives (within
its room radius of the boss's place: the hound's yard, the Gnawing Hall; the rest of the zone is fine), and in the boss
practice starts. **Backlog: the town portal needs art, VFX / animation and sound (owner, 2026-11-30);** its look is a
placeholder ring and its sound slots (`portal_open`, `portal_travel`, `portal_close`) are stand-ins. The open portal is saved with the hero, so it survives zone loading and a quit and reload (`TownPortal`).

**R3 lock rules (PROPOSED):**
1. Lock the best target within 20 m in a 60° cone: boss, then unique, champion, normal, if the higher one is within 1.5× the nearest's distance. It gets a ring, and its name and life bar show at the top.
2. Aimed skills, minions and the basic attack go to the lock; ground skills land at its feet. **The movement skill and dodge follow the left stick, never the lock.**
3. R3 again or 25 m breaks it. On a kill it jumps to the next enemy within 8 m (a setting).
4. With no lock, skills soft-aim at the nearest enemy within 30° and 15 m.

**Keyboard and mouse (shipped bindings, D11):** left click moves, interacts or basic-attacks (hold Shift to attack in
place); right click is the Core slot and 1–4 the other four slots; middle click locks. Space dodges, Q drinks, F
interacts, T (hold 2 s) opens a town portal, Alt shows labels (L toggles them), Tab map, I / C / K screens, Z filter, Esc menu. In menus: arrows, Enter,
Backspace (quick move), Delete (use), G twice (drop), Shift (compare), PageUp / PageDown (scroll the card), [ / ] (the
ring to compare), and the mouse (click, right click, wheel).

**UI screens:**

| Screen | Contents | Milestone |
|---|---|---|
| Inventory | 10 × 4 grid with paper doll. Sizes: ring, amulet, Cinder, gem, potion, Tinder 1×1; lancet, dagger 1×2; hand axe 1×3; staff 1×4; helm, gloves, boots, shield, vessel 2×2; belt 2×1; body 2×3; Ice Core 1×2 | M1b |
| Character sheet | Stats with + buttons, life, Warmth, Defence, resistances, damage per skill (from §4.2), magic find. No spending hints | M1a |
| Skill trees | 3 tabs with prerequisite arrows, current and next level, synergies. An unspent-points badge and nothing else | M1a |
| Stash | Personal 10 × 10 tab; a material tab (Cinders, gems, Tinder, stacks to 999); 3 shared tabs. Ice Cores go in the grid tabs only (each has its own depth and modifiers; UI overhaul decision D10, from E1) | M1b / M4 |
| Hearth-Pot | 3 × 4 grid, a **Stoke** button, a recipe list | M1b |
| Loot filter / Map | Presets then an editor / corner map then a full map | M1b–M4 |

---

## 4. Character system

### 4.1 Stats, levels, death, respec, resistances, potions

**Points per level:** 5 stat points and 1 skill point.

| Stat | Effect |
|---|---|
| Strength | Item requirements; +1% **attack** damage per point |
| Agility | Item requirements; +2 Defence per point |
| Vitality | +3 Life per point (Leechwright) |
| Spirit | +2 Warmth per point (Leechwright) |

**Leechwright at level 1:** Strength 12, Agility 15, Vitality 18, Spirit 25. **Life** = 20 + 2 × level + 3 × Vitality (76). **Warmth** = 10 + 1.5 × level + 2 × Spirit, rounded down (61); it regenerates 2% of maximum per second.

**Reference character** (the bench; 3 Vitality and 2 Spirit per level): level 8 life 161, Warmth 106; level 10 life 175, Warmth 111. R(L) in §7 sits close to this.

**Starting kit (PROPOSED).** Every class starts with a **basic attack** (free, weapon damage, 1.5 per second; the Leechwright's returns 1 Warmth per hit) and **one free, permanent rank in its first skill** (Leechwright: Leech Bolt), which is not a skill point, survives respecs and counts towards the 20-rank cap. *Reason: level 1 must fight with a class skill before earning a point.*

**Points:** 69 skill points from level-ups plus 6 from quests = 75 placed (the Frostgate relight gives the first quest point); 345 stat points plus 10 from quests.

**Warmth (Decided, OB 2026-11-28)** is mana: items say "mana" and each class's screen shows its own word.

**No misses, no attack rating (Decided, OB 2026-11-28; §13 #1).**
- No attack-rating roll. Defence reduces physical hits: Defence ÷ (Defence + 40 × attacker level), capped at 75%.
- Shields keep **block** (10% base on a Hide Shield, cap 50%) against attacks and projectiles, not ground effects.
- The formula and block numbers are test values.

**Level cap 70 for now (Decided, OB 2026-11-28).** **Experience.** XP from level L to L+1 = 60 × L² up to level 11; from 12 it is K × (5 + 3 × L), K being the kills of your own level a level takes: 210 + 4 × (L − 12) in Chapter I, 360 + 10 × (L − 40) in Chapter II, 480 + 12 × (L − 52) in Chapter III, and 700 × 1.09^(L − 62) after the dawn (owner, 2026-12-03: X1 and X2 of [planning/XP_CURVE_CHECK.md](planning/XP_CURVE_CHECK.md); the story to 62 is about 18–27 h). Monster XP = (5 + 3 × monster level) × family multiplier (champion ×3, unique ×6, Sledge-Hound ×25, Skarrow ×65). Full XP from any monster above you or up to 5 levels below; then −15% per level, down to 5%.

**Time to level** ("killing" = 30 kills a minute at your own level; "play" adds walking, town and bosses):

| Level | XP | Killing time | Play time (estimate) |
|---|---|---|---|
| 10 | 17,100 | 0.4 h | ≈ 1 h (the first playable) |
| 40 (end of Chapter I) | 654,732 in all | 4.7 h | Measured by the timed run ([XP_CURVE_CHECK](planning/XP_CURVE_CHECK.md) §9) |
| 52 (end of Chapter II) | 1.36 million in all | 7.5 h | Measured by the timed run |
| 62 (end of the story) | 2.30 million in all | 10.4 h | ≈ 18–27 h (XP_CURVE_CHECK §1) |
| 70 | 3.86 million in all; last level 271,281 | 14.7 h | ≈ 25–38 h (62 → 70 is about 7–11 h, §6) |

Play-time factor: the first playable has about 25 minutes of killing in a 60–75 minute run (×2.5); later farming is leaner (×1.7–2.2). **Was open (D2's bench check):** the old curve (60 × L², × (1 + 0.2 × (L − 40)) from 40) gave about 39 h of killing from 40 to 62, roughly 65–85 h of play. **Checked 2026-12-02:** [planning/XP_CURVE_CHECK.md](planning/XP_CURVE_CHECK.md) (the drag starts at Act 2). **Decided 2026-12-03:** X1 yes (the curve above), X2 9% a level after 62 with monsters topping out at 92, X3 yes (a 20–30 h story set by the acts' content), X4 no (death keeps its 4% / 8% share of the next level, uncapped). The table above is the new curve.

**Death (Decided, OB 2026-11-28; numbers are test values).** Lose 10% of carried gold; in Chapters II and III and the endgame also 4% (Chapter II) or 8% (Chapter III and after; the chapter of the zone you die in, PROPOSED) of the XP for your next level (never a level). Respawn at the last fire with your gear (no corpse run). A boss resets.

**No fighting in towns (Decided, owner 2026-11-30; Diablo II's).** In Saltwick Hold and any relit stronghold (Frostgate
Mill) attacks and skills do nothing, with a quiet "Not in town" at most every 2.5 s; moving, dodging, potions, the
people, the stash, the town portal and the menus all work, and raised Thralls follow without fighting. Monsters do not
follow you into a town either: they give up and walk home, and wake again when you come out.

**Boss leashes (Decided, owner 2026-11-30).** No leash while a fight is on: kiting a boss far does not reset him. He
gives up only when you are beyond about 60 m and neither of you has hit the other for about 8 s; he then walks home
(teleporting only if he cannot get there) and **keeps his health and phase**. Leaving the zone or a town portal keeps
his health too, for 5 minutes of play. He heals in full only when you die (above), after 5 minutes away, when you rest
at a town fire, or on a reload (§10's area reset). The town portal's "boss room" (40 m) is a separate radius.

**Respec (PROPOSED; a departure).** Free from Tova until level 15, then one free per chapter, then a **Rekindling Mark** (Hearth-Pot: 3 Heart-Ash; E1).

**Resistances.** Fire, Cold, Blood, Rot, each capped at 75% ("+maximum" up to 85%).
- **Chapter penalty (Decided, owner, 2026-12-02):** 0 / −30 / −60, from Chapter II (level 40+) and Chapter III (52+); the endgame keeps −60. It follows the story chapter you have reached (the save's `chapter`), so walking back to Chapter I zones does not lift it (PROPOSED). *Reason: three chapters over 70 levels, not 99.*
- **Status:** Chill −30% speed. Freeze at most 1 s, then 4 s immunity, only from telegraphed boss moves and one affix. Bleed and Burn deal damage over time. Rot deals damage over time and −25% healing.

**Potions and the belt (Diablo II's shape).** 4 columns on the d-pad; rows: no belt 1, Rope Belt 2, Leather Girdle 3, Iron-Ring Belt 4. Potions drop and are sold; size follows ilvl (Small 1–11, Medium 12–29, Large 30+); 3% of potion drops are Plain Fireside Draught and 0.5% Full.

| Potion | Sizes | Effect |
|---|---|---|
| **Blood Draught** (life) | Small 60, Medium 100, Large 220 | Heals over 2 s. A second one doesn't heal faster |
| **Warmth Draught** (mana) | Small 30, Medium 70, Large 150 | Restores over 2 s |
| **Fireside Draught** (rare) | Plain 35%, Full 100% | Instant life and Warmth |

**Kill refill (Decided, OB 2026-11-28; numbers are test values):** every 25 kills add **one Small** Blood or Warmth Draught to a column of that type with room; never a Fireside Draught; **boss-summoned monsters count for nothing.**

**A boss can still run you dry** (Skarrow, reference player at level 10): he lands about one hit per 6 s averaging 22.5% of R(10) = 41, so about **1,300** over 193 s (the balance pass's
x0.9; before it, 25% and about 1,450). Life (175) plus Open Vein healing (10% × 49.6 × 0.7 × 193 ≈ 670) covers 845. The gap is about **600, or about 10 Small Blood Draughts at 60**; a 2-row belt with 2 Blood columns holds 4 (400). Dodge better or wear a bigger belt, or you run dry. *(Measured 2026-12-04: below level 12 the belt holds Small draughts, so 160 rather than 400; the balance pass raises Small to 60, [planning/SKARROW_BALANCE_PASS.md](planning/SKARROW_BALANCE_PASS.md).)*

**Auto-pickup (PROPOSED):** gold and potions only. Every menu screen pauses the game, the inventory included (owner 2026-11-30; it used to keep running).

### 4.2 Damage rules (the only definition)

**Two kinds of damage:**
- **Attacks** use the weapon's damage: the basic attack now, Rimebreaker skills later.
- **Spells** have their own base damage. All Leechwright skills are spells. Minions use their own numbers.

**A spell hit:**

> base (skill rank 1, rolled in its range) × **rank** (1 + per-rank % × (rank − 1)) × **synergy** (1 + sum of synergy %) × **gear** (1 + sum of matching "+% damage") × **target** (1 + sum of "damage taken" %) × (1 − target resistance)

**An attack hit:**

> (weapon damage × (1 + "enhanced weapon damage" % from Fine, Keen and Forgings) + flat "adds X damage") × **skill** (1 + the attack skill's %) × **gear and stats** (1 + Strength % + matching "+% damage") × **target** × (1 − resistance)

**Inside a bracket, bonuses add. Brackets multiply.**
- **Matching:** "+% damage" applies to everything you deal; "+% Blood / physical / fire / cold / Rot damage" to that type, attack or spell; Strength, Keen ("enhanced weapon damage") and **"adds X fire/cold damage" to attacks only**.
- **"+N to skills"** raises the rank, never synergy (synergies count placed points only).
- **Minions** use their own rank and synergy terms plus "+% minion damage"; your "+% damage" doesn't reach them.
- **Damage you take:** Clot Shell absorbs first; then physical hits apply Defence reduction (cap 75%) and elemental hits resistance; then other % reductions (Hardened Blood, Carapace) are summed and applied. Total reduction caps at 85%.
- No critical hits in the first playable. Monster resistances are 0% in Chapter I unless the family says otherwise.

**Reference gear** (the bench's gear bracket, for Blood spells; no cast speed assumed): level 1 0%; level 5 +5% (a Gutting Lancet's implicit); level 8 +10% (a Magic Gutting Lancet with a low Steaming roll); level 10 +20% (an average Banked Fire on a Gutting Lancet: implicit 5% + Soot 6% + Forging average 9%).

**Who uses which weapon.** Lancets (Rimeblood's wand), vessels and staves roll from the **spell** affix pool; axes and daggers from the **attack** pool; armour and jewellery from both (§6 Pool column). Staves carry +10 / 15 / 20% damage by tier (they cost the vessel slot); lancets +5 / 8 / 12% Blood damage. So the Leechwright's own bases always roll affixes he can use.

---

## 5. The Leechwright in full

**Tabs (Pitch 1's names, Rimeblood's fiction):** **Vein** pulls warmth out of living blood; **Clot** hardens blood into red ice; **Thrall Choir** wakes the drained dead with borrowed heat.

**Tree rules:** tiers unlock at levels **1, 6, 12, 18, 24, 30** (Diablo II's spacing, Systems §2). One point in each prerequisite. Ranks ≤ level − gate + 1, maximum 20; item "+skills" can pass 20 but never unlock.

**Animation set: 12 clips.** Idle, run, hit, death, dodge; **C1** cast forward (the basic attack reuses it), **C2** channel, **C3** body burst, **C4** ground cast, **C5** raise, **C6** self-buff, **C7** dash. From Quaternius UAL (CC0) and Mixamo; usability checked in M1a. Minions reuse monster rigs, tinted red.

★ = first playable. Damage at rank 1; "/rank" counts ranks after the first; synergies count placed points.

### Vein

| Skill (gate) | Needs | Does | Cost | Scales | Syn | 3D needs |
|---|---|---|---|---|---|---|
| ★ **Leech Bolt** (1, free rank) | — | Red-steam bolt, 22 m, 2 casts per second. 6–10 Blood damage. +2 Warmth on hit | 0 | +18%/rank | +6%/pt Open Vein | C1; projectile, small light, splash decal |
| ★ **Red Mist** (1) | — | Become blood steam: 9 m in 0.25 s, through enemies. 3–5 Blood damage and a 20% slow to those passed | 8 (−0.25/rank, at least 4) | Range +0.2 m/rank (up to 13 m) | — | C7; mist trail, reappear burst |
| ★ **Open Vein** (6) | Leech Bolt | A beam on one target, 12 m. **24 Blood damage per second.** Heals you for 10% of the damage | 4 per second | +16%/rank | +5%/pt Leech Bolt | C2; beam ribbon shader |
| ★ **Heartburst** (6) | Leech Bolt | 6 m blast around you. 12–18 Blood damage. +2 Warmth per enemy hit (up to 20) | 18 | +15%/rank | +6%/pt Leech Bolt, Boil | C3; ring shockwave |
| **Boil** (12) | Heartburst | 4 m area. After 1.2 s: 20–30 Blood damage plus a burn worth 30% over 3 s | 14 | +17%/rank | +8%/pt Heartburst | C4; decal, steam |
| **Thirst** (12, passive) | Open Vein | +3 life per kill (+1/rank). +1 Warmth per kill per 2 ranks | — | /rank | — | Kill-wisp effect |
| **Blood Chain** (18) | Heartburst | A lash that jumps between 4 enemies (+1 per 5 ranks). 30–45 Blood damage | 16 | +15%/rank | +6%/pt Leech Bolt | C1; chained ribbons |
| **Bloodprice** (18, passive) | Thirst | When Warmth runs short, skills spend Life at 150% (−2.5%/rank). +1% Blood damage per rank | — | /rank | — | Vein glow |
| **Heartwring** (24) | Open Vein, Blood Chain | Wrings one enemy: 60–90 Blood damage. On a kill, a 5 m burst for 50% and 20% Warmth back | 24, 2 s cooldown | +14%/rank | +5%/pt Open Vein | C2 (short); pull, burst |
| **Red Sun** (30) | Heartburst, Heartwring | A small sun of stolen heat for 8 s. Pulses 40–60 in 7 m each second. Kills add 1 s | 45, 20 s cooldown | +12%/rank | +4%/pt Heartburst | C3; sphere, light, heat haze |

**Name (decided, owner 2026-12-02; story bible round 3 Q6):** the capstone **Red Sun** shares its name with the story's great evil on purpose: the hero's strongest spell is a small copy of the enemy.

### Clot

| Skill (gate) | Needs | Does | Cost | Scales | Syn | 3D needs |
|---|---|---|---|---|---|---|
| ★ **Clot Shell** (1) | — | Absorbs 20 damage for 20 s. No slows while it holds | 20 | Absorb +12/rank | +8%/pt Hardened Blood | C6; crystal shell shader |
| ★ **Clot Shards** (1) | — | 3 piercing red-ice shards in a 30° fan, 2 casts per second. **8–12 physical each.** Each target is hit at most once per cast | 2 | +16%/rank | +5%/pt Spine Wall | C1; shard meshes |
| **Red Slush** (6) | Clot Shell | 4 m pool for 6 s. Slows 35% (+1%/rank, up to 55%). 4 Blood damage per second | 14 | +15%/rank | +0.2 s/pt Spine Wall | C4; glossy red ground shader |
| ★ **Spine Wall** (6) | Clot Shards | 6 m wall of red spikes for 5 s. Blocks enemies. **14–20 physical every 0.5 s** to those touching it | 15 | +14%/rank; +0.25 m/rank | +5%/pt Clot Shards | C4; instanced spikes. **A temporary navmesh obstacle** |
| **Hardened Blood** (12, passive) | Clot Shell | +6% Defence and +1% damage reduction per rank | — | /rank | — | None |
| **Brittle Mark** (12) | Clot Shards | Curse 5 m: +15% damage taken (+1%/rank). The marked burst into shards on death | 12 | /rank | — | C1; mark decal |
| **Rupture Shell** (18, passive) | Hardened Blood | A broken Clot Shell bursts in 5 m for 100% of its absorb (+5%/rank) | — | /rank | — | Reuses the break effect |
| **Spike Rise** (18) | Spine Wall | One huge spike: 50–70 physical, 0.6 s stun. Builds stagger on bosses | 18 | +15%/rank | +5%/pt Clot Shards | C4; big spike |
| **Carapace** (24) | Rupture Shell | 10 s: +40% damage reduction (+1%/rank, up to 60%). No knockback. Skills cost 25% more | 30, 30 s cooldown | /rank | — | C3; thick shell |
| **Red Glacier** (30) | Spike Rise, Carapace | 18 m wave in a 40° cone: 80–120 physical and a 50% slow for 3 s | 40, 8 s cooldown | +12%/rank | +4%/pt Spine Wall | C4; spike wave |

### Thrall Choir

Rigs: Thralls use the Leeched rig, Wailers the Rime-Caller, Gravehounds the Frostjaw Hound, the Choirmaster the Barrow-Kin at 1.5×.

**Minion rules (PROPOSED):** **hard cap 16** (a full summoner: 7 Thralls with the Throat-Torc, 4 Wailers, 4 Gravehounds, the Choirmaster). They attack your R3 target within 15 m, else the nearest enemy that hit you or them, or that you hit, in the last 8 s ("or that you hit": owner, 2026-12-01), else follow within 6 m, walking at least 1.15 times your speed to keep up. Leash 20 m; past 30 m they teleport to you.

| Skill (gate) | Needs | Does | Cost | Scales | Syn | 3D needs |
|---|---|---|---|---|---|---|
| ★ **Raise Thrall** (1) | — | Raise a corpse within 10 m. **Count: 2 at rank 1; 3 at rank 4; 4 at 8; 5 at 12; 6 at 16.** Life 40% of R(L). Hits 5–9 every 1.2 s | 12 | Life +12%/rank, damage +15%/rank | Choir Mastery | C5; rise shader; **minion AI** |
| ★ **Red Thaw** (1) | — | A corpse bursts in 4 m for 30% of its max life (+2%/rank) as Blood damage. **Uses up the corpse** | 10 | /rank | +3%/pt Gorge | C5 (short); burst, decal |
| ★ **Raise Wailer** (6) | Raise Thrall | A ranged minion: 8–12 Blood bolts from 12 m every 1.8 s. **Count: 1 at rank 1; 2 at 6; 3 at 12; 4 at 18** | 16 | +15%/rank | Choir Mastery | C5; Rime-Caller rig and clip |
| **Gorge** (6) | Raise Thrall | Each Thrall eats a corpse: heals 50% and gains +20% damage for 8 s (+2%/rank). **Uses up the corpse** | 6 | /rank | — | Crouch-eat clip |
| **Wakesong** (12; was Hollow Hymn, owner 2026-12-02; ID `hollow_hymn`) | Raise Thrall | A toggled song that reserves 10% of Warmth. Minions get +10% attack speed (+1%/rank). +1 Warmth per second per minion | Reserve | /rank | — | Ground ring, hum loop |
| **Choir Mastery** (12, passive) | Raise Thrall | Minions +8% life and +6% damage per rank | — | /rank | — | None |
| **Gravehound** (18) | Raise Wailer | A fast minion whose bites bleed. **Count: 2 at rank 1; 3 at 9; 4 at 17** | 18 | +12%/rank | Choir Mastery | Hound rig |
| **Offering** (18) | Red Thaw, Gorge | Sacrifice a minion: a 5 m burst for 60% of its life (+3%/rank); you heal 10% | 8 | /rank | — | Red Thaw burst |
| **Choirmaster** (24) | Gravehound, Wakesong | One huge minion that draws attacks. All minions +15% damage while it lives | 30 | +10%/rank | Choir Mastery | Barrow-Kin rig scaled |
| **Thousand Throats** (30) | Choirmaster, Offering | For 8 s, enemies within 6 m of a minion lose 2% life per second (bosses 0.5%). +1 Warmth per enemy per second (up to 20) | 40, 25 s cooldown | +0.2 s/rank | — | C3; rings |

### The first-playable 10

| Tab | Skills |
|---|---|
| Vein | Leech Bolt, Red Mist, **Open Vein**, **Heartburst** |
| Clot | Clot Shell, Clot Shards, **Spine Wall** |
| Thrall Choir | Raise Thrall, Red Thaw, **Raise Wailer** |

The ones in **bold** are gate 6; the rest are gate 1.

- Unlocking all ten costs 9 placed points (Leech Bolt is free), so all are usable from level 6 to 10; real builds pick a path.
- **Area clear at level 6:** Heartburst and Spine Wall, plus Clot Shards' fan from level 1.
- **Each path has its own damage:** Drain (Open Vein, Heartburst), Wall (Clot Shards, Spine Wall), Choir (Thralls, Wailers, Red Thaw). **The beam beats the free bolt:** Open Vein rank 1 does 24 per second for 4 Warmth a second plus healing; Leech Bolt 16 for free. Clot Shards costs the same 4 Warmth a second as the beam.

**Path damage at level 10** (10 placed points; §4.2 rules and reference gear):

| Path (points) | Main damage | Sum | Per second, single target |
|---|---|---|---|
| **Drain** (Open Vein 5, Heartburst 3, Red Mist 1, Leech Bolt +1) | Open Vein | 24 × 1.64 × 1.05 × 1.20 | **49.6** |
| | Leech Bolt (filler), rank 2 | 8 × 1.18 × 1.30 × 1.20 = 14.7 per hit | 29.5 |
| | Heartburst (area), rank 3 | 15 × 1.30 × 1.06 × 1.20 = 24.8 per enemy | — |
| **Wall** (Clot Shards 6, Spine Wall 2, Clot Shell 1, Red Mist 1); physical, so gear +15% (no Blood implicit) | Clot Shards, rank 6 | 10 × 1.80 × 1.10 × 1.15 = 22.8 per target | **45.5** |
| | Spine Wall, rank 2 (+5%/pt from 6 Clot Shards points) | 34 × 1.14 × 1.30 × 1.15 | 58.0 to each enemy touching it |
| **Choir** (Raise Thrall 6, Raise Wailer 2, Red Thaw 1, Red Mist 1) | 3 Thralls | 7 ÷ 1.2 × 1.75 × 3 = 30.6 | **37.0**, plus Leech Bolt 19.2 (rank 1 × gear) = 56 |
| | 1 Wailer | 10 ÷ 1.8 × 1.15 = 6.4 | (included) |

**Bench rule:** each path kills a level-10 champion within 1.5× Drain's 4.0 s: Wall 4.4 s, Choir 5.4 s (minions alone).

**Dodge, all classes (Decided, OB 2026-11-28; numbers are test values):** a 4 m roll in 0.35 s, no damage for the first 0.2 s, 2 charges each back in 2.5 s.

### The other two classes (outline)

| Class | Tabs and play style | Starting kit | Animation reuse |
|---|---|---|---|
| **Hearthkeeper** | **Hearth** (lit ground to fight from), **Cinder** (direct fire), **Kindling** (fire spirits). Ranged fire caster with zone control | Basic attack; a free rank of **Coal Toss** | Reuses C1–C6; new fire effects. Movement: a short blink that leaves fire |
| **Rimebreaker** | **Axe** (two-handed strikes), **Thaw** (hits build heat until he burns like a forge for a while), **War-Cry** (buffs, scattering packs). Melee | Basic attack; a free rank of **Hew** | A new melee clip set (Quaternius UAL 2 has combos) and a leap. The most new animation |

**PROPOSED order:** Hearthkeeper second. *Reason: she reuses the caster clips.* OB says only that both classes "follow".

---

## 6. Items

### Quality tiers

| Quality | What it is | Its job |
|---|---|---|
| **Worn** (dark grey) | 75% of base stats, never socketed | Vendor scrap |
| **Plain** (white) | Base stats | **Forging base** |
| **Fine** (white, tagged) | +5–15% enhanced damage or defence | Better Forging base |
| **Socketed** (grey) | Plain or Fine with sockets | Forgings, gems, Cinders |
| **Magic** (blue) | 1 prefix and/or 1 suffix (25% both, 25% prefix only, 50% suffix only); up to 4 sockets | The only home of the top skill-bonus ranks |
| **Rare** (yellow) | 3–6 affixes, at most 3 prefixes and 3 suffixes; up to 2 sockets | Broad upgrades |
| **Smithed** (orange) | Hearth-Pot crafts | Targeted gear. **From Chapter II (C5–C7)** |
| **Set** (green) | Fixed stats plus bonuses for pieces worn together | Collection |
| **Unique** (gold) | Fixed name, base and item level; ranged stats; one signature effect | Build-defining chase |
| **Forging** (pale red) | A Plain or Fine base with the right Cinders in order | Keeps white bases valuable |

**Frozen** is a state, not a quality.

### Bases, tiers and slots

- **Slots:** helm, amulet, body, main hand, off-hand, gloves, belt, boots, two rings.
- **Tier comes from base level and item level:** a base can drop when ilvl − 25 ≤ base level ≤ ilvl, all eligible bases equally weighted (rings and amulets ×0.5). *PROPOSED: this window does the job of D2's treasure-class tiers.* Every base stores `level`, `visual_slot` and `mesh_id`.

| Type (slot) | Homespun (base level) | Raider (40–48) | Rimeforged (52–60) | Damage or defence (H / R / Rf) | Implicit | Max sockets | On the body |
|---|---|---|---|---|---|---|---|
| Lancet (main) | Gutting Lancet (1) | Barbed Lancet | Rimeglass Lancet | 2–5 / 8–16 / 20–38 | +5 / 8 / 12% Blood damage | 2 | Attachment |
| Dagger (main) | Skinning Knife (1) | Seax | Icefang Dirk | 2–6 / 9–18 / 22–42 | — | 2 | Attachment |
| Hand axe (main) | Hatchet (2) | Bearded Axe | Rime Cleaver | 3–7 / 10–22 / 26–50 | — | 3 | Attachment |
| Staff (two hands) | Driftwood Staff (3) | Pine-Iron Staff | Glacier Staff | 3–8 / 10–24 / 26–55 | +10 / 15 / 20% damage | 5 | Attachment |
| Vessel (off) | Clay Vessel (1) | Bone Vessel | Heartglass Vessel | — | +10 / 20 / 30 Warmth | 2 | Attachment |
| Shield (off) | Hide Shield (2) | Longhouse Shield | Rimeplate Targe | 8 / 30 / 70 | 10 / 15 / 20% block | 4 | Attachment |
| Helm | Wool Hood (1) | Iron Cap | Frostmask | 5 / 20 / 50 | — | 3 | Attachment |
| Body | Quilted Coat (1) | Mail Hauberk | Rimeplate Coat | 12 / 45 / 110 | — | 4 | Tint |
| Gloves | Mittens (1) | Mail Gloves | Rime Gauntlets | 3 / 12 / 30 | — | 0 | Tint |
| Boots | Fur Boots (1) | Iron-shod Boots | Rimewalkers | 3 / 12 / 30 | — | 0 | Tint |
| Belt (rows) | Rope Belt (3; 2 rows) | Leather Girdle (3) | Iron-Ring Belt (4) | 2 / 8 / 20 | — | 0 | Tint |

The data holds **33 tiered bases** plus rings and amulets. **The first playable drops the 13 Homespun-tier ones** (ilvl tops out near 16); Raider bases arrive with Chapter II (levels 40+) and Rimeforged with Chapter III (52+), so each new chapter starts a new item tier (owner, 2026-12-02).

### Item level and affixes

- **Item level (ilvl):** the monster's, the area's for chests, the boss's; Frozen +3; range 1–83.
- **Affix ranks** are separate entries with an affix level (alvl), eligible if alvl ≤ ilvl, **all with equal weight** (as in Diablo II, so low ranks keep rolling). Never two from one group. Rare affix count: 3 (40%), 4 (35%), 5 (18%), 6 (7%).

**30 example affixes** (60+ planned). Ranks are alvl: value. Pool: A = attack bases, S = spell bases, Any = all.

| # | Affix | Type | Pool | Slots | Effect | Ranks |
|---|---|---|---|---|---|---|
| 1 | Stout | P | Any | Armour | +% Defence | 1: 10–20 · 12: 21–40 · 30: 41–65 · 55: 66–90 |
| 2 | Keen | P | A | Axe, dagger | +% enhanced weapon damage | 1: 15–30 · 15: 31–60 · 35: 61–100 · 60: 101–150 |
| 3 | Steaming | P | S | Lancet, staff, vessel, amulet | +% Blood damage | 3: 5–10 · 18: 11–20 · 40: 21–35 · 62: 36–50 |
| 4 | Smouldering | P | A | Axe, dagger | Adds fire damage to attacks | 2: 1–3 · 14: 3–8 · 32: 8–20 · 58: 20–45 |
| 5 | Gravewise | P | S | Vessel, staff, amulet, helm | +% minion damage | 2: 8–15 · 18: 16–30 · 40: 31–50 · 62: 51–75 |
| 6 | Ruddy | P | Any | Armour, jewellery | + Life | 1: 5–10 · 12: 11–25 · 30: 26–45 · 55: 46–70 |
| 7 | Banked | P | Any | Armour, jewellery | + mana (Warmth) | Same as #6 |
| 8 | Bleeder's | P | S | Lancet, staff, vessel, amulet | + Leechwright skills | 20: +1 · 50: +2 (Magic only) |
| 9–11 | Veined / Clotted / Choral | P | S | Lancet, staff, vessel, amulet | + one tab's skills | 10: +1 · 30: +2 · 55: +3 |
| 12 | Gleaner's | P | Any | Helm, ring, amulet | + Magic find | 8: 5–10% · 25: 11–20% · 50: 21–30% |
| 13 | Hearthbound | P | Any | Armour, jewellery | + All resistances | 10: 5–8% · 28: 9–14% · 50: 15–20% |
| 14–17 | Tarred / Furred / Scarred / Salted | P | Any | Armour, jewellery | + Fire / Cold / Blood / Rot resistance | 4: 8–15% · 20: 16–25% · 40: 26–35% |
| 18–21 | of Thews / Nimbleness / Marrow / Embers | S | Any | Any | + Strength / Agility / Vitality / Spirit | 1: 1–3 · 15: 4–8 · 35: 9–15 · 60: 16–25 |
| 22 | of the Quick Hand | S | S | Lancet, staff, vessel, gloves, jewellery | + Cast speed | 6: 10% · 25: 20% · 45: 30% |
| 23 | of the Long Stride | S | Any | Boots | + Run speed | 5: 10% · 22: 20% · 45: 30% |
| 24 | of the Tick | S | Any | Weapons, ring | Life on hit | 5: 2–3% · 25: 4–5% · 50: 6–8% |
| 25 | of Thirst | S | Any | Weapons, vessel, ring | Warmth per kill | 3: 1–2 · 20: 3–4 · 45: 5–7 |
| 26 | of Mending | S | Any | Armour, jewellery | Life per second | 2: 1–2 · 18: 3–5 · 40: 6–10 |
| 27 | of the Torch | S | Any | Helm, jewellery | + Light radius | 1: +1 · 15: +2 · 35: +3 |
| 28 | of Brambles | S | Any | Body, shield | Attackers take damage | 1: 1–3 · 15: 4–10 · 35: 11–25 · 60: 26–50 |
| 29 | of Kinship | S | S | Vessel, amulet, helm | + Minion life | 8: 10–15% · 25: 16–30% · 50: 31–50% |
| 30 | of the Brewer | S | Any | Belt | + Potion effect | 1: 10% · 20: 20% · 40: 30% |

### Sockets and gems

- **Socket chance:** Plain and Fine 25%, Magic 10%, Rare 5%. The count rolls evenly from 1 to the lowest of: the base max, the quality max (Magic 4, Rare 2, as in Diablo II) and the ilvl cap (ilvl 1–6 → 2; 7–12 → 3; 13–29 → 4; 30+ none).
- **Gems:** 4 types × 3 grades. Rough from ilvl 1; Cut from 12 (30% of gem drops); Bright from 30 (15%). Brighten turns 3 into 1 of the next grade.

| Gem (Rough / Cut / Bright) | Weapon | Armour | Shield or vessel |
|---|---|---|---|
| **Amber** | +4 / 8 / 14% fire damage | +8 / 14 / 20% fire resistance | Same as armour |
| **Rimequartz** | +4 / 8 / 14% cold damage | +8 / 14 / 20% cold resistance | Same as armour |
| **Garnet** | +2 / 3 / 5% life on hit | +10 / 20 / 35 life | +8 / 14 / 20% Blood resistance |
| **Jet** | +4 / 8 / 14% Rot damage | +8 / 14 / 20% Rot resistance | Same as armour |

### Cinders

Coals that never go out, giving a fixed bonus by slot. **The ladder (PROPOSED), 30 planned:**

| Band | Cinders | Weight step | Required levels |
|---|---|---|---|
| Common | 1–12 | Each is 0.8× the one below | 1–14 |
| Uncommon | 13–22 | Starts at 0.5× #12, then 0.8× each | 16–40 |
| Rare | 23–30 | Starts at 0.5× #22, then 0.8× each | 42–66; the top one is **Dawn** |

- **Kindle Up:** common 3 → the next; uncommon 2 + a Cut gem; rare 2 + a Bright gem.
- Magic find doesn't affect Cinders. Cinder *n* drops only at ilvl ≥ its requirement − 2. Treasure classes weight Cinders ×1.5 in Chapter II and ×2 in Chapter III and the endgame.
- **Target: Dawn is rare but reachable.** Endgame farming yields about 30 Cinders an hour; Dawn is 1 in about 8,040, so about **270 h** by drops alone, or about **100 h** if you combine every rare Cinder upward. *Reason: months of evenings, not years.*

**The first playable's 10:**

| # | Cinder | Req. | Weight (share) | Weapon | Armour (helm, body) | Shield / vessel |
|---|---|---|---|---|---|---|
| 1 | **Soot** | 1 | 1000 (22.4%) | +6% damage | +15 Defence | +15 Defence |
| 2 | **Peat** | 2 | 800 (17.9%) | +8% fire damage | +10% fire resistance | Same |
| 3 | **Tallow** | 4 | 640 (14.3%) | +2 Warmth per kill | Same | Same |
| 4 | **Flint** | 5 | 512 (11.5%) | +12% physical damage | +10% cold resistance | Same |
| 5 | **Wick** | 6 | 410 (9.2%) | 3% life on hit | +15 life | +15 life |
| 6 | **Char** | 7 | 328 (7.3%) | +10% Blood damage | +12% Blood resistance | Same |
| 7 | **Ashbrand** | 8 | 262 (5.9%) | Hits burn: 20% of the hit as fire over 3 s | +5% run speed | +8% block |
| 8 | **Glede** | 9 | 210 (4.7%) | +10% cast speed | +2 life per second | +10% cast speed |
| 9 | **Smoor** | 11 | 168 (3.8%) | Hits slow 15% for 2 s | +10% Rot resistance | Same |
| 10 | **Balefire** | 12 | 134 (3.0%) | +20% damage to the Leeched | +5% all resistances | Same |

The weights sum to 4,463. Balefire is 1 in 33, but only at ilvl 10 or more: the Barrows, the Gnawing Hall and the Whiteout.

### Forgings: the exact rule

A Forging forms when all five hold: (1) the base is **Plain or Fine** (never Worn, Magic, Rare, Set, Unique, Smithed or Frozen); (2) the **type** matches; (3) the **socket count matches exactly**; (4) the sockets start **empty**; (5) the Cinders go in **in order**.

It keeps the base's damage or defence (with any Fine bonus), each Cinder's own bonus and the Forging bonus, whose ranges roll once when it forms (PROPOSED: a better roll is worth rebuilding for). A wrong order or base gives only the Cinders' bonuses. Cinders don't come out by themselves: Brannoc the smith pulls every Cinder and gem from an item for a small fee and hands them back whole, emptying its sockets (owner 2026-12-03; a formed Forging breaks and rolls afresh when set again).

| Forging | Base, sockets | Order | Req. | Forging bonus (plus each Cinder's own) |
|---|---|---|---|---|
| **Banked Fire** | Lancet or dagger, 2 | Tallow → Soot | 4 | +5–13% damage, +3 Warmth per kill, +10% cast speed. On a Gutting Lancet, with Soot and the implicit: **+16–24% to Blood spells (average +20%)** |
| **Snowblind** | Helm, 2 | Wick → Soot | 6 | +1 all skills, +20% Defence, +2 light radius, +10% cold resistance |
| **Longhouse** | Body, 3 | Flint → Soot → Wick | 6 | +50–70% Defence, +10% all resistances, +2 life per second, attackers take 4–8 |
| **Barrow-Song** | Staff, 4 | Char → Glede → Tallow → Balefire | 12 | +2 all skills, +20–30% Blood damage, +20% cast speed; kills have a 25% chance to burst like Red Thaw |

**Barrow-Song is the long chase:** a 4-socket staff (ilvl 13+) and a Balefire. In Whiteout farming at level 10–11, a Frozen staff (ilvl +3) thaws into a 4-socket Fine staff about 0.15 times per 30 minutes, and a Balefire drops about once an hour: **about 3–4 hours**.

**Why white bases stay valuable:** Forgings need Plain or Fine bases with exact socket counts; base stats carry over; you can rebuild on a better base; Frozen whites thaw as Fine with high socket rolls; and Pierce is costly, so a base that *drops* socketed is still a find. The Default filter keeps them visible.

### The Hearth-Pot (5 recipes)

An iron pot of banked coals carried on your back. Put the ingredients in its grid and press **Stoke**.

| Recipe | In | Out |
|---|---|---|
| **Kindle Up** | 3 of a common Cinder (2 plus a gem for higher bands) | The next Cinder |
| **Brighten** | 3 gems of one type and grade | The next grade |
| **Thaw** | 1 Frozen item + 1 **Tinder** | The thawed item |
| **Pierce** | An unsocketed Plain or Fine item + a **Char** + a **Cut gem** | 1 socket up to its cap, rolled evenly |
| **Recast** | A Rare + 3 Cut gems | A new Rare on the same base and ilvl |

**Tinder** is a stackable fuel: Brannoc sells it for 40 + 30 × your level (340 at level 10); chests drop 1–3. *Reason (PROPOSED): thawing becomes a gold sink, not a tax on the Cinders that Forgings need.* The recipe list shows these 5; each Forging appears once you've made it. Later: the Rekindling Mark (E1), Smithed recipes, the Sun-shards (Chapter II's story rewards and the last Forging).

### Frozen drops: the exact rule (PROPOSED numbers)

1. **When.** After an equipment drop picks its **item type**:

| Source | Chance |
|---|---|
| Normal | 4% |
| Whiteout | 8% |
| Bosses | 10% |
| Vendors, gambling, the Hearth-Pot, a boss's guaranteed Rare | Never |

2. **Seen:** a block of ice showing the type ("Frozen staff"). Can't be equipped or socketed; sells for 1 gold; can be stashed.
3. **Stored:** type, ilvl + 3, your magic find and the **source bonus** (champion, unique monster or boss).
4. **Thawed** with Tinder: base and tier, quality, affixes and sockets roll then, from the stored values.
5. **Frozen whites:** a Plain result becomes **Fine** with a 50% socket chance in the top half of its range (at ilvl 13+: 3–4 sockets, never 1–2).
6. The filter gives Frozen a cold-blue beam and a cracking sound.

### Sets and uniques

Each has an item level: it can only drop at that ilvl or higher.

| Set (piece levels) | Pieces (base) | 2 pieces | Full (3) |
|---|---|---|---|
| **The Saltwick Watch** (any class; levels 4–6) | Watchman's Hood (Wool Hood), Coat (Quilted Coat), Board (Hide Shield). Each adds Defence and life | +10% all resistances | +1 all skills, +25% Defence, +2 life per second, +3 light radius; enemies in your light take 10% more damage |
| **Varn's Letting Kit** (Leechwright; levels 6–8) | Varn's Lancet (Gutting Lancet), Bowl (Clay Vessel), Cord (Rope Belt, +1 row) | +15% Blood damage | Leech Bolt pierces once; Open Vein heals 5% more |

| Unique (level) | Base | Signature effect | Other stats |
|---|---|---|---|
| **Grandmother's Mitten** (5) | Mittens | Can't be chilled or frozen; +3 life per second near fire | +10–15% cold resistance |
| **Skarrow's Tooth** (11) | Hatchet | Your kills leave no corpse, and you heal 3% instead (anti-minion trade-off) | Adds 4–9 physical, 3% life on hit |
| **The Last Wick** (6) | Clay Vessel | Leech Bolt splits into 3 bolts at 60% each | +1 Leechwright skills, +20 Warmth |
| **Saltwife's Bargain** (9) | Ring | +20–30% magic find | +10% gold, −10% all resistances |
| **Weeping Hood** (7) | Wool Hood | Red Mist leaves a 2 s trail of half-frozen blood that slows 30% | +1 Vein skills |
| **The Millstone** (8) | Hide Shield | Blocking slows the attacker 30% for 2 s | +20% block |
| **Sunless Path** (10) | Fur Boots | The movement skill costs 50% less; the dodge gains a third charge | +20% run speed |
| **Throat-Torc** (9) | Amulet | +1 maximum Thrall; dying Thralls burst like Red Thaw | +1 Thrall Choir skills |

### Treasure classes and the drop roll

| Source | Picks | NoDrop | Gold | Potion | Equipment | Cinder | Gem |
|---|---|---|---|---|---|---|---|
| Trash | 1 | 66 | 15 | 6 | 12 | 0.6 | 0.4 |
| Champion | 2 | 35 | 20 | 10 | 32 | 1.8 | 1.2 |
| Unique monster | 3 | 15 | 20 | 10 | 50 | 3 | 2 |
| Mini-boss | 5 | 0 | 15 | 5 | 70 | 6 | 4 |
| Act boss | 7 | 0 | 10 | 5 | 72 | 8 | 5 |
| Chest / cellar chest | 1 / 2 | 40 / 0 | 30 | 10 | 18 / 55 | 1 / 3 | 1 / 2 |

Rows sum to 100. **Gold per pile** = 4 × monster level (±50%); champions ×2, unique monsters ×3. A boss's first kill adds a guaranteed Rare or better, never Frozen.

**The roll, step by step:**
1. Roll each pick on the source's row.
2. **Equipment:** pick an item type (by eligible bases' weights).
3. **Roll Frozen;** if Frozen, store it and stop.
4. **Pick the base** of that type from the level window.
5. **Roll quality, one check at a time, on what is left:** Unique, then Set, Rare, Magic, Fine, Worn. Anything left is Plain.
   - **Base chances:** Unique 0.25%, Set 0.5%, Rare 6%, Magic 30%, Fine 10%, Worn 6%.
   - **Magic find** multiplies the Magic, Rare, Set and Unique chances only.
   - **Source bonus** on Rare, Set and Unique: champion ×1.5, unique monster ×2.5, boss ×4.
   - **Resulting shares at 0 MF from trash:** Unique 0.25%, Set 0.50%, Rare 5.96%, Magic 27.99%, Fine 6.53%, Worn 3.53%, Plain 55.25%.
6. **Failed rolls.** If a Unique wins but none exists for that base at ≤ ilvl, the item becomes **Rare**. A failed Set becomes **Magic** (D2's rule, Systems §1).
7. Roll affixes, then sockets; apply the filter's label, beam and sound.

**30-minute sums, Chapter I, 0 MF** (about 900 kills: 840 trash, 45 champions, 6 unique monsters, plus minions counted as trash):

| Item | Sum | Result |
|---|---|---|
| Equipment | 840 × 12% + 90 champion picks × 32% + 18 unique-monster picks × 50% = 100.8 + 28.8 + 9.0 | **138.6** |
| Cinders | 5.04 + 1.62 + 0.54 | **7.2** |
| Gems | 3.36 + 1.08 + 0.36 | **4.8** |
| Potions | 50.4 + 9 + 1.8 | **61** |
| Frozen | 138.6 × 4% | **5.5** |
| Unique rolls | 100.8 × 0.25% + 28.8 × 0.375% + 9 × 0.625% | 0.42 |

**Uniques in practice:** 8 of the 13 droppable bases have one, so about 62% of unique rolls survive: **about one unique per 2 hours of killing** (fewer early, since uniques need ilvl ≥ their level). M1b has one unique (about one per 13 h), so its test uses a debug drop.

**Whiteout, 30 minutes** (+30% density, about 1,170 kills): equipment 138.6 × 1.3 = **180**; Frozen 180 × 8% = **14.4**; Cinders 7.2 × 1.5 × 1.3 = **14.0**; gold about 11,300. Thawing everything costs 14.4 × 340 = 4,900 gold, so you choose.

### Magic find (our own constants, PROPOSED)

Linear for Magic. Softened for the rest:
- Rare: MF × 400 ÷ (MF + 400).
- Set: MF × 300 ÷ (MF + 300).
- Unique: MF × 200 ÷ (MF + 200).

| MF | Rare | Set | Unique |
|---|---|---|---|
| 50% | +44% | +43% | +40% |
| 100% | +80% | +75% | +67% |
| 300% | +171% | +150% | +120% |

Magic find never changes drop count, base tier, Cinders, gambling or Hearth-Pot results.

### Vendors, gambling, gold, filter and stash

**Buyback (Decided, owner 2026-11-30; Diablo IV's).** The last 12 items you sold to any vendor stay on a Buyback tab
beside every vendor's stock, newest first, for exactly the gold you got for them; buying one back returns the very item.
One list for all vendors; never saved (a quit and reload clears it).

**Saltwick people:** **Brannoc the smith** (gear, Tinder, always one 2-socket Plain lancet or dagger; restocks after 5 minutes away); **Tova the healer** (potions, respecs, free healing); **Old Hessa the ice-cutter** (gambling); the **mill trader** at Frostgate (smaller stock, stash).

**Gambling:** Magic 88%, Rare 11.5%, Set 0.3%, Unique 0.2%; ilvl = your level −4 to +3; no magic find. Price 300 + 150 × level (×1.5 for jewellery): 1,800 at level 10, 2,700 for a ring.

**Gold per 30 minutes at level 10:** 126 trash piles × 40 = 5,040, champions 18 × 80 = 1,440, unique monsters 3.6 × 120 = 430, sales about 1,800: **about 8,700**. Vendors pay at most 2,500 / 10,000 / 30,000 per item by tier. **Sinks:** Tinder (about 1,900 for 5.5 thaws), gambling (about 3 gambles), potions, stash tabs (25,000 / 100,000 / 250,000), extra respecs.

**No durability, repairs or ethereal items (Decided, OB 2026-11-28; §13 #2).** This drops D2's ethereal trade-off (+50% base stats, no repair).

**Loot filter (from M1b):** presets Show all, Default, Strict, Very strict. Rules match quality, type, tier, ilvl, sockets, Frozen, Cinder rank and gem grade; actions are hide, colour, beam, sound and map icon. **Default** hides Worn items, and after level 10 Plain items that are unsocketed, not Fine and below your current tier. It always shows socketed or Fine whites, Frozen items, Cinders, Tinder and Rare or better.

**Stash:** a 10 × 10 personal tab, a material tab (stacks to 999; PROPOSED, to keep the grid game for gear), 3 shared tabs, more tabs for gold.

---

## 7. Monsters and bosses

### Scaling (test values)

- **Trash life:** T(L) = 24 × 1.12^(L−1). So T(1) = 24, T(6) = 42.3, T(7) = 47.4, T(10) = 66.6, T(11) = 74.5.
- **Reference life:** R(L) = 60 + 12 × L. So R(8) = 156 and R(10) = 180. Hits are a share of R(L).
- **Variant multipliers:**

| Variant | Life | Damage | XP |
|---|---|---|---|
| Champion | ×3 | ×1.7 | ×3 |
| Unique monster | ×6 | **×2.0** | ×6 |
| Mini-boss | 35 × T(L) | Own table | ×25 |
| Act boss | 90 × T(L) | Own table | ×65 |

### Five families

| Family | Role, pack | Life × T | Hit (% R), every | Speed (m/s) | XP × | Pressure | Rig and clips |
|---|---|---|---|---|---|---|---|
| **The Leeched** | Melee trash, 6–10 | 1.0 | 5%, 1.8 s | 1.6; lurch 3 | 1.0 | Shambles like a zombie (owner 2026-12-02): sees 9 m, stands 0.5–1.5 s once woken, then surrounds you; lurches at anyone standing still | Humanoid: walk, lunge, swipe, hit, death, crouch-eat |
| **Frostjaw Hounds** | Flankers, 4–6 | 0.7 | 3.5%, 1.0 s | 7.0 | 0.9 | Bites from behind; punishes long channels | **Quadruped**; a CC0 source must pass the M1a gate |
| **Rime-Callers** | Casters, 1–2 per pack | 0.8 | 7% shard (1.0 s tell), 2.5 s | 3.0 | 1.3 | Hangs back and shields allies with ice | Humanoid plus cast clips |
| **Barrow-Kin** | Armoured dead, 3–5 (Barrows) | 1.6 | 7%, 2.2 s | 3.0 | 1.5 | Shields block 50% of projectile damage from the front; flank them, or use ground skills | Humanoid with shield |
| **Rimelice** | Swarm, 15–25 (Barrows) | 0.25 | 1.5%, 0.8 s | 5.0 | 0.25 | Floods the ground | Simple rig, few bones; the per-enemy animator at a low far update rate (M0 default). If real models cost too much, the baked far tier or swarms of 8–12 |

**Swarm check:** on floor 10 a Rimelouse has 16.6 life. The Drain path's Heartburst hits each one for 24.8, so one cast clears the swarm.

### Corpses (PROPOSED performance budget)

After its death clip a monster swaps to a **static (non-skinned) corpse mesh** (one or two per family). **Cap: 40 corpses**, oldest fades first. No corpse after cold-damage deaths (they shatter), the Shattering affix or Skarrow's Tooth.

### Champions, uniques and affixes

- **Champion packs:** 3 champions. Blue tint, 10% larger, 15% faster.
- **Unique monsters:** a gold name and 2 affixes (3 in Chapter II, 4 in Chapter III and the endgame), with 4–6 minions that share one affix.
- **Nine affixes:** Iceskin (−50% physical taken), Hungering (eats corpses for 5%), Snow-Wrapped (a sight-cutting bubble), Shattering (death shards, 0.8 s tell), Swift (+30% speed), Rime-Trail (a slowing trail), Heatless (can't be drained; +25% fire taken), Kin-Called (3 Leeched every 10 s), Cold Heart (a cold ring every 6 s, 1.0 s tell, may freeze 0.5 s).

### Density

**Outdoors:** a pack every 15–20 m, 30–45 on screen at peak, **about 30 kills a minute on average**. The Whiteout adds 30%.

| Area | Trash | Elites | Clear (estimate) |
|---|---|---|---|
| Drift Road | 150 | 3 champion packs, 1 unique | 5–6 min |
| Blackpine Wood | 250 | 5 champion packs, 2 uniques | 9–10 min |
| Frostgate Mill | 60 | Sledge-Hound | 4 min |
| Thaw Barrows | 3 × 80 | 1 unique per floor | 10 min |

**XP sum:** trash 150 × 11 + 250 × 21.5 + 60 × 26 + 240 × 32 ≈ 16,300; elites about 2,400; Sledge-Hound 26 × 25 = 650; cellars and events about 1,500. **Before Skarrow about 20,800: level 10.** Skarrow adds 38 × 65 = 2,470 (about 23,300), crossing level 11 (23,100) only on a full clear. On the way you reach level 6 early in Blackpine Wood and meet the Sledge-Hound at **level 8**.

### Damage ladder (Pillar 4)

**Rule:** each tier's normal hit is above the highest normal hit of the tier below. No single hit, and no total from one move, exceeds 50% of R(L) in Chapter I.

| Source | Normal hit | Heavy | Biggest | Hits from full to dead (rounded up) |
|---|---|---|---|---|
| Trash | 3.5–7% (Rimelice 1.5%) | — | — | 15–29 |
| Champion | 6.0–11.9% | — | — | 9–17 |
| Unique monster | 7–14% | — | — | 8–15 |
| Sledge-Hound | **16%** | 24% | 30% | 7 / 5 / 4 |
| Skarrow | **16.2%** | 27% | 40.5% | 7 / 4 / 3 |

### Time to kill (from §4.2)

| Target | Player | Sum | Result | Target band |
|---|---|---|---|---|
| Trash, level 1 | Level 1, Leech Bolt rank 1 | 24 ÷ 8 | **3 hits** (3–4 by roll) | 2–4 |
| Trash, level 6 | Level 6, Heartburst rank 1 (+6% Leech Bolt syn, +5% gear) | 42.3 ÷ 16.7 | **3 casts** for the whole pack | 2–4 |
| Trash, level 10 | Drain path | Open Vein 66.6 ÷ 49.6; Heartburst 66.6 ÷ 24.8 | **1.3 s; 3 casts** | 1–2 s; 2–4 casts |
| Trash, level 10 | Wall path | Clot Shards 66.6 ÷ 22.8 | **3 casts** | 2–4 |
| Champion, level 10 | Drain / Wall / Choir | 200 ÷ 49.6 / 45.5 / 37.0 | **4.0 / 4.4 / 5.4 s** | 4–8 s |
| Unique, level 10 | Drain | 400 ÷ 49.6 | **8.1 s** | 8–15 s |
| Sledge-Hound (1,658 life) | Level 8, Drain: Open Vein 3, Heartburst 1, Red Mist 1, Leech Bolt +2 | 24 × 1.32 × 1.10 × 1.10 = 38.3 per second, × 0.7 uptime = 26.8 | **62 s** | 45–75 s |
| Skarrow (6,709 life) | Level 10, Drain | 49.6 × 0.7 = 34.7 per second | **193 s ≈ 3.2 min** | 2.5–4 min |

Minions and Red Thaw shorten these. The bench checks every row for every path.

### Telegraph rules

1. Hits of 15%+ of R(L) have a tell of at least 0.6 s; hits of 25%+ at least 0.9 s.
2. Every tell has a wind-up, a ground decal and a sound. Decals: deep red with a dark edge for heavy physical, pale blue with a dark edge for cold, a yellow-white flash for "dodge now"; never white on snow.
3. No two 25%+ hits within 1.0 s. A channel's or multi-part move's total obeys the 50% cap.
4. **Speed buffs and phase changes never shorten a tell.**
5. Every move can be walked out of or dodged. No idle gap over 2.5 s, and no move three times in a row.

### The Sledge-Hound (Frostgate Mill yard; level 7; 1,658 life)

| Phase | Move | Tell | Damage |
|---|---|---|---|
| 1 (harnessed, 100–50%) | **Bite pair** | 0.6 s | 16% each, 0.4 s apart (32% total) |
| 1 | **Chain Lash**: the chain sweeps 120° | Chain glows, 0.9 s | 24% |
| 1 | **Sledge Drag**: a line charge that spills usable corpses | Line decal, 1.0 s | 24% plus knockback |
| At 50% | Snaps the harness. The sledge stays as cover. +25% speed (tells unchanged) | — | — |
| 2 | **Pounce** onto your spot | Ring under you, 1.0 s | 30% |
| 2 | **Howl of the Pack** at 40% and 20%: 4 hounds (no potion refill) | 1.2 s | — |
| 2 | **Circle and rush** | Dust trail, 0.9 s | 24% |

### Skarrow Hollowbelly (the Gnawing Hall; level 11; 6,709 life)

**Balance pass (2026-12-04, PENDING owner):** every blow ×0.9 of the first numbers (18 / 30 / 18 / 10 a tick / 18 / 25 / 20 / 45%) and a Small Blood Draught 60 (was 40): measured in [planning/SKARROW_BALANCE_PASS.md](planning/SKARROW_BALANCE_PASS.md).

**Corpse rule.** Skarrow feasts on a corpse (2.5 s channel) to heal 4%. Deny him by using the corpse up (Raise Thrall, Red Thaw, Gorge); by letting it burn (corpses within 2 m of a fire bowl burn after 3 s, and burning ends a feast); or by **dealing 1.5% of his life (101) during the channel**: Drain deals 124 in 2.5 s and Wall 114, while Choir (92) denies by raising. The bench checks every path has a working denial.

| Phase | Move | Tell | Damage |
|---|---|---|---|
| 1 (100–65%) | **Swipe** | 0.6 s | 16.2% |
| 1 | **Two-Fist Slam**: 5 m circle, leaves slowing cracked ice | 1.2 s | 27% |
| 1 | **Ice Hurl** (cold) | Marker, 1.0 s | 16.2% |
| 1 | **Belly Roar**: a freezing cone, 4 ticks over 2 s | Belly swells, 1.0 s | 9% per tick (36% maximum), 50% slow |
| 2 (65–30%) | **Hollow Call**: 6 Leeched every 25 s (no potion refill) | Roar, 1.5 s | — |
| 2 | **Feast** | Walks to the corpse, then channels | Heals 4% |
| 2 | **Split Hurl** (cold): 3 shards landing 3 m apart, so only one can hit you | 1.0 s | 16.2% |
| 3 (below 30%, +20% move speed) | **Triple Slam** stepping towards you | 0.9 s each, 1.0 s apart | 22.5% each (50% cap) |
| 3 | **Ceiling Fall** (cold) at random markers | 1.2 s | 18% |
| 3 | **Grab**: a lunge at the front | Hands open, 1.0 s | **40.5%**, the biggest move |

### Boss animation budget (who makes it, and how)

Agents retarget and import clips with headless Blender scripts; **the owner checks every clip by eye** (3D §3); a paid animator only with an approved budget.

| Boss | Clips needed | From libraries (retargeted) | Hand-keyed in Blender | Code-driven fallback | Owner time (estimate) |
|---|---|---|---|---|---|
| **Sledge-Hound** | 11: idle, run, bite, hit, death, leap, howl, circle, chain lash, drag, harness snap | 5–8 from the CC0 quadruped that passes the M1a gate | 0–3 (lash, drag, snap) | Lash: bite clip + a code-swung chain. Drag: run clip + a sledge on a spring joint. Snap: prop detach + particles | 2–4 h review; +6–12 h if 3 are hand-keyed |
| **Skarrow** | 12: idle, walk, swipe, slam, throw, roar, feast loop, stagger, hit, death, grab, frenzy run | 10–12 from Mixamo or UAL, humanoid at 2.5× | 0–2 | Grab: hero hidden, pinned to the hand bone. Belly swell: a scaled bone. Feast: the crouch-eat loop | 2–4 h review; +4–8 h if hand-keyed |

Money cost: **$0 on the free route**.

---

## 8. World structure and replay

- **Fixed area levels:** `monster_level` per area (one band each, §2); drops read ilvl from it. **Strongholds** (1–2 per region) become waypoints or towns once relit.
- **Area reset (PROPOSED):** monsters, chests and bosses (not first-kill rewards) reset on reload or when you **rest at a town fire**. *Reason: offline farming, like D2's new-game reset.*
- **Cellars:** one room, 30–60 s, one pack and a chest. 2 per outdoor zone.
- **Events:** **Keep the Cairn Lit** on Drift Road (hold a fire for 60 s against waves). **Free the Frozen** in Blackpine Wood (free 3 villagers before Rime-Callers refreeze them).
- **After the dawn (Bible §10, LOCKED; E1):** the sun is mended but weak. Days are short and grey, play is at night and underground, and every town guards an ordinary fire that can die. The towns get an endgame state and lighting change.
- **Chapters, not tiers (Decided, owner, 2026-12-02):** the Clamp, the Coal Road and the Red Sun are story chapters with their own acts (§2). Nothing is replayed at a higher difficulty: the shipped `Tuning.world_tier` replay and the old temporary Tier II table are retired (`planning/CONTENT_ROADMAP.md` §2).

### The Whiteout (PROPOSED rule; a departure)

- **Monster level** = your level + 2, between the area's level and its chapter's cap + 2 (42 / 54 / 64); **after the dawn** (E1) any zone can be lifted to the hero's level + 2, up to 72, as optional farming. Sight −40% (enemy outlines within 12 m), density +30%, Frozen ×2 (8%), Cinders ×1.5, XP +25%, a Whiteout elite every 2 minutes, Ice Cores after the dawn (E1).
- **Trigger: a timer.** It moves to another unlocked zone **every 20 minutes of play time**; the map shows where and when. *Reason: no new item, runs only while you play, works offline.* A horn item that picks the zone could come later.
- **Rollout:** M4 on Blackpine Wood only (20 minutes on, 10 off); from C1 it rotates through the current chapter's zones; after the dawn (E1) through every zone.

### Ice Cores and the Bore

**Ice Cores:** 1 × 2 items with a depth (1–12) and 0–4 modifiers.

**Sources:**

| Source | Chance |
|---|---|
| Whiteout kills (after the dawn) | 0.1% each |
| Whiteout elites | 15% each |
| Bore depth bosses (story rigs reused; PROPOSED) | 1 depth-1 Core each |
| Bore end chests | see below |

**The Bore:** a drill rig at Saltwick; in the story, Chapter III's way in (Act 8). After the dawn a Core opens a generated ice cave (3–6 prefab rooms plus a boss room, 6–10 minutes) at monster level 68 + depth (69–80).

**Modifiers** (each +6% item quantity, +5% magic find): Biting Wind (−20% cold resistance), Hungry Dead (monsters heal on corpses), Thin Ice (falling-ice markers), Big Packs (+25% size), Drained Ground (−50% leech and Warmth), Short Sight (−30% light), Thick Hides (+20% life), Bitter Cold (+20% cold damage).

**Cave rewards:** the end chest gives a first Core at 80% (same depth 45%, one deeper 35%, one shallower 20%) and a second at 20%: **about 1.0 back per run**, so the Bore roughly breaks even, drifting +0.15 depth per Core. The Whiteout adds the surplus: about 1.5 Cores per 13-minute sweep (507 kills × 0.1% = 0.5, plus 6.5 elites × 15% = 1.0), about 7 an hour.

**Sun-shards and the pinnacle (Decided; `story/STORY_BIBLE.md` §8, §10).** Three Sun-shards are story rewards, one from each coal-lord in Acts 5–7, and go into the Hearth-Pot for the finale. The fourth never left Saltwick: the council hid it in the ice under the town to sell when the sea opened, the Bore was dug to fetch it, the endgame's deep caves dig toward it, and what its heat woke is the pinnacle (level 72, E2).

### A 30-minute farming session (the endgame, level 64)

| Time | What happens |
|---|---|
| 0:00 | The map shows the Whiteout on Blackpine Wood (lifted to 66 after the dawn) |
| 0:01–0:14 | Sweep the wood: about **507 kills** (13 min × 39), **78 equipment drops**, **6 Frozen**, **12 Cinders** (×2 endgame, ×1.5 Whiteout), **1.5 Ice Cores**, 6 Whiteout elites |
| 0:14–0:17 | Town: thaw the 4 best blocks with Tinder, stash, gamble |
| 0:17–0:28 | A depth-6 Core with 3 modifiers (monster level 74); about 1.0 Core back |
| 0:28–0:30 | Try a Forging on a freshly thawed Fine base |

---

## 9. Look and sound direction

**Decided (OB):** stylised 3D carried by lighting, fog, snow, firelight and blood (reachable per 3D §4; D4-level detail is not promised).

**Palette (M2 test values):** night `#0b0f17`; snow `#c9d4e3` with blue shadows; fire `#ff8a2a` in warm pools only; blood `#8e0f14` (fresh hits brighter, steaming); Leeched eyes cyan `#5fe1ff`; uniques gold, sets green, Frozen ice-blue.

**Regions** differ by colour (coast grey-green and black rock; Mirewold peat and marsh-lights; Ashfell ash-snow and embers; glacier blue lit gold from below) and by one tall landmark each (the mill wheel, a whale skeleton, the falls).

**Readability:** a warm light and rim light on the hero; cold rim light and glowing eyes on enemies (plus outlines within 12 m in the Whiteout); tells per §7; blood decals fade after 30 s; labels and beams draw above fog; fog and snow thin within 6 m of the hero.

**Gear on the character (3D §5, B + C first):** weapons, off-hands and helms on bone sockets; body, gloves, boots and belt tinted by tier and quality; a glow trim on sets and uniques. Full modular pieces later, for sets and uniques only.

**Hit feedback:** 40–60 ms hit-stop, once per cast and at most 4 a second, only on hits of 25%+ of target life or elite kills; screen shake on big area hits only.

**Sound slots** (free CC0 first; not yet researched): footsteps by surface; cast, travel and impact per skill; hits by damage type; deaths (shatter, squelch, bone); distinct drop sounds for Rare, Set, Unique, each Cinder band, Frozen and gem; one cue per big boss move; wind, sea, pines, fire, the Whiteout roar; UI; region drones and a boss layer.

**Art sources (3D §3, OB):** Kenney, KayKit, Quaternius (CC0), Quaternius UAL and Mixamo (needs the owner's Adobe ID). **No paid kit or AI 3D tool without owner approval**; after M2, at most one style-matched kit. AI assets are logged for Steam disclosure. Headless Blender scripts do import, retargeting, sockets, tints, vertex-animation baking and icons.

---

## 10. Tech plan

**Data (PROPOSED: JSON, one file per table),** loaded into typed GDScript classes and schema-checked by a headless test. *Reason: plain text that agents edit and diff easily, built into Godot.*

```
data/items/     bases (level, tier, implicit, pool, visual_slot, mesh_id) affixes uniques sets
                gems cinders forgings ember_pot potions gold
data/loot/      treasure_classes quality magic_find frozen
data/skills/    leechwright   (gates, needs, synergies, numbers, clip and effect ids)
data/combat/    damage_rules  (bracket order from §4.2, caps)
data/monsters/  families affixes corpses bosses/sledge_hound bosses/skarrow
data/world/     zones (monster_level per area, edges) whiteout ice_cores
strings/en.json (every shown name and text)
```

**Rules:** IDs are snake_case, never reused; shown names live only in `strings/`; every random function takes its generator as an argument, so tests can seed it.

**Saves:** JSON with `save_version` and chained migrations. Store **rolled values, not seeds** (type, base, quality, affixes, sockets, ilvl, Frozen data). Write to a temporary file, then rename; keep 3 backups. Characters and the shared stash are separate files. Every shipped format gets a fixture.

**Tests:**

| Kind | Checks | Runs |
|---|---|---|
| **Unit** | Each drop-roll step, the Forging matcher (all failure cases), affix eligibility, the damage formula against the §5 and §7 sums, magic find, XP | Every change |
| **Statistics** | 1,000,000 seeded drops: §6 quality, Cinder, gem, potion and Frozen rates within ±5% | Every change |
| **Balance bench** | Each path's reference build per level against the §7 bands; every path can deny Skarrow; potion use against Skarrow. **Under 5 minutes** | Every data change |
| **Fight tests** | A bot fights the real boss scenes: every move used, in its damage band, meeting its tell minimum; the reference build wins in time | Nightly |
| **Faint tests** | The bot dies **during every boss move**: the boss resets, no stuck grab, feast or summon, the respawn works, the save is valid | Nightly |
| **Saves** | Load and migrate every fixture | Every change |
| **Performance** | A scripted path on the owner's PC. **Pass: the 95th-percentile frame under 16.6 ms at 1080p, and no frame over 33 ms** | Each milestone |

**Crowds (M0 result, OB):** on the RTX 2070 (Intel Core Ultra 7 270K Plus) at 1080p with fog, snow and a fire light, 150 placeholder enemies ran at about 280 fps (1% low about 165–177) and 250 at about 185 fps (1% low about 118). All three crowd presets were within a few percent; the baked far tier cut draw calls by about 30% but did not raise fps. **Default: one animator per enemy, with update rates that drop with distance.** The baked (vertex-animated) far tier stays in reserve. **Real models, effects and AI will cost more per enemy than placeholders,** so the pass rule is re-measured at M2 and M4. 16 minions and 40 static corpses were not in the M0 bench; the M1a minion spike measures them.

**Add-ons to evaluate, not adopt blindly** (test on 4.7.2, check the licence, keep removable): GLoot (grid UI only; the item core stays ours), Terrain3D, the M0 test harness (GUT or gdUnit4), a vertex-animation plugin or OpenVAT (reserve only), SimpleDungeons (reference only).

---

## 11. Milestones

No dates. Each milestone ends with an owner check on his gamepad.

### M0: engine spike (done; passed)

- **Result (OB):** the owner ran the GPU bench: 150 enemies about 280 fps, 250 about 185 fps at 1080p with placeholder models. **The Godot decision stands.** Full table: `docs/planning/owner-results/m0_gpu_bench_2026-11-28.txt`.
- **Carried into M1a** (not part of the reported bench): 16 allied agents and 40 static corpses (the minion spike), the casting-clip import check, and the quadruped gate.

### M1a: combat feel

| Part | M1a scope |
|---|---|
| Map | A grey-box Drift Road strip, about 200 × 60 m, levels 1 → 4: 4 trash pack areas, 1 champion pack, 1 unique Leeched (Swift, Shattering) with 4 minions. Start square: a fire (rest resets the strip for farming), Tova, a stash stub |
| Hero | The Leechwright with §4 stats, levels and XP, the basic attack and the free Leech Bolt rank |
| Skills | **Leech Bolt, Clot Shards, Raise Thrall** (one gate-1 starter per path), plus **Red Mist** and the **dodge**. All 3 tabs shown |
| Minion spike | A debug toggle raises the Thrall cap to 16 against 100 enemies with 40 corpses; it must meet the performance pass rule |
| Lock, monsters | R3 as in §3. The Leeched and Frostjaw Hounds with §7 numbers, champion and unique variants, 2 affixes, static corpses with the cap |
| Potions, death | A 1-row belt, Small Blood and Warmth Draughts in the start square, kill refill. Death: gold loss, respawn at the fire |
| Feel, save | Hit-stop per §9, damage numbers (on/off), blood decals, placeholder sounds. One save slot, `save_version` 1, a fixture |
| Tests | Unit tests (damage, XP, potions), bench levels 1–4, a fight test against the unique, the minion spike, **the quadruped gate** (a CC0 quadruped runs, bites and dies in Godot before any M4 boss work) |

**Owner checks (about 20 minutes), all reachable by playing:**
1. The camera never hides the hero.
2. R3 picks the unique over trash; a flick switches target; the lock never drags Red Mist or the dodge.
3. At level 1 the basic attack works and Leech Bolt kills trash in 3–4 hits; champions take clearly longer and hit harder.
4. Reach level 2 (60 XP, about 6 kills), then level 4 (840 XP, about 2 clears with fire resets), placing every point yourself.
5. Thralls rise from fresh corpses and attack your locked target.
6. D-pad potions heal over time; kills add Small potions to empty slots.
7. Die: respawn at the fire with your gear, minus some gold.
8. Quit and reload: everything is there.

**Risks:** combat feel, a sticky lock, minion pathing. **Cut order:** the champion's second affix → the minion spike (to M2) → hounds. **Never cut:** the lock, basic attack, 3 skills, dodge, potions, death, saving.

### M1b: the loot loop

| Part | M1b scope |
|---|---|
| Loop | The full drop roll (§6) on the M1a strip; grid inventory and paper doll; equipment (main-hand attachment, off-hand if cheap); gold; a Brannoc stub with selling and Tinder; personal stash; filter presets; drop sounds and beams |
| Items | Bases: Gutting Lancet, Skinning Knife, Hatchet, Driftwood Staff, Clay Vessel, Hide Shield, Wool Hood, Quilted Coat, Mittens, Fur Boots, Rope Belt, ring, amulet. Affixes with alvl ≤ 4 (#1–7, 14–21, 25–28, 30). Worn to Rare, plus The Last Wick (debug drop). Cinders Soot to Wick, Rough gems, sockets. **Banked Fire.** The Hearth-Pot with Kindle Up and Brighten |
| Seeding | A start-square chest opens once per save: 1 Tallow, 4 Soot, 3 Rough Amber. Brannoc always stocks a 2-socket Plain Gutting Lancet (about 150 gold, roughly two strip clears) |
| Tests | Unit tests for every roll step and the Forging matcher; the statistics test; saves with items |

**Owner checks (about 20 minutes):**
1. Labels show quality, and you can tell a Rare by sound alone.
2. The Default filter hides junk but keeps socketed and Fine whites.
3. An equipped lancet shows in the hero's hand.
4. Buy the 2-socket lancet; **Tallow, then Soot** makes **Banked Fire**. The wrong order in a second 2-socket item (Brannoc restocks one) doesn't.
5. In the Hearth-Pot, 3 Soot become 1 Peat and 3 Rough Amber become 1 Cut Amber.
6. The character sheet's Leech Bolt damage rises about 15% from a plain lancet to Banked Fire (1.05 → 1.20).
7. Stash an item, reload, and it is still there.

**Risks:** the grid on a gamepad. **Cut order:** Brighten → stash (inventory only) → filter presets beyond Default. **Never cut:** the drop roll, grid, sockets, Banked Fire, the seeding.

### M2: look test, "one beautiful room"

- **Scope:** Saltwick's fire square at night plus 50 m of road: snow shader, volumetric fog, firelight, blood on snow, grading, bloom, vignette; Leech Bolt and Open Vein effects; 20 Leeched; a Whiteout toggle; the §9 readability rules.
- **Owner check:** judge 5 screenshots and a 2-minute clip; play 5 minutes and read every enemy and tell at night and in the Whiteout.
- **Tests:** the pass rule with full lighting. **Cut order:** footprints → Whiteout toggle. Never cut fire, fog, blood or readability.

### M3: art route trial

- **Scope:** the headless Blender pipeline (import, retarget, sockets, tints, icons); the hero with 3 weapons, 1 helm and 3 armour tints; one boss clip retargeted per the §7 budget; a paid pack only with a budget, an AI prop only if AI art is allowed.
- **Owner check:** swap gear and see the hero change; review the boss clip. **Tests:** a pipeline script test. **Cut order:** AI prop → paid pack.

### M4: first playable

- **Scope:** all of §0, plus zone edges, the Barrows generator, boss animation per §7, minion AI, the full stash, filter editor and map.
- **Owner check:** Saltwick to Skarrow in 60–75 minutes, meeting him at level 10; both bosses use every move; deny Skarrow's corpses three ways; thaw blocks with Tinder; farm the Whiteout; cross the Drift Road → Blackpine edge without a pause.
- **Tests:** all of §10, including fight and faint tests for both bosses, the zone-edge test and the bench for levels 1–12.
- **Cut order:** filter editor → events → Weeping Hood and Sunless Path → 2 cellars → the second set. Never cut the bosses, Frozen drops, Forgings or the Whiteout.

### After M4: quests, the acts and the endgame (owner, 2026-12-02)

The order after M4 is `planning/CONTENT_ROADMAP.md` §7: M4f quests, the journal and the talk panel → C0 a creature spike → C1 Act 1 complete → C2–C10, one per act, with art and sound one act behind (A1–A10) → **E1 the endgame after the dawn** (the old M5: Ice Cores and the Bore's deep caves, the Whiteout over every zone, the Rekindling Mark, levels 62–70) → **E2 the fourth shard** (the pinnacle). The old M5's temporary Tier II is dropped. Each milestone's lead role, gates and tests are in the roadmap.

---

## 12. Risks and what's left out

| # | Risk | Early test | When |
|---|---|---|---|
| 1 | Real content (models, effects, AI, 16 minions, corpses) costs far more per enemy than M0's placeholders | M0 passed with placeholders (250 enemies about 185 fps); re-measure with the M1a minion spike, at M2 and at M4 | M1a / M2 / M4 |
| 2 | Free libraries lack quadruped and giant clips | The quadruped gate; a Skarrow clip retargeted at 2.5× | M1a / M3 |
| 3 | Combat feels floaty; the lock feels sticky | M1a owner checks 1–3 | M1a |
| 4 | Minion AI breaks pathing at the full cap | The M1a minion spike | M1a |
| 5 | Night and blizzard hurt readability; all snow looks alike | The M2 room with the Whiteout toggle | M2 |
| 6 | Numbers contradict each other | The damage-formula unit tests, the bench and the statistics test | From M1a |
| 7 | Data changes break saves | Fixtures and migrations | From M1a |
| 8 | Art cost per skill and boss grows | Clip and effect ids in data; the §7 boss budget reviewed at M3 | From M1a |

Also watch add-on support for 4.7.2 and the name checks (§14).

**Deliberately left out** (D2 items also in §13): multiplayer and co-op (Systems §7), trading, seasons, online play; hirelings unless the owner asks; mounts; weapon swap and charms for now; Smithed crafting until Chapter II (C5–C7); cinematics and lip-sync (dialogue is a text panel with a recorded voice, owner 2026-12-02); a rotating camera; scaling in normal areas; full modular armour before sets and uniques; a loot-selling pet.

---

## 13. Where this differs from Diablo II

**Guiding line (OB 2026-11-28):** D2's systems plus PoE's pace, but its own game, not a clone of either. So the plan keeps D2's systems by default and departs only where pace or Rimeblood's identity gains. Every departure is listed. **Decided** rows are the owner's answers (OB 2026-11-28); their numbers stay test values. The rest stay PROPOSED (§14).

| # | Topic | Diablo II | This plan | Status | Reason | Cost to do it D2's way |
|---|---|---|---|---|---|---|
| 1 | Hit chance | Attack rating against Defence; items roll attack rating | No misses. Defence reduces physical damage; shields block | **Decided** | PoE-style pace | Low: a formula and an affix line |
| 2 | Durability, ethereal | Items wear and need repair; ethereal gives +50% base stats, no repair | None of these | **Decided** | No repair trips | Medium: durability, repairs, an indestructible Cinder, ethereal rolls |
| 3 | Level cap | 99 | 70 for now | **Decided** | One developer can't fill a 99-level curve | Medium: a longer curve and late content |
| 4 | Chapter resistance penalty | 0 / −40 / −100 (Systems §2) | 0 / −30 / −60, by chapter | **Decided** (2026-12-02) | Three chapters over 70 levels | Low: data |
| 5 | Death | Gold loss; XP loss in harder tiers; gear waits on your corpse | Some gold, a little XP in later chapters; no corpse run | **Decided** | Single-player pace | Medium: corpse objects and recovery |
| 6 | Potion refill | Potions only drop or are bought | D2 potions plus 1 Small per 25 kills, none from boss adds | **Decided** (rate is a test value) | Fewer town trips without infinite healing | None: switch it off |
| 7 | Resource name | Mana | "Warmth"; works like mana | **Decided** | Rimeblood's identity | None |
| 8 | Dodge | None | A roll for every class, 2 charges, a short invulnerable window | **Decided** | Every boss move avoidable | Low: remove it, retune tells |
| 9 | Starting skill | A basic attack (starting points not checked in our sources) | A basic attack plus a free rank in the first skill | PROPOSED | Level 1 can use a class skill | None |
| 10 | Frozen drops | None | Some drops hidden until thawed with Tinder | PROPOSED | Rimeblood's own twist | None: rate 0 |
| 11 | Socketing recipe | A quest reward, or an expensive Cube recipe | Pierce: a Char + a Cut gem | PROPOSED | A controlled path to sockets | Low: a quest instead |
| 12 | Respec | One per difficulty plus a farmable token (Systems §2) | Free until 15, one per chapter, then a Mark | PROPOSED | Experimenting early (pillar 2) | None: data |
| 13 | Rotating zone | Terror zones (D2R) | The Whiteout: 20 minutes of play time, monsters at your level + 2, clamped | PROPOSED | Works offline; Rimeblood's blizzard | Similar |
| 14 | Auto-pickup | Gold is clicked | Gold and potions on walk-over | PROPOSED | Pace on a gamepad | None |
| 15 | Hirelings, charms, weapon swap | All three exist | Left out for now; can come later | **Decided** | Scope | High / Medium / Low |
| 16 | Crafted items | Cube crafts (orange) | Smithed, from Chapter II (C5–C7) | PROPOSED | Scope | Medium |
| 17 | Resistance types | Fire, cold, lightning, poison | Fire, Cold, Blood, Rot | PROPOSED | Rimeblood's themes | None |
| 18 | Area reset | A new game resets the world | Reload or rest at a town fire | PROPOSED | Single-player save model | Low |
| — | Skill tiers; socket caps | 1/6/12/18/24/30; Magic up to 4 sockets, Rare up to 2 | **Same as D2** | Kept | No reason to differ | — |

---

## 14. Owner questions

**Answered on 2026-11-28 (OB) and removed:** 3 (gamepad), 5 (no misses), 6 (dodge), 7 (kill refill), 8 (death), 9 (Warmth), 13 (no durability or ethereal), 18 (level cap 70), 21 and 22 (renames: the Hollowed, formerly called Hollowborn, now the Leeched (2026-12-02); the Hearthkeeper, formerly Emberkeeper; the Hearth-Pot, formerly the Ember Pot; Cinders and Forgings keep their names), 26 (no hirelings, charms or weapon swap for now), 30 (renames: the base-item tier is now **Homespun**, the instant potion is now the **Fireside Draught**; "Hearth" is the class only). Numbers below are kept stable.

**Still open, by milestone.** None blocks M1a: builders use the recommendation until the owner says otherwise.

| # | Question | Recommendation | Needed by |
|---|---|---|---|
| 1 | Use Mixamo animations (needs your Adobe ID)? | Yes; Quaternius UAL alone may lack casting clips | M1a |
| 2 | Camera numbers: 55° pitch, 45° diagonal, one zoom? (Fixed angle is decided.) | Yes; tune in M1a | M1a |
| 4 | A free rank in each class's first skill? (§13 #9) | Yes | M1a |
| 10 | Respec: free until 15, one per chapter, then the Rekindling Mark? (#12) | Yes | M1a / E1 |
| 11 | Data as JSON? (A builder call.) | JSON | M1a |
| 12 | Auto-pickup for gold and potions only? (#14) | Yes | M1b |
| 27 | Budget after the look test, and which kit? | Decide after M2 (3D brief: about $200–600) | M3 |
| 28 | May AI-made art ship (with Steam disclosure)? | Drafts only until M3 | M3 |
| 14 | World: zone scenes joined by preloaded edges, dungeons as instances? | Yes; revisit streaming after M4 | M4 |
| 15 | Whiteout: a 20-minute play-time timer, or an item that picks the zone? (#13) | Timer now, a horn item later | M4 |
| 16 | Frozen at 4 / 8 / 10%, ilvl +3, thawed with bought Tinder, whites thaw Fine? (#10) | Yes, as test values | M4 |
| 17 | Socketing by the Pierce recipe, or by a quest as in D2? (#11) | The recipe | M4 |
| 19 | Region names (Saltwick Coast, Mirewold, Ashfell, Varrow Glacier) and potion names (Blood, Warmth, Hearth)? | Yes, as working names | M4 |
| 20 | Shared stash plus a material tab? | Yes | M4 |
| 23 | Resistance penalty 0 / −30 / −60? (#4) | **Decided 2026-12-02:** yes, by chapter | — |
| 24 | Smithed (crafted) items from Chapter II? (#16) | Yes | C5–C7 |
| 25 | Second class: Hearthkeeper or Rimebreaker? | Hearthkeeper (reuses the caster clips) | After M4 |
| 29 | Trademark check of "Rimeblood" and key names (also "Forging", near Last Epoch's forge terms)? | Yes | Before going public |

*End of plan. Every number is a test value; every name is a working name.*
