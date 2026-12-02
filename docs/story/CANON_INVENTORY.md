# Rimeblood: canon inventory

> **Update, 2026-12-02 (later):** Tim replaced the story. He kept the world, the systems, the art sheets and Act 1, and
> signed off a new spine (`STORY_SPINE.md`, PR 19). **Retired:** Mother Rime (now **the Widow of Varrow**, a different
> character), the stolen sun as told here, "the Hollowed" (now **the Leeched**), "nobody speaks" (people now speak, text
> plus recorded voice), the Herald and PR 15's §3 story shape. Everything else below still stands as an inventory of
> names, places and shipped text. `STORY_BIBLE.md` is now built on the spine.

**DRAFT for the owner.** Narrative Lead, with the Game Director's consistency check, 2026-12-02. Step 1 of the story
bible (`STORY_BIBLE.md`). This file lists every piece of story, lore and naming that exists today, where it lives, and how
settled it is. It invents nothing.

**Labels.**
- **CANON**: the owner said it (`OWNER_BRIEF.md`, `AGENTS.md`, `ART_DIRECTION.md` locks) or chose the pitch that holds it.
- **SHIPPED**: on screen in the game today (`strings/*.json`, `data/`), written by agents. The name exists; its lore
  does not. The owner can still rename or rewrite.
- **PLAN**: in `docs/GAME_PLAN.md` or a merged roadmap, agent-written and owner-approved only as a working plan.
- **PROPOSAL**: in an open PR (PR 13 quests, PR 15 content roadmap). Not canon until the owner says so.
- **TENSION**: two sources disagree, or one leaves a gap the bible must close.

Sources: **OB** `docs/planning/OWNER_BRIEF.md`; **Plan** `docs/GAME_PLAN.md`; **AD**
`docs/planning/ART_DIRECTION.md`; **Pitch** `docs/planning/pitches/PITCHES.md` (Pitch 2, Rimeblood); **M4e**
`docs/planning/roadmap/M4E_REGION1_PLAN.md`; **QP** QUESTS_PLAN.md (PR 13, branch
`claude/project-thread-ewa8wp`); **CR** CONTENT_ROADMAP.md (PR 15, branch `claude/project-thread-yhubje`).

---

## 1. The premise

| Fact | Status | Source |
|---|---|---|
| A new world, all original; dark blood-and-evil theme; "a great evil to fight" | CANON | OB 2026-11-28 |
| Rimeblood's world was chosen, with the Leechwright from the Red Tithe pitch | CANON | OB "Decisions on 2026-11-28 (after the pitches)" |
| **The Skarn**: a northern land of pine, peat bog, grey sea and longhouses | CANON (chosen pitch) | Pitch 2; Plan §2 |
| **Mother Rime**, a hearth-witch, froze her own heart to outlive her death, then froze the sun inside the glacier at **Varrow** to keep its heat | CANON (chosen pitch) | Pitch 2; Plan §2 |
| The sun has not risen in **nine years** ("nine winters ago") | CANON (chosen pitch) | Pitch 2; Plan §2 |
| The Hollowed hunt the living for heat, **and heat is blood** | CANON (chosen pitch) | Pitch 2; Plan §0, §2 |
| Every town keeps one fire, and every fire is a target | CANON (chosen pitch) | Pitch 2; Plan §2 |
| The goal: break the glacier and free the sun | CANON (chosen pitch) | Pitch 2 |
| Tone: hard, hungry and quiet. Red blood steams on white snow under a black sky | CANON (chosen pitch) | Pitch 2; Plan §2 |
| Pillar 5, **Blood is heat**: every system uses the world's language | PLAN (owner-approved) | Plan §1 |
| No planned cutscenes | PLAN | Plan §2 |
| Nobody in this game speaks (no voice, no face rigs) | PLAN (art reasoning) | AD, Hearthkeeper notes |
| NPCs say 1 to 4 skippable lines of text before their service | CANON (owner approved Q9) | QP §10, PR 13 |
| Single-player | CANON | Plan §1 (owner, 2026-11-30) |

## 2. Proper names

### Places

