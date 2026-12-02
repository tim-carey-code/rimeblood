> **Story superseded (2026-12-02):** the Rimeblood pitch's world and evil below (Mother Rime, the stolen sun) are replaced
> by the owner's signed-off spine, `docs/story/STORY_SPINE.md`. Kept as the record of the pitch.

# New ARPG: three one-page pitches

**DRAFT for owner choice.** Writer, 2026-11-28. Inputs: `OWNER_BRIEF.md` and `research/ARPG_SYSTEMS_BRIEF.md` (cited below as "brief §n"). All names are made-up working names. None has been checked against existing games or trademarks yet.

---

## The shared spine (already decided, so the pitches don't compete on it)

- **Items like Diablo II:** white, socketed, magic, rare, set and unique items. Runes in plain socketed bases, in order, make recipe items. A carried combiner. Item level from monster level. Magic find with diminishing returns.
- **Characters like Diablo II:** three skill tabs per class, stat and skill points you place yourself, synergies, a respec from day one. Health and mana potions on a four-slot belt (d-pad). Full equipment slots.
- **Pace like Path of Exile and Torchlight:** dense packs, a movement skill plus a dodge, potions that refill on kills, loud kill feedback, a loot filter.
- **Bosses that fight,** with several attack patterns. Mini-bosses hit harder than trash.
- **Blood and evil,** a great evil to fight, endless replay through loot.
- **World (brief §6, A growing into A + C):** connected regions with fixed levels, strongholds that become waypoints and towns, cellars, dungeons, local events, world tiers, a rotating "terror" region, later a device that opens generated dungeons.
- **Build:** one developer with AI agents, Godot 4.7.2, 2D, gamepad first (R3 target lock), keyboard and mouse too. Sprites from AI concept sheets via the existing sprite tool. Camera: 3/4 top-down, dark lighting (brief §7), **open owner question**.
- **First playable (brief §7):** 1 class, 12–15 skills; 1 region (town, 3 zones, 2 dungeons, 1 stronghold, mini-boss, act boss); 6–8 monster families; about 30 bases, 60 affixes, 8 uniques, 1–2 sets, 10 runes, 4 rune recipes, 5 combiner recipes; 2 world tiers; 1 rotating region.

---

## Pitch 1: The Red Tithe

**Hook:** A valley paid its saint in blood for three hundred years. It stopped paying, and now she comes to collect.

**The world and the evil.** The Vael is a river valley of mills, chapels and gallows. For three centuries every village paid a tithe of blood to the Abbess beneath Calder Hill, and she kept the harvests safe. Nine years ago a young lord refused the tithe and burned the bleeding-house. Now the Abbess takes the tithe herself. The rivers run red at dusk. The dead walk to the hill to be drained, and her priests, the Tithe-Takers, collect from the living. Once a woman, now a god of hunger, she believes she is merciful. She will not stop until the valley is empty. Tone: grim folk-gothic. Mud, candles and blood.

**The classes.**
- **Tithe-Knight.** Tabs: *Oath*, *Steel*, *Penance*. Heavy melee in plate. One Oath is active at a time and buffs you. Penance skills spend your own life for big hits, and kills pay it back.
- **Leechwright.** Tabs: *Vein*, *Clot*, *Thrall Choir*. A blood mage who drains packs to fuel spells, hardens blood into shields and raises the drained as thralls.
- **Bell-Warden.** Tabs: *Quarrel*, *Bells*, *Wards*. A crossbow at range. Planted bells stun and slow packs. Wards are traps that ring when crossed.

**Built first: Tithe-Knight.** Melee is the hardest test of hit-stop, target lock and boss patterns. Penance shows the blood theme from the first hour.

**The item twist.** Runes are **Seals**, discs of blood-wax pressed into plain socketed items. A correct order of Seals is a **Rite**. The combiner is **the Reliquary**, a saint's bone box you carry. *One new rule: Thirsting items.* Some rare and unique drops arrive Thirsting, with one affix hidden under a seal. It wakes after the item helps kill 300 monsters of its level or higher. You keep wearing an unfinished item to see what it becomes.

**The world loop.** Town: **Hollin Cross**, a walled mill-town. Zones: the Gallow Fields, Wetherfen marsh and the Bramble Chantry. Stronghold: **Mercy Keep**, held by Tithe-Takers; once cleared, it becomes a waypoint with a smith. Dungeons: the Ossuary Stair and the Drowned Mill, plus root cellars under farms. Mini-boss: the Bleeding Reeve. Act boss: **Father Corve**, a priest with a blood censer who floods the arena with pools, sinks into one and rises from another.
**Rotation: the Tithing.** On a timer, the Abbess "claims" one region. Its monsters jump to top level, the sky turns red and Seal drops improve.

**The endgame hook.** **Confession Stones** drop during the Tithing. Set one in the altar under Hollin Cross and it opens a generated catacomb with a tier and "sins" (modifiers). Relics from each act boss, joined in the Reliquary, open the Abbess's own chapel for a pinnacle fight.

