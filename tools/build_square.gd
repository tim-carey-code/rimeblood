extends "res://tools/build_arena.gd"
## Builds M2's look-test scene, Saltwick's fire square at night plus 50 m of road, bakes its navmesh and saves
## scenes/main/square.tscn. The layout is scripts/world/square_layout.gd; this script makes only what the navmesh and
## the rules need (the shelf floor, invisible walls along the walkable edge, colliders for the fire, the houses and
## the props in the way), the fire, the spawn markers, the hero, the camera and the crowd. What you see (the kit
## buildings, pines, the cliff lip, the backdrop, the look) is built at run time by scripts/world/square_dressing.gd
## and systems/look/night_look.gd from the same table. Re-run after editing the layout:
##   godot --headless --audio-driver Dummy --path . -s res://tools/build_square.gd

const SQUARE_OUT := "res://scenes/main/square.tscn"
const L := preload("res://scripts/world/square_layout.gd")
const WALL_HEIGHT := 4.0

func _build() -> void:
	_root = Node3D.new()
	_root.name = "Square"
	_root.set_script(load("res://scripts/world/square.gd"))

	# Night (the look system sets every value from Tuning at run time; these are the M1 starting points).
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.043, 0.059, 0.09)      # night #0b0f17
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.31, 0.5)
	env.volumetric_fog_enabled = true
	we.environment = env
	_root.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-62.0, 60.0, 0.0)
	moon.shadow_enabled = true
	_root.add_child(moon)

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
	_floor(region)
	# Invisible walls along the walkable edge: the hero (no gravity, free stick movement) and the bolts stop there.
	var walk: Array = L.WALK
	for i in walk.size():
		var a: Vector2 = walk[i]
		var b: Vector2 = walk[(i + 1) % walk.size()]
		_wall(region, "Edge%02d" % i, a, b)
	# The fire's stone ring.
	var ring := StaticBody3D.new()
	ring.name = "FireRing"
	ring.position = L.FIRE
	var rs := CollisionShape3D.new()
	rs.name = "Shape"
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.0
	cyl.height = 0.8
	rs.shape = cyl
	rs.position.y = 0.4
	ring.add_child(rs)
	region.add_child(ring)
	# Houses (boxes for the bolts and the camera's see-through check; outside the walkable edge).
	for h: Array in L.HOUSES:
		var r: Rect2 = L.house_rect(h)
		var height := float(h[5]) * L.CELL
		_block(region, String(h[0]), Vector3(r.get_center().x, height * 0.5, r.get_center().y), Vector3(r.size.x, height, r.size.y), null)
	for i in L.PROPS.size():
		var p: Array = L.PROPS[i]
		var size: Vector3 = p[5]
		if size == Vector3.ZERO:
			continue
		var body := _block(region, "Prop%02d" % i, Vector3(p[1], size.y * 0.5, p[2]), size, null)
		body.rotation.y = deg_to_rad(float(p[3]))
	# Colliders carry no mesh: the dressing draws everything (the occluder fade skips bodies without a "Mesh").
	for n in region.get_children():
		var m := n.get_node_or_null("Mesh")
		if m and n.name != "Floor":
			n.remove_child(m)
			m.free()

	region.bake_navigation_mesh(false)
	var baked := region.navigation_mesh.get_polygon_count()
	region.navigation_mesh = _keep_reachable(region.navigation_mesh, L.HERO_START)
	var polys := region.navigation_mesh.get_polygon_count()
	print("build_square: navmesh baked, %d polygons (%d unreachable islands removed), %d vertices" % [
			polys, baked - polys, region.navigation_mesh.get_vertices().size()])
	root.remove_child(region)
	_root.add_child(region)

	var fire := Node3D.new()
	fire.name = "Fire"
	fire.position = L.FIRE
	_root.add_child(fire)
	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.position = Vector3(0, 1.4, 0)
	light.light_color = Color(1.0, 0.54, 0.16)            # fire #ff8a2a
	light.light_energy = 4.0
	light.omni_range = 14.0
	light.shadow_enabled = true
	fire.add_child(light)

	var spawns := Node3D.new()
	spawns.name = "Spawns"
	_root.add_child(spawns)
	for p: Array in L.PACKS:
		var m := Marker3D.new()
		m.name = p[0]
		m.position = Vector3(p[1], 0.0, p[2])
		m.set_meta("family", "hollowed")
		m.set_meta("count", p[3])
		m.set_meta("level", p[4])
		m.set_meta("variant", "normal")
		m.set_meta("radius", p[5])
		spawns.add_child(m)

	var player: Node3D = load("res://scenes/player/player.tscn").instantiate()
	player.name = "Player"
	player.position = L.HERO_START
	_root.add_child(player)
	var rig := Node3D.new()
	rig.name = "CameraRig"
	rig.set_script(load("res://scripts/camera/arpg_camera.gd"))
	rig.position = L.HERO_START
	_root.add_child(rig)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.current = true
	cam.far = 900.0
	rig.add_child(cam)
	var crowd := Node3D.new()
	crowd.name = "Crowd"
	crowd.set_script(load("res://systems/crowd/crowd.gd"))
	crowd.set("def", load("res://data/enemies/hollowed.tres"))
	_root.add_child(crowd)

	_own(_root)
	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, SQUARE_OUT)
	if err == OK:
		err = _stable_ids(SQUARE_OUT)
	print("build_square: saved %s (%s)" % [SQUARE_OUT, error_string(err)])
	_root.free()
	quit(0 if err == OK and polys > 0 else 1)

## The shelf: one flat triangulated floor (a trimesh collider) bounded by the cliff edge. Its visible snow is the
## dressing's; the body keeps a "Mesh" child only so the bake and the see-through check behave as on the strip.
func _floor(parent: Node) -> void:
	var poly := L.vec2_array(L.SHELF)
	var idx := Geometry2D.triangulate_polygon(poly)
	var faces := PackedVector3Array()
	for i in range(0, idx.size(), 3):
		var t: Array[Vector3] = []
		for k in 3:
			var v: Vector2 = poly[idx[i + k]]
			t.append(Vector3(v.x, 0.0, v.y))
		# Godot's front faces wind clockwise seen from the front: make every face front-up.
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

## An invisible wall from a to b (xz), on the outside of the walkable edge.
func _wall(parent: Node, name: String, a: Vector2, b: Vector2) -> void:
	var mid := (a + b) * 0.5
	var len := a.distance_to(b)
	var body := StaticBody3D.new()
	body.name = name
	body.position = Vector3(mid.x, WALL_HEIGHT * 0.5, mid.y)
	body.rotation.y = -atan2(b.y - a.y, b.x - a.x)
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(len + 0.6, WALL_HEIGHT, 0.4)
	shape.shape = box
	body.add_child(shape)