| Name | What it is | Status | Source |
|---|---|---|---|
| The Skarn | The land | CANON | Pitch 2 |
| Varrow, Varrow Glacier | Where the sun is held | CANON | Pitch 2; Plan §2 |
| Mother Rime's heart-chamber | The pinnacle arena inside the glacier (AD sheet 08) | CANON (sheet locked) | AD; Plan §8 |
| Saltwick Hold | Fishing town built round one great fire; Act 1's town | SHIPPED | Pitch 2; `world_en.json` |
| Drift Road | Coast road of drifts and wrecked sledges | SHIPPED | Plan §2 |
| Blackpine Wood | Black pines, frozen streams, woodcutter huts | SHIPPED | Plan §2 |
| Frostgate Mill | A frozen watermill; a stronghold that becomes a town when relit | SHIPPED | Plan §2 |
| Thaw Barrows | Burial mounds; a generated dungeon | SHIPPED | Plan §2 |
| The Gnawing Hall | Skarrow's lair, four fire bowls | SHIPPED | Plan §2 |
| Salt Cellar, Sledgers' Cellar, Root Cellar, Woodcutters' Cellar | Cellars | SHIPPED | `world_en.json` |
| Whale Strand, Wreck Fork, Cairn Head, Drovers' Camp, the Hollow Pine, Blackwater Ravine, the Watch Ledge, the whale-rib gate, the sluice spur | Landmarks and spots in Act 1 | PLAN (M4e, owner-approved D4) | M4e §3 |
| Weeping Falls, the Ice Mine | Act 1, later | PLAN | Plan §2 |
| Saltwick Coast, the Mirewold, the Ashfell | Regions 1 to 3 | PLAN | Plan §2 |
| The Bore | A drill rig at Saltwick that opens ice caves (endgame) | PLAN | Plan §8 |
| Tarnstead, the Reed Hall, the Peat Sinks, Kilnward, the Granary Hold, the Coal Warrens | Act 2 and 3 towns and places | PROPOSAL | CR §5 |
| The Greyfast, the Cold Holds, the Hulls, the Undercroft, the Last Camp, the Varrow Gate, the Melt-Ways | Chapter II and III places | PROPOSAL | CR §5 |

### People

| Name | What they are | Status | Source |
|---|---|---|---|
| Mother Rime | The great evil | CANON | Pitch 2 |
| **Brannoc the smith** | Saltwick; sells, teaches the Hearth-Pot (Q3) | SHIPPED name; role CANON (Q3) | `items_en.json`; QP §10 |
| **Tova the healer** | Saltwick; heals, respecs ("unpicks your choices") | SHIPPED | `world_en.json` |
| **Old Hessa the ice-cutter** | Saltwick; gambling ("cuts out" an item) | SHIPPED | `world_en.json` |
| **Edda the miller** | Frostgate Mill, after the relight | SHIPPED | `world_en.json` |
| **Varn** | Owner of "Varn's Letting Kit", a Leechwright set: a past Leechwright? | PLAN (item name only) | Plan §6 |
| The Herald (the Rime-Herald) | Mother Rime's voice; Act 6 boss | PROPOSAL | CR §3, §5 |

### Bosses and named monsters

| Name | What | Status | Source |
|---|---|---|---|
| **The Sledge-Hound** | Huge frozen hound harnessed to an iron sledge of corpses | CANON (sheet 02 locked; chosen pitch) | Pitch 2; AD |
| **Skarrow Hollowbelly** | A starved giant who eats corpses to heal | CANON (sheet 02 locked; chosen pitch) | Pitch 2; AD |
| Oskel Coldmouth | Unique monster (the M1 arena) | SHIPPED | `en.json` |
| Gnawer Saltbrow | Drift Road unique | SHIPPED | `world_en.json` |
| Hask the Hollow Woodsman, Mother Ninefrost | Blackpine uniques | SHIPPED | `world_en.json` |
| Mother Gravelid, Old Cairnjaw, the Hollow Reeve | Barrows uniques, floors 1 to 3 | SHIPPED | `world_en.json` |
| The Pit-Warden | Ice Mine boss | PROPOSAL | CR §5 |
| The Fen-Lamp Crone, Gullet, the Drowned Jarl | Act 2 bosses | PROPOSAL | CR §5 |
| The Lantern-Yoke, Scaldmouth, the Hearth-Eater | Act 3 bosses | PROPOSAL | CR §5 |
| The Ice-Pilot, the remade Sledge-Hound, the Whale-Caller | Act 4 bosses | PROPOSAL | CR §5 |
| The Black Thane, the remade Skarrow, the Bell-Dead | Act 5 bosses | PROPOSAL | CR §5 |
| The Glacier Warden, the Sunmoth Queen, the Rime-Herald | Act 6 bosses | PROPOSAL | CR §5 |

### Peoples, creatures and classes