**First playable.** Tithe-Knight with 12–15 skills. Hollin Cross, the three zones, Mercy Keep, both dungeons, the Reeve and Father Corve. 10 Seals, 4 Rites and Thirsting rares. The Tithing on one region.

**Biggest risk.** This is the closest of the three to Diablo II's mood: a holy order gone bad, a gothic church. It could read as a copy, which hurts its identity and its legal footing (brief §8). Fix: lean on the folk-river setting and its own art direction.

---

## Pitch 2: Rimeblood

**Hook:** The sun has not risen in nine years, and the thing that took it lives on the warmth of your blood.

**The world and the evil.** The Skarn is a northern land of pine, peat bog and longhouses. Nine winters ago **Mother Rime**, a hearth-witch, froze her own heart to outlive her death. Then she froze the sun inside the glacier at Varrow to keep its heat. It has been night ever since. Her Hollowborn, people frozen hollow, hunt the living for heat, and heat is blood. Every town keeps one fire, and every fire is a target. You fight to break the glacier and free the sun. Tone: hard, hungry and quiet. Red blood steams on white snow under a black sky.

**The classes.**
- **Emberkeeper.** Tabs: *Hearth*, *Cinder*, *Kindling*. A fire caster who carries the last flame. Hearth skills make warm, lit ground to fight from. Cinder skills burn packs. Kindling calls fire spirits.
- **Rimebreaker.** Tabs: *Axe*, *Thaw*, *War-Cry*. A two-handed berserker. Thaw builds heat with every hit until he burns like a forge. War-cries buff him and scatter packs.
- **Wolfsworn.** Tabs: *Pack*, *Hide*, *Howl*. A hunter bound to the wolves: calls a pack, takes wolf form for fast melee, howls to mark and frighten.

**Built first: Emberkeeper.** Fire and light against snow and dark is this pitch's look, and she proves the lighting early. Ranged fire also clears dense packs fast.

**The item twist.** Runes are **Cinders**, coals that never go out, set into plain socketed items. A correct order of Cinders is a **Forging**. The combiner is **the Ember Pot**, an iron pot of banked coals carried on your back. *One new rule: Frozen drops.* Some drops come out Frozen, lost before the long night. You can't use or identify them until you thaw them in the Ember Pot with one Cinder. A Frozen item rolls at item level +3. Common Cinders get a use, and every block of ice is a small gamble.

**The world loop.** Town: **Saltwick Hold**, a fishing town built around one great fire. Zones: the Drift Road, Blackpine Wood and the frozen Weeping Falls. Stronghold: **Frostgate Mill**; relight its fire and it becomes a waypoint and a second town. Dungeons: the Thaw Barrows (burial mounds) and the Ice Mine, plus snowed-in houses as cellars. Mini-boss: the Sledge-Hound. Act boss: **Skarrow Hollowbelly**, a starved giant who slams, throws ice and eats corpses to heal unless you burn them first.
**Rotation: the Whiteout.** On a timer, a blizzard settles on one region. Its monsters jump to top level, sight shrinks and Frozen drops rise.

**The endgame hook.** **Ice Cores** are drilled from the glacier. Set one in **the Bore** at Saltwick and it opens a generated ice cave with a depth (tier) and modifiers. Deeper caves drop deeper Cores. Sun-shards from each act boss, joined in the Ember Pot, open Mother Rime's heart-chamber for a pinnacle fight.

**First playable.** Emberkeeper with 12–15 skills. Saltwick, the three zones, Frostgate Mill, both dungeons, the Sledge-Hound and Skarrow. 10 Cinders, 4 Forgings and Frozen drops. The Whiteout on one region.

**Biggest risk.** Snow everywhere looks the same. Each region needs its own look (pine, coast, bog, glacier caves), or the world turns dull, a known D4 complaint (brief §4). Night plus blizzard hurts readability. Wolf form roughly doubles one class's sprites.

---

## Pitch 3: Saltglass

**Hook:** The empire kept its demons in mirrors. The mirrors are cracking, and anyone who meets their own reflection can be worn.

**The world and the evil.** The Sere is a salt-desert empire of white cities and silver mirrors. Its sorcerer-kings bound demons into mirror-glass to pump water and light the streets. The greatest of them, **the Thousand-Faced**, lives in every mirror at once. Now the glass is cracking. After dark it steps out of any reflection (a mirror, a blade, a still pool, an eye) and wears whoever was looking. The possessed bleed silver, then red. The game plays at night, when the glass wakes. There is nowhere left without a reflection. Tone: dread and distrust. Red on white salt, moonlight on silver.

**The classes.**
- **Salt Lancer.** Tabs: *Spear*, *Javelin*, *Sun*. A desert soldier. Spear combos up close, javelins at range, and Sun skills that burn and blind.
- **Binder.** Tabs: *Shards*, *Chains*, *Inner Court*. Pulls demons out of the glass and binds them as minions. Shards blow bound demons up. Chains root and drain. Like a necromancer, but the army is captured demons, not the dead.
- **Unseer.** Tabs: *Stillness*, *Open Hand*, *Dark Sight*. A blindfolded fighter who cannot be possessed. Fast unarmed combos, a counter stance, and skills that reveal hidden enemies.

