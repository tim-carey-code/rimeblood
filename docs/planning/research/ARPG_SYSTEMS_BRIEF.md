# ARPG Systems Brief: a Diablo II item and character game in a D4-style world

*Researcher brief, 2026-11-28. Written for one developer working with AI agents in Godot 4.7.2 (2D, gamepad first, Linux). Grounded in `OWNER_BRIEF.md`.*

**How to read this.** Every section ends with **What this means for us**. Bracketed numbers like [3] point to the source list at the end. In that list, sources marked **(R)** were opened and read for this brief. Sources marked **(S)** are known only from search-result summaries, because the page was blocked or not opened. Anything marked **Unverified** is my best understanding without a source I could check. Diablo II rules are for Lord of Destruction 1.10+ and Resurrected (D2R) unless stated otherwise.

---

## Key findings (one screen)

1. **D2's "balance" is a mechanism.** Runewords only work in *non-magic socketed items* of the right type and *exact* socket count, and can be rebuilt on better bases [2]. That keeps white items valuable all game.
2. **D2 rolls items in a fixed order:** treasure class → base → quality → affixes, with item level = monster level [5][21]. It is all data, so it is cheap to build, and it matters most.
3. **Magic Find has diminishing returns** for rare, set and unique items. It never changes how many items drop or which runes drop [21].
4. **D2 characters:** 5 stat points and 1 skill point per level, 3 tabs of 10 skills, level-gated tiers, a 20-point cap and synergies [11][12].
5. **Difficulty tiers reuse one world three times**, with resistance penalties of 0/−40/−100 and an experience loss on death [9][10][15].
6. **PoE's speed comes from flasks that refill on kills, dense packs, movement skills and loot filters** [29][30][31].
7. **The local parts of D4's world would work offline in our game** (strongholds that become waypoints, cellars, dungeons, events, renown). D4 itself is always online. World bosses, the shared world and seasons are live-service features [24][25].
8. **D4's lessons:** launch scaling made players feel no stronger, and monster levels were later removed [26][27]. Launch loot had too many weak affixes [28].
9. **The cheapest strong replay loops** are boss/area farming plus a "terror zone" rotation over existing areas [16][17].
10. **Legal:** rules and systems are not protected by copyright; names and look and feel can be [44][45][46]. Copy structure, invent everything else.

---

## 1. Diablo II's item system, precisely

### Quality tiers and what each is for

| Tier (colour) | What it is | Its job in the economy |
|---|---|---|
| Low quality ("Cracked", "Crude") | 75% of normal damage or defence, about ⅓ durability, never drops socketed [3][20] | Vendor trash and early filler |
| Normal (white) | Base stats only | **Runeword base**; vendor gold |
| Superior (white, "Superior") | +5–15% enhanced damage/defence, plus durability or attack rating [3] | Better runeword base; can be ethereal and socketed [3] |
| Socketed (grey) | Normal or superior with 1–6 sockets; armour max 4, weapons max 6 [4] | Runeword base, or gems and jewels |
| Magic (blue) | 1 prefix and/or 1 suffix: 25% both, 25% prefix only, 50% suffix only [5] | Some affixes exist only on magic items [20]; up to 4 sockets [4] |
| Rare (yellow) | Several random affixes, max 3 prefixes and 3 suffixes, one per affix "group" [5] | Wide, random upgrades; up to 2 sockets [4] |
| Crafted (orange) | Cube recipe: fixed bonus plus 1–4 random rare affixes [20] | Targeted, build-specific gear |
| Set (green) | Fixed stats, partial bonuses per piece worn, full-set bonus [19] | Strong mid-game power, collection goal |
| Unique (gold) | Fixed name, fixed base, stats within ranges; rarer than set or rare [1] | Build-defining chase items |

Sources disagree on rare affix counts: 2–6 (Arreat Summit [5]) or 3–6 (Maxroll, D2R [20]). If set or unique is rolled for a base without one, it drops as a "failed" magic or rare item [21].

### Base items and the three tiers

The game picks the **base item** first, then its quality [20]. Most bases come in three tiers: **normal**, **exceptional** (requirements around level 25, from late Normal) and **elite** (requirements about 39–73, from late Nightmare). Higher tiers have more damage or defence and higher requirements [18]. The treasure class, not MF, decides the tier [21].

### Item level, quality level and affix rolls

- **Item level (ilvl)** of a monster drop = the monster's level [5]. In gambling it is your character level −5 to +4 [7].
- **Quality level (qlvl)** is fixed per base, affix and unique. The Arreat Summit's affix rule is "qlvl ≤ ilvl + 2" [5]. The community's later "affix level" refinement is **Unverified** here.
- Circlets, staves, wands and orbs carry a "magic level" bonus towards higher affixes [5].
- Each affix belongs to a **group**, and an item never takes two affixes from one group [5].

### Sockets, gems, jewels and runes

Only helms, body armour, shields and weapons take sockets, and later areas and difficulties roll more [4]. **Gems** have fixed effects that depend on the slot. **Jewels** are small random magic or rare items [4]. **Runes** have a fixed effect per slot (e.g. fire damage in a weapon, fire resistance in armour) and a level requirement that rises with rarity [6].