| Name | What | Status | Source |
|---|---|---|---|
| **The Hollowed** | People frozen hollow who drink the heat of the living. Never "Hollowborn" | CANON (owner rename) | OB; AGENTS.md |
| Frostjaw Hounds, Rime-Callers, Barrow-Kin, Rimelice (Rimelouse) | Families | SHIPPED | Plan §7; strings |
| Thrall, Wailer (and Gravehound, Choirmaster, planned) | The Leechwright's raised dead | SHIPPED / PLAN | `en.json`; Plan §5 |
| "Skeleton", "Zombie" | M0/M1 placeholder enemies | SHIPPED (placeholders; generic words) | `en.json` |
| **The Leechwright** | Blood mage, first class; an outcast who draws warmth from the living and the dead. **Masked**: sheet 13's long beaked, round-eyed mechanical mask | CANON | OB; AGENTS.md; Plan §2 |
| **The Hearthkeeper** | Fire caster who carries the last flame; caged brazier staff; second class | CANON (name, sheet 10 locked) | OB; AD |
| The Rimebreaker | Two-handed berserker who builds heat; third class | CANON (name) | OB |
| Shaft-Hollowed, Peat-Drowned, Marsh-Wisps, Bog-Ticks, Cinder-Starved, Ash-Crows, Plough-Brutes, Drowned crews, Storm-Skuas, Ice-Crabs, Kin-Guard, Cold-Hands, Frost-Hags, Rime-Wardens, Sunmoths, Varrow Hollowed | Later families | PROPOSAL | CR §5 |

### Things

| Name | What | Status | Source |
|---|---|---|---|
| **The Hearth-Pot** | Iron pot of banked coals carried on the back; the combiner | CANON (owner rename) | OB; Plan §6 |
| **Cinders** | Coals that never go out; the runes. Top one: **Dawn** | CANON (name kept by the owner) | OB; Plan §6 |
| **Forgings** | A Cinder order in a plain socketed base | CANON (name kept) | OB |
| Frozen drops | Items "lost before the long night", thawed with Tinder in the pot | CANON (rule); PLAN (numbers) | Pitch 2; AGENTS.md |
| **Warmth** | Mana | CANON | OB |
| Blood Draught, Warmth Draught, Fireside Draught | Potions | SHIPPED | strings |
| Tinder | Thawing fuel | SHIPPED | strings |
| The ten Cinders: Soot, Peat, Tallow, Flint, Wick, Char, Ashbrand, Glede, Smoor, Balefire | Runes 1 to 10 | SHIPPED | `items_en.json` |
| Tooltip lore: Glede is "an old Saltwick name for a glowing coal"; Smoor is "a coal banked under ash to keep its heat through the night" | The only lore lines in the game | SHIPPED (agent-written; not owner words) | `items_en.json` |
| Uniques: The Last Wick (shipped), Grandmother's Mitten, Skarrow's Tooth, Saltwife's Bargain, Weeping Hood, The Millstone, Sunless Path, Throat-Torc | Item names with lore hooks | SHIPPED / PLAN | Plan §6 |
| Sets: the Saltwick Watch, Varn's Letting Kit | Item names with lore hooks | PLAN | Plan §6 |
| Forgings: Banked Fire (shipped), Snowblind, Longhouse, Barrow-Song | | SHIPPED / PLAN | Plan §6 |
| Item tiers: Homespun, Raider, Rimeforged | Base tiers | SHIPPED | `data/items/tints.json` |
| Ice Cores, Sun-shards | Endgame keys | PLAN | Plan §8 |
| The Rimeblood | The game's title: the red heart in the glacier (sheet 08), the red wound on the skyline (sheet 09) | CANON (sheets locked); its meaning OPEN | AD |

### Times and events

| Name | What | Status | Source |
|---|---|---|---|
| Dusk, the Long Night, Black Rime | Were world tiers; now the three **chapters** | CANON (D1, owner 2026-12-02) | CR §1; OB on PR 15 |
| The Whiteout | A blizzard that settles on one zone on a timer | SHIPPED (mechanic); its in-world cause OPEN | Plan §8 |
| Keep the Cairn Lit, Free the Frozen | Act 1 events. In Free the Frozen, **villagers in ice are thawed back to life** while Rime-Callers refreeze them | SHIPPED | `world_en.json` |
| Relighting a stronghold's fire makes it a town | | SHIPPED | Plan §2 |
| Resting at the fire "fills the road again" (area reset) | | SHIPPED (line agent-written) | `en.json` |

## 3. The art canon (locked sheets that carry story)

Sheets are reference only, kept outside the repo (AD line 1).

- **01, 12, 13: the Leechwright.** 13 is the target: hood, dark fur mantle, layered weathered armour, blood-magic lancet,
  the long beaked round-eyed mechanical mask.
- **02: the monsters.** The Hollowed, the Sledge-Hound, Skarrow (chains, hooks, crows, crossbar, tattered coat).
- **03: a frozen valley village at night.** **04: the ice cave under the village.** **05: the trash Hollowed**,
  a rag-wrapped frost corpse-thing.
- **08: the Rimeblood's heart.** A red heart hung in blue ice, a vein network through the glacier, one tiny figure with a
  staff for scale. "Clearly the thing the whole world is waiting under."
- **09: the horizon.** The glacier with a red wound on the skyline; **ruined longhouses in the fog: "the villages that
  died"**.
