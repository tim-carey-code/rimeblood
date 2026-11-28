class_name InventoryGrid
extends RefCounted
## A grid of cells holding items of different sizes (§3: 10 x 4 backpack, 10 x 10 stash tab, 3 x 4 Hearth-Pot,
## the smith's stock). Pure logic; the screens draw it. Placing an item over exactly one other item swaps them
## (Diablo II's way); over two or more it is refused.

var width := 10
var height := 4
var _entries: Array = []   ## [{"item": Item, "pos": Vector2i}]

func _init(w := 10, h := 4) -> void:
	width = w
	height = h

func items() -> Array:
	return _entries.map(func(e: Dictionary) -> Item: return e.item)

func entries() -> Array:
	return _entries

func count() -> int:
	return _entries.size()

func pos_of(it: Item) -> Vector2i:
	for e: Dictionary in _entries:
		if e.item == it:
			return e.pos
	return Vector2i(-1, -1)

func has(it: Item) -> bool:
	return pos_of(it) != Vector2i(-1, -1)

func item_at(cell: Vector2i) -> Item:
	for e: Dictionary in _entries:
		var s: Vector2i = (e.item as Item).size()
		var p: Vector2i = e.pos
		if cell.x >= p.x and cell.x < p.x + s.x and cell.y >= p.y and cell.y < p.y + s.y:
			return e.item
	return null

func in_bounds(it: Item, at: Vector2i) -> bool:
	var s := it.size()
	return at.x >= 0 and at.y >= 0 and at.x + s.x <= width and at.y + s.y <= height

## Items `it` would cover at `at` (not counting `it` itself).
func overlaps(it: Item, at: Vector2i) -> Array:
	var out := []
	var s := it.size()
	for e: Dictionary in _entries:
		if e.item == it:
			continue
		var es: Vector2i = (e.item as Item).size()
		var p: Vector2i = e.pos
		if at.x < p.x + es.x and p.x < at.x + s.x and at.y < p.y + es.y and p.y < at.y + s.y:
			out.append(e.item)
	return out

func can_place(it: Item, at: Vector2i) -> bool:
	return in_bounds(it, at) and overlaps(it, at).is_empty()

func place(it: Item, at: Vector2i) -> bool:
	if not can_place(it, at):
		return false
	remove(it)
	_entries.append({"item": it, "pos": at})
	return true

## Place `it` at `at`, picking up the one item it covers. Returns [ok, the item now held (or null)].
func place_or_swap(it: Item, at: Vector2i) -> Array:
	if not in_bounds(it, at):
		return [false, it]
	var over := overlaps(it, at)
	if over.size() > 1:
		return [false, it]
	if over.size() == 1:
		# A stack of the same thing merges instead of swapping.
		var other: Item = over[0]
		if other.kind == it.kind and other.id == it.id and other.stack_max() > 1:
			var room := other.stack_max() - other.count
			var moved := mini(room, it.count)
			other.count += moved
			it.count -= moved
			return [true, it if it.count > 0 else null]
		remove(other)
		_entries.append({"item": it, "pos": at})
		return [true, other]
	_entries.append({"item": it, "pos": at})
	return [true, null]

func remove(it: Item) -> bool:
	for i in _entries.size():
		if _entries[i].item == it:
			_entries.remove_at(i)
			return true
	return false

## The first free spot, column by column from the top left (Diablo II's way).
func find_space(it: Item) -> Vector2i:
	var s := it.size()
	for x in range(0, width - s.x + 1):
		for y in range(0, height - s.y + 1):
			if can_place(it, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)

## Adds an item anywhere it fits (merging stacks first). False if there is no room.
func add(it: Item) -> bool:
	if it.stack_max() > 1:
		for e: Dictionary in _entries:
			var o: Item = e.item
			if o.kind == it.kind and o.id == it.id and o.count < o.stack_max():
				var moved := mini(o.stack_max() - o.count, it.count)
				o.count += moved
				it.count -= moved
				if it.count <= 0:
					return true
	var p := find_space(it)
	if p.x < 0:
		return false
	_entries.append({"item": it, "pos": p})
	return true

func clear() -> void:
	_entries.clear()

func to_list() -> Array:
	return _entries.map(func(e: Dictionary) -> Dictionary:
		return {"x": e.pos.x, "y": e.pos.y, "item": (e.item as Item).to_dict()})

## Loads from to_list(); entries that no longer fit or parse are skipped and returned (so nothing is lost
## silently: the caller puts them elsewhere).
func from_list(list: Array) -> Array:
	clear()
	var spill := []
	for d: Variant in list:
		if not d is Dictionary or not (d as Dictionary).has("item"):
			continue
		var it := Item.from_dict(d.item)
		if it == null:
			continue
		if not place(it, Vector2i(int(d.get("x", -1)), int(d.get("y", -1)))):
			spill.append(it)
	return spill
