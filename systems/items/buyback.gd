class_name Buyback
extends RefCounted
## Vendor buyback (owner decision 2026-11-30, Diablo IV's): the last CAP items you sold to any vendor, newest first, each
## for exactly the gold you got for it. Buying one back returns the very item (affixes, sockets, Cinders, Forging, Frozen
## state: it is the same Item). One list for every vendor, kept by the world for the session: never saved, so a quit
## and reload clears it. `grid` lays the list out (newest first) for the shop's Buyback tab.

const CAP := 12
const GRID_SIZE := Vector2i(10, 8)

var entries: Array[Dictionary] = []          ## [{item: Item, price: int}], newest first
var grid := InventoryGrid.new(GRID_SIZE.x, GRID_SIZE.y)

## A sale: `it` was sold for `price`. The oldest falls off past CAP.
func add(it: Item, price: int) -> void:
	if it == null:
		return
	entries.push_front({"item": it, "price": price})
	while entries.size() > CAP:
		entries.pop_back()
	_lay_out()

func price_of(it: Item) -> int:
	for e: Dictionary in entries:
		if e.item == it:
			return int(e.price)
	return -1

## Buys `it` back into the hero's backpack for what he got for it. Returns "" or why not ("no_gold", "no_room", "gone").
func buy_back(it: Item, hero: CharacterState) -> String:
	var price := price_of(it)
	if price < 0:
		return "gone"
	if hero.gold < price:
		return "no_gold"
	if not hero.backpack.add(it):
		return "no_room"
	hero.gold -= price
	for i in entries.size():
		if entries[i].item == it:
			entries.remove_at(i)
			break
	_lay_out()
	hero.changed.emit()
	return ""

func clear() -> void:
	entries.clear()
	_lay_out()

func _lay_out() -> void:
	grid.clear()
	for e: Dictionary in entries:
		grid.add(e.item)
