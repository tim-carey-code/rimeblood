# M4e playtest: open calls for the owner (2026-12-01)

The playtest items below change gameplay numbers or rules, so nothing here is built yet. Each has what the code does
now, two or three options, and a recommendation. The owner's notes are in `m4e_playtest_2026-12-01.md`; the bugs and
UX fixes that did not need a call are in the same PR as this file.

## 1. Cellar chests and caches feel unrewarding
**Now** (`data/items/items.json` "treasure"): a cellar chest makes 2 picks and a cache 1, each 55% equipment, 30%
gold, 10% potion, 5% Cinder or gem. Their equipment rolls quality as a normal monster's does (the "normal" source
bonus): about 6% Rare, 28% Magic, and the rest Plain, Fine or Worn, and the Default filter hides Worn. So a cache
is often one white item or a pile of gold, which matches what the owner saw.

- **A. Better quality, same amount.** Cellar chests and caches roll quality as a champion does (Rare x1.5, the
  "champion" source bonus). It is a small change, and they still give one or two things.
- **B. One sure good item.** A cellar chest's first equipment pick is at least Magic. Caches stay as they are.
- **C. More things.** A cellar chest makes 3 picks and a cache 2, with the same weights.

**Recommended: B for cellar chests and A for caches.** A cellar is a detour with a fight, so it should always give
something worth reading. A cache is a quick dead-end find, so a better chance of something good is enough. This
keeps away "amazing loot every time", which the owner does not want.

## 2. Too many knives (Gutting Lancets and Skinning Knives)
**Now**: every base in the level window has weight 1 (rings and amulets 0.5). With 13 bases, each one is about 8%
of equipment drops, so the Lancet and the Knife together are about 17%. Main-hand weapons as a whole (Lancet,
Knife, Hatchet, Staff) are 33%, against 8% for a helm. The hero also starts with a Lancet, and Brannoc always
stocks a 2-socket one. The weights treat every base the same; the real tilt is that the main hand has four
bases.

- **A. Leave the weights** and stop showing Lancets in shops after the start. Nothing in the drop table changes.
- **B. Weight by slot.** The four weapon bases share one slot's weight (0.25 each), so the main hand is about 8%
  of drops, like a helm.
- **C. Halve the two knives only.** The Lancet and the Knife go to 0.5, so weapons drop about 25% of the time and
  knives about 9%.

**Recommended: C.** It answers what the owner saw (knives) and keeps weapon upgrades fairly common. The statistics
test (`test_loot_stats`) checks the shares as they are now (1/12 each), so B or C would update that test too.

## 3. Dying to Skarrow sends the hero back to the floor-3 waypoint
**Now**: death wakes the hero at the last waypoint touched (`Overworld.respawn_hero`), which for Skarrow is the
Thaw Barrows' floor 3. The hero then walks to the stairs and the Gnawing Hall again. Skarrow keeps his health while
you are away and resets in full only when the hero dies (AGENTS.md's boss rule).

- **A. Keep it.** The walk back is the price of dying, as it is for other bosses.
- **B. Wake at the Gnawing Hall's door.** The hall gets a waypoint stone just inside its door, lit the first time
  the hero enters. It is a short walk, and the boss still resets on death.
- **C. Wake at the floor-3 waypoint but move it to floor 3's stairs down.** This shortens the walk without adding a
  waypoint.

**Recommended: B.** The owner's full run took about 45 minutes and ends at Skarrow, and a long walk back after every death adds time without
adding a decision. A boss-door checkpoint is the usual answer in the genre.

## 4. The Hearth-Pot's recipe list takes too much room
**Now**: the inventory's pot panel always shows the five recipes and the Forging rows beside the pot grid
(`InventoryView.recipe_rows`).

- **A. Fold it.** The list is folded by default with one line, "Recipes (Y)", and a button opens it. This is the
  smallest change.
- **B. Show only what is known.** The list shows recipes and Forgings the hero has made (`forgings_known`) plus a
  line such as "3 more to discover". It is shorter and makes finding recipes a goal.
- **C. A journal.** Recipes move to a "Hearth-Book" tab in the menu, next to the skills tab, which leaves room for
  lore later. It is the most work and needs a new screen in the UI spec.

**Recommended: A now, and C later** once there is more lore for a journal to hold.

## 5. Also open (no options drafted)
- **Blood, Rot or Fire?** The Leechwright's skills are Blood and physical, while fire on gear adds to attacks only
  (GAME_PLAN). How the game explains this, and whether fire items should matter to a Leechwright, is the owner's
  design call.
- **Skarrow without Red Thaw.** The reference bot (`test_skarrow_fight`) wins with Red Thaw in its kit. A run of
  the same bot without Red Thaw would show whether the fight can be won without it. This is a check, not a change.
- **Heartburst's cost.** The data has a fixed 18 Warmth. The "+6% per point in Leech Bolt" line in Heartburst's detail
  is a damage synergy. If the screen showed a rising cost, that needs a repro.

## 6. Built without a call, but worth a look
- **Minions join the hero's fights.** Thralls and Wailers now also attack enemies the hero hit in the last 8 seconds,
  not only enemies that hit the hero or them. This adds to GAME_PLAN §5's minion rule. If it goes too far, revert the
  `_hero_targets` part of `systems/crowd/crowd.gd`.
- **Minions catch up.** When following the hero, minions walk at least 1.15 times the hero's speed
  (`Tuning.thrall_catchup`). Their fighting speed is unchanged.
