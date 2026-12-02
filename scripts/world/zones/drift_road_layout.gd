extends ZoneLayout
## Drift Road (GAME_PLAN.md §2, levels 1-3; M4e layout, roadmap M4E_REGION1_PLAN.md §3.2): the coast road from Saltwick's
## gate to the bridge into Blackpine Wood, about 490 m, turning up to about 40° so the stick does not push one way. The
## sea ice lies far below on the left (the -x side, a drop), pines and rocks on the right. Along it:
## - the Gate road (14-16 m) with a champion pack at its first bend, and the Salting Shed spur (right, 26 m) to cellar 1;
## - the Wreck Fork: the upper road (main) or the Shore path, a loop past the black-rock bluff (an island) and the
##   drowned longhouses, with a hound champion pack; they rejoin at the Whale Strand, a wide clearing with the waypoint;
## - Cairn Head (left, a dead end on a headland over the sea): Keep the Cairn Lit;
## - the Drifts, a 14 m choke with a champion pack, and the Drovers' Camp (right, a dead end): the unique, cellar 2;
## - two more bends to the bridge. The edges (the gate at (23, -36), the bridge at (-34, -480)) do not move.
## Trash: main road 105, shore 25, Drovers' Camp 12, Salting Shed 8 (§7's 150; §2 rule 7: about 70% on the main road).

const GATE := [[23.0, -28.0, 4.0], [23.0, -36.0, 4.0], [23.0, -44.0, 4.0]]
const BRIDGE := [[-33.0, -472.0, 4.5], [-34.0, -480.0, 4.5], [-35.0, -488.0, 4.5]]
## The coast as the plan's map draws it (roadmap m4e-maps/drift_road.svg): the sea ice below it, to the left.
const COAST := [Vector2(9, 40), Vector2(10, -60), Vector2(4, -100), Vector2(-4, -122), Vector2(-17, -146), Vector2(-31, -168),
		Vector2(-38, -200), Vector2(-34, -230), Vector2(-22, -248), Vector2(-30, -268), Vector2(-34, -290), Vector2(-58, -300),
		Vector2(-62, -326), Vector2(-28, -336), Vector2(-24, -350), Vector2(-25, -380), Vector2(-31, -405), Vector2(-36, -430),
		Vector2(-45, -455), Vector2(-50, -470), Vector2(-54, -520)]

