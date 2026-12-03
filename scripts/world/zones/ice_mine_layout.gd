extends "res://scripts/world/zones/barrow_layout.gd"
## C1: the Ice Mine (docs/planning/C1_LAYOUTS.md §4; owner C1-2 and C1-5, 2026-12-03). The ice-cutters' workings under
## the escarpment, entered by the adit off the Falls Road's Cutters' Yard (the Falls Road's "Mine Door"). Two fixed
## floors at level 12 on the Barrows generator (`generate(seed)`, pure) with the mine's own room set: cuttings (long
## galleries with block stacks), halls (roof-ice pillars), stores (the stair rooms), shafts (timber props round a hoist's
## foot) and, at floor 2's end, the Red Seam. 80 trash and a named unique a floor: Splitmaul (a Leeched cutter) halfway
## down floor 1, Mother Seamfast (a Rime-Caller) at the Red Seam with a chest. A waypoint on floor 2 only (the yard's is
## 30 m from the door). Every name here is a working name; the lines are Tim's.
## tools/build_zones.gd bakes each floor into scenes/zones/<id>.tscn; zone_dressing.gd draws the "mine" mood at run time.

## The floors: far from the overworld, the Barrows (x 2000) and the cellars (x 1000).
const ICE_FLOORS := {
	"ice_mine_1": {"origin": Vector2(2400, 0), "seed": 9101, "rooms": 10, "up": "falls_road", "up_arrive": "Mine Door",
		"down": "ice_mine_2", "waypoint": false, "end_prefab": "store", "mood": "mine",
		"families": {"pack": "hollowed", "swarm": "rimelice", "unique": "hollowed"}, "unique_affixes": [["swift", "shattering"]],
		"event": "the_sealed_cutters"},
	"ice_mine_2": {"origin": Vector2(2400, 400), "seed": 9202, "rooms": 12, "up": "ice_mine_1", "up_arrive": "Stair Down",
		"down": "", "waypoint": true, "end_prefab": "seam", "mood": "mine",
		"families": {"pack": "hollowed", "swarm": "rimelice", "unique": "rime_caller"}, "unique_affixes": [["iceskin", "rime_trail"]]},
}
## The room set (C1_LAYOUTS §4.1). Pillars and props stay off the passage axes, 2.5 m from walls and each other.
const ICE_PREFABS := {
	"cutting": {"size": Vector2(26, 12), "shape": "rect", "pillars": []},
	"hall": {"size": Vector2(24, 20), "shape": "rect", "pillars": [[-6.0, -5.0], [6.0, -5.0], [-6.0, 5.0], [6.0, 5.0]]},
	"store": {"size": Vector2(14, 14), "shape": "rect", "pillars": []},
	"shaft": {"size": Vector2(20, 20), "shape": "octagon", "pillars": []},
	"seam": {"size": Vector2(26, 24), "shape": "cross", "arm": 12.0, "pillars": [[-4.0, -4.0], [4.0, 4.0]]},
}
const ICE_SET := {"prefabs": ICE_PREFABS, "big": ["cutting", "hall", "shaft"], "start": "store", "end": "store"}
## What stands in a room besides its pillars (offsets from the middle): the cuttings' block stacks (2.5 m off the long
## walls) and the shafts' timber props round the hoist's foot. Each has a collider and a navmesh cut.
const BLOCK := Vector3(2.4, 1.6, 1.0)
const TIMBER := Vector3(0.6, 3.4, 0.6)
const ICE_PILLAR := Vector3(2.0, 3.4, 2.0)
const FURNITURE := {
	"cutting": [["block_stack", -7.0, -3.0], ["block_stack", 7.0, -3.0], ["block_stack", -7.0, 3.0], ["block_stack", 7.0, 3.0]],
	"shaft": [["timber_prop", -3.5, -3.5], ["timber_prop", 3.5, -3.5], ["timber_prop", -3.5, 3.5], ["timber_prop", 3.5, 3.5]],
}
## Rime-Callers join every other Leeched pack (1-2, GAME_PLAN §7), taken from the pack's own count.
const CALLER_EVERY := 2

var lanterns_at: Array = []            ## Vector2: the cutters' lanterns on the walls (dressing; replaces the torches)
var seam_at := Vector2.INF             ## the Red Seam's glow in the seam room's far wall (floor 2)
var seam_dir := Vector2.ZERO           ## which way the seam's wall faces out of the room
var hoists: Array = []                 ## Vector2: each shaft's middle (the hoist's foot; dressing)
var unique_room := -1                  ## the room the floor's named unique waits in
var event_room := -1                   ## the room the floor's event is in (floor 1: the sealed cutters)