**Rune rarity.** 33 runes form a strict ladder: about 12 common, 10 semi-rare and 11 extremely rare [6]. The original Cube upgrades 3 → 1 for the bottom nine only [8]; later D2R extensions are not checked here. MF does not affect rune drops [21].

### Runewords: how a recipe works

A runeword recipe is **(item type) + (exact socket count) + (ordered list of runes)** [2]:

- The item must be **non-magic**: normal or superior socketed. Magic, rare, set and unique items never become runewords [2].
- The socket count must match **exactly**. A 3-rune word fails in a 4-socket item [2].
- The type must match the recipe's category, such as "body armour", "swords" or "melee weapons" [2].
- The runes must go in **in order**. The wrong order gives only the runes' own bonuses [2].
- The finished item keeps each rune's own bonus *plus* the runeword bonus. It also keeps the base's own damage or defence [2].
- Some are **ladder-only**. D2R 2.4 added ladder runewords and widened some bases [14]; the 2026 update added more [17].

### The Horadric Cube

A 2×2 inventory item with its own grid and a "Transmute" button [8]. Its jobs:

- **Upgrading:** 3 runes → the next rune (bottom tier only), and 3 gems → a higher-grade gem [8].
- **Rerolling:** for example, perfect skulls (a gem type) plus a rare item → a new rare of the same type, with ilvl worked out from character level and input ilvl [8].
- **Crafting:** a magic base plus set ingredients gives a crafted item [20].
- **Keys and events:** event organs open the "uber" portal [S], and in 2026 boss statues open a new pinnacle fight [17].

Respec tokens are also cubed from boss drops (patch 1.13) [S: 1.13 notes].

### Set bonuses

Items gain bonuses per extra piece worn, plus partial (2+ pieces) and full-set bonuses. Duplicates don't count, bonuses need the items equipped, and set items are never ethereal [19].

### Ethereal items

**+50% base damage or defence** and requirements 10 lower, but about half the durability and **no repairs**. An "indestructible" rune removes the downside, and ethereal items **don't lose durability on hirelings** [3]. That makes them the best hireling gear.

### Why whites and socketed bases stay valuable at endgame (the "balance")

This is the mechanism the owner loves. Five rules stack:

1. **Runewords need white bases.** The strongest endgame items (high-rune runewords) can only be made in normal or superior socketed items [2].
2. **Exact socket counts.** A 4-socket elite polearm is a different object from a 5-socket one. Each fits different recipes [2].
3. **The base still matters after socketing.** Runewords keep base damage or defence [2]. So an *elite, superior, ethereal* base with the right sockets is the top of the market.
4. **A recipe can move.** You can rebuild the same runeword on a better base you find later [2]. White drops therefore never stop being potential upgrades.
5. **Strength requirements and hirelings.** A lower-requirement base, or an ethereal base for a hireling, has its own value [3].

So endgame players still check white items. Each tier wins in different slots and builds: magic items carry affixes rares can't [20], rares stack many random ones, uniques have fixed signature powers, and runewords depend on the base. No tier makes the others obsolete.

### Treasure classes and drop rolls

Each monster, chest or boss has a **treasure class (TC)**. A TC has a number of **picks** (drop attempts), a **NoDrop** weight, and a weighted list of entries. Entries can be items or other TCs, so the tables are recursive. The game walks down the tree until it lands on an item or on NoDrop [S: PureDiablo TC page, blocked]. Then the base item is chosen, and the quality is rolled after that [20][21]. In D2R, more players in a game (the "/players" setting) raises the number of item drops. Magic Find does not [21].

### Magic Find and its diminishing returns

Magic Find (MF) raises the chance that an item rolls a better quality. For **magic** items the bonus is linear. For better qualities it is softened [21]:

| Quality | Effective MF |
|---|---|
| Rare | MF × 600 / (MF + 600) |
| Set | MF × 500 / (MF + 500) |
| Unique | MF × 250 / (MF + 250) |

For example, 50% MF gives +46% rare, +45% set and +42% unique chance. These multiply the base chance; they are not absolute odds [21]. MF does **not** affect the number of drops, the base tier, rune drops, gambling or cube results [21]. There are no breakpoints. It always helps a little, but less and less [21].

### Gambling and vendors as loot sinks

- **Gambling:** you pay gold for an unidentified item type. The roll is about 89.85% magic, 10% rare, 0.10% set and 0.05% unique. Exceptional and elite chances rise with character level [7]. MF does not apply [21]. Gambling prices rise with level, which makes it a gold sink [7].
- **Vendors** sell items whose quality and tier rise with act, difficulty and character level. Their stock refreshes when you leave town [7][22]. Vendors also cap how much they pay per item, by act and difficulty (up to 35,000 gold in Hell) [22]. That caps the gold faucet.
- **Other sinks:** repairs and recharges [3], and the death gold penalty [9].

