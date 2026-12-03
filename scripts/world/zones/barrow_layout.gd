extends ZoneLayout
## The Thaw Barrows (GAME_PLAN.md §2: a generated dungeon, floors 8 / 9 / 10, burial mounds, 3 floors of prefab rooms,
## Barrow-Kin and Rimelice; §7 density: 80 trash and 1 unique a floor). One floor per instance of this layout. The floor
## is generated from its seed by `generate()`, a pure function (the same seed always gives the same floor): a random tree
## of rooms on a grid of cells (CELL_M apart), each room a prefab (PREFABS: a crypt, a gallery, a vault, a cross-shaped
## barrow, a round chamber), joined to its parent by a straight passage. A tree has no loops, so the rooms and passages
## make one walkable polygon with no holes, and every room is reachable from the stair you come down (the builder bakes
## the navmesh and drops any island; test_barrows checks every room, pack and stair has a path). The stair up is in the
## first room, the stair down (on the last floor: the Gnawing Hall's door) in the room deepest down the tree.
## tools/build_zones.gd builds each floor into scenes/zones/<id>.tscn with its navmesh baked (deterministic: a rebuild
## of an unchanged seed is byte-identical); zone_dressing.gd builds the stone, torches and stairs at run time.
##
## C1: the room set is a parameter. Another generated dungeon (the Ice Mine) extends this script and passes its own
## floors and room set to `_init` (`super(floor_id, MY_FLOORS, MY_SET)`); `generate()` takes the set too. A room set is
## {"prefabs": {name: prefab}, "big": [names the middle rooms pick from], "start": the stair room's prefab, "end": the
## deepest room's prefab, optional "cell" (m), "grid" (Vector2i), "passage_half" (m)}. A floor's row may override the set's
## "end" with "end_prefab", and may set "mood" and "families" ({"pack", "swarm", "unique"}: the families packs() uses).
## The Barrows pass BARROW_SET, and with it every Barrows floor is byte-identical to before (test_barrows).

const CELL_M := 32.0                   ## m between cell centres (rooms are at most 24 m across: passages 8 m or more long)
const GRID := Vector2i(5, 4)
const PASSAGE_HALF := 2.5              ## m: half a passage's width
const PILLAR := Vector3(1.4, 3.2, 1.4)
## The floors: where each lies (far from the overworld and each other), its seed, its rooms, where its stairs go.
const FLOORS := {
	"barrows_1": {"origin": Vector2(2000, 0), "seed": 8101, "rooms": 11, "up": "frostgate_mill", "up_arrive": "Barrow Door", "down": "barrows_2", "waypoint": true},
	"barrows_2": {"origin": Vector2(2000, 400), "seed": 8202, "rooms": 12, "up": "barrows_1", "up_arrive": "Stair Down", "down": "barrows_3", "waypoint": false},
	"barrows_3": {"origin": Vector2(2000, 800), "seed": 8303, "rooms": 13, "up": "barrows_2", "up_arrive": "Stair Down", "down": "gnawing_hall", "waypoint": true},
}
## Room prefabs: size (x, z) and pillars (offsets from the room's middle; none on the axes, where passages come in).
const PREFABS := {
	"crypt": {"size": Vector2(18, 14), "shape": "rect", "pillars": [[-4.5, -3.5], [4.5, -3.5], [-4.5, 3.5], [4.5, 3.5]]},
	"gallery": {"size": Vector2(24, 12), "shape": "rect", "pillars": [[-7.0, -3.0], [7.0, -3.0], [-7.0, 3.0], [7.0, 3.0]]},
	"vault": {"size": Vector2(14, 14), "shape": "rect", "pillars": []},
	"barrow": {"size": Vector2(22, 22), "shape": "cross", "arm": 10.0, "pillars": [[-3.0, -3.0], [3.0, 3.0]]},
	"round": {"size": Vector2(20, 20), "shape": "octagon", "pillars": [[-4.0, -4.0], [4.0, -4.0], [-4.0, 4.0], [4.0, 4.0]]},
}
const BIG := ["crypt", "gallery", "barrow", "round"]
## The Barrows' room set (see the header): the default for generate() and _init().
const BARROW_SET := {"prefabs": PREFABS, "big": BIG, "start": "vault", "end": "vault"}
## The families packs() uses when a floor's row names none (the Barrows').
const BARROW_FAMILIES := {"pack": "barrow_kin", "swarm": "rimelice", "unique": "barrow_kin"}