**Built first: Salt Lancer.** One weapon family covers melee and ranged, so both kinds of combat and throwing-weapon items get tested early.

**The item twist.** Runes are **Facets**, cut pieces of demon glass set into plain socketed items. A correct order of Facets is a **Setting**. The combiner is **the Lens**, a brass jeweller's case. *One new rule: Reflections.* Every unique has a mirror twin with the same name and art, but its signature power is flipped: a cold power becomes fire, a defence becomes a counter-attack. Reflections drop only in the rotation: twice the unique chase, no new art.

**The world loop.** Town: **Brine Gate**, a walled caravan town with every mirror covered. Zones: the Salt Pans, the Dead Orchards and the Fallen Aqueduct. Stronghold: **Lamplighters' Fort**; once cleared, it becomes a waypoint with a market. Dungeons: the Silvering Works (an old mirror factory) and the Cisterns, plus cellar shrines under houses. Mini-boss: a possessed guard captain. Act boss: **Ishet, the Bride of Glass**, who splits into reflections. Only one bleeds, so you must lock onto the right one.
**Rotation: the Cracking.** On a timer, one region's mirrors break. Its monsters jump to top level, reflected copies join the packs and Reflections drop.

**The endgame hook.** **Mirror Shards** open generated "reflected" levels inside **the Great Glass** under Brine Gate, with tiers and modifiers. These can reuse overworld tiles, flipped and recoloured. Facets from each act boss's mirror, joined in the Lens, open the Thousand-Faced's chamber for a pinnacle fight.

**First playable.** Salt Lancer with 12–15 skills. Brine Gate, the three zones, the Fort, both dungeons, the captain and Ishet. 10 Facets, 4 Settings, and 8 uniques plus 4 Reflections. The Cracking on one region.

**Biggest risk.** This is the furthest from Diablo II's blood-and-hell mood. A moonlit desert may feel less "evil" than the owner wants. It is also the heaviest on tech: possession, reflected copies and a clone boss need shaders and extra AI.

---

## Comparison

| | The Red Tithe | Rimeblood | Saltglass |
|---|---|---|---|
| **Tone** | Folk-gothic; a blood-hungry saint | Frozen night; a witch who steals warmth | Desert dread; a demon in every reflection |
| **First class** | Tithe-Knight (melee, life-spending) | Emberkeeper (fire caster, carries light) | Salt Lancer (spear and javelin) |
| **Item twist** | Thirsting items wake a hidden affix after 300 kills | Frozen drops roll at item level +3 and cost a Cinder to thaw | Every unique has a flipped "Reflection" twin |
| **Endgame hook** | Confession Stones open catacombs; Abbess pinnacle | Ice Cores open deeper caves; Mother Rime pinnacle | Mirror Shards open reflected levels; Thousand-Faced pinnacle |
| **Art load** | Medium: village, marsh and church tiles; lots of blood effects | Low–medium tiles; needs light and weather effects; wolf form doubles one class | Medium–high: glass and possession effects, clone boss, demon minions |
| **Biggest risk** | Too close to Diablo II's look and feel | Snow looks the same; night and blizzard hurt readability | Least "evil" mood; most shader and AI work |

The art-load ratings are my judgment. They come from brief §7's cost list, not from tests with the sprite tool.

## Recommendation

**Rimeblood.** Three reasons:
1. Its look is the easiest to make strong in 2D with dark lighting: black sky, white ground, red blood, orange fire. That strong contrast should also help the AI sprite pipeline (my guess, untested).
2. Frozen drops is a single rule that sits inside D2's structure. It gives common runes a use and is cheap to build.
3. The evil is simple and personal. She took the sun, and she wants your warmth.

**A mix worth considering:** Red Tithe's **Leechwright** as Rimeblood's third class instead of the Wolfsworn. Blood as heat fits that world, and it skips the extra shapeshift sprites. If the owner wants the mood closest to Diablo II, pick **The Red Tithe** and plan the art direction carefully.

## Open owner questions

1. **Camera:** 3/4 top-down with dark lighting (the brief's pick), or isometric for a look closer to D2, at extra tile and sorting cost?
2. **Favourite D2 classes:** which class fantasies must be in? For example, if a necromancer-style summoner is a must, the Leechwright or the Binder should be built first.
3. **Which pitch, or which mix?**
4. **Rotation trigger:** a real-time timer, or an item you use to choose the region? The brief allows both (brief §5).
5. **Hireling:** D2 has one, but it isn't in the spine. Do you want a companion? It adds AI and gear work.
6. **Placeholder numbers:** 300 kills (Thirsting), +3 item level (Frozen) and the first-playable counts are starting values for testing, not tuned.
7. **Names:** titles and names have not been checked against existing games or trademarks. That check is needed before anything goes public.