**What this means for us.** Build the item game first, as data files: bases (tier, qlvl, max sockets), affixes (qlvl, group, slots, ranges), uniques, sets, runes, runewords and cube recipes. Rolling and runeword checks are small, testable functions. Keep the three runeword rules exactly, use the MF curve's shape, and design gold sinks alongside loot.

---

## 2. Diablo II's character game

**Per level:** 5 attribute points (Strength, Dexterity, Vitality, Energy) and 1 skill point. Some quests give extra points [11][12].

**Skill trees:** each class has **3 tabs of 10 skills**. Skills are arranged in tiers unlocked at **levels 1, 6, 12, 18, 24 and 30** [12][S]. A skill needs at least one point in each prerequisite [12]. You can put at most one point per level into a skill [S], and at most **20 points** in total. Item "+skills" can push a skill past 20 but never unlock a tier [12]. Since **1.10**, **synergies** let points in early skills boost later ones; item +skills don't count [12]. The postmortem calls the skill tree the team's "most revolutionary new idea", because two players of one class can end up very different [23].

**The classes.** Seven classes shipped by Lord of Destruction. D2R's 2026 *Reign of the Warlock* update added an eighth, the Warlock, with demon-binding, eldritch-weapon and chaos trees [17].

| Class | Distinct in play (summary) |
|---|---|
| Amazon | Bows and javelins, passives such as dodge and evade, ranged or spear play |
| Assassin | Traps, martial-arts charge-up and finishers, shadow minion |
| Barbarian | Two weapons, war cries (buffs/debuffs), the "Find Item" corpse search |
| Druid | Shape-shifting (bear/wolf), elemental storms, animal summons |
| Necromancer | Skeleton armies, curses, corpse explosion, bone spells |
| Paladin | One active aura at a time, holy melee, blessed hammers, special shields |
| Sorceress | Fire/cold/lightning spells, teleport, energy shield |
| Warlock (2026) | Bound demons, levitating weapons (a two-hander *plus* an off-hand), chaos AoE [17] |

The first seven rows are my condensed summary of the classes' skill trees [11]. They were not re-checked skill by skill for this brief.

**Potions, the belt and rejuvenation.** Health and mana potions come in five sizes. They heal **over time**, and drinking more does not heal faster. The amount healed depends on class [13]. **Rejuvenation** potions are **instant**: 35% or 100% of life *and* mana [13]. The **belt** gives hotkeys 1–4; bigger belts add rows (**Unverified** here). Shift-clicking fills the belt, and you can feed potions to your hireling [13]. A Cube recipe turns 3 small rejuvenation potions into 1 full one [8].

**Resistances and difficulty.** Fire, cold, lightning and poison resistances are capped at 75%, or up to 95% with items [15]. Base resistance falls by difficulty: **Normal 0, Nightmare −40, Hell −100** [15]. Each difficulty unlocks the next, and Nightmare monsters start around level 36 [10].

**Hirelings.** One at a time, hired by act: Act 1 archers, Act 2 spearmen with an **aura set by type and difficulty**, Act 3 casters and Act 5 melee fighters. They wear limited gear and level up [14b]. D2R 2.4 reworked them [14].

**Experience and death.** Full experience comes from monsters within 5 levels of you, falling to 2–5% at 10+ levels' difference. From level 70 an extra multiplier drops it below 1% by level 97 [9b]. Death costs gold (your level in %, max 20%; gentler in single-player). In Nightmare and Hell it also costs 5% or 10% of the next level's experience, 75% of which you regain from your corpse, where your gear also waits [9][9b].

**Respecs.** None until patch 1.13 (2010). It added a free respec per difficulty as a quest reward, plus a farmable token cubed from boss-dropped essences [S: 1.13 notes].

**What this means for us.** Copy the point flow, three tabs, level-gated tiers, 20-point cap and synergies. Free point choice also answers the owner's dislike of being pushed into skills he isn't using. Plan a respec from day one (a quest reward plus a farmable token): one developer cannot balance every build. Keep potions that heal over time, an instant rejuvenation potion, and a 4-slot belt on the d-pad. Three difficulty tiers triple the play time from one world.

---

## 3. Pace: Path of Exile and Torchlight

**What makes PoE feel fast:**

- **Kill-first combat.** PoE2's director calls PoE1 "proactive": you kill enemies before they act and "wipe the entire screen" with one skill. He designed PoE2 to be "reactive" instead [30]. Speed costs threat.
- **Flasks run on charges** with modifiers for charge gain, recovery and instant recovery [31]. In PoE2, kills refill them [31b]. Combat is the refill, not the shop.
- **Movement skills and dense packs** keep the kill rate high [30].
- **Loot filters.** PoE's official filter language uses Show/Hide blocks with conditions such as item level and sockets [29]. D2R added a built-in, shareable filter in 2026 [17]. You can only go fast if you can ignore most drops.

**Torchlight.** The Torchlight II pet has its own inventory, sells junk in town and brings back items from a shopping list [32]. Torchlight 3's lead designer reportedly hates the feature for breaking pacing (PC Gamer headline only) [33].

