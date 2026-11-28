extends SceneTree
## Builds the M0 grey-box arena, bakes its navmesh and saves scenes/main/arena.tscn. Re-run after editing
## the layout below (or edit the saved scene in the editor and re-bake the NavRegion there):
##   godot --headless --audio-driver Dummy --path . -s res://tools/build_arena.gd

const OUT := "res://scenes/main/arena.tscn"
const SIZE := 100.0

## [centre x, centre z, size x, height, size z]. The wall at z = -18 is what the click-move test walks around.
const OBSTACLES := [
	[0.0, -18.0, 16.0, 3.0, 1.5],
	[-20.0, 6.0, 1.5, 3.0, 14.0],
	[22.0, 10.0, 1.5, 3.0, 18.0],
	[12.0, -30.0, 10.0, 3.0, 1.5],
	[-28.0, -24.0, 8.0, 3.0, 8.0],
	[30.0, -26.0, 6.0, 4.0, 6.0],
	[-30.0, 30.0, 10.0, 3.0, 4.0],
	[8.0, 30.0, 3.0, 2.0, 3.0],
	[14.0, 34.0, 2.0, 1.5, 2.0],
	[-10.0, 22.0, 6.0, 2.5, 1.5],
	[36.0, 36.0, 4.0, 5.0, 4.0],
	[-38.0, -2.0, 4.0, 5.0, 4.0],
]
const PILLAR_RING := 10.0
const PILLARS := 6

var _root: Node3D

func _own(n: Node) -> void:
	for c in n.get_children():
		if c.owner == null:
			c.owner = _root
			_own(c)

func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _block(parent: Node, name: String, pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name
	body.position = pos
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mesh.mesh = bm
	body.add_child(mesh)
	return body

func _initialize() -> void:
	_build.call_deferred()   # the root window is not in the tree yet during _initialize

func _build() -> void:
	_root = Node3D.new()
	_root.name = "Arena"
	_root.set_script(load("res://scripts/world/arena.gd"))

	# Light and environment: moonlit snow, one fire. Stylised look comes later (M2).
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.05, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.55)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.02
	env.volumetric_fog_albedo = Color(0.75, 0.8, 0.9)
	env.volumetric_fog_length = 64.0
	we.environment = env
	_root.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	moon.light_color = Color(0.7, 0.78, 1.0)
	moon.light_energy = 0.7
	moon.shadow_enabled = true
	_root.add_child(moon)

	# Ground and obstacles live under the NavRegion so its bake parses them (static colliders).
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
	root.add_child(region)   # baked alone in the tree (the arena's scripts never run here), then moved
	var ground := _mat(Color(0.62, 0.66, 0.72))
	var stone := _mat(Color(0.33, 0.32, 0.36))
	_block(region, "Floor", Vector3(0, -0.5, 0), Vector3(SIZE, 1.0, SIZE), ground)
	var h := SIZE / 2.0
	_block(region, "WallN", Vector3(0, 1.5, -h), Vector3(SIZE, 3.0, 1.0), stone)
	_block(region, "WallS", Vector3(0, 1.5, h), Vector3(SIZE, 3.0, 1.0), stone)
	_block(region, "WallW", Vector3(-h, 1.5, 0), Vector3(1.0, 3.0, SIZE), stone)
	_block(region, "WallE", Vector3(h, 1.5, 0), Vector3(1.0, 3.0, SIZE), stone)
	for i in OBSTACLES.size():
		var o: Array = OBSTACLES[i]
		_block(region, "Block%02d" % i, Vector3(o[0], o[3] / 2.0, o[1]), Vector3(o[2], o[3], o[4]), stone)
	for i in PILLARS:
		var a := TAU * i / PILLARS + 0.3
		_block(region, "Pillar%d" % i, Vector3(cos(a) * PILLAR_RING, 2.0, sin(a) * PILLAR_RING), Vector3(1.5, 4.0, 1.5), stone)

	# The fire: a brazier block with a shadowed orange light.
	var brazier := _block(region, "Brazier", Vector3(4.0, 0.5, 5.0), Vector3(1.0, 1.0, 1.0), _mat(Color(0.2, 0.15, 0.12)))
	var fire := OmniLight3D.new()
	fire.name = "FireLight"
	fire.position = Vector3(0, 1.2, 0)
	fire.light_color = Color(1.0, 0.55, 0.2)
	fire.light_energy = 3.0
	fire.omni_range = 12.0
	fire.shadow_enabled = true
	brazier.add_child(fire)

	region.bake_navigation_mesh(false)
	var polys := region.navigation_mesh.get_polygon_count()
	print("build_arena: navmesh baked, %d polygons, %d vertices" % [polys, region.navigation_mesh.get_vertices().size()])
	root.remove_child(region)
	_root.add_child(region)

	var player: Node3D = load("res://scenes/player/player.tscn").instantiate()
	player.name = "Player"
	_root.add_child(player)

	var rig := Node3D.new()
	rig.name = "CameraRig"
	rig.set_script(load("res://scripts/camera/arpg_camera.gd"))
	_root.add_child(rig)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.current = true
	cam.far = 200.0
	rig.add_child(cam)
	rig.add_child(_snow())

	var crowd := Node3D.new()
	crowd.name = "Crowd"
	crowd.set_script(load("res://systems/crowd/crowd.gd"))
	crowd.set("def", load("res://data/enemies/skeleton_minion.tres"))
	_root.add_child(crowd)

	var skill := Node3D.new()
	skill.name = "Skill"
	skill.set_script(load("res://scripts/skills/area_burst.gd"))
	_root.add_child(skill)

	var hud := CanvasLayer.new()
	hud.name = "Hud"
	_root.add_child(hud)
	var info := Label.new()
	info.name = "Info"
	info.position = Vector2(16, 12)
	info.add_theme_font_size_override("font_size", 20)
	info.add_theme_color_override("font_outline_color", Color.BLACK)
	info.add_theme_constant_override("outline_size", 6)
	hud.add_child(info)

	_own(_root)

	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("build_arena: saved %s (%s)" % [OUT, error_string(err)])
	_root.free()
	quit(0 if err == OK and polys > 0 else 1)

func _snow() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Snow"
	p.amount = 4000
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.position = Vector3(0, 12, 0)
	p.visibility_aabb = AABB(Vector3(-30, -16, -30), Vector3(60, 20, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28, 0.5, 28)
	pm.direction = Vector3(0.2, -1, 0.1)
	pm.spread = 8.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 2.5
	pm.gravity = Vector3(0, -0.6, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.92, 0.95, 1.0)
	q.material = m
	p.draw_pass_1 = q
	return p
