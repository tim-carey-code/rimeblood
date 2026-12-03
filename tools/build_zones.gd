extends "res://tools/build_arena.gd"
## M4a: builds every zone scene (scenes/zones/<id>.tscn) from its layout (scripts/world/zones/*_layout.gd) and
## data/world/zones.json, and the world scene that holds them (scenes/main/world.tscn: the hero, camera, crowd,
## moon, Saltwick's fire, and an empty Zones node the game loads zones into). Per zone: a floor under the walkable
## ground, invisible walls along its edge, a cap across the road at each edge (the game opens it when the next zone
## is in), colliders for obstacles, huts and the town's houses, the baked navmesh (unreachable islands removed), a
## navigation link over each edge, and markers: packs (with their mix, variant and place along the road), the
## waypoint, cellar doors, the event, the town's people. What you see is built at run time
## (scripts/world/zone_dressing.gd). Re-run after editing a layout or the zone data:
##   godot --headless --audio-driver Dummy --path . --import
##   godot --headless --audio-driver Dummy --path . -s res://tools/build_zones.gd
## A rebuild of an unchanged layout is byte-identical (stable node ids, seeded layouts).

const WALL_HEIGHT := 4.0
const AI_PROPS := preload("res://scripts/world/ai_props.gd")
const WORLD_OUT := "res://scenes/main/world.tscn"
const DATA := "res://data/world/zones.json"

var _data: Dictionary
var _failed := false

func _build() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var zones: Dictionary = _data.zones
	for zid: String in zones:
		var z: Dictionary = zones[zid]
		var script: GDScript = load(z.layout)
		var lay: ZoneLayout = script.new(zid) if z.kind in ["cellar", "dungeon"] else script.new()
		_build_zone(zid, z, lay)
	_build_world()
	quit(1 if _failed else 0)

