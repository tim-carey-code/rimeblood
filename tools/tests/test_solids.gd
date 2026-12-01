extends "res://tools/tests/test_base_m4a.gd"
## Nothing solid can be walked through (owner bug 2026-11-30, "the hero can walk through buildings"): in every zone (the
## town, the road, the wood, the mill, the three Barrows floors, the Gnawing Hall, the four cellars) and M2's square, no
## solid-looking piece the dressing draws stands on the navmesh, and every layout prop's footprint (as drawn: a road
## pine's canopy, not its old trunk) is off it (tools/audit/audit_solids.gd, which found 62 such places before the fix);
## every start, spawn, edge landing, door, chest, person, the town portal's spot and the waypoint's touch spot is still
## on it; click-to-move goes round a longhouse and a road pine, never through; a chasing Hollowed goes round the pine
## too (the crowd keeps to the navmesh). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_solids.tscn
## timeout: 420

const AUDIT := preload("res://tools/audit/audit_solids.gd")

func _init() -> void:
	watchdog_s = 400.0

func nav(w: Node3D, p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, p)

func on_nav(w: Node3D, p: Vector3, tol := 1.0) -> bool:
	var q := nav(w, p)
	return Vector2(q.x - p.x, q.z - p.z).length() <= tol

func load_zone(w: Overworld, zid: String) -> Zone:
	var z := w._switch_to(zid)
	z.finish_dressing()
	w.put_hero(z.start_point())
	await w.navigation_ready()
	await frames(5)
	return z

func run() -> void:
	var w := await make_world()
	w.player.god = true
	for zid: String in AUDIT.ZONES:
		var z := await load_zone(w, zid)
		var off: Array = AUDIT.offenders(w, z) + AUDIT.layout_offenders(w, z)
		check(off.is_empty(), "%s: nothing solid stands on the navmesh (%s)" % [zid, ", ".join(off.map(func(o: Dictionary) -> String: return str(o.name)))])
		_markers(w, z)
	await _house_detour(w)
	await _pine_detour(w)
	w.queue_free()
	await frames(5)
	var sq: Square = load("res://scenes/main/square.tscn").instantiate()
	sq.auto_spawn = false
	sq.save_enabled = false
	sq.load_on_start = false
	add_child(sq)
	await sq.navigation_ready()
	await frames(10)
	var so: Array = AUDIT.offenders(sq, sq, "square").filter(func(o: Dictionary) -> bool: return not str(o.name).begins_with("Player/"))
	check(so.is_empty(), "M2's square: nothing solid stands on the navmesh (%d)" % so.size())
	sq.queue_free()
	await frames(2)

## Every place a hero, a pack or a landing needs stays on the navmesh (none ended up inside a new collider).
func _markers(w: Overworld, z: Zone) -> void:
	var bad: Array[String] = []
	if not on_nav(w, z.start_point()):
		bad.append("Start")
	for m in z.places():
		var p := m.global_position
		match str(m.name):
			"Waypoint": p = waypoint_spot(p)
			"Fire": p += Vector3(0, 0, 2.2)
			"Mill Fire": p += Vector3(0, 0, 2.6)
		if not on_nav(w, p, 1.6):
			bad.append(str(m.name))
	for m in z.spawn_markers():
		if not on_nav(w, m.global_position):
			bad.append(m.name)
	for e in z.edge_markers():
		var a := z.layout.arrival(e.name)
		if not on_nav(w, Vector3(a.x, 0, a.y)):
			bad.append("edge " + e.name)
	if w.portal.is_town_zone(z) or z.is_town():
		if not on_nav(w, w.portal.town_spot(z), 0.6):
			bad.append("town portal spot")
	check(bad.is_empty(), "%s: every start, place, spawn and landing is still on the navmesh (%s)" % [z.zone_id, ", ".join(bad)])
	var wp := z.waypoint_point()
	if wp != Vector3.INF:
		var worst := 0.0
		for k in 10:
			var q := nav(w, wp + Vector3(cos(TAU * k / 10.0), 0, sin(TAU * k / 10.0)) * 3.0)
			worst = maxf(worst, Vector2(q.x - wp.x, q.z - wp.z).length())
		check(worst <= Overworld.WAYPOINT_TOUCH, "%s: the waypoint is touched from every side of its stone ring (farthest standing spot %.2f m, reach %.1f m)" % [z.zone_id, worst, Overworld.WAYPOINT_TOUCH])