- **10: the Hearthkeeper.** Wide, round, furred, carrying her own caged brazier: "carries light into a nine-year night".
- **Colour script:** the red moves. A distant glow, then a spill on the fog, then a heart in the ice at the end. Plan §2
  also says Varrow's canyons are "lit gold from below by the trapped sun".

## 4. Proposals waiting on the owner (from open PRs)

**PR 15, CR §3 (D16, open):**
- *The remade-dead rule:* "the dead that are not burned can be remade". Explains returning bosses, Skarrow's
  corpse-eating, the Leechwright's corpse skills and why towns burn their dead.
- *Chapter turns:* Chapter I ends when **every relit fire in the Skarn goes out at once** (the Hearth-Eater's fall);
  Chapter II, the remade dead march on the towns, the hero follows them to the frozen edges; Chapter III, into the ice, to
  the sun and the Rimeblood.
- *The Herald:* Mother Rime's voice, first heard when the fires go out, taunting through Chapter II, fought at the end of
  Chapter III.
- *Shape:* 3 chapters, 6 acts (Medium, recommended; D2 open), 19 hand-made bosses including two remade ones.
- CR §3 lists nine things the bible must answer before C2.

**PR 13, QP §10:** 11 story questions (all listed again in `STORY_BIBLE.md` §16 with where each is taken up). Every
quest beat in QP §4 is "Owner writes".

**M4e D11 (approved, "first to cut"):** about six one-line lore props: the beacon on the Watch Ledge, the drovers' tally
board, the whalers' marker, the miller's ledger, the Hollow Pine's post. Words not written.

## 5. Tensions and gaps the bible must close

1. **What is the Rimeblood?** Sheet 08 is "the frozen sun's heart"; Plan §2 says the sun lights Varrow **gold** from
   below; Pitch 2 says Mother Rime **froze her own heart**; the pinnacle is "Mother Rime's heart-chamber". Is the red heart
   the sun, her heart, or both? The title rests on it.
2. **Are the Hollowed dead?** Canon says "people frozen hollow". Free the Frozen thaws villagers back to life. The
   Leechwright raises Thralls from corpses on the Hollowed rig. Where is the line between frozen, dead and Hollowed?
3. **The hero and the villain use the same craft.** Mother Rime keeps herself alive with stolen heat; the Leechwright
   drinks warmth and raises the dead. The bible should say whether this mirror is deliberate (strong) or an accident.
4. **The Leechwright's gender.** AD calls the Leechwright "she" (the mask notes: "her skill icons"); the plan and
   AGENTS.md say only "an outcast" and use no pronoun. The Hearthkeeper is "she"; the Rimebreaker "he".
5. **Is the night only over the Skarn?** Nothing says. It sets the stakes and whether anyone can leave.
6. **"Mother" is used four times:** Mother Rime, Mother Ninefrost, Mother Gravelid, and Grandmother's Mitten. Either a
   rule (a title her servants take) or a clash to fix.
7. **"Reeve" and the tithe words.** The Hollow Reeve (shipped) echoes the unchosen Red Tithe pitch ("the Bleeding
   Reeve"); CR D17 recommends dropping tithe words.
8. **Why one fire per town?** Shipped: the great fire must be the town's only open flame (M4a fix), and the Watch Ledge
   beacon stays unlit for it. The fiction has no reason yet (a law, a fear, a fuel limit?).
9. **The Whiteout and the area reset** are shipped mechanics with no in-world cause.
10. **Nine years** is fixed, but nothing has happened in them yet: no timeline exists.
11. **The Hearth-Pot's origin** and whether every class carries one (QP question 2).
12. **No voice, few words**: Plan §2 "no planned cutscenes" and AD "nobody speaks" against the owner's "we need the story
    to back up a huge game". How the story is told is a decision, not a default.

## 6. Name checks so far

Quick web searches on 2026-12-02 (standard search, first page only; not a trademark search):

| Name | Found | Risk |
|---|---|---|
| Rimeblood | No game or product of that name on the first page | Low |
| Mother Rime | No character of that name. *RiME* (Tequila Works, 2017) is a game title | Low; keep "Mother" in front |
| Leechwright | No game use found (only "leechcraft", "leech collector") | Low |
| The Hollowed | "Hollow" is a well-known undead concept in Dark Souls, and an enemy name in Enshrouded and Remnant; *Hell is Us* has "Hollow Walkers" | **Medium, and owner-chosen.** The word is close to a famous concept (people losing themselves); our version (frozen hollow, drinking heat) is different. Flagged, not changed |
| Ashfell | Already flagged in CR D17 (one letter from For Honor's Ashfeld) | Check before ship |

Every other name is unchecked. The bible's §14 registry tracks each one.
