extends "res://tools/tests/test_base_m4a.gd"
const SQUARE_BASE := preload("res://tools/tests/test_base_m2.gd")
## Walk-through audit (owner bug 2026-11-30, "the hero can walk through buildings"): loads every zone as the game does,
## dresses it in full, and lists every solid-looking thing it draws (a mesh or multimesh instance at least MIN_H tall and
## MIN_W wide) whose footprint stands on the zone's navmesh, i.e. that the hero, enemies and Thralls can walk into.
## Prints one AUDIT line per offender and a summary per zone; exits 0. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/audit/audit_solids.tscn
## timeout: 300

const ZONES := ["saltwick", "drift_road", "blackpine", "frostgate_mill", "barrows_1", "barrows_2", "barrows_3", "gnawing_hall",
	"cellar_drift_1", "cellar_drift_2", "cellar_blackpine_1", "cellar_blackpine_2", "falls_road", "cellar_falls_1", "ice_mine_1", "ice_mine_2"]
const MIN_H := 1.0
const MIN_W := 0.8
const SKIP := ["Ground", "Floor", "Snow", "Sea", "Drift", "Stream", "Backdrop", "Cliff", "Sky", "Fog", "Glow", "Light", "Beam", "Flames", "Smoke", "Ice", "Banner", "Cloth",
	# perf/world-frames: pines, rocks and the road's props are merged into one mesh per 24 m cell; a cell is not one prop.
	# Those props are checked from the layout they are drawn from (layout_offenders).
	"/Trees_", "/Rocks_", "/Road_", "/Walls_",
	# M4e: an island's rocks are merged per cell too; the island itself is checked from the layout (layout_offenders).
	"/Island_",
	# M4e: guide-rope posts and lantern posts (thin, merged into one mesh) stand just outside the walk; checked from the
	# layout (layout_offenders).
	"/Posts", "LanternGlass",
	# M4e S7: Saltwick's whale-rib arch spans the gate lane overhead; its feet are checked from the layout.
	"/WhaleGate"]
## Allowed on the navmesh on purpose: the town's people, and Saltwick's gate posts (the gate's opening is the way out).
const ALLOWED := ["Brannoc/", "Tova/", "Hessa/", "Edda/", "Edge_saltwick_gate/"]