func _build_zone(zid: String, z: Dictionary, lay: ZoneLayout) -> void:
	var zone := Node3D.new()
	zone.name = "Zone_" + zid
	zone.set_script(load("res://scripts/world/zone.gd"))
	zone.set("zone_id", zid)
	var region := NavigationRegion3D.new()
	region.name = "NavRegion"
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.25
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	region.navigation_mesh = nm
	root.add_child(region)
	var floor_poly: PackedVector2Array = Geometry2D.offset_polygon(lay.walk, 1.5)[0]
	_floor(region, floor_poly)
	# Walls along the walkable edge; the segments at an edge's far end become its cap.
	var walk := lay.walk
	var caps := {}
	for i in walk.size():
		var a: Vector2 = walk[i]
		var b: Vector2 = walk[(i + 1) % walk.size()]
		var mid := (a + b) * 0.5
		var cap_of := ""
		for e: Dictionary in lay.edges:
			var end: Vector2 = (e.at as Vector2) + (e.out as Vector2) * ZoneLayout.OVERLAP
			if mid.distance_to(end) < float(e.half) + 1.0 and absf((b - a).normalized().dot(e.out as Vector2)) < 0.3:
				cap_of = e.id
		if cap_of != "":
			var cap := _wall(region, "Cap_" + cap_of, a, b)
			cap.set_meta("edge", cap_of)
			caps[cap_of] = true
		else:
			_wall(region, "Edge%03d" % i, a, b)
	for e: Dictionary in lay.edges:
		if not caps.has(e.id):
			push_error("build_zones: %s: no cap found for edge %s" % [zid, e.id])
			_failed = true
	# M4e: walls round each island (solid ground inside the walk; the loops go round it).
	for k in lay.islands.size():
		var isl: PackedVector2Array = lay.islands[k]
		for i in isl.size():
			var a: Vector2 = isl[i]
			var b: Vector2 = isl[(i + 1) % isl.size()]
			if a.distance_to(b) > 0.05:
				_wall(region, "Island%d_%03d" % [k, i], a, b)
	# Obstacles on the ground, huts and houses.
	for i in lay.obstacles.size():
		var o: Dictionary = lay.obstacles[i]
		var size: Vector3 = o.size
		if size == Vector3.ZERO:
			continue
		var at: Vector2 = o.at
		if o.has("solid_r"):
			_post(region, "Obstacle%02d" % i, at, float(o.solid_r), size.y)     # a road pine: its canopy's foot
			continue
		var body := _block(region, "Obstacle%02d" % i, Vector3(at.x, size.y * 0.5, at.y), size, null)
		body.rotation.y = float(o.rot)
	for h: Array in lay.huts:
		var r := Rect2(float(h[1]), float(h[2]), float(h[3]) * ZoneLayout.CELL, float(h[4]) * ZoneLayout.CELL)
		var height := float(h[5]) * ZoneLayout.CELL
		_block(region, String(h[0]), Vector3(r.get_center().x, height * 0.5, r.get_center().y), Vector3(r.size.x, height, r.size.y), null)
	if zid == "saltwick":
		_town_colliders(region, lay)
	_solid_dressing(region, lay)
	# M4b: a stronghold's great fire has a stone ring you walk round (as Saltwick's).
	for p: Dictionary in lay.places:
		if p.kind == "mill_fire":
			# M4e: the great fire is the great hearth (a Meshy prop): its stone ring and iron cage, as its manifest says.
			var hearth: Dictionary = AI_PROPS.collider({"id": "great_hearth", "at": p.at})
			var ring := StaticBody3D.new()
			ring.name = "FireRing"
			var rs := CollisionShape3D.new()
			rs.name = "Shape"
			var cyl := CylinderShape3D.new()
			cyl.radius = float(hearth.get("radius", 1.2))
			cyl.height = 0.8
			rs.shape = cyl
			rs.position = Vector3((p.at as Vector2).x, 0.4, (p.at as Vector2).y)
			ring.add_child(rs)
			region.add_child(ring)
	if lay.kind == "outdoor" or lay.kind == "town":
		pass
	# Colliders carry no mesh: the dressing draws everything (the occluder fade skips bodies without a "Mesh").
	for n in region.get_children():
		var m := n.get_node_or_null("Mesh")
		if m:
			n.remove_child(m)
			m.free()
	# Each zone's navmesh stops at its edge lines (a wall there while baking only): the two zones' meshes never
	# overlap, and the short links over each line are the only way across.
	var cuts := []
	for e: Dictionary in lay.edges:
		var side := Vector2(-(e.out as Vector2).y, (e.out as Vector2).x)
		var at: Vector2 = e.at
		cuts.append(_wall(region, "BakeCut_" + e.id, at - side * (float(e.half) + 3.0), at + side * (float(e.half) + 3.0)))
	region.bake_navigation_mesh(false)
	for c: Node in cuts:
		region.remove_child(c)
		c.free()
	# C1: an edge that opens with a quest (the Mill Head gate) has a bar across its line, after the bake (the navmesh runs
	# on through it, as an open edge's): Zone.set_edge_open lifts it with the cap.
	for e: Dictionary in lay.edges:
		if str(e.get("opens", "")) != "":
			var bside := Vector2(-(e.out as Vector2).y, (e.out as Vector2).x)
			var bar := _wall(region, "Bar_" + e.id, (e.at as Vector2) - bside * (float(e.half) + 3.0), (e.at as Vector2) + bside * (float(e.half) + 3.0))
			bar.set_meta("edge", e.id)
	var baked := region.navigation_mesh.get_polygon_count()
	region.navigation_mesh = _keep_reachable(region.navigation_mesh, Vector3(lay.hero_start.x, 0.0, lay.hero_start.y))
	var polys := region.navigation_mesh.get_polygon_count()
	print("build_zones: %s: navmesh %d polygons (%d unreachable removed)" % [zid, polys, baked - polys])
	if polys == 0:
		_failed = true
	root.remove_child(region)
	zone.add_child(region)
	# Links over each edge (start and end beyond the overlap, so each lands on one zone's mesh only).
	var links := Node3D.new()
	links.name = "Links"
	zone.add_child(links)
	var edges_node := Node3D.new()
	edges_node.name = "Edges"
	zone.add_child(edges_node)
	for e: Dictionary in lay.edges:
		var m := Marker3D.new()
		m.name = e.id
		m.position = Vector3((e.at as Vector2).x, 0.0, (e.at as Vector2).y)
		for k: String in ["to", "out", "half", "kind"]:
			m.set_meta(k, e[k])
		m.set_meta("closed", e.get("closed", ""))
		if str(e.get("opens", "")) != "":
			m.set_meta("opens", str(e.opens))
		edges_node.add_child(m)
		if e.get("closed", "") == "":
			# Three short links straight over the line (centre and either side), from this zone's mesh to the
			# neighbour's; both zones build the same three, the game turns them on while the neighbour is in.
			var side := Vector2(-(e.out as Vector2).y, (e.out as Vector2).x)
			for k in 3:
				var off := side * float(e.half) * 0.5 * (k - 1)
				var link := NavigationLink3D.new()
				link.name = "Link_%s_%d" % [e.id, k]
				var a: Vector2 = (e.at as Vector2) + off - (e.out as Vector2) * 1.4
				var b: Vector2 = (e.at as Vector2) + off + (e.out as Vector2) * 1.4
				link.bidirectional = true
				link.start_position = Vector3(a.x, 0.0, a.y)
				link.end_position = Vector3(b.x, 0.0, b.y)
				link.enabled = false
				links.add_child(link)
	# Markers.
	var places := Node3D.new()
	places.name = "Places"
	zone.add_child(places)
	_marker(places, "Start", lay.hero_start, {})
	if lay.waypoint != Vector2.INF:
		_marker(places, "Waypoint", lay.waypoint, {})
	for c: Dictionary in lay.cellar_doors:
		_marker(places, "Door_" + c.id, c.at, {"cellar": c.id, "out": c.out})
	if not lay.event.is_empty():
		_marker(places, "Event", lay.event.at, {"event": lay.event.id})
	for c: Dictionary in lay.caches:
		_marker(places, "Cache_" + str(c.id), c.at, {"kind": "cache", "cache": c.id})     # M4e (D6)
	for p: Dictionary in lay.places:
		var meta := {"kind": p.kind}
		for k: String in p:
			if k != "kind" and k != "at":
				meta[k] = p[k]                 # M4c: a stair's or door's destination ("to", "arrive")
		_marker(places, String(p.kind).capitalize(), p.at, meta)
	if lay.kind == "cellar":
		_marker(places, "Exit", lay.get("exit_at"), {})
		_marker(places, "Chest", lay.get("chest_at"), {"kind": "cellar_chest"})
	var spawns := Node3D.new()
	spawns.name = "Spawns"
	zone.add_child(spawns)
	for p: Dictionary in lay.packs(z, _data.packs):
		var m := _marker(spawns, p.name, p.at, {})
		for k: String in ["mix", "variant", "affixes", "minions", "radius"]:
			m.set_meta(k, p[k])
		m.set_meta("minion_affix", p.get("minion_affix", ""))
		m.set_meta("title", p.get("title", ""))
		m.set_meta("progress", lay.progress(p.at))
		if p.has("path"):
			m.set_meta("path", p.path)                 # M4e: which path's stations it stands on (0: the main road)
	if lay.multi_path():
		_bake_ground(zone, lay)
	var out := "res://scenes/zones/%s.tscn" % zid
	_save(zone, out)

