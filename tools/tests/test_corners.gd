extends "res://tools/tests/test_base_m4a.gd"
## M4e (roadmap M4E_REGION1_PLAN.md §2 rule 4, §5.2): the corner walk-out sweep. In every zone laid out by the M4e engine,
## the hero is pressed with the left stick into each corner of the walkable ground (every bend of its edge and of its
## islands' edges that turns 25° or more within 4 m) and must then walk straight out of it: no snag corners. Uses the
## scripted stick (the same path as the real left stick, camera-relative). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_corners.tscn
## timeout: 420

const S := preload("res://scripts/world/zones/zone_shape.gd")
const PRESS_FRAMES := 24
const OUT_FRAMES := 42
const OUT_M := 2.0                    ## he must get at least this far out of the corner (about 4.5 m is free walking)

func _init() -> void:
	watchdog_s = 400.0

func run() -> void:
	var w := await make_world()
	w.player.god = true
	var zones: Array[String] = []
	for zid: String in GameData.world().zones:
		var z := GameData.zone(zid)
		# Every M4e layout, and Saltwick Hold (S7: the gate lane's corners where the bench hero once stuck).
		if str(z.get("kind", "")) in ["outdoor", "town", "stronghold"] and (Zone.layout_for(zid).multi_path() or zid == "saltwick"):
			zones.append(zid)
	check(not zones.is_empty(), "the zones laid out by the M4e engine: %s" % ", ".join(zones))
	for zid in zones:
		await _sweep(w, zid)
	w.queue_free()
	await frames(2)

## The way into the ground from an edge point: the direction (of 16) whose point 3 m out is deepest inside.
static func inward(lay: ZoneLayout, c: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_d := -INF
	for k in 16:
		var d := Vector2.from_angle(TAU * k / 16.0)
		var q := c + d * 3.0
		if not lay.on_ground(q):
			continue
		var depth := S.edge_distance(q, lay.walk)
		for isl: PackedVector2Array in lay.islands:
			depth = minf(depth, S.edge_distance(q, isl))
		if depth > best_d:
			best_d = depth
			best = d
	return best

func _stick_for(w: Overworld, dir: Vector2) -> Vector2:
	var r := w.rig.stick_to_ground(Vector2(1, 0))
	var f := w.rig.stick_to_ground(Vector2(0, 1))
	# Solve a * r + b * f = dir (xz).
	var det := r.x * f.z - r.z * f.x
	return Vector2((dir.x * f.z - dir.y * f.x) / det, (r.x * dir.y - r.z * dir.x) / det).normalized()

func _sweep(w: Overworld, zid: String) -> void:
	w.player.state.find_waypoint(zid)
	await w.travel_to(zid)
	await w.navigation_ready()
	await frames(3)
	var lay := w.current.layout
	var map := w.get_world_3d().navigation_map
	var points := []
	for c: Vector2 in S.corners(lay.walk):
		points.append(c)
	for isl: PackedVector2Array in lay.islands:
		for c: Vector2 in S.corners(isl):
			points.append(c)
	var stuck: Array[String] = []
	var tried := 0
	var tried_at: Array[Vector2] = []
	for c: Vector2 in points:
		# Not the road's overlap past an edge line (the neighbour's ground, behind a cap).
		if lay.edges.any(func(e: Dictionary) -> bool: return lay.past_edge(e, c) > -6.0):
			continue
		var n := inward(lay, c)
		if n == Vector2.ZERO:
			continue
		var start := NavigationServer3D.map_get_closest_point(map, Vector3(c.x + n.x * 1.5, 0, c.y + n.y * 1.5))
		w.crowd.clear_hostiles()
		w.put_hero(start)
		await frames(2)
		w.player.scripted_stick = _stick_for(w, -n)
		await frames(PRESS_FRAMES)
		var pressed := w.player.global_position
		w.player.scripted_stick = _stick_for(w, n)
		await frames(OUT_FRAMES)
		w.player.scripted_stick = Vector2.ZERO
		tried += 1
		tried_at.append(c)
		var got := Overworld._xz(w.player.global_position).distance_to(Overworld._xz(pressed))
		if got < OUT_M:
			stuck.append("(%.0f, %.0f) %.1f m" % [c.x, c.y, got])
	await frames(2)
	if zid == "saltwick":
		var lane := [Vector2(19, -9), Vector2(27, -9)].all(func(k: Vector2) -> bool: return tried_at.any(func(c: Vector2) -> bool: return c.distance_to(k) < 2.5))
		check(lane, "saltwick: the two chamfered corners where the gate lane meets the market are in the sweep (the bench's stuck spot)")
	check(tried >= (5 if zid == "saltwick" else 10) and stuck.is_empty(), "%s: pressed into %d corners of the ground and the islands, he walks out of every one (stuck: %s)" % [zid, tried, ", ".join(stuck)])