## The layout's solid props (what the merged cells draw): each one's middle and a ring round it at 60% of its footprint
## must be off the navmesh. [{zone, name, centre}]
static func layout_offenders(w: Node3D, z: Zone) -> Array:
	var out: Array = []
	var map := w.get_world_3d().navigation_map
	var lay: ZoneLayout = z.layout
	for i in lay.obstacles.size():
		var o: Dictionary = lay.obstacles[i]
		var size: Vector3 = o.size
		if size == Vector3.ZERO:
			continue
		# The footprint as drawn, not as the collider says: a road pine's canopy foot is about 0.28 x its model scale.
		var r := clampf(0.28 * float(o.scale), 1.0, 1.4) if o.get("road_pine", false) else minf(size.x, size.z) * 0.5
		var at: Vector2 = o.at
		var samples: Array[Vector2] = [at]
		for k in 6:
			samples.append(at + Vector2.from_angle(TAU * k / 6.0) * r * 0.8)
		for s2: Vector2 in samples:
			var p := Vector3(s2.x, 0.0, s2.y)
			var q := NavigationServer3D.map_get_closest_point(map, p)
			if Vector2(q.x - p.x, q.z - p.z).length() < 0.15:
				out.append({"zone": z.zone_id, "name": "obstacle %d (%s)" % [i, o.get("model", "")], "centre": p})
				break
	# M4e: an island (solid rock inside the walk, walled round): its rocks stand inside it, so no point 1 m in from its
	# edge may be on the navmesh.
	const S := preload("res://scripts/world/zones/zone_shape.gd")
	for k in lay.islands.size():
		var inner: PackedVector2Array = S._largest(S.offset(S.ccw(lay.islands[k]), -1.0))
		for v: Vector2 in inner:
			var p := Vector3(v.x, 0.0, v.y)
			var q := NavigationServer3D.map_get_closest_point(map, p)
			if Vector2(q.x - p.x, q.z - p.z).length() < 0.15:
				out.append({"zone": z.zone_id, "name": "island %d at %s" % [k, str(v)], "centre": p})
				break
	# M4e S7: the whale-rib gate's feet stand off the walkable ground (the arch passes overhead).
	var consts: Dictionary = (lay.get_script() as Script).get_script_constant_map()
	for f: Vector2 in consts.get("WHALE_GATE_FEET", []):
		var p := Vector3(f.x, 0.0, f.y)
		var q := NavigationServer3D.map_get_closest_point(map, p)
		if Vector2(q.x - p.x, q.z - p.z).length() < 0.6:
			out.append({"zone": z.zone_id, "name": "whale rib foot at %s" % str(f), "centre": p})
	# M4e town dressing: each solid Meshy prop's middle and a ring at 80% of its footprint are off the navmesh (its
	# collider cut it out), however low it stands (a chest, a whale bone).
	const AI_PROPS := preload("res://scripts/world/ai_props.gd")
	for i in lay.ai_props.size():
		var ap: Dictionary = lay.ai_props[i]
		if not ap.get("solid", true):
			continue
		var at: Vector2 = ap.at
		var r := AI_PROPS.footprint_r(ap)
		var samples: Array[Vector2] = [at]
		for k in 6:
			samples.append(at + Vector2.from_angle(TAU * k / 6.0) * r * 0.8)
		for s2: Vector2 in samples:
			var p := Vector3(s2.x, 0.0, s2.y)
			var q := NavigationServer3D.map_get_closest_point(map, p)
			if Vector2(q.x - p.x, q.z - p.z).length() < 0.15:
				out.append({"zone": z.zone_id, "name": "Meshy prop %d (%s)" % [i, ap.id], "centre": p})
				break
	# M4e: guide-rope posts and junction lanterns stand just off the walkable ground.
	for p2: Vector2 in lay.guide_posts() + lay.lantern_spots():
		var p := Vector3(p2.x, 0.0, p2.y)
		var q := NavigationServer3D.map_get_closest_point(map, p)
		if Vector2(q.x - p.x, q.z - p.z).length() < 0.15:
			out.append({"zone": z.zone_id, "name": "post at %s" % str(p2), "centre": p})
	return out

func _init() -> void:
	watchdog_s = 290.0

## [{zone, name, centre (Vector3), size (Vector3), on (samples on the navmesh)}]
static func offenders(w: Node3D, z: Node, zone_id := "") -> Array:
	var out: Array = []
	var map := w.get_world_3d().navigation_map
	var items: Array = []    ## [name, AABB]
	if zone_id == "":
		zone_id = str(z.get("zone_id"))
	for n in z.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree() or SKIP.any(func(s: String) -> bool: return String(gi.get_path()).contains(s)) \
				or ALLOWED.any(func(s: String) -> bool: return String(z.get_path_to(gi)).begins_with(s) or String(z.get_path_to(gi)).contains("/" + s)):
			continue
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
			items.append([String(z.get_path_to(gi)), (gi as MeshInstance3D).get_aabb(), gi.global_transform])
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh and (gi as MultiMeshInstance3D).multimesh.mesh:
			var mm := (gi as MultiMeshInstance3D).multimesh
			var mb := mm.mesh.get_aabb()
			for i in mm.instance_count:
				items.append(["%s#%d" % [z.get_path_to(gi), i], mb, gi.global_transform * mm.get_instance_transform(i)])
	for it: Array in items:
		var t: Transform3D = it[2]
		var b: AABB = t * (it[1] as AABB)
		if b.size.y < MIN_H or maxf(b.size.x, b.size.z) < MIN_W:
			continue
		var on := on_nav_local(map, it[1], t)
		if on.x >= 2:
			out.append({"zone": zone_id, "name": it[0], "centre": b.get_center(), "size": b.size, "on": on.x, "of": on.y})
	return out