## M4e: the zone's baked ground (ZoneLayout.bake_ground()), stored on the zone for the snow shader: meta "ground" (RGBA8,
## deflated, base64), "ground_box" (Rect2), "ground_size" (Vector2i).
func _bake_ground(zone: Node, lay: ZoneLayout) -> void:
	var g := lay.bake_ground()
	zone.set_meta("ground", Marshalls.raw_to_base64((g.data as PackedByteArray).compress(FileAccess.COMPRESSION_DEFLATE)))
	zone.set_meta("ground_box", g.box)
	zone.set_meta("ground_size", g.size)
	print("build_zones: %s: ground baked, %d x %d texels" % [lay.id, (g.size as Vector2i).x, (g.size as Vector2i).y])

## Saltwick's houses, props and fire ring (as M2's builder, from the town's rows).
func _town_colliders(region: Node, lay: ZoneLayout) -> void:
	var consts: Dictionary = (lay.get_script() as Script).get_script_constant_map()
	var ring := StaticBody3D.new()
	ring.name = "FireRing"
	var rs := CollisionShape3D.new()
	rs.name = "Shape"
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.0
	cyl.height = 0.8
	rs.shape = cyl
	rs.position.y = 0.4
	ring.add_child(rs)
	region.add_child(ring)
	for h: Array in consts.HOUSES:
		var r := Rect2(float(h[1]), float(h[2]), float(h[3]) * ZoneLayout.CELL, float(h[4]) * ZoneLayout.CELL)
		var height := float(h[5]) * ZoneLayout.CELL
		_block(region, String(h[0]), Vector3(r.get_center().x, height * 0.5, r.get_center().y), Vector3(r.size.x, height, r.size.y), null)
	var props: Array = consts.PROPS
	for i in props.size():
		var p: Array = props[i]
		var size: Vector3 = p[5]
		if size == Vector3.ZERO:
			continue
		var body := _block(region, "Prop%02d" % i, Vector3(p[1], size.y * 0.5, p[2]), size, null)
		body.rotation.y = deg_to_rad(float(p[3]))

