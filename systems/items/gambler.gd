class_name Gambler
extends Vendor
## Old Hessa the ice-cutter (GAME_PLAN.md §6 "Gambling", M4a): one unknown item of each kind of base, cut from the
## ice. Buying one rolls it then: Magic 88%, Rare 11.5%, Set 0.3%, Unique 0.2%; item level = your level -4 to +3; no
## magic find. A Set or Unique with nothing of that kind for the base fails the way a drop does (Loot.resolve_quality:
## no sets exist until M4d, so a Set roll gives Magic; a Unique with no unique for the base gives Rare). Price
## 300 + 150 x level, x1.5 for jewellery (1,800 at level 10, 2,700 for a ring). Pure functions of her generator,
## so tests can seed it. She buys anything, at Brannoc's prices.

const ODDS := [["magic", 0.88], ["rare", 0.115], ["set", 0.003], ["unique", 0.002]]
const ILVL_SPREAD := Vector2i(-4, 3)

var rolled := 0                     ## gambles made (tests)

func restock(_hero_level: int, now: float) -> void:
	stock.clear()
	for bid: String in Item.items_db().bases:
		var it := Item.make_equip(bid, "plain", 1)
		it.uid = _next_uid()
		stock.add(it)
	restocked_at = now

static func gamble_price(base_id: String, hero_level: int) -> int:
	var t: String = Item.items_db().bases[base_id].type
	var p := 300 + 150 * hero_level
	return int(round(p * 1.5)) if t == "ring" or t == "amulet" else p

func buy_price(it: Item, hero_level: int) -> int:
	return gamble_price(it.id, hero_level)

static func roll_quality(rng: RandomNumberGenerator) -> String:
	var r := rng.randf()
	var acc := 0.0
	for row: Array in ODDS:
		acc += float(row[1])
		if r < acc:
			return row[0]
	return "magic"

## The item a gamble on `base_id` gives a hero of `hero_level`.
static func roll(base_id: String, hero_level: int, rng: RandomNumberGenerator) -> Item:
	var ilvl := maxi(1, hero_level + rng.randi_range(ILVL_SPREAD.x, ILVL_SPREAD.y))
	return Loot.make_item(base_id, roll_quality(rng), ilvl, rng)

func buy(it: Item, hero: CharacterState) -> String:
	if not stock.has(it):
		return "not_stock"
	var price := buy_price(it, hero.level)
	if hero.gold < price:
		return "no_gold"
	var got := roll(it.id, hero.level, rng)
	hero.new_item(got)
	if not hero.backpack.add(got):
		return "no_room"
	hero.gold -= price
	rolled += 1
	last = got
	hero.changed.emit()
	return ""

var last: Item                      ## the last gamble's item (the message names it)