## As on_nav_share, sampling inside the mesh's own (rotated, scaled) box: a diagonal wall is not its whole AABB.
static func on_nav_local(map: RID, lb: AABB, t: Transform3D) -> Vector2i:
	var sc := t.basis.get_scale()
	var shrink := Vector3(0.5 / maxf(sc.x, 0.001), 0.0, 0.5 / maxf(sc.z, 0.001))
	var lo := lb.position + shrink
	var hi := lb.end - shrink
	var on := 0
	var n := 0
	var floor_y := (t * lb.position).y
	for i in 5:
		for j in 5:
			var lx := lerpf(lo.x, hi.x, i / 4.0) if hi.x > lo.x else lb.get_center().x
			var lz := lerpf(lo.z, hi.z, j / 4.0) if hi.z > lo.z else lb.get_center().z
			var p := t * Vector3(lx, lb.get_center().y, lz)
			p.y = floor_y
			var q := NavigationServer3D.map_get_closest_point(map, p)
			n += 1
			if Vector2(q.x - p.x, q.z - p.z).length() < 0.15 and absf(q.y - p.y) < 1.5:
				on += 1
	return Vector2i(on, n)

## How many of a 5 x 5 grid over the footprint (shrunk by the agents' 0.5 m, which the navmesh keeps off any collider)
## stand on the navmesh: Vector2i(on, samples).
static func on_nav_share(map: RID, b: AABB) -> Vector2i:
	var inner := Rect2(Vector2(b.position.x, b.position.z), Vector2(b.size.x, b.size.z)).grow(-0.5)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		inner = Rect2(Vector2(b.get_center().x, b.get_center().z), Vector2.ZERO)
	var on := 0
	var n := 0
	for i in 5:
		for j in 5:
			var p2 := inner.position + inner.size * Vector2(i / 4.0, j / 4.0)
			var p := Vector3(p2.x, b.position.y, p2.y)
			var q := NavigationServer3D.map_get_closest_point(map, p)
			n += 1
			if Vector2(q.x - p.x, q.z - p.z).length() < 0.15 and absf(q.y - p.y) < 1.5:
				on += 1
	return Vector2i(on, n)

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
	var total := 0
	for zid: String in ZONES:
		var z := await load_zone(w, zid)
		var off := offenders(w, z) + layout_offenders(w, z)
		var names := {}
		for o: Dictionary in off:
			var base := str(o.name).get_slice("#", 0)
			names[base] = int(names.get(base, 0)) + 1
			print("AUDIT %s %s centre (%.1f, %.1f)" % [zid, o.name, o.centre.x, o.centre.z])
		print("AUDIT-SUM %s %d offenders: %s" % [zid, off.size(), str(names)])
		total += off.size()
	w.queue_free()
	await frames(5)
	# M2's look-test square (tools/play.sh square).
	Tuning.whiteout = false
	var sq: Square = load("res://scenes/main/square.tscn").instantiate()
	sq.auto_spawn = false
	sq.save_enabled = false
	sq.load_on_start = false
	add_child(sq)
	await sq.navigation_ready()
	await frames(10)
	var so := offenders(sq, sq, "square")
	var sn := {}
	for o: Dictionary in so:
		sn[str(o.name).get_slice("#", 0)] = true
		print("AUDIT square %s centre (%.1f, %.1f)" % [o.name, o.centre.x, o.centre.z])
	print("AUDIT-SUM square %d offenders: %s" % [so.size(), str(sn.keys())])
	total += so.size()
	sq.queue_free()
	await frames(2)
	check(true, "audit ran over %d zones and the square (%d offenders)" % [ZONES.size(), total])