## Owner bug 2026-11-30 ("the hero can walk through buildings"): the dressing's solid pieces that had no collider (found
## by tools/audit/audit_solids.tscn): the waypoint's carved stone and its ring of five standing stones (the gaps between
## them stay walkable, so the waypoint is still touched from inside the ring), each cellar door's upright hatch, and
## Frostgate Mill's yard clutter. Positions follow scripts/world/zone_dressing.gd.
func _solid_dressing(region: Node, lay: ZoneLayout) -> void:
	if lay.waypoint != Vector2.INF:
		# M4e: the waypoint's carved stone is the ward stone (a Meshy prop; zone_dressing.gd _waypoint).
		var ward: Dictionary = AI_PROPS.collider({"id": "ward_stone", "at": lay.waypoint})
		_post(region, "WardStone", lay.waypoint, float(ward.get("radius", 0.7)), float(ward.get("height", 1.2)))
		for k in AI_PROPS.WARD_RING.size():
			# The ring's standing stones (the owner's TRELLIS stones): each one's manifest collider; the Kenney stone's
			# post if its glb is missing.
			var r: Dictionary = AI_PROPS.ward_ring(k)
			var c: Dictionary = AI_PROPS.collider({"id": r.id, "at": lay.waypoint + (r.at as Vector2), "rot": r.rot})
			if c.is_empty():
				_post(region, "WardRing%d" % k, lay.waypoint + (r.at as Vector2).normalized() * 1.9, 0.45, 1.2)
			elif c.shape == "box":
				var b := _block(region, "WardRing%d" % k, c.centre, c.size, null)
				b.rotation.y = float(c.rot)
			else:
				_post(region, "WardRing%d" % k, lay.waypoint + (r.at as Vector2), float(c.radius), float(c.height))
	# Keep the Cairn Lit's cairn (prop plan batch 1, the owner's TRELLIS cairn, waist-high): solid, its manifest collider.
	if str(lay.event.get("id", "")) == "keep_the_cairn_lit":
		var cc: Dictionary = AI_PROPS.collider({"id": "event_cairn", "at": lay.event.at})
		if not cc.is_empty():
			_post(region, "EventCairn", lay.event.at, float(cc.radius), float(cc.height))
	for c: Dictionary in lay.cellar_doors:
		var outv: Vector2 = c.out
		var at: Vector2 = (c.at as Vector2) + outv * 2.6
		var hatch := _block(region, "Hatch_" + str(c.id), Vector3(at.x, 1.1, at.y), Vector3(1.8, 2.2, 0.3), null)
		hatch.rotation.y = atan2(outv.x, outv.y)
	if lay.has_method("yard_props"):
		var props: Array = (lay.get_script() as Script).call("yard_props")
		for i in props.size():
			var yp: Array = props[i]
			var sz: Vector3 = yp[3]
			var b := _block(region, "YardProp%d" % i, Vector3((yp[1] as Vector2).x, sz.y * 0.5, (yp[1] as Vector2).y), sz, null)
			b.rotation.y = float(yp[2])

	# M4e town dressing: the owner's Meshy props, each with its manifest collider.
	for i in lay.ai_props.size():
		var ap: Dictionary = lay.ai_props[i]
		if not ap.get("solid", true):
			continue
		var c: Dictionary = AI_PROPS.collider(ap)
		if c.is_empty():
			push_error("build_zones: %s: no manifest row for the Meshy prop %s" % [lay.id, ap.id])
			_failed = true
			continue
		var n := "AIProp%02d_%s" % [i, ap.id]
		if c.shape == "box":
			var b := _block(region, n, c.centre, c.size, null)
			b.rotation.y = float(c.rot)
		else:
			_post(region, n, ap.at, float(c.radius), float(c.height))

