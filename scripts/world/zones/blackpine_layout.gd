extends ZoneLayout
## Blackpine Wood (GAME_PLAN.md §2, levels 4-7): black pines close on both sides, frozen streams across the road
## and woodcutter huts, about 450 m from the bridge out of Drift Road to the pass towards Frostgate Mill (closed until
## M4b). Two cellars, the Free the Frozen clearing, the waypoint. It becomes the Whiteout zone in M4d: the road is
## wide enough for the Whiteout's +30% packs, and nothing here builds that rule.

const BRIDGE := [[-33.0, -472.0, 4.5], [-34.0, -480.0, 4.5], [-35.0, -488.0, 4.5]]
const PASS := [[-98.5, -907.0, 4.0], [-99.0, -915.0, 4.0], [-99.5, -923.0, 4.0]]

func _init() -> void:
	id = "blackpine"
	kind = "outdoor"
	mood = "wood"
	seed_value = 5203
	centre = BRIDGE.duplicate(true) + [
		[-38.0, -500.0, 8.0], [-50.0, -525.0, 11.0], [-60.0, -560.0, 12.0], [-58.0, -598.0, 11.0], [-48.0, -620.0, 18.0],
		[-52.0, -645.0, 12.0], [-64.0, -680.0, 11.0], [-78.0, -712.0, 12.0], [-80.0, -745.0, 11.0], [-72.0, -780.0, 12.0],
		[-78.0, -818.0, 12.0], [-90.0, -852.0, 11.0], [-96.0, -885.0, 9.0], [-98.0, -900.0, 5.0],
	] + PASS.duplicate(true)
	walk = S.corridor(centre)
	shoulder = S.corridor(centre, 26.0)
	edges = [
		{"id": "drift_bridge", "to": "drift_road", "at": Vector2(-34, -480), "out": Vector2(1, 8).normalized(), "half": 4.5, "kind": "bridge"},
		{"id": "frostgate_pass", "to": "frostgate_mill", "at": Vector2(-99, -915), "out": Vector2(-0.5, -8).normalized(), "half": 4.0, "kind": "pass", "closed": "m4b"},
	]
	waypoint = Vector2(-62.0, -676.0)
	hero_start = Vector2(-60.0, -672.0)
	cellar_doors = [
		{"id": "cellar_blackpine_1", "at": Vector2(-50.0, -562.0), "out": Vector2(1, 0)},
		{"id": "cellar_blackpine_2", "at": Vector2(-71.0, -745.0), "out": Vector2(1, 0)},
	]
	event = {"id": "free_the_frozen", "at": Vector2(-48.0, -620.0)}
	tree_count = 950
	tree_spacing = 2.7
	near_tree_count = 320
	near_tree_far = 9.0
	near_tree_spacing = 2.4
	rock_count = 90
	huts = [
		["Hut1", -80.0, -603.0, 2, 2, 1, "+x", "wood"],
		["Hut2", -37.0, -652.0, 2, 2, 1, "-x", "wood"],
		["Hut3", -99.2, -716.0, 2, 2, 1, "+x", "wood"],
		["Hut4", -63.0, -823.0, 2, 2, 1, "-x", "wood"],
	]
	for d: float in [120.0, 262.0, 380.0]:
		var at: Array = S.at_distance(centre, d)
		var side := Vector2(-(at[1] as Vector2).y, (at[1] as Vector2).x)
		streams.append({"a": (at[0] as Vector2) - side * (float(at[2]) + 18.0), "b": (at[0] as Vector2) + side * (float(at[2]) + 18.0), "width": 4.5})
	var spots := S.inside(seed_value + 3, walk, 22, 3.0, 10.0, _keep_clear())
	for i in spots.size():
		var s: Array = spots[i]
		if i % 2 == 0:
			obstacles.append({"model": "nature/log", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 3.0, "size": Vector3(3.6, 0.9, 1.0)})
		else:
			obstacles.append({"model": "nature/tree_pineTallA", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 4.6, "size": Vector3(1.2, 4.0, 1.2)})
	for s: Array in S.inside(seed_value + 5, walk, 16, 1.0, 8.0, _keep_clear()):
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
	return out