func _init(floor_id := "ice_mine_1") -> void:
	super(floor_id, ICE_FLOORS, ICE_SET)
	var rooms: Array = gen.rooms
	# The pillars the base made stand for roof-ice; the furniture is added beside them.
	for ob: Dictionary in obstacles:
		ob.model = "ice_pillar"
		ob.size = ICE_PILLAR
	for r: Dictionary in rooms:
		for f: Array in FURNITURE.get(str(r.prefab), []):
			obstacles.append({"model": f[0], "at": (r.at as Vector2) + Vector2(f[1], f[2]), "rot": 0.0, "scale": 1.0,
					"size": BLOCK if f[0] == "block_stack" else TIMBER})
		if str(r.prefab) == "shaft":
			hoists.append(r.at)
	# Lanterns: fewer and colder than the barrow's torches (one on each long wall of a room).
	lanterns_at = torches
	torches = []
	var end: Dictionary = rooms[gen.end]
	if waypoint != Vector2.INF:
		# The store is a small room: the waypoint stands a little nearer its middle than the Barrows' does, so the stone
		# ring is touched from every side (test_solids).
		var c: Vector2 = rooms[gen.start].at
		waypoint = c + (waypoint - c) * 0.8
	if str(floor_data.down) == "":
		# Floor 2: no way down. The Red Seam is in the far wall of the last room (away from where you come in), with
		# Mother Seamfast before it and the chest beside it.
		places = places.filter(func(p: Dictionary) -> bool: return str(p.kind) == "stair_up")
		var came: Vector2 = rooms[int(end.parent)].at
		seam_dir = ((end.at as Vector2) - came).normalized()
		var h: Vector2 = (end.size as Vector2) * 0.5
		seam_at = (end.at as Vector2) + seam_dir * (absf(seam_dir.x) * h.x + absf(seam_dir.y) * h.y - 0.4)
		var side := Vector2(-seam_dir.y, seam_dir.x)
		caches = [{"id": "red_seam", "at": seam_at - seam_dir * 3.0 + side * 3.5}]
		unique_room = int(gen.end)
	else:
		# Floor 1: Splitmaul waits halfway down the way from the stair to the stair down.
		# Floor 1: Splitmaul waits in a hall halfway down the way from the stair to the stair down (the hall on that way
		# nearest its middle; any room there if the way has no hall).
		var path: Array = gen.path
		var mid := path.size() / 2
		unique_room = -1
		for k in range(1, path.size() - 1):
			var ri := int(path[k])
			if str(rooms[ri].prefab) == "hall" and (unique_room < 0 or absi(k - mid) < absi(path.find(unique_room) - mid)):
				unique_room = ri
		if unique_room < 0:
			unique_room = int(path[mid])
		if unique_room == int(gen.start) or unique_room == int(gen.end):
			unique_room = int(end.parent)
	if floor_data.has("event"):
		_place_event(str(floor_data.event))

## C1 (Tim's playtest, 2026-12-03: "there should be an event with a loot chest" in floor 1's far dead end): the floor's
## event goes in the deepest dead end off the way down (a room with no rooms below it, not a stair room, not the
## unique's). In a cutting its frozen cutters stand along the gallery's middle, between the block stacks; elsewhere on
## the template's ring.
func _place_event(event_id: String) -> void:
	var rooms: Array = gen.rooms
	var has_child := {}
	for l: Array in gen.links:
		has_child[int(l[0])] = true
	var pick := -1
	for i in rooms.size():
		if has_child.has(i) or i == int(gen.start) or i == int(gen.end) or i == unique_room:
			continue
		if pick < 0 or int(rooms[i].depth) > int(rooms[pick].depth):
			pick = i
	if pick < 0:
		return
	event_room = pick
	var r: Dictionary = rooms[pick]
	var c: Vector2 = r.at
	event = {"id": event_id, "at": c}
	if str(r.prefab) == "cutting":
		event["targets"] = [c + Vector2(-10.0, 0.0), c + Vector2(0.0, -1.5), c + Vector2(10.0, 0.0)]
		# World events (2026-12-03): the start stone (a lantern on a crate) stands between the first two cutters, 5 m
		# or more from every block of ice, so a click on the ice never starts the event and the start never thaws.
		event["start"] = c + Vector2(-5.0, 1.5)

## §4.2: 80 trash and the floor's named unique. The Barrows' rule (a pack in every room but the stair rooms, a swarm in
## every third, laps until the total is met exactly), with Rime-Callers joining every other Leeched pack and the unique
## in its own room (`unique_room`).
func packs(zone: Dictionary, rules: Dictionary) -> Array:
	var out: Array = super(zone, rules)
	var rooms: Array = gen.rooms
	var leeched := 0
	for p: Dictionary in out:
		var mix: Dictionary = p.mix
		if str(p.variant) == "unique":
			var r: Dictionary = rooms[unique_room]
			var toward := Vector2.ZERO if seam_at == Vector2.INF else seam_dir * 4.0
			p.at = (r.at as Vector2) + (toward if toward != Vector2.ZERO else Vector2(0, 3.0))
			p.affixes = _known(p.affixes, rules)
			p.minion_affix = p.affixes[0]
			continue
		if mix.has("hollowed"):
			leeched += 1
			var n := int(mix.hollowed)
			if leeched % CALLER_EVERY == 0 and n > 3:
				var callers := 1 + (leeched / CALLER_EVERY) % 2
				mix["hollowed"] = n - callers
				mix["rime_caller"] = callers
	return out

## An affix the plan gives a unique that is not built yet (Rime-Trail comes with C1's S0) falls back to Heatless.
static func _known(affixes: Array, rules: Dictionary) -> Array:
	var built: Array = rules.get("affixes_built", [])
	var out := []
	for a: String in affixes:
		out.append(a if built.is_empty() or built.has(a) else "heatless")
	return out

func quiet_spots() -> Array:
	var out: Array = [[stair_up, 10.0]]
	if str(floor_data.down) != "":
		out.append([stair_down, 10.0])
	if waypoint != Vector2.INF:
		out.append([waypoint, 6.0])
	return out