## Click-to-move from one side of a longhouse to the other goes round it.
func _house_detour(w: Overworld) -> void:
	var z := await load_zone(w, "saltwick")
	var consts: Dictionary = (z.layout.get_script() as Script).get_script_constant_map()
	var h: Array = consts.HOUSES[0]
	var r := Rect2(float(h[1]), float(h[2]), float(h[3]) * ZoneLayout.CELL, float(h[4]) * ZoneLayout.CELL)
	var c := r.get_center()
	var a := nav(w, Vector3(c.x - r.size.x * 0.5 - 2.5, 0, c.y))
	var b := nav(w, Vector3(c.x + r.size.x * 0.5 + 2.5, 0, c.y))
	var inside := await _walk(w, a, b, func(p: Vector2) -> bool: return r.grow(-0.05).has_point(p))
	var end := w.player.global_position
	check(not inside and Vector2(end.x - b.x, end.z - b.z).length() < 1.5, "a click across %s takes the hero round it, never inside its walls" % h[0])

## The same past a road pine (its canopy is solid now), and a chasing Hollowed goes round it as well.
func _pine_detour(w: Overworld) -> void:
	var z := await load_zone(w, "drift_road")
	var pine: Dictionary = {}
	for o: Dictionary in z.layout.obstacles:
		if o.get("road_pine", false):
			pine = o
			break
	check(not pine.is_empty(), "(setup) Drift Road has road pines")
	var at: Vector2 = pine.at
	var r := float(pine.solid_r)
	var dir := Vector2.RIGHT
	var a := nav(w, Vector3(at.x - dir.x * (r + 3.0), 0, at.y - dir.y * (r + 3.0)))
	var b := nav(w, Vector3(at.x + dir.x * (r + 3.0), 0, at.y + dir.y * (r + 3.0)))
	var near := [INF]
	var inside := await _walk(w, a, b, func(p: Vector2) -> bool:
		near[0] = minf(near[0], p.distance_to(at))
		return p.distance_to(at) < r - 0.05)
	check(not inside, "a click past a road pine goes round its canopy (closest %.2f m, canopy %.2f m)" % [near[0], r])
	# A Hollowed on the far side chases the hero round it.
	w.crowd.clear_hostiles()
	w.put_hero(a)
	var e := w.crowd.spawn_enemy(load("res://data/enemies/hollowed.tres"), w.crowd.ground(b), {"level": 1, "aggro": true})
	var closest := INF
	for i in 360:
		await frames(1)
		if not is_instance_valid(e) or not e.alive:
			break
		closest = minf(closest, Vector2(e.global_position.x, e.global_position.z).distance_to(at))
	check(closest >= r - 0.05, "a chasing Hollowed goes round the pine too (closest %.2f m, canopy %.2f m)" % [closest, r])
	w.crowd.clear_hostiles()

## Click-to-moves from a to b; true if `bad` held for any frame's position.
func _walk(w: Overworld, a: Vector3, b: Vector3, bad: Callable) -> bool:
	w.put_hero(a)
	await frames(3)
	w.player.move_to(b)
	var hit := false
	for i in 600:
		await frames(1)
		var p := Vector2(w.player.global_position.x, w.player.global_position.z)
		if bad.call(p):
			hit = true
		if Vector2(w.player.global_position.x - b.x, w.player.global_position.z - b.z).length() < 0.6:
			break
	return hit