var origin := Vector2.ZERO
var floor_data: Dictionary = {}
var room_set: Dictionary = {}          ## the room set this floor was generated from
var gen: Dictionary = {}               ## generate()'s result: rooms, links, start, end
var torches: Array = []                ## Vector2: torch places (dressing)
var stair_up := Vector2.ZERO
var stair_down := Vector2.ZERO

func _init(floor_id := "barrows_1", floors: Dictionary = FLOORS, rset: Dictionary = BARROW_SET) -> void:
	id = floor_id
	kind = "dungeon"
	floor_data = floors[floor_id]
	mood = str(floor_data.get("mood", "barrow"))
	room_set = rset
	if floor_data.has("end_prefab"):
		room_set = rset.duplicate()
		room_set.end = floor_data.end_prefab
	origin = floor_data.origin
	seed_value = int(floor_data.seed)
	gen = generate(seed_value, int(floor_data.rooms), origin, room_set)
	walk = gen.walk
	shoulder = Geometry2D.offset_polygon(walk, 4.0)[0]
	var rooms: Array = gen.rooms
	var start: Dictionary = rooms[gen.start]
	var end: Dictionary = rooms[gen.end]
	stair_up = _stair_spot(start)
	stair_down = _stair_spot(end)
	var c: Vector2 = start.at
	hero_start = c + (stair_up - c) * 0.45
	if floor_data.waypoint:
		var side := (stair_up - c).normalized()
		waypoint = c + Vector2(-side.y, side.x) * 4.2 - side * 1.5
	places = [
		{"kind": "stair_up", "at": stair_up, "to": floor_data.up, "arrive": floor_data.up_arrive},
		{"kind": "hall_door" if floor_data.down == "gnawing_hall" else "stair_down", "at": stair_down, "to": floor_data.down, "arrive": "Start"},
	]
	# The centre line: the rooms from the stair down the tree to the deepest room (packs read their place on it).
	centre = []
	for i: int in gen.path:
		var r: Dictionary = rooms[i]
		centre.append([(r.at as Vector2).x, (r.at as Vector2).y, minf((r.size as Vector2).x, (r.size as Vector2).y) * 0.5])
	for r: Dictionary in rooms:
		for p: Array in r.pillars:
			obstacles.append({"model": "pillar", "at": (r.at as Vector2) + Vector2(p[0], p[1]), "rot": 0.0, "scale": 1.0, "size": PILLAR})
		var half: Vector2 = (r.size as Vector2) * 0.5
		var ins := 0.7
		for t: Vector2 in [Vector2(-half.x + ins, -half.y * 0.5), Vector2(half.x - ins, half.y * 0.5)]:
			torches.append((r.at as Vector2) + t)

