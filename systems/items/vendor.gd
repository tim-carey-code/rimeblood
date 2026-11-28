class_name Vendor
extends RefCounted
## Brannoc the smith, the M1b stub (GAME_PLAN.md §6, "Vendors"): sells Homespun gear, Tinder and always one
## 2-socket Plain Gutting Lancet (about 150 gold; when it is bought another takes its place, so a second
## 2-socket item is always there for the wrong-order check). The rest of his stock restocks after 5 minutes
## away. He buys anything. Prices are placeholders (the plan gives only caps: 2,500 gold per Tier I item).

const STOCK_SIZE := Vector2i(10, 8)
const RANDOM_STOCK := 8
const RESTOCK_S := 300.0
const BUY_MULT := 5               ## his price is 5 x what he pays
const QUALITY_MULT := {"worn": 0.3, "plain": 1.0, "fine": 1.5, "magic": 2.5, "rare": 5.0, "set": 8.0, "unique": 10.0}
const SELL_CAP := 2500

var stock := InventoryGrid.new(STOCK_SIZE.x, STOCK_SIZE.y)
var guaranteed: Item                ## the 2-socket Plain Gutting Lancet in the top-left corner
var restocked_at := -INF            ## game time of the last restock
var left_at := -INF                 ## game time the hero last walked away
var rng := RandomNumberGenerator.new()
var _uid := 900000                  ## stock items get their own uids; bought items get the hero's

func _init(seed_value := 0) -> void:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()

## What an item is worth to Brannoc (what he pays). Cinders by ladder rank, gems by grade.
static func value(it: Item) -> int:
	match it.kind:
		"cinder": return 4 + 8 * int(it.cinder().get("rank", 1))
		"gem": return [10, 40, 120][maxi(0, it.gem_grade())]
		"tinder": return 10 * it.count
		"potion": return 2 if not it.id.begins_with("fireside") else 15
		"frozen": return 1
	var b := it.base()
	var v := (6.0 + 4.0 * int(b.get("level", 1))) * float(QUALITY_MULT.get(it.quality, 1.0))
	v += 10.0 * it.sockets + 6.0 * it.affixes.size()
	if it.forging != "":
		v += 40.0
	for s in it.socketed:
		v += value(s) * 0.5
	return mini(SELL_CAP, maxi(1, int(round(v))))

static func sell_price(it: Item) -> int:
	return value(it)

## Tinder: 40 + 30 x your level (§6).
static func tinder_price(hero_level: int) -> int:
	var t: Dictionary = GameData.items().tinder
	return int(t.price_base) + int(t.price_per_level) * hero_level

func buy_price(it: Item, hero_level: int) -> int:
	if it.kind == "tinder":
		return tinder_price(hero_level)
	return value(it) * BUY_MULT

func _next_uid() -> int:
	_uid += 1
	return _uid

func _make_guaranteed() -> void:
	guaranteed = Item.make_equip("gutting_lancet", "plain", 1, 2)
	guaranteed.uid = _next_uid()
	stock.place(guaranteed, Vector2i(0, 0))

## Fills the stock: the guaranteed lancet, Tinder, and Homespun gear at the hero's level (Plain, Fine or Magic;
## never Frozen, Rare or better from a smith).
func restock(hero_level: int, now: float) -> void:
	stock.clear()
	_make_guaranteed()
	var tinder := Item.make("tinder", "tinder")
	tinder.uid = _next_uid()
	stock.place(tinder, Vector2i(1, 0))
	var ilvl := maxi(1, hero_level)
	for i in RANDOM_STOCK:
		var t := Loot.pick_type(ilvl, rng)
		var bid := Loot.pick_base(t, ilvl, rng)
		var r := rng.randf()
		var q := "plain" if r < 0.6 else ("fine" if r < 0.8 else "magic")
		var it := Loot.make_item(bid, q, ilvl, rng)
		it.sockets = 0
		it.uid = _next_uid()
		stock.add(it)
	restocked_at = now

## Called when the shop opens: restock if never stocked, or after 5 minutes away.
func on_open(hero_level: int, now: float) -> void:
	if restocked_at == -INF or (left_at > -INF and now - left_at >= RESTOCK_S):
		restock(hero_level, now)

func on_close(now: float) -> void:
	left_at = now

## Buys `it` for the hero: gold paid, the item goes into the backpack (Tinder one at a time). Returns "" or why not.
func buy(it: Item, hero: CharacterState) -> String:
	if not stock.has(it):
		return "not_stock"
	var price := buy_price(it, hero.level)
	if hero.gold < price:
		return "no_gold"
	var bought: Item = it.duplicate_item() if it.kind == "tinder" else it
	if it.kind == "tinder":
		bought.count = 1
	bought.uid = 0
	hero.new_item(bought)
	if not hero.backpack.add(bought):
		return "no_room"
	hero.gold -= price
	if it.kind != "tinder":
		stock.remove(it)
	if it == guaranteed:
		_make_guaranteed_somewhere()
	hero.changed.emit()
	return ""

func _make_guaranteed_somewhere() -> void:
	guaranteed = Item.make_equip("gutting_lancet", "plain", 1, 2)
	guaranteed.uid = _next_uid()
	if not stock.place(guaranteed, Vector2i(0, 0)):
		stock.add(guaranteed)

## Sells `it` (already taken from wherever it was). Returns the gold paid.
func sell(it: Item, hero: CharacterState) -> int:
	var price := sell_price(it)
	hero.gold += price
	hero.changed.emit()
	return price