**Kill feedback.** The D2 postmortem stresses pleasing item-drop sounds and monsters that "die in spectacular fashion" [23]. Feedback is a pace tool, not polish.

| Pace feature | Solo cost | Copy? |
|---|---|---|
| Kill-refilled potion charges (with a shop as backup) | Very low | **Yes** |
| Loot filter (rule list: hide by quality/ilvl/type; colour, beam and sound by rarity) | Low (data + UI) | **Yes, early** |
| One movement skill per class, plus a basic dodge on a button | Low–medium (one animation each) | **Yes** |
| Dense packs of simple trash + some elites | Low (spawn tables) | Yes, tuned per area |
| Big hit-stop, screen shake, gore, drop sounds | Low–medium | **Yes** (owner: "art and sounds will go a long way") |
| Pet that sells loot | Medium (AI + UI) | Maybe later. An auto-sell "junk" button is cheaper |
| Screen-wiping endgame builds | Free to allow, hard to balance | Cap it; keep bosses dangerous |

**What this means for us.** Speed is mostly cheap systems: kill-refilled potions, a filter, a movement skill, dense packs and strong feedback. Make loot quieter, not rarer: hide junk by default, and give rare, set, unique and rune drops their own sound and beam. Keep bosses slower and dangerous, because the owner wants bosses that fight.

---

## 4. Diablo IV's world

**What "the world aspect" is, concretely:**

- **One continuous overworld** of regions (five at launch, more in expansions), explorable in any order, with loading screens only into dungeons [24].
- **Towns, waypoints, Strongholds.** Strongholds (three per zone, per Maxroll) are enemy-held places. Once cleared, they become waypoints, vendor towns or new dungeons [25].
- **Dungeons** are instanced and randomised from tilesets, with objectives [24]. **Cellars** are one-room mini-dungeons of a minute or less [25].
- **Local events:** map circles with a main and a "mastery" goal and a reward chest [25].
- **World bosses:** multi-phase fights on a timer. Sources disagree on the interval (about 3.5 h vs 6 h) [S].
- **Helltides:** timed zone takeovers. Kills earn a currency that opens chests, and dying loses half of it [S].
- **Renown:** region progress from altars (10 each), dungeons (40) and strongholds (100), giving skill and paragon points [25][S].
- **Mounts** for crossing a large map [S].
- **Level scaling:** at launch, monsters scaled to the player [27]. Since 2.0 (October 2024), monster levels are gone. Challenge comes from chosen difficulty up to Torment IV (up to −100% resistance), with a level cap of 60 [26].

| Feature | Works offline / single-player? |
|---|---|
| Continuous regions, towns, waypoints | **Yes** |
| Strongholds → waypoints/towns | **Yes**; fits a "reclaim the land" theme |
| Cellars, dungeons with objectives | **Yes** |
| Local events | **Yes** |
| Renown/altars as per-region completion | **Yes** (make it per save) |
| World bosses on a real-time clock | Only partly. Make them a summon or rotation, not a wall-clock timer |
| Helltide-style zone takeover | **Yes**, as a rotation (D2R terror zones are the offline-friendly version) [16][17] |
| Shared world with strangers, trading, seasons | **No.** These are live-service features |
| Mounts | Only needed if the map is too big; better to shrink the map |

**Common criticisms to avoid:**

- **Scaling killed growth.** Players never felt stronger [27]. Blizzard softened it in Season 1, then removed monster levels [26][27].
- **Travel and empty space.** Reviewers called the map slow and dull to cross [34].
- **Repetitive dungeons and backtracking** [34].
- **Launch itemisation:** too many weak, conditional affixes. Season 4 (May 2024) cut legendaries to 3 affixes and rares to 2, with stronger affixes and fewer drops [28].
- **Always online,** even solo [S].

**What this means for us.** Take D4's geography (a connected world, strongholds that become waypoints, cellars, events, region completion) and skip its service layer. Keep the world small and dense; if it needs a mount, it is too big. Use fixed area levels, as section 6 explains.

---

## 5. Endless replay

| Game | Main loop | What makes it repeatable |
|---|---|---|
| D2 | Boss and area runs in top-level areas | Fixed treasure classes; MF [21] |
| D2 1.11 | "Uber" event: keys → organs → cube → pinnacle bosses [S] | A cube chase |
| D2 ladder | Fresh-start seasons with ladder-only runewords [14] | Economy reset, exclusives |
| D2R 2.5 (2022) | **Terror zones**: rotating areas become tougher and richer; not in single-player then [16] | Old areas at endgame level |
| D2R 2026 | 30-minute rotation, consumables to pick the act, Hell hunters, statues cubed for a pinnacle fight [17] | Choice plus a key chase |
| PoE | **Atlas**: about 100 linked maps, tiers 1–16, run in a map device [35] | Maps are loot; modifiers |
| Diablo III | **Greater Rifts**: timed, endless numbered tiers (2.1, 2014) [36] | One number to push |
| Grim Dawn | **Shattered Realm** and **Crucible** waves [37] | Endless tiers |
| Last Epoch | **Monolith**: timelines of short "echoes", bosses, **corruption** slider [38] | Map web plus a slider |
| Torchlight | **Unverified:** endless dungeon modes; fishing | Simple depth |

