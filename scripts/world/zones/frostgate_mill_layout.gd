extends ZoneLayout
## Frostgate Mill (GAME_PLAN.md §2: a stronghold, level 7; §7: 60 trash and the Sledge-Hound, about 4 minutes): a frozen
## watermill at the end of a short climb from Blackpine Wood's pass. The climb (M4e: about 130 m, a switchback round a rock
## rib with the Millrace gorge below and the Sluice spur over it; 50 trash, the spur 10) carries the trash; it opens into the mill yard (about 40 x 60 m), where the hound waits harnessed to its
## sledge of corpses, round the mill's great fire, cold. The millrace crosses the yard frozen (walkable ice); the mill
## house and its wheel stand on the yard's east side. Kill the hound and relight the fire: the waypoint wakes, the yard
## becomes a second town (Edda the miller heals and sells draughts; a stash) and the hero gets a quest skill point.

const PASS := [[-98.5, -907.0, 4.0], [-99.0, -915.0, 4.0], [-99.5, -923.0, 4.0]]
const YARD := Vector2(-95.0, -1056.0)      ## the yard's middle: the boss's home and the leash's centre
const YARD_RADIUS := 30.0                  ## no trash pack stands within this of the yard's middle
const FIRE := Vector2(-95.0, -1080.0)      ## the mill's great fire (cold until relit)
const WHEEL := Vector2(-70.5, -1046.0)     ## the water wheel, against the mill house
const BRAZIER_FIRE_Y := 1.35               ## m: the braziers' bowls, where their flames sit once the fire is relit
const BARROW_DOOR := Vector2(-88.0, -1087.0) ## M4c: the barrow mound's door behind the fire (the Thaw Barrows)
## C1 S1: the Mill Head gate in a timber palisade behind the fire (C1_LAYOUTS.md §3.1): the edge to the Falls Road, shut
## until quest 8 (the_drag_marks) is active (C1-3). 45 m from the yard's middle, 20 m from the fire and the Barrow Door.
const MILL_HEAD := [[-104.0, -1092.0, 4.5], [-104.0, -1100.0, 4.5], [-104.0, -1108.0, 4.5]]

## The yard's edge clutter (log stacks and a broken cart by the west wall): one table for the dressing (what you see) and
## the builder (owner bug 2026-11-30: they had no colliders). [model, at, rotation, collider size].
static func yard_props() -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1077
	for k in 5:
		var p := Vector2(-115.0 + rng.randf_range(-2, 2), -1030.0 - k * 9.0)
		var cart := k == 2
		out.append(["town/cart" if cart else "nature/log_stack", p, rng.randf() * TAU, Vector3(1.7, 1.3, 3.3) if cart else Vector3(1.1, 0.9, 1.7)])
	return out

