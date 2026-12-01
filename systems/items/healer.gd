class_name Healer
extends Vendor
## Tova the healer (GAME_PLAN.md §6, M4a): free healing when you talk to her, Blood and Warmth Draughts for sale
## (her stock never runs out), and a respec (§4.1: free from Tova until level 15; the later rule, one free per world
## tier and then a Rekindling Mark, is M5). She buys anything, at Brannoc's prices.

const RESPEC_FREE_UNTIL := 15

func restock(_hero_level: int, now: float) -> void:
	stock.clear()
	var x := 0
	for id: String in ["blood_small", "blood_small", "warmth_small", "warmth_small"]:
		var it := Item.make("potion", id)
		it.uid = _next_uid()
		stock.place(it, Vector2i(x, 0))
		x += 1
	restocked_at = now

## Draughts stay in her stock (one bought at a time).
func buy(it: Item, hero: CharacterState) -> String:
	if not stock.has(it):
		return "not_stock"
	var price := buy_price(it, hero.level)
	if hero.gold < price:
		return "no_gold"
	var bought := it.duplicate_item()
	bought.uid = 0
	if not hero.add_potion(CharacterState.potion_kind(bought.id)):
		hero.new_item(bought)
		if not hero.backpack.add(bought):
			return "no_room"
	hero.gold -= price
	hero.changed.emit()
	return ""

## Hands back every placed stat and skill point (the free Leech Bolt rank stays: it is not a point). Returns "" or why not.
static func respec(hero: CharacterState) -> String:
	if hero.level >= RESPEC_FREE_UNTIL:
		return "level"
	var stat_back := 0
	for k: String in hero.stats:
		stat_back += int(hero.stats[k]) - int(Rules.BASE_STATS[k])
	var skill_back := 0
	for k: String in hero.ranks:
		skill_back += int(hero.ranks[k])
	hero.stats = Rules.BASE_STATS.duplicate()
	hero.stat_points += stat_back
	hero.ranks = {}
	hero.skill_points += skill_back
	hero.prune_slots()
	hero.gear_changed()
	hero.changed.emit()
	return ""