## The floor from a seed: a random tree of `count` rooms on the grid (a pure function: no autoloads, no global RNG).
## Returns {rooms: [{cell: Vector2i, at: Vector2, prefab, size, pillars, parent, depth, shape}], start, end, path: [room
## indices from the start to the end], walk: PackedVector2Array (one polygon), links: [[a, b]]}.
static func generate(seed_v: int, count: int, at: Vector2, rset: Dictionary = BARROW_SET) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var grid: Vector2i = rset.get("grid", GRID)
	var cell_m := float(rset.get("cell", CELL_M))
	var passage_half := float(rset.get("passage_half", PASSAGE_HALF))
	var prefabs: Dictionary = rset.prefabs
	var start_cell := Vector2i(0, rng.randi_range(0, grid.y - 1))
	var cells: Array[Vector2i] = [start_cell]
	var parent := {start_cell: Vector2i(-1, -1)}
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var guard := 0
	while cells.size() < count and guard < 5000:
		guard += 1
		# Grow mostly from the newest rooms (long winding runs), sometimes from any (side branches).
		var from: Vector2i = cells[cells.size() - 1 - rng.randi_range(0, mini(2, cells.size() - 1))] if rng.randf() < 0.65 else cells[rng.randi_range(0, cells.size() - 1)]
		var free: Array[Vector2i] = []
		for d in dirs:
			var n := from + d
			if n.x >= 0 and n.y >= 0 and n.x < grid.x and n.y < grid.y and not parent.has(n):
				free.append(n)
		if free.is_empty():
			continue
		var pick: Vector2i = free[rng.randi_range(0, free.size() - 1)]
		parent[pick] = from
		cells.append(pick)
	var index := {}
	for i in cells.size():
		index[cells[i]] = i
	var rooms: Array = []
	for i in cells.size():
		var cell := cells[i]
		var pid: int = index[parent[cell]] if i > 0 else -1
		rooms.append({"cell": cell, "at": at + Vector2(cell) * cell_m, "parent": pid, "depth": 0})
	for i in rooms.size():
		if i > 0:
			rooms[i].depth = int(rooms[rooms[i].parent].depth) + 1
	var end := 0
	for i in rooms.size():
		if int(rooms[i].depth) > int(rooms[end].depth):
			end = i
	var names: Array = rset.big
	for i in rooms.size():
		var pf: String = str(rset.start) if i == 0 else (str(rset.end) if i == end else str(names[rng.randi_range(0, names.size() - 1)]))
		var p: Dictionary = prefabs[pf]
		rooms[i].prefab = pf
		rooms[i].shape = p.shape
		rooms[i].size = p.size
		rooms[i].pillars = p.pillars
		rooms[i].arm = float(p.get("arm", 0.0))
	var path: Array = []
	var k := end
	while k >= 0:
		path.push_front(k)
		k = int(rooms[k].parent)
	# One polygon: every room and every passage, merged.
	var pieces: Array = []
	var links: Array = []
	for i in rooms.size():
		# Parents come before children, so each passage meets what is merged so far, then its room meets the passage.
		if int(rooms[i].parent) >= 0:
			var a: Vector2 = rooms[rooms[i].parent].at
			var b: Vector2 = rooms[i].at
			links.append([rooms[i].parent, i])
			pieces.append(_passage(a, b, passage_half))
		pieces.append(room_polygon(rooms[i]))
	var walk_poly: PackedVector2Array = _ccw(pieces[0])
	var holes := 0
	for i in range(1, pieces.size()):
		var merged := Geometry2D.merge_polygons(walk_poly, _ccw(pieces[i]))
		holes += merged.size() - 1             # a tree of overlapping pieces always merges into one polygon
		walk_poly = merged[0]
		for m: PackedVector2Array in merged:
			if absf(_area(m)) > absf(_area(walk_poly)):
				walk_poly = m
		walk_poly = _ccw(walk_poly)
	if holes > 0:
		push_error("BarrowLayout: seed %d made a floor with a hole" % seed_v)
	return {"rooms": rooms, "start": 0, "end": end, "path": path, "walk": _tidy(walk_poly), "links": links}