func _init() -> void:
	id = "frostgate_mill"
	kind = "stronghold"
	mood = "wood"
	seed_value = 7307
	# M4e (roadmap M4E_REGION1_PLAN.md §3.4): a switchback climb round a rock rib (two bends; the last one faces the yard,
	# so the wheel comes into view as you turn), the Millrace gorge below on the left, and the Sluice spur to a ledge
	# over it. The yard (from (-96, -1018) on) is unchanged.
	centre = PASS.duplicate(true) + [
		[-101.0, -935.0, 6.5], [-107.0, -948.0, 7.5], [-115.0, -960.0, 8.0], [-117.0, -973.0, 8.0], [-111.0, -985.0, 8.0],
		[-100.0, -993.0, 8.0], [-91.0, -1002.0, 8.5], [-89.0, -1011.0, 9.5], [-93.0, -1019.0, 12.0],
		[-95.0, -1034.0, 19.0], [-95.0, -1052.0, 21.0], [-95.0, -1068.0, 20.0], [-95.0, -1082.0, 14.0], [-95.0, -1090.0, 8.0],
	]
	paths = [
		{"id": "sluice", "kind": "spur", "trash": 10, "centre": [[-116.0, -967.0, 4.5], [-132.0, -972.0, 4.5], [-145.0, -979.0, 4.5]]},
		# C1 S1: the gate road behind the great fire to the Mill Head gate (the Falls Road), west of the Barrow Door. No
		# trash (the yard's town ground reaches 35 m; the gate stands 45 m from the yard's middle).
		{"id": "mill_head", "kind": "spur", "trash": 0, "centre": [[-100.0, -1086.0, 4.5]] + MILL_HEAD.duplicate(true)},
	]
	clearings = [{"at": Vector2(-147.0, -980.0), "r": 6.5}]    # the sluice ledge
	caches = [{"id": "sluice", "at": Vector2(-149.0, -983.0)}]  # M4e S8 (D6): on the ledge (the miller's ledger waits for the owner's words)
	shoulder_extra = 24.0
	merge_paths()
	# The rock rib inside the switchback (no path goes round it: it is the bend's inside, rock to the walk's edge).
	splat.append({"kind": "rock", "poly": PackedVector2Array([Vector2(-104, -956), Vector2(-110, -964), Vector2(-106, -976),
			Vector2(-97, -986), Vector2(-91, -985), Vector2(-96, -972)])})
	var gorge := PackedVector2Array([Vector2(-127, -925), Vector2(-131, -945), Vector2(-133, -958), Vector2(-154, -962),
			Vector2(-155, -998), Vector2(-132, -1003), Vector2(-129, -1034), Vector2(-190, -1034), Vector2(-190, -925)])
	var clear := S._largest(S.offset(walk, 3.0))
	for q: PackedVector2Array in Geometry2D.clip_polygons(gorge, clear):
		if not Geometry2D.is_polygon_clockwise(q) and absf(S.area(q)) > 50.0:
			drops.append({"kind": "gorge", "poly": q})
	lanterns = [Vector2(-116.0, -967.0), Vector2(-90.0, -1007.0)]
	edges = [
		{"id": "frostgate_pass", "to": "blackpine", "at": Vector2(-99, -915), "out": Vector2(0.5, 8).normalized(), "half": 4.0, "kind": "pass"},
		{"id": "mill_head", "to": "falls_road", "at": Vector2(-104, -1100), "out": Vector2(0, -1), "half": 4.5, "kind": "gate", "opens": "the_drag_marks"},
	]
	waypoint = Vector2(-104.0, -1077.0)
	hero_start = Vector2(-91.0, -1075.0)
	places = [
		{"kind": "mill_fire", "at": FIRE},
		{"kind": "boss", "at": YARD},
		{"kind": "stash", "at": Vector2(-84.0, -1072.0)},
		{"kind": "edda", "at": Vector2(-106.0, -1066.0)},
		# M4c: the way down into the Thaw Barrows (open once the hound is slain).
		{"kind": "barrow_door", "at": BARROW_DOOR, "to": "barrows_1", "arrive": "Start"},
	]
	# M4e town dressing (the owner's Meshy props): the stash's chest on its spot between two frozen braziers (they take
	# flame with the great fire, when the yard becomes a town). The great fire itself is the great hearth (zone_dressing.gd
	# _mill). The mill house's door faces away from the camera, so nothing stands there.
	ai_props = [
		{"id": "stash_chest", "at": Vector2(-84.0, -1072.7), "rot": deg_to_rad(180.0)},     # just behind the stash spot
		{"id": "mill_brazier", "at": Vector2(-81.0, -1073.0), "rot": 0.4},
		{"id": "mill_brazier", "at": Vector2(-87.0, -1072.4), "rot": 1.9},
	]
	tree_count = 420
	tree_spacing = 2.8
	near_tree_count = 160
	near_tree_far = 9.0
	near_tree_spacing = 2.5
	rock_count = 50
	huts = [
		["Mill", -73.0, -1062.0, 3, 4, 2, "-x", "wood"],
		["Granary", -121.5, -1046.0, 2, 2, 1, "+x", "wood"],
		["MillerHouse", -121.0, -1074.0, 2, 3, 1, "+x", "plaster"],
	]
	streams.append({"a": Vector2(-124.0, -1040.0), "b": Vector2(-66.0, -1040.0), "width": 3.5})
	# Logs and stones on the climb (walk round them); nothing in the yard, where the hound fights.
	var spots := S.inside(seed_value + 3, walk, 10, 3.0, 10.0, _keep_clear() + keep_off_corners(), islands)
	for i in spots.size():
		var s: Array = spots[i]
		if Vector2(s[0], s[1]).distance_to(YARD) < YARD_RADIUS + 4.0:
			continue
		if i % 2 == 0:
			obstacles.append({"model": "nature/log", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 3.0, "size": Vector3(3.6, 0.9, 1.0)})
		else:
			obstacles.append({"model": "nature/rock_largeA", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 2.2, "size": Vector3(1.6, 1.4, 1.6)})
	for s: Array in S.inside(seed_value + 5, walk, 10, 1.0, 8.0, _keep_clear(), islands):
		drifts.append(s)

func _keep_clear() -> Array:
	var out := []
	for e: Dictionary in edges:
		out.append([e.at, 14.0])
	out.append([waypoint, 6.0])
	out.append([FIRE, 6.0])
	out.append([BARROW_DOOR, 5.0])
	return out

## The yard stays clear of packs: only the hound fights there.
func quiet_spots() -> Array:
	var out := super.quiet_spots()
	out.append([YARD, YARD_RADIUS])
	return out

func quiet_spots_paths() -> Array:
	var out := super.quiet_spots_paths()
	out.append([YARD, YARD_RADIUS])
	return out
