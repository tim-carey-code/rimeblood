extends "res://tools/build_arena.gd"
## Builds M1a's grey-box combat strip, bakes its navmesh and saves scenes/main/strip.tscn (the game's main
## scene). Re-run after editing the layout below:
##   godot --headless --audio-driver Dummy --path . -s res://tools/build_strip.gd
## Shares the block, navmesh-pruning and stable-ID helpers with tools/build_arena.gd.
## The road runs along -z (screen up-right with the 45° camera): the fire at z = +52, the far end at -57.

const STRIP_OUT := "res://scenes/main/strip.tscn"
const WIDTH := 40.0
const LENGTH := 120.0
const FIRE := Vector3(0.0, 0.0, 52.0)
const HERO_START := Vector3(0.0, 0.0, 49.0)

## [centre x, centre z, size x, height, size z, kind]
const BLOCKS := [
	# wrecked sledges
	[-12.0, 40.0, 3.0, 1.4, 1.6, "Sledge"], [13.0, 34.0, 1.6, 1.4, 3.2, "Sledge"], [-6.0, 14.0, 3.2, 1.4, 1.6, "Sledge"],
	[11.0, 3.0, 3.0, 1.4, 1.6, "Sledge"], [-13.0, -4.0, 1.6, 1.4, 3.2, "Sledge"], [14.0, -30.0, 3.0, 1.4, 1.6, "Sledge"],
	[-10.0, -36.0, 3.0, 1.4, 1.6, "Sledge"],
	# snow drifts
	[9.0, 20.0, 6.0, 0.8, 2.5, "Drift"], [-10.0, 24.0, 5.0, 0.8, 2.0, "Drift"], [6.0, -18.0, 7.0, 0.8, 2.5, "Drift"],
	# rocks
	[-15.0, 10.0, 3.0, 3.0, 3.0, "Rock"], [16.0, -20.0, 3.0, 3.5, 3.0, "Rock"], [-16.0, -50.0, 3.5, 3.0, 3.5, "Rock"],
	[15.0, 47.0, 3.0, 3.0, 3.0, "Rock"],
	# the narrows: a broken wall across the road with a 14 m gap
	[-13.5, -12.0, 13.0, 2.5, 1.2, "Narrows"], [13.5, -12.0, 13.0, 2.5, 1.2, "Narrows"],
	# the far end
	[0.0, -57.5, 2.0, 6.0, 2.0, "EndStone"],
	# M1b, the start square: the chest that opens once per save, the stash, Brannoc's anvil
	[-4.5, 56.0, 1.2, 0.8, 0.8, "ChestBox"], [5.0, 56.0, 1.6, 1.0, 0.9, "StashBox"], [-8.5, 51.0, 1.0, 0.8, 0.6, "Anvil"],
]
## M1b: where the start square's things stand (the interact points; Brannoc is dressed at run time).
const PLACES := {"Chest": Vector3(-4.5, 0.0, 56.0), "Stash": Vector3(5.0, 0.0, 56.0), "Brannoc": Vector3(-8.5, 0.0, 49.6)}

## Packs: [name, x, z, family, count, level, variant, radius, extra]
const PACKS := [
	["PackA1", -7.0, 33.0, "hollowed", 6, 1, "normal", 3.0, {}],
	["PackA2", 7.0, 26.0, "hollowed", 6, 1, "normal", 3.0, {}],
	["PackA3", -2.0, 18.0, "hollowed", 6, 1, "normal", 3.0, {}],
	["PackB1", 7.0, 8.0, "hollowed", 7, 2, "normal", 3.2, {}],
	["PackB2", -8.0, 0.0, "hollowed", 7, 2, "normal", 3.2, {}],
	["Hounds", 3.0, -5.0, "frostjaw_hound", 5, 2, "normal", 2.5, {}],
	["Champions", 4.0, -25.0, "hollowed", 3, 3, "champion", 2.5, {}],
	["Unique", -2.0, -45.0, "hollowed", 1, 3, "unique", 3.0, {"minions": 4, "affixes": ["swift", "shattering"], "name": "unique_oskel"}],
]