func _init() -> void:
	id = "drift_road"
	kind = "outdoor"
	mood = "coast"
	seed_value = 4101
	centre = GATE.duplicate(true) + [
		[24.0, -58.0, 7.0], [30.0, -78.0, 7.5], [24.0, -98.0, 8.0], [11.0, -118.0, 8.0], [8.0, -140.0, 9.0],
		[18.0, -165.0, 8.5], [22.0, -192.0, 8.5], [13.0, -216.0, 11.0], [5.0, -234.0, 12.0], [-3.0, -252.0, 11.0],
		[-13.0, -271.0, 9.0], [-10.0, -296.0, 9.0], [1.0, -318.0, 8.0], [0.0, -338.0, 7.0], [-12.0, -357.0, 7.0],
		[-12.0, -376.0, 8.0], [-7.0, -398.0, 8.5], [-16.0, -420.0, 8.5], [-27.0, -444.0, 8.0], [-30.0, -460.0, 6.0],
	] + BRIDGE.duplicate(true)
	paths = [
		{"id": "shore", "kind": "loop", "trash": 25,
				"centre": [[8.0, -140.0, 5.0], [-6.0, -152.0, 5.0], [-19.0, -172.0, 5.0], [-25.0, -200.0, 5.0], [-21.0, -224.0, 5.0], [-6.0, -240.0, 5.0], [1.0, -244.0, 5.0]]},
		{"id": "salting_shed", "kind": "spur", "trash": 8, "centre": [[27.0, -92.0, 4.5], [40.0, -98.0, 4.5], [52.0, -102.0, 4.5]]},
		{"id": "cairn_head", "kind": "spur", "trash": 0, "centre": [[-10.0, -296.0, 5.0], [-24.0, -304.0, 5.0], [-36.0, -312.0, 5.0]]},
		{"id": "drovers_camp", "kind": "spur", "trash": 12, "centre": [[-10.0, -378.0, 5.0], [6.0, -384.0, 5.0], [20.0, -390.0, 5.0]]},
	]
	clearings = [
		{"at": Vector2(55.0, -103.0), "r": 7.0},       # the Salting Shed's yard
		{"at": Vector2(4.0, -230.0), "r": 14.0},       # the Whale Strand (~28 m)
		{"at": Vector2(-43.0, -315.0), "r": 12.0},     # Cairn Head (~24 m)
		{"at": Vector2(25.0, -392.0), "r": 10.0},      # the Drovers' Camp
	]
	island_margin = 2.0
	elites = [
		{"variant": "champion", "at": Vector2(11.0, -124.0)},                                # the Gate road's first bend
		{"variant": "champion", "at": Vector2(-24.0, -196.0), "family": "frostjaw_hound"},   # the Shore path
		{"variant": "champion", "at": Vector2(-7.0, -349.0)},                                # the Drifts
		{"variant": "unique", "at": Vector2(24.0, -391.0)},                                  # the Drovers' Camp
	]
	# M4e S8 (D6): the caches at the Salting Shed and by the drowned longhouses on the shore path.
	caches = [{"id": "salting_shed", "at": Vector2(53.0, -98.0)}, {"id": "drowned_longhouse", "at": Vector2(-22.0, -176.0)}]
	merge_paths()
	# The sea: everything beyond the coast, kept 3 m clear of the walk (the black rock lip stands there).
	var sea := PackedVector2Array(COAST)
	sea.append(Vector2(-160, -520))
	sea.append(Vector2(-160, 40))
	var clear := S._largest(S.offset(walk, 3.0))
	for q: PackedVector2Array in Geometry2D.clip_polygons(sea, clear):
		if not Geometry2D.is_polygon_clockwise(q) and absf(S.area(q)) > 50.0:
			drops.append({"kind": "sea", "poly": q})
	edges = [
		{"id": "saltwick_gate", "to": "saltwick", "at": Vector2(23, -36), "out": Vector2(0, 1), "half": 4.0, "kind": "gate"},
		{"id": "drift_bridge", "to": "blackpine", "at": Vector2(-34, -480), "out": Vector2(-1, -8).normalized(), "half": 4.5, "kind": "bridge"},
	]
	waypoint = Vector2(12.0, -226.0)
	hero_start = Vector2(9.0, -223.0)
	cellar_doors = [
		{"id": "cellar_drift_1", "at": Vector2(59.0, -103.0), "out": Vector2(1, 0)},      # in the Salting Shed
		{"id": "cellar_drift_2", "at": Vector2(32.0, -392.0), "out": Vector2(1, 0)},      # the Drovers' ice-house
	]
	event = {"id": "keep_the_cairn_lit", "at": Vector2(-43.0, -315.0)}
	tree_count = 260
	tree_spacing = 4.0
	near_tree_count = 170
	near_tree_far = 10.0
	near_tree_spacing = 3.4
	rock_count = 150
	sea_side = 1
	# Wrecked sledges on the road (colliders: walk round them) and a few rocks; drifts are looks only. Elites and
	# packs keep their fight room: no collider near them.
	var spots := S.inside(seed_value + 3, walk, 26, 3.0, 9.0, _keep_clear() + keep_off_corners(), islands)
	for i in spots.size():
		var s: Array = spots[i]
		if i % 3 == 0:
			obstacles.append({"model": "sledge", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 1.0, "size": Vector3(1.6, 1.0, 3.4)})
		elif i % 3 == 1:
			obstacles.append({"model": "nature/rock_largeA", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 1.4, "size": Vector3(2.2, 1.6, 2.2)})
		else:
			drifts.append([s[0], s[1], s[2], s[3]])
	for s: Array in S.inside(seed_value + 5, walk, 30, 1.0, 6.0, _keep_clear(), islands):
		drifts.append(s)
	# The Drifts: snow banks along both sides of the choke (looks only).
	for k in 6:
		var at: Array = S.at_distance(centre, S.distance_along(centre, Vector2(0.0, -338.0)) - 14.0 + k * 6.0)
		var side := Vector2(-(at[1] as Vector2).y, (at[1] as Vector2).x)
		for sgn: float in [-1.0, 1.0]:
			var p: Vector2 = (at[0] as Vector2) + side * sgn * (float(at[2]) - 1.2)
			drifts.append([p.x, p.y, atan2(side.y, side.x), 0.9])
	add_road_pines(44, 41, _keep_clear(), true)
	# M4e coast props (§2's coast of whale ribs and salt-crusted boats; the owner's Meshy props): two boats hauled up on the
	# Shore path's sea side by the drowned longhouses and one by the Salting Shed (just off the walk's edge), and whale bones
	# strewn on the Whale Strand round the waypoint (the whalers' strand; low, walked round). All with colliders.
	ai_props = [
		edge_prop("boat_upturned", Vector2(-22.0, -180.0), 1.6),
		edge_prop("boat_upturned", Vector2(-27.0, -207.0), 1.7, deg_to_rad(176.0)),
		edge_prop("boat_upturned", Vector2(57.0, -108.0), 1.8, deg_to_rad(10.0)),
		{"id": "whale_vertebra", "at": Vector2(3.0, -233.0), "rot": 0.5},
		{"id": "whale_vertebra", "at": Vector2(1.0, -228.5), "rot": -0.9, "scale": 0.9},
		{"id": "whale_vertebra", "at": Vector2(6.5, -237.0), "rot": 1.4, "scale": 1.1},
		edge_prop("whale_vertebra", Vector2(-20.0, -190.0), 0.8, 2.2),
	]

func _keep_clear() -> Array:
	var out := []
	for e: Dictionary in edges:
		out.append([e.at, 14.0])
	out.append([waypoint, 6.0])
	for c: Dictionary in cellar_doors:
		out.append([c.at, 5.0])
	out.append([event.at, 12.0])
	for e: Dictionary in elites:
		out.append([e.at, 7.0])
	return out
