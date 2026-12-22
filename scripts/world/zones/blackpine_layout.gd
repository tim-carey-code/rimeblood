extends ZoneLayout
## Blackpine Wood (GAME_PLAN.md §2, levels 4-7; M4e layout, roadmap M4E_REGION1_PLAN.md §3.3): black pines close on both
## sides, about 485 m of main road from the bridge out of Drift Road to the pass up to Frostgate Mill. Along it:
## - the Stream gate (14-16 m) and the first frozen stream across the road;
## - the Fork: the Logging track (main: the logging camp, two huts, a champion) or the Stream walk (a loop beside a
##   frozen stream, a champion), round a pine stand; they rejoin at the waypoint clearing (unchanged, (-62, -676));
## - the Root cellar spur (left of the camp): unique 1 guards cellar 1's door;
## - the Hollow Pine (a loop to the left round a second pine stand): a ~30 m clearing on the lip of the Blackwater
##   Ravine, Free the Frozen round the Hollow Pine's roots, a champion on the way back;
## - the Charcoal Pit spur (right): unique 2 guards cellar 2's door;
## - two bends and a champion before the narrowing pass (the edge unchanged).
## The Whiteout zone (M4d): guide-rope posts along the main road, warm lanterns at the five junctions (rule 13).
## Trash: main 160, Stream walk 45, Hollow Pine 20, Charcoal Pit 15, Root cellar 10 (§7's 250).

const BRIDGE := [[-33.0, -472.0, 4.5], [-34.0, -480.0, 4.5], [-35.0, -488.0, 4.5]]
const PASS := [[-98.5, -907.0, 4.0], [-99.0, -915.0, 4.0], [-99.5, -923.0, 4.0]]
## The Blackwater Ravine's edge as the plan's map draws it (roadmap m4e-maps/blackpine_wood.svg): the frozen river below
## it, to the left of the Hollow Pine.
const RAVINE := [Vector2(-128, -640), Vector2(-131, -680), Vector2(-136, -700), Vector2(-134, -730), Vector2(-131, -760),
		Vector2(-136, -790), Vector2(-130, -815), Vector2(-134, -845)]