func _build() -> void:
	_root = Node3D.new()
	_root.name = "Strip"
	_root.set_script(load("res://scripts/world/strip.gd"))

	# Night: palette from the plan (§9): night #0b0f17, cold blue snow, one warm fire, blood as the accent.
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.043, 0.059, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.44, 0.58)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.018
	env.volumetric_fog_albedo = Color(0.72, 0.78, 0.9)
	env.volumetric_fog_length = 64.0
	we.environment = env
	_root.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	moon.light_color = Color(0.7, 0.78, 1.0)
	moon.light_energy = 0.65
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
	var snow := _mat(Color(0.66, 0.71, 0.8))
	var stone := _mat(Color(0.3, 0.31, 0.36))
	var wood := _mat(Color(0.28, 0.21, 0.17))
	var drift := _mat(Color(0.78, 0.82, 0.9))
	_block(region, "Floor", Vector3(0, -0.5, 0), Vector3(WIDTH, 1.0, LENGTH), snow)
	var hw := WIDTH / 2.0
	var hl := LENGTH / 2.0
	_block(region, "WallN", Vector3(0, 1.5, -hl), Vector3(WIDTH, 3.0, 1.0), stone)
	_block(region, "WallS", Vector3(0, 1.5, hl), Vector3(WIDTH, 3.0, 1.0), stone)
	_block(region, "WallW", Vector3(-hw, 1.5, 0), Vector3(1.0, 3.0, LENGTH), stone)
	_block(region, "WallE", Vector3(hw, 1.5, 0), Vector3(1.0, 3.0, LENGTH), stone)
	var counts := {}
	for b: Array in BLOCKS:
		var kind: String = b[5]
		counts[kind] = int(counts.get(kind, 0)) + 1
		var mat: Material = wood if kind in ["Sledge", "ChestBox", "StashBox"] else (drift if kind == "Drift" else stone)
		_block(region, "%s%02d" % [kind, counts[kind]], Vector3(b[0], b[3] / 2.0, b[1]), Vector3(b[2], b[3], b[4]), mat)
	# The fire's stone ring is an obstacle; the light and the rest point are the Fire node.
	_block(region, "Campfire", FIRE + Vector3(0, 0.25, 0), Vector3(1.4, 0.5, 1.4), _mat(Color(0.18, 0.14, 0.12)))

	region.bake_navigation_mesh(false)
	var baked := region.navigation_mesh.get_polygon_count()
	region.navigation_mesh = _keep_reachable(region.navigation_mesh, HERO_START)
	var polys := region.navigation_mesh.get_polygon_count()
	print("build_strip: navmesh baked, %d polygons (%d unreachable islands removed), %d vertices" % [
			polys, baked - polys, region.navigation_mesh.get_vertices().size()])
	root.remove_child(region)
	_root.add_child(region)

	var fire := Node3D.new()
	fire.name = "Fire"
	fire.position = FIRE
	_root.add_child(fire)
	var embers := MeshInstance3D.new()
	embers.name = "Embers"
	var em := SphereMesh.new()
	em.radius = 0.45
	em.height = 0.6
	embers.mesh = em
	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color(1.0, 0.54, 0.16)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.54, 0.16)          # fire #ff8a2a
	ember_mat.emission_energy_multiplier = 3.0
	embers.material_override = ember_mat
	embers.position = Vector3(0, 0.7, 0)
	fire.add_child(embers)
	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.position = Vector3(0, 1.6, 0)
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 3.5
	light.omni_range = 13.0
	light.shadow_enabled = true
	fire.add_child(light)
	var sign := Label3D.new()
	sign.name = "EndSign"
	sign.text = "The road goes on"
	sign.position = Vector3(0, 6.8, -57.5)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 64
	sign.outline_size = 12
	_root.add_child(sign)

	for pname: String in PLACES:
		var place := Node3D.new()
		place.name = pname
		place.position = PLACES[pname]
		_root.add_child(place)

	var spawns := Node3D.new()
	spawns.name = "Spawns"
	_root.add_child(spawns)
	for p: Array in PACKS:
		var m := Marker3D.new()
		m.name = p[0]
		m.position = Vector3(p[1], 0.0, p[2])
		m.set_meta("family", p[3])
		m.set_meta("count", p[4])
		m.set_meta("level", p[5])
		m.set_meta("variant", p[6])
		m.set_meta("radius", p[7])
		var extra: Dictionary = p[8]
		for k: String in extra:
			m.set_meta(k, extra[k])
		spawns.add_child(m)

	var player: Node3D = load("res://scenes/player/player.tscn").instantiate()
	player.name = "Player"
	player.position = HERO_START
	_root.add_child(player)
	var rig := Node3D.new()
	rig.name = "CameraRig"
	rig.set_script(load("res://scripts/camera/arpg_camera.gd"))
	rig.position = HERO_START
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
	crowd.set("def", load("res://data/enemies/hollowed.tres"))
	_root.add_child(crowd)

	_own(_root)
	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, STRIP_OUT)
	if err == OK:
		err = _stable_ids(STRIP_OUT)
	print("build_strip: saved %s (%s)" % [STRIP_OUT, error_string(err)])
	_root.free()
	quit(0 if err == OK and polys > 0 else 1)