**Cheapest loops, ranked for one developer:**

1. **Boss and area farming** with fixed drop tables and fast area resets. Almost free.
2. **Terror rotation:** raise 1–3 existing areas to endgame level with better drops, on a timer or by item. Offline-friendly, no new art [16][17].
3. **Cube-key pinnacle bosses:** one arena plus key items [S][17].
4. **Map/rift device** into generated dungeons with modifiers and tiers [35][36][38]. Needs a solid generator.
5. **Seasons:** only meaningful with servers. Offline, offer "fresh start" saves.

**What this means for us.** Ship 1–3 first. Add 4 once the generator is proven. Skip 5.

---

## 6. Combining them: a D2 item and character game in a D4-style open world

### Known tensions

| Tension | Why it bites | How others handled it |
|---|---|---|
| **Area level vs. free roaming** | D2 drops depend on monster level = area level [5]. Free roaming means players reach high areas early, or farm low ones forever | D2 fixes area levels per act and per difficulty. D4 at launch scaled to the player, then removed levels for chosen difficulty [26][27] |
| **Scaling vs. "I out-levelled this"** | Full scaling removes the feeling of growth [27] | D4 Season 1 made scaling grow slower than the player [27]. D2R terror zones raise only the currently terrorised areas, which players choose to visit [16] |
| **Handcrafted vs. procedural** | Hand-made reads better but costs a lot; procedural is cheap but repetitive [34] | D2 used **random levels from tilesets** around fixed act structure [23]. D4 uses a hand-made overworld with randomised dungeons [24] |
| **Drop tables tied to areas** | In an open world, "where" decides "what drops" | D2R 2.4 raised more Hell areas to the top level (e.g. 83→85) so more zones can drop everything [14]. Project Diablo 2 raised many zones to 85 and added maps for new endgame zones [39] |
| **Travel time** | A big seamless world means walking | Waypoints in D2, strongholds becoming waypoints in D4 [25] |

### Three workable structures

**A. "Acts laid out as one map" (closest to D2).** One connected world of 4–5 regions. Each region has a **fixed level band** that rises with distance from the first town. Waypoints sit in every region, and you unlock them by clearing a stronghold. Regions are gated loosely by story bosses, not walls. Afterwards the **same world** reopens at a second and third world tier (Nightmare/Hell equivalents). Each tier adds a monster level offset and resistance penalties. Endgame uses a **terror rotation** that lifts chosen regions to top level.
*Pros:* D2 drop tables; out-levelling feels real; cheapest. *Cons:* open in shape more than in order.

**B. "Banded scaling" open world.** Each region has a minimum and maximum level. Monsters use the player's level, clamped to that band. Early regions stay easy for a strong player once he passes their maximum. Late regions never drop below their minimum.
*Pros:* real freedom of order. *Cons:* more tuning work, and drop quality must follow the clamped level, not the region. **Unverified** that any shipped ARPG uses exactly this. It is an inference from D4's Season 1 compromise [27].

**C. "Hand-made overworld + generated depths."** The overworld is hand-built, small and dense, with fixed levels for the campaign. All endgame happens in **generated instanced dungeons** opened by items (keys, maps or sigils) that carry level and modifiers, as in PoE, Last Epoch or PD2 [35][38][39]. D4's keyed dungeons follow the same idea [24].
*Pros:* the endgame is infinite without more overworld art. *Cons:* needs a good generator.

**Recommendation: A first, growing into A + C.** Use A for the campaign (fixed region levels, three world tiers, terror rotation), then add C's map device as the endgame. This keeps D2's ilvl = monster level rule, gives D4's continuous world and strongholds, and avoids D4's scaling complaint.

**What this means for us.** Store a `monster_level` on every area, per world tier. Make every drop read the ilvl from it. That single field lets you do terror zones and map tiers later with no new item code.

---

## 7. Scope for one developer in Godot 2D

### Cheap vs. expensive

| Cheap (mostly data and small code) | Expensive (art, content, tech) |
|---|---|
| Base items, affixes, uniques, sets as data | **Classes × skills × animation**: each skill needs animations in 8 directions per class |
| Treasure classes, MF curve, gambling | **Gear shown on the character**: D2 drew player characters in separate parts (a detail **Unverified** here). Every armour look multiplies sprite work |
| Runes, runewords, cube recipes | **A big hand-made world** [34] |
| Loot filter, stash, grid inventory | **Netcode/co-op**: sync for loot, monsters and skills. The D2 team called testing all its combinations "Herculean" even with a QA team [23] |
| Difficulty tiers, terror rotation | Many unique monster types with real AI |
| Kill-refilled potions, belt | Voice and cinematics |

### Realistic first playable