func _init() -> void:
	id = "blackpine"
	kind = "outdoor"
	mood = "wood"
	seed_value = 5203
	centre = BRIDGE.duplicate(true) + [
		[-38.0, -500.0, 7.5], [-45.0, -522.0, 7.5], [-50.0, -545.0, 8.5], [-66.0, -566.0, 9.0], [-80.0, -592.0, 10.0],
		[-75.0, -620.0, 10.0], [-61.0, -648.0, 9.0], [-62.0, -676.0, 11.0], [-74.0, -694.0, 8.5], [-72.0, -715.0, 8.5],
		[-66.0, -742.0, 8.5], [-72.0, -766.0, 8.5], [-78.0, -790.0, 8.5], [-74.0, -811.0, 8.5], [-84.0, -830.0, 8.5],
		[-95.0, -852.0, 8.5], [-92.0, -878.0, 8.0], [-97.0, -895.0, 6.0], [-98.0, -900.0, 5.0],
	] + PASS.duplicate(true)
	paths = [
		{"id": "stream_walk", "kind": "loop", "trash": 45,
				"centre": [[-50.0, -545.0, 5.0], [-38.0, -572.0, 5.0], [-33.0, -605.0, 5.0], [-38.0, -638.0, 5.0], [-50.0, -662.0, 5.0], [-58.0, -671.0, 5.0]]},
		{"id": "root_cellar", "kind": "spur", "trash": 10, "centre": [[-80.0, -593.0, 4.5], [-100.0, -592.0, 4.5], [-113.0, -588.0, 4.5]]},
		{"id": "hollow_pine", "kind": "loop", "trash": 20,
				"centre": [[-71.0, -708.0, 5.0], [-90.0, -716.0, 5.0], [-107.0, -728.0, 5.0], [-114.0, -743.0, 5.0], [-107.0, -760.0, 5.0], [-94.0, -780.0, 5.0], [-78.0, -790.0, 5.0]]},
		{"id": "charcoal_pit", "kind": "spur", "trash": 15, "centre": [[-84.0, -830.0, 5.0], [-66.0, -838.0, 5.0], [-52.0, -844.0, 5.0]]},
	]
	clearings = [
		{"at": Vector2(-116.0, -588.0), "r": 7.0},     # the root cellar
		{"at": Vector2(-117.0, -743.0), "r": 13.0},    # the Hollow Pine (~26-30 m with the loop), on the ravine's lip
		{"at": Vector2(-48.0, -846.0), "r": 8.0},      # the charcoal burners' clearing
	]
	island_margin = 2.0
	caches = [{"id": "frozen_stream", "at": Vector2(-31.0, -612.0)}]     # M4e S8 (D6): on the Stream walk
	elites = [
		{"variant": "champion", "at": Vector2(-35.0, -592.0)},                       # the Stream walk
		{"variant": "champion", "at": Vector2(-69.0, -633.0)},                       # the logging camp
		{"variant": "champion", "at": Vector2(-69.0, -755.0)},                       # the main road past the Hollow Pine
		{"variant": "champion", "at": Vector2(-101.0, -770.0)},                      # the Hollow Pine loop, on the way back
		{"variant": "champion", "at": Vector2(-93.0, -863.0)},                       # before the pass
		{"variant": "unique", "at": Vector2(-115.0, -587.0)},                        # the Root cellar
		{"variant": "unique", "at": Vector2(-52.0, -845.0)},                         # the Charcoal Pit
	]
	merge_paths()
	var ravine := PackedVector2Array(RAVINE)
	ravine.append(Vector2(-220, -845))
	ravine.append(Vector2(-220, -640))
	var clear := S._largest(S.offset(walk, 3.0))
	for q: PackedVector2Array in Geometry2D.clip_polygons(ravine, clear):
		if not Geometry2D.is_polygon_clockwise(q) and absf(S.area(q)) > 50.0:
			drops.append({"kind": "ravine", "poly": q})
	edges = [
		{"id": "drift_bridge", "to": "drift_road", "at": Vector2(-34, -480), "out": Vector2(1, 8).normalized(), "half": 4.5, "kind": "bridge"},
		{"id": "frostgate_pass", "to": "frostgate_mill", "at": Vector2(-99, -915), "out": Vector2(-0.5, -8).normalized(), "half": 4.0, "kind": "pass"},
	]
	waypoint = Vector2(-62.0, -676.0)
	hero_start = Vector2(-60.0, -672.0)
	cellar_doors = [
		{"id": "cellar_blackpine_1", "at": Vector2(-120.0, -588.0), "out": Vector2(-1, 0)},   # the root cellar hatch
		{"id": "cellar_blackpine_2", "at": Vector2(-43.0, -846.0), "out": Vector2(1, 0)},     # the charcoal kiln
	]
	event = {"id": "free_the_frozen", "at": Vector2(-116.0, -742.0), "start": Vector2(-116.0, -742.0)}
	lanterns = [Vector2(-50.0, -545.0), Vector2(-80.0, -593.0), Vector2(-62.0, -676.0), Vector2(-72.0, -712.0), Vector2(-79.0, -790.0), Vector2(-84.0, -830.0)]
	guide_rope = true
	tree_count = 950
	tree_spacing = 2.7
	near_tree_count = 320
	near_tree_far = 9.0
	near_tree_spacing = 2.4
	rock_count = 90
	huts = [
		["Hut1", -99.0, -613.0, 2, 2, 1, "+x", "wood"],     # the logging camp
		["Hut2", -97.0, -631.0, 2, 2, 1, "+x", "wood"],
	]
	# Frozen streams: across the Stream gate, beside the Stream walk (its reeds in ice), across the road by the pass.
	var gate: Array = S.at_distance(centre, 40.0)
	var gside := Vector2(-(gate[1] as Vector2).y, (gate[1] as Vector2).x)
	streams.append({"a": (gate[0] as Vector2) - gside * (float(gate[2]) + 18.0), "b": (gate[0] as Vector2) + gside * (float(gate[2]) + 18.0), "width": 4.5})
	var walk_line: Array = paths[0].centre
	for k in range(1, walk_line.size() - 1):
		var a := Vector2(walk_line[k - 1][0], walk_line[k - 1][1])
		var b := Vector2(walk_line[k][0], walk_line[k][1])
		var n := (b - a).normalized()
		var off := Vector2(-n.y, n.x) * -8.5
		streams.append({"a": a + off, "b": b + off, "width": 3.5})
	var late: Array = S.at_distance(centre, 362.0)
	var lside := Vector2(-(late[1] as Vector2).y, (late[1] as Vector2).x)
	streams.append({"a": (late[0] as Vector2) - lside * (float(late[2]) + 18.0), "b": (late[0] as Vector2) + lside * (float(late[2]) + 18.0), "width": 4.5})
	var spots := S.inside(seed_value + 3, walk, 22, 3.0, 10.0, _keep_clear() + keep_off_corners(), islands)
	for i in spots.size():
		var s: Array = spots[i]
		if i % 2 == 0:
			obstacles.append({"model": "nature/log", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 3.0, "size": Vector3(3.6, 0.9, 1.0)})
		else:
			obstacles.append({"model": "nature/tree_pineTallA", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 4.6, "size": Vector3(1.2, 4.0, 1.2)})
	for s: Array in S.inside(seed_value + 5, walk, 16, 1.0, 8.0, _keep_clear(), islands):
		drifts.append(s)
	add_road_pines(70, 41, _keep_clear())

func _keep_clear() -> Array:
	var out := []
	for e: Dictionary in edges:
		out.append([e.at, 14.0])
	out.append([waypoint, 6.0])
	for c: Dictionary in cellar_doors:
		out.append([c.at, 5.0])
	out.append([event.at, 14.0])
	for e: Dictionary in elites:
		out.append([e.at, 7.0])
	for l: Vector2 in lanterns:
		out.append([l, 4.0])
	return out
