# Act 1's signature drops

C1-6 (Tim, 2026-12-03): the table of **which** monster carries **which** item is approved and in the data
(`data/items/items.json` "signature_drops"); **the rates are his to set.** The chances below are the placeholders in
the data until this table is approved. Nothing in this doc changes the data: it is the recommendation.

## How a signature drop works (`systems/items/loot.gd`, `Loot.roll_signature`)

- Rolled **after** a monster's normal treasure class, with the same seeded draw — a statistics test
  (`test_act1_loot` "the Sledge-Hound drops The Millstone at the placeholder boss chance") pins the rate, and the roll
  is a pure function of its seed like every drop.
- The chance depends only on the monster's **variant**: `unique` (a named unique monster) or `boss` (a boss or
  mini-boss). Magic find does **not** touch it, and no other stat does.
- The item level gate compares the item's level with the **monster's** level (zone bands are fixed; the hero's level
  plays no part): a monster below its item's level gets nothing rather than an early copy.
- A set entry (`set:<id>`) gives a random piece of that set at or under the monster's level.
- Signature drops are kill-only: never from vendors, gambling or the Hearth-Pot (unlike the quality roll, where
  gambling can roll a Unique at 0.2%, GAME_PLAN §"Vendors, gambling, gold, filter and stash"). A frozen drop and a
  signature drop are independent rolls.

## The table (Act 1)

| Monster | Where | Carries | Item level | Chance (placeholder) |
|---|---|---|---|---|
| Hask the Hollow Woodsman (unique) | Blackpine Wood | Grandmother's Mitten | 5 | 10% |
| Mother Ninefrost (unique) | Blackpine Wood | The Last Wick | 6 | 10% |
| the Sledge-Hound (mini-boss) | the Mill | The Millstone | 7 | 20% |
| Mother Gravelid (unique) | the Barrows, floor 1 | a random Varn's Letting Kit piece | 6-8 | 10% |
| Old Cairnjaw (unique) | the Barrows | Saltwife's Bargain | 9 | 10% |
| The Kept Thane (unique) | the Barrows | The Sunless Path | 10 | 10% |
| Skarrow (act boss) | the Gnawing Hall | Skarrow's Tooth | 11 | 20% |
| Old Windlass (unique) | the Falls Road | the Weeping Hood | 7 | 10% |
| Splitmaul (unique) | the Ice Mine (the Upper Cuttings) | a random Saltwick Watch piece | 4-6 | 10% |
| Mother Seamfast (unique) | the Ice Mine (the Red Seam) | the Throat Torc | 9 | 10% |

Set-piece entries roll any piece of the set at or under the monster's level, and both set carriers sit high in their
zone bands (Mother Gravelid is Barrows floor 1's unique at level 8, Splitmaul is Ice Mine floor 1's unique at level
12), so every set piece is in reach from the first encounter: the piece is fully random each kill.

## Recommendation (PENDING Tim)

Keep **10% for named uniques and 20% for bosses and mini-bosses** as the shipped rates.

- A named unique is met a handful of times an act; 10% makes its item a genuine chase without feeling rigged — about
  one drop in ten encounters, and the item level gate means the early ones (Hask, Mother Ninefrost) usually land on the
  second or third visit of a normal playthrough.
- A boss is worth farming: 20% puts Skarrow's Tooth at about one drop in five kills (about 1 in 2 after three kills),
  which fits the plan's "build-defining chase" without making the first kill a guarantee.
- The split also matches the quality roll's source bonus (bosses already roll their normal uniques at a higher bonus),
  so bosses feel generous overall and named trash-elites stay special.

Alternatives if Act 1's chase reads too thin in the playtest: 15% uniques, 25% bosses — one number each, no per-monster
rates, so the ladder stays flat. Do **not** go below 10%: with about ten Act 1 signatures and no repeat farming in the
loop yet, a thinner rate mostly produces heroes who never see their build's item.
