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

# --- Sort (owner 2026-12-03: Diablo IV's sort button) --------------------------------------------

## Equipment types in the order a sort lays them out: the biggest pieces first (body armour, weapons, the 2 x 2s), then
## belts and jewellery, so the small pieces fill the gaps the big ones leave.
const SORT_TYPES := ["body", "staff", "axe", "lancet", "dagger", "shield", "vessel", "helm", "gloves", "boots", "belt",
	"amulet", "ring"]
## Kinds in sort order: gear, Frozen blocks, gems, Cinders, Tinder, potions.
const SORT_KINDS := ["equip", "frozen", "gem", "cinder", "tinder", "potion"]
## Rarity, best first (Item.colour_id).
const SORT_RARITY := ["unique", "set", "forging", "smithed", "rare", "magic", "socketed", "fine", "plain", "worn"]

## The key a sort orders an item by: kind, then type, then rarity (best first), then size (larger first), then item
## level (higher first), then id. Pure: the same items always sort the same way.
static func sort_key(it: Item) -> Array:
	var kind_rank := SORT_KINDS.find(it.kind)
	if kind_rank < 0:
		kind_rank = SORT_KINDS.size()
	var type_rank := 0
	var rarity := 0
	var ilvl := it.ilvl
	match it.kind:
		"equip":
			type_rank = SORT_TYPES.find(it.type())
			if type_rank < 0:
				type_rank = SORT_TYPES.size()
			rarity = SORT_RARITY.find(it.colour_id())
		"frozen":
			type_rank = SORT_TYPES.find(it.id)
			ilvl = int(it.frozen.get("ilvl", it.ilvl))
		"gem":
			type_rank = (Item.items_db().gems.types as Dictionary).keys().find(it.gem_type())
			rarity = -it.gem_grade()
		"cinder":
			rarity = -(Item.items_db().cinder_order as Array).find(it.id)
	var s := it.size()
	return [kind_rank, type_rank, rarity, -s.x * s.y, -s.y, -ilvl, it.id, -it.count, it.uid]

static func _key_less(a: Array, b: Array) -> bool:
	for i in a.size():
		if a[i] != b[i]:
			return a[i] < b[i]
	return false

## Where each item goes when `items` is sorted into a `w` x `h` grid: [{"item", "pos"}], or [] when they do not all fit.
## Packs tightly: each item in sort order takes the first free spot column by column (find_space), so later small
## items fill the holes earlier big ones leave. When the sorted order does not fit (rare: a nearly full grid of awkward
## shapes), the items are tried biggest first, then tallest first. Pure.
static func arranged(items: Array, w: int, h: int) -> Array:
	var keys := {}
	for i in items.size():
		keys[items[i]] = sort_key(items[i]) + [i]   # ties keep the order given (stable: a second sort moves nothing)
	var by_group := items.duplicate()
	by_group.sort_custom(func(a: Item, b: Item) -> bool: return _key_less(keys[a], keys[b]))
	var by_area := by_group.duplicate()
	by_area.sort_custom(func(a: Item, b: Item) -> bool:
		var sa := a.size().x * a.size().y
		var sb := b.size().x * b.size().y
		if sa != sb:
			return sa > sb
		return _key_less(keys[a], keys[b]))
	var by_height := by_group.duplicate()
	by_height.sort_custom(func(a: Item, b: Item) -> bool:
		if a.size().y != b.size().y:
			return a.size().y > b.size().y
		if a.size().x != b.size().x:
			return a.size().x > b.size().x
		return _key_less(keys[a], keys[b]))
	for order: Array in [by_group, by_area, by_height]:
		var out := _first_fit(order, w, h)
		if not out.is_empty() or order.is_empty():
			return out
	return []

## Each item in turn at the first free spot, column by column from the top left (find_space's order), on a cell map so a
## full 10 x 10 stash tab sorts in a few milliseconds. [] when one does not fit.
static func _first_fit(order: Array, w: int, h: int) -> Array:
	var used := PackedByteArray()
	used.resize(w * h)
	var out: Array = []
	for it: Item in order:
		var s := it.size()
		var spot := Vector2i(-1, -1)
		for x in range(0, w - s.x + 1):
			for y in range(0, h - s.y + 1):
				var free := true
				for dx in s.x:
					for dy in s.y:
						if used[(y + dy) * w + x + dx]:
							free = false
							break
					if not free:
						break
				if free:
					spot = Vector2i(x, y)
					break
			if spot.x >= 0:
				break
		if spot.x < 0:
			return []
		for dx in s.x:
			for dy in s.y:
				used[(spot.y + dy) * w + spot.x + dx] = 1
		out.append({"item": it, "pos": spot})
	return out

## Sorts the grid in place (Diablo IV's sort): part stacks of the same thing merge, then every item is laid out in
## sort order (arranged()). Returns false and leaves the grid exactly as it was when the items would not all fit.
func arrange() -> bool:
	var counts := {}
	for e: Dictionary in _entries:
		counts[e.item] = (e.item as Item).count
	# In reading order (column by column), so items that sort the same keep their order and a second sort moves nothing.
	var now := _entries.duplicate()
	now.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.x < b.pos.x or (a.pos.x == b.pos.x and a.pos.y < b.pos.y))
	var keep: Array = []
	for e: Dictionary in now:
		var it: Item = e.item
		if it.stack_max() > 1:
			for o: Item in keep:
				if o.kind == it.kind and o.id == it.id and o.count < o.stack_max():
					var moved := mini(o.stack_max() - o.count, it.count)
					o.count += moved
					it.count -= moved
				if it.count <= 0:
					break
			if it.count <= 0:
				continue
		keep.append(it)
	var out := arranged(keep, width, height)
	if out.is_empty() and not keep.is_empty():
		for it: Item in counts:
			it.count = counts[it]
		return false
	_entries = out
	return true