- **1 class**, 3 tabs of 4–5 skills each (12–15 skills), one movement skill and a dodge.
- **1 region:** a town, 3 outdoor zones, 2 dungeons and 1 stronghold, plus 1 act boss with several attack patterns and a mini-boss that hits harder than trash (from the owner's playtests).
- **6–8 monster families**, each with normal, champion and unique variants (D2 gives champions and uniques a damage bonus [10]).
- **Items:** about 30 bases across 3 tiers, about 60 affixes, 8 uniques, 1–2 sets, 10 runes, 4 runewords, about 5 cube recipes, gems, potions, belt, stash, loot filter.
- **2 world tiers** with resistance penalties, plus one terror-style rotating area.
- **Gamepad:** stick movement, R3 target lock (the owner's favourite), 4 skill buttons, d-pad for the belt.
- **Visible gear:** show the weapon type only. One body sprite set per class, maybe tinted for armour tier. Defer full paper-doll art.

### Top-down vs. isometric in Godot 4

| | 3/4 top-down (square grid) | Isometric (diamond grid) |
|---|---|---|
| Look | Readable, modern | Closest to D2's look |
| Tile art | Square tiles; easy to generate and fix | Diamond tiles; walls need tall tiles and careful edges |
| Sorting | Y-sort plus a per-tile Y Sort Origin handles most cases [40] | Large or multi-tile walls are a known pain point in forum reports and a GitHub issue title [41] |
| Collision/navigation | Rectangles on tiles; navigation per tile [40] | Diamond collision shapes; works but needs more care |
| Character sprites | 8 directions | 8 directions (no saving) |

Godot notes: `TileMap` has been deprecated since 4.3 in favour of **`TileMapLayer`** nodes [42]. Scene tiles cost more than atlas tiles [40].

**Recommendation: 3/4 top-down on a square grid, with dark, low-angle lighting and Y-sort.** Character sprites cost the same either way. Isometric adds cost in tiles, walls and sorting without adding gameplay. The D2 mood comes mostly from palette, lighting, gore and sound, which work in either view. *Inference, not a sourced claim.*

### Godot 4 add-ons and references (checked on GitHub, 2026-11-28)

| Add-on | What | Licence | Latest release | Godot version stated |
|---|---|---|---|---|
| **GLoot** (peter-kish/gloot) | Inventory with a **grid constraint** and grid UI control | MIT | v3.0.2, 2026-07-05 | README: "4.4 and newer". Release note: "Update to Godot 4.7" [43a] |
| **Pandora** (bitbrain/pandora) | Item/entity database editor | MIT | v1.0-alpha10, 2026-07-27 | Release note: "compatible with Godot 4.7+" [43b] |
| **Inventory System** (expressobits) | Inventory, crafting, grid inventory (grid based on GLoot); multiplayer example | MIT | addon-2.13.0, 2026-03-21 | Notes mention Godot 4.5.1. **4.7.x not stated** [43c] |
| **Gaea** (gaea-godot/gaea) | Graph-based procedural generation | MIT | v2.0.0-beta6, 2026-03-24 | README: "Godot 4.4*". Changelog: updated to 4.6. **4.7.x not stated** [43d] |

Godot **4.7.2-stable** was released 2026-08-18 [43e]. **No add-on above explicitly states 4.7.2.** GLoot and Pandora state 4.7 or 4.7+.

**What this means for us.** Build the item core in plain GDScript and data. It is small, and it is the heart of the game, so don't hide it inside an add-on. GLoot's grid inventory is the best candidate for the D2-style grid UI; test it on 4.7.2 first. Pick top-down. Keep the first playable to one class and one region, and spend saved time on sound, hit feedback and boss patterns.

---

## 8. Legal and originality (orientation, not legal advice)

This covers US law only; other countries differ.

- **Rules and systems are not protected by copyright.** US law excludes "any idea, procedure, process, system, method of operation…" [44]. The Copyright Office says the idea for a game and its methods of play are not protected. Rule *text* and *artwork* are [45].
- **Names and short phrases are not copyrightable, but may be trademarks** [44]. Avoid D2's proper names ("Diablo", "Horadric", its place names) and its rune names.
- **Look and feel can be protected.** In *Tetris Holding v. Xio* (D.N.J. 2012), the court held that rules were free but the expressive look and feel was protected. A near-identical clone infringed [46]. Earlier cases, such as *Data East v. Epyx*, allowed similar-idea games [S].
- **Patents exist for some mechanics.** For example, US 10,926,179 covers the "Nemesis" system [47]. ARPG basics are long established, but look before copying any recent, distinctive system.

| Safe to learn from (structure) | Must be ours (expression) |
|---|---|
| Quality tiers, affix rolling, item and quality levels, treasure-class trees | All names: items, runes, runewords, sets, uniques, classes, places, monsters |
| Runeword *rules* (base, sockets, order) | The exact rune list, rune stats and runeword recipes |
| Cube-style crafting, gambling, MF curve shape | Lore, story, dialogue, item flavour text |
| 3-tab skill trees, synergies, difficulty tiers | Skill names, icons, art, UI layout and sounds |
| Open world with waypoints, strongholds, events | Maps, characters and visual style |

The exact MF constants (250/500/600) are numbers in a formula and probably not protected. Still, choosing our own constants costs nothing.

**What this means for us.** Copy the *shape* of D2's systems freely. Write fresh names, numbers, lists and text for everything. Never paste D2 tables into our data files, even as placeholders. Placeholders tend to ship.

---

## Unverified or weak points

- D2 affix-level ("alvl") refinements, exact treasure-class maths and the 1.13 respec details came from search summaries; the wiki pages were blocked (403).
- D2 skill-tier levels (1/6/12/18/24/30) come from search summaries, not a page I read.
- D2's player sprites being drawn in separate parts.
- Torchlight endless modes; the full Torchlight 3 designer quote (only the headline loaded).
- D4 world-boss interval (sources conflict: about 3.5 h vs 6 h); Helltide details; D4 offline status after 2024.
- Terror-zone monster level rules (how far above the player), and whether terror zones now work in D2R single-player.
- Structure B (banded scaling) as a shipped design.
- Whether any add-on runs on 4.7.2.
- Whether "runeword" is a registered trademark (not checked; use our own term anyway).

---

## Sources

(R) = opened and read for this brief. (S) = search-result summary only.

1. Arreat Summit, Items index. http://classic.battle.net/diablo2exp/items/ (R)
2. Arreat Summit, Rune Words rules. http://classic.battle.net/diablo2exp/items/runewords.shtml (R)
3. Arreat Summit, Basic Item Information (ethereal, superior, low quality). http://classic.battle.net/diablo2exp/items/basics.shtml (R)
4. Arreat Summit, Socketed Items. http://classic.battle.net/diablo2exp/items/socketeditems.shtml (R)
5. Arreat Summit, Magic Items (affix odds, ilvl, rares). http://classic.battle.net/diablo2exp/items/magic.shtml (R)
6. Arreat Summit, Runes. http://classic.battle.net/diablo2exp/items/runes.shtml (R)
7. Arreat Summit, Gambling. http://classic.battle.net/diablo2exp/basics/gambling.shtml (R)
8. Arreat Summit, Horadric Cube. http://classic.battle.net/diablo2exp/items/cube.shtml (R)
9. Arreat Summit, Character Information (stats, death). http://classic.battle.net/diablo2exp/basics/characters.shtml (R)
9b. Arreat Summit, Experience. http://classic.battle.net/diablo2exp/basics/experience.shtml (R)
10. Arreat Summit, Difficulty Levels. http://classic.battle.net/diablo2exp/basics/difficulty.shtml (R)
11. Arreat Summit, Skills index (class pages). http://classic.battle.net/diablo2exp/skills/ (R)
12. Arreat Summit, Skill Basics (synergies, 20 cap, prerequisites). http://classic.battle.net/diablo2exp/skills/basics.shtml (R); tier levels via search (S)
13. Arreat Summit, Potions. http://classic.battle.net/diablo2exp/items/potions.shtml (R)
14. Blizzard, D2R Patch 2.4 notes (ladder, runewords, area levels). https://news.blizzard.com/en-us/article/23788293 (R)
14b. Arreat Summit, Hirelings. http://classic.battle.net/diablo2exp/basics/hirelings.shtml (R)
15. Arreat Summit, Resistances. http://classic.battle.net/diablo2exp/basics/resistances.shtml (R)
16. Maxroll, "Patch 2.5 is Live" (terror zones). https://maxroll.gg/d2/news/patch-2-5-is-live (R)
17. Blizzard, "Reign of the Warlock" (Feb 2026: Warlock, terror zones, loot filter, Colossal Ancients). https://news.blizzard.com/en-us/article/24243863/ (R)
18. Arreat Summit, Weapons and Armor (tiers). http://classic.battle.net/diablo2exp/items/weaponsandarmor.shtml (R)
19. Arreat Summit, Set Basics. http://classic.battle.net/diablo2exp/items/sets/basics.shtml (R)
20. Maxroll, D2R Base Items (generation order, qualities). https://maxroll.gg/d2/items/base-items (R)
21. Maxroll, Gold Find & Magic Find. https://maxroll.gg/d2/resources/gold-magic-find (R)
22. Arreat Summit, Vendors. http://classic.battle.net/diablo2exp/basics/vendors.shtml (R)
23. Erich Schaefer, "Postmortem: Blizzard's Diablo II" (Game Developer, 2000), mirror. https://www.cs.hmc.edu/~markk/SWE_copies/postmortem__diablo_ii.html (R)
24. Blizzard, Diablo IV Feature Overview (2019). https://news.blizzard.com/en-us/article/23189677/iv (R)
25. Maxroll, D4 Overworld/World Events and Strongholds. https://maxroll.gg/d4/getting-started/world-events ; https://maxroll.gg/d4/resources/strongholds (R)
26. Blizzard, D4 2.0 PTR article and 2.0 patch notes. https://news.blizzard.com/article/24130178/2-0-ptr ; https://news.blizzard.com/en-us/article/24140808/diablo-iv-patch-notes-2-0 (S)
27. GamePressure, D4 level scaling (patch 1.1.0). https://www.gamepressure.com/newsroom/diablo-4-level-scaling-changes-from-patch-110-criticized/z15c54 ; VideoGamer, Season 1 scaling. https://www.videogamer.com/news/diablo-4-season-1-level-scaling (S)
28. Maxroll, D4 Patch 1.4 notes (Loot Reborn). https://maxroll.gg/d4/news/diablo-4-patch-1-4-notes ; Blizzard. https://news.blizzard.com/diablo4/24077223/ (S)
29. Grinding Gear Games, About Item Filters. https://www.pathofexile.com/item-filter/about (R)
30. Maxroll, PAX West interview with Jonathan Rogers (PoE2). https://maxroll.gg/poe/news/pax-west-path-of-exile-2-interview-with-jonathan-rogers (R)
31. PoE Wiki, Mana Flask. https://pathofexile.fandom.com/wiki/Mana_Flask (S); 31b. PoE2 Wiki, Flask. https://poe2wiki.net/wiki/Flask (S)
32. Runic Games, "Pets of Torchlight II" (2012). https://www.runicgames.com/blog/2012/03/30/pets-of-torchlight-ii/ (R)
33. PC Gamer, "Torchlight 3's lead designer hates that pets can sell loot". https://www.pcgamer.com/torchlight-3s-lead-designer-hates-that-pets-can-sell-loot/ (headline only; body failed to load)
34. Criticism of D4's world and dungeons: SI Videogames. https://videogames.si.com/news/diablo-4-repetitive-dungeon-design ; Den of Geek. https://www.denofgeek.com/games/diablo-4s-biggest-lingering-problems-have-ruined-its-promising-launch/ (S)
35. PoE Wiki, Atlas of Worlds; Maxroll, Atlas explained. https://www.poewiki.net/wiki/Atlas ; https://maxroll.gg/poe/getting-started/atlas-explained (S)
36. Blizzard, D3 Patch 2.1.0 PTR notes. https://news.blizzard.com/en-us/article/14569138/patch-2-1-0-ptr-patch-notes-updated-august-13-2014 (S)
37. Grim Dawn, Shattered Realm guide. https://www.grimdawn.com/guide/game-settings/shattered-realm/ ; Worthplaying, Fangs of Asterkarn (2026). https://worthplaying.com/article/2026/5/28/news/149981-grim-dawn-to-get-final-fangs-of-asterkarn-expansion-adds-new-region-game-mode-factions-dungeons-and-more-coincides-with-free-update-trailer/ (S)
38. Maxroll, Last Epoch Monolith beginner guide. https://maxroll.gg/last-epoch/monolith/beginner-guide (S)
39. Project Diablo 2 Wiki, Maps and Zones. https://wiki.projectdiablo2.com/wiki/Maps ; https://projectdiablo2.miraheze.org/wiki/Zones (S)
40. Godot docs, Using TileMaps and Using TileSets (stable = 4.7). https://docs.godotengine.org/en/stable/tutorials/2d/using_tilemaps.html ; https://docs.godotengine.org/en/stable/tutorials/2d/using_tilesets.html (R)
41. Godot Forum, "Godot 4 Tilemap sorting larger objects". https://forum.godotengine.org/t/godot-4-tilemap-sorting-larger-objects/3915 ; GitHub issue #71257 (title only). https://github.com/godotengine/godot/issues/71257 (S)
42. Godot 4.3 TileMap class reference (deprecated). https://docs.godotengine.org/en/4.3/classes/class_tilemap.html (S)
43a–e. GitHub repos and releases via the API: https://github.com/peter-kish/gloot ; https://github.com/bitbrain/pandora ; https://github.com/expressobits/inventory-system ; https://github.com/gaea-godot/gaea ; https://github.com/godotengine/godot/releases (R)
44. US Copyright Office, Circular 33, "Works Not Protected by Copyright". https://www.copyright.gov/circs/circ33.pdf (R)
45. US Copyright Office, Games. https://www.copyright.gov/register/tx-games.html (R)
46. *Tetris Holding v. Xio Interactive*, opinion (D.N.J. 2012). https://cases.justia.com/federal/district-courts/new-jersey/njdce/3:2009cv06115/235418/61/0.pdf ; Loeb & Loeb summary. https://www.loeb.com/en/insights/publications/2012/06/tetris-holding-llc-v-xio-interactive-inc (S)
47. Patent Arcade, Nemesis patent US 10,926,179 (2021). https://www.patentarcade.com/2021/02/warner-brothers-granted-patent-for-nemesis-system-from-middle-earth-video-games.html (S)

Also used for context (S): D2 Patch 1.13 notes, https://diablo2.diablowiki.net/Patch_1.13 ; Pandemonium Event, https://maxroll.gg/d2/meta/ubers-explained ; D4 offline, https://primagames.com/tips/can-you-play-diablo-4-offline-answered ; Helltides, https://mobalytics.gg/diablo-4/guides/helltides-guide ; world bosses, https://www.pcgamer.com/diablo-4-world-boss-times ; D4 renown, https://mobalytics.gg/blog/diablo-4/renown-system-how-it-works/ .