static func _ccw(p: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	return p

static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return a * 0.5

static func room_polygon(r: Dictionary) -> PackedVector2Array:
	var c: Vector2 = r.at
	var h: Vector2 = (r.size as Vector2) * 0.5
	match str(r.shape):
		"cross":
			var arm := float(r.arm) * 0.5
			var a := PackedVector2Array([c + Vector2(-h.x, -arm), c + Vector2(h.x, -arm), c + Vector2(h.x, arm), c + Vector2(-h.x, arm)])
			var b := PackedVector2Array([c + Vector2(-arm, -h.y), c + Vector2(arm, -h.y), c + Vector2(arm, h.y), c + Vector2(-arm, h.y)])
			return Geometry2D.merge_polygons(a, b)[0]
		"octagon":
			var out := PackedVector2Array()
			for i in 8:
				var ang := TAU * (i + 0.5) / 8.0
				out.append(c + Vector2(cos(ang) * h.x, sin(ang) * h.y) / cos(PI / 8.0))
			return out
	return PackedVector2Array([c + Vector2(-h.x, -h.y), c + Vector2(h.x, -h.y), c + Vector2(h.x, h.y), c + Vector2(-h.x, h.y)])

static func _passage(a: Vector2, b: Vector2, half := PASSAGE_HALF) -> PackedVector2Array:
	var d := (b - a).normalized()
	var s := Vector2(-d.y, d.x) * half
	return PackedVector2Array([a + s, b + s, b - s, a - s])

## Drops points closer than 5 cm to the one before (merge_polygons leaves a few) so no wall is a sliver.
static func _tidy(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in p:
		if out.is_empty() or out[out.size() - 1].distance_to(v) > 0.05:
			out.append(v)
	if out.size() > 2 and out[0].distance_to(out[out.size() - 1]) <= 0.05:
		out.remove_at(out.size() - 1)
	return out

## A stair against a wall of the room with no passage on that side (the first free of -z, +z, -x, +x).
func _stair_spot(r: Dictionary) -> Vector2:
	var used := []
	for l: Array in gen.links:
		var other := -1
		if gen.rooms[l[0]] == r:
			other = l[1]
		elif gen.rooms[l[1]] == r:
			other = l[0]
		if other >= 0:
			used.append(((gen.rooms[other].at as Vector2) - (r.at as Vector2)).normalized())
	var h: Vector2 = (r.size as Vector2) * 0.5
	for d: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		var taken := false
		for u: Vector2 in used:
			if u.dot(d) > 0.9:
				taken = true
		if not taken:
			return (r.at as Vector2) + d * (absf(d.x) * h.x + absf(d.y) * h.y - 2.2)
	return r.at

## The room middles (tests: each must be reachable).
func room_points() -> Array:
	var out := []
	for r: Dictionary in gen.rooms:
		out.append(r.at)
	return out

## §7: 80 trash and 1 unique a floor. Every room but the two with stairs holds a pack, in tree order: a swarm of
## Rimelice (15-25) in every third, Barrow-Kin (3-5) in the rest (another dungeon: its floor row's "families"), until the floor's trash total is met exactly (a second
## lap puts more packs in the same rooms, beside the first). The unique (a Barrow-Kin with 4-6 minions) waits in the
## room before the deepest one.
func packs(zone: Dictionary, rules: Dictionary) -> Array:
	var density: Dictionary = zone.get("density", {})
	var want := int(density.get("trash", 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 7
	var fams: Dictionary = floor_data.get("families", BARROW_FAMILIES)
	var rooms: Array = gen.rooms
	var order: Array = []
	for i in rooms.size():
		if i != int(gen.start) and i != int(gen.end):
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return int(rooms[a].depth) < int(rooms[b].depth) or (int(rooms[a].depth) == int(rooms[b].depth) and a < b))
	var out := []
	var made := 0
	var n := 0
	while made < want and not order.is_empty():
		var ri: int = order[n % order.size()]
		var lap := n / order.size()
		var r: Dictionary = rooms[ri]
		var fam: String = str(fams.swarm) if n % 3 == 1 else str(fams.pack)
		var span: Array = rules[fam]
		var cnt := rng.randi_range(int(span[0]), int(span[1]))
		cnt = mini(cnt, want - made)
		var off := Vector2(-3.0, 0.0) if lap % 2 == 0 else Vector2(3.0, 0.0)
		out.append({"name": "Pack%02d" % out.size(), "at": (r.at as Vector2) + off, "mix": {fam: cnt}, "variant": "normal",
				"affixes": [], "minions": 0, "radius": 2.0 + (0.12 if n % 3 == 1 else 0.3) * cnt})
		made += cnt
		n += 1
	var uniques := int(density.get("uniques", 0))
	var u_room: int = int(rooms[gen.end].parent)
	var affix_sets: Array = floor_data.get("unique_affixes", [["iceskin", "swift"], ["shattering", "iceskin"], ["heatless", "swift"]])
	for k in uniques:
		var aff: Array = affix_sets[(seed_value + k) % affix_sets.size()]
		var mins: Array = rules.unique_minions
		out.append({"name": "Unique%d" % k, "at": (rooms[u_room].at as Vector2) + Vector2(0, 3.0), "mix": {str(fams.unique): 1},
				"variant": "unique", "affixes": aff, "minions": rng.randi_range(int(mins[0]), int(mins[1])), "minion_affix": aff[0],
				"radius": 3.4, "title": "unique_%s_%d" % [id, k]})
	return out

func quiet_spots() -> Array:
	return [[stair_up, 10.0], [stair_down, 10.0]]