## An upright cylinder collider (a stone, a tree's foot).
func _post(parent: Node, n: String, at: Vector2, r: float, h: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = n
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = h
	shape.shape = cyl
	shape.position = Vector3(at.x, h * 0.5, at.y)
	body.add_child(shape)
	return body

func _marker(parent: Node, n: String, at: Vector2, meta: Dictionary) -> Marker3D:
	var m := Marker3D.new()
	m.name = n
	m.position = Vector3(at.x, 0.0, at.y)
	for k: String in meta:
		m.set_meta(k, meta[k])
	parent.add_child(m)
	return m

func _save(node: Node, out: String) -> void:
	_root = node as Node3D
	_own(node)
	var packed := PackedScene.new()
	var err := packed.pack(node)
	if err == OK:
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		err = ResourceSaver.save(packed, out)
	if err == OK:
		err = _stable_ids(out)
	print("build_zones: saved %s (%s)" % [out, error_string(err)])
	if err != OK:
		_failed = true
	node.free()

## The world: night, the moon, Saltwick's fire (the town sits at the origin), the hero, camera and crowd, and the
## node zones load into. Script: scripts/world/overworld.gd.
func _build_world() -> void:
	var w := Node3D.new()
	w.name = "World"
	w.set_script(load("res://scripts/world/overworld.gd"))
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.043, 0.059, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.31, 0.5)
	env.volumetric_fog_enabled = true
	we.environment = env
	w.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-62.0, 60.0, 0.0)
	moon.shadow_enabled = true
	w.add_child(moon)
	var fire := Node3D.new()
	fire.name = "Fire"
	w.add_child(fire)
	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.position = Vector3(0, 1.4, 0)
	light.light_color = Color(1.0, 0.54, 0.16)
	light.light_energy = 4.0
	light.omni_range = 14.0
	light.shadow_enabled = true
	fire.add_child(light)
	var zones := Node3D.new()
	zones.name = "Zones"
	w.add_child(zones)
	var player: Node3D = load("res://scenes/player/player.tscn").instantiate()
	player.name = "Player"
	w.add_child(player)
	var rig := Node3D.new()
	rig.name = "CameraRig"
	rig.set_script(load("res://scripts/camera/arpg_camera.gd"))
	w.add_child(rig)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.current = true
	cam.far = 900.0
	rig.add_child(cam)
	var crowd := Node3D.new()
	crowd.name = "Crowd"
	crowd.set_script(load("res://systems/crowd/crowd.gd"))
	crowd.set("def", load("res://data/enemies/hollowed.tres"))
	w.add_child(crowd)
	_save(w, WORLD_OUT)

func _floor(parent: Node, poly: PackedVector2Array) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	var faces := PackedVector3Array()
	for i in range(0, idx.size(), 3):
		var t: Array[Vector3] = []
		for k in 3:
			var v: Vector2 = poly[idx[i + k]]
			t.append(Vector3(v.x, 0.0, v.y))
		if (t[1] - t[0]).cross(t[2] - t[0]).y > 0.0:
			t = [t[0], t[2], t[1]]
		faces.append_array(PackedVector3Array(t))
	var body := StaticBody3D.new()
	body.name = "Floor"
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var tri := ConcavePolygonShape3D.new()
	tri.set_faces(faces)
	shape.shape = tri
	body.add_child(shape)

func _wall(parent: Node, n: String, a: Vector2, b: Vector2) -> StaticBody3D:
	var mid := (a + b) * 0.5
	var len := a.distance_to(b)
	var body := StaticBody3D.new()
	body.name = n
	body.position = Vector3(mid.x, WALL_HEIGHT * 0.5, mid.y)
	body.rotation.y = -atan2(b.y - a.y, b.x - a.x)
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(len + 0.6, WALL_HEIGHT, 0.4)
	shape.shape = box
	body.add_child(shape)
	return body
