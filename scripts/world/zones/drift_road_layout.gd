extends ZoneLayout
## Drift Road (GAME_PLAN.md §2, levels 1-3): a coast road of drifts and wrecked sledges, about 450 m from Saltwick's
## gate to the bridge into Blackpine Wood. The sea ice and black rock lie below on its right (the -x side); pines
## and rocks on its left. Two cellars, the Keep the Cairn Lit clearing, the waypoint half way.

const GATE := [[23.0, -28.0, 4.0], [23.0, -36.0, 4.0], [23.0, -44.0, 4.0]]
const BRIDGE := [[-33.0, -472.0, 4.5], [-34.0, -480.0, 4.5], [-35.0, -488.0, 4.5]]

func _init() -> void:
	id = "drift_road"
	kind = "outdoor"
	mood = "coast"
	seed_value = 4101
	centre = GATE.duplicate(true) + [
		[22.0, -54.0, 9.0], [17.0, -80.0, 11.0], [7.0, -120.0, 12.0], [2.0, -160.0, 11.0], [8.0, -200.0, 12.0],
		[2.0, -238.0, 18.0], [-4.0, -262.0, 13.0], [-12.0, -285.0, 12.0], [-16.0, -320.0, 11.0], [-8.0, -360.0, 12.0],
		[-14.0, -400.0, 12.0], [-24.0, -435.0, 10.0], [-31.0, -460.0, 6.0],
	] + BRIDGE.duplicate(true)
	walk = S.corridor(centre)
	shoulder = S.corridor(centre, 30.0)
	edges = [
		{"id": "saltwick_gate", "to": "saltwick", "at": Vector2(23, -36), "out": Vector2(0, 1), "half": 4.0, "kind": "gate"},
		{"id": "drift_bridge", "to": "blackpine", "at": Vector2(-34, -480), "out": Vector2(-1, -8).normalized(), "half": 4.5, "kind": "bridge"},
	]
	waypoint = Vector2(10.0, -196.0)
	hero_start = Vector2(7.0, -193.0)
	cellar_doors = [
		{"id": "cellar_drift_1", "at": Vector2(25.0, -80.0), "out": Vector2(1, 0)},
		{"id": "cellar_drift_2", "at": Vector2(-8.0, -318.0), "out": Vector2(1, 0)},
	]
	event = {"id": "keep_the_cairn_lit", "at": Vector2(2.0, -238.0)}
	tree_count = 260
	tree_spacing = 4.0
	near_tree_count = 170
	near_tree_far = 10.0
	near_tree_spacing = 3.4
	rock_count = 150
	sea_side = 1
	# Wrecked sledges on the road (colliders: walk round them) and a few rocks; drifts are looks only.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var spots := S.inside(seed_value + 3, walk, 26, 3.0, 9.0, _keep_clear())
	for i in spots.size():
		var s: Array = spots[i]
		if i % 3 == 0:
			obstacles.append({"model": "sledge", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 1.0, "size": Vector3(1.6, 1.0, 3.4)})
		elif i % 3 == 1:
			obstacles.append({"model": "nature/rock_largeA", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 1.4, "size": Vector3(2.2, 1.6, 2.2)})
		else:
			drifts.append([s[0], s[1], s[2], s[3]])
	for s: Array in S.inside(seed_value + 5, walk, 30, 1.0, 6.0, _keep_clear()):
		drifts.append(s)
	add_road_pines(36, 41, _keep_clear(), true)

func _keep_clear() -> Array:
	var out := []
	for e: Dictionary in edges:
		out.append([e.at, 14.0])
	out.append([waypoint, 6.0])
	for c: Dictionary in cellar_doors:
		out.append([c.at, 5.0])
	out.append([event.at, 12.0])
	return out
