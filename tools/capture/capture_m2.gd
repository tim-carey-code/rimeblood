extends Node
## M2's look test on a virtual display (never the owner's desktop), silent: the five screenshots the owner judges,
## plus a few extra angles. Software rendering (lavapipe): fine for looking, useless for GPU numbers. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_m2.tscn -- out=<absolute dir outside the repo> [shots=square,fight]
## Shots: square (the square from the game camera), fight (blood on snow, Leech Bolt and Open Vein), rare (a Rare's
## label and beam in the fog), road (the road with the glacier and its wound behind it), whiteout (the Whiteout with
## outlines and a tell), and extras: road_far (zoomed out), overlook, square_whiteout.

const L := preload("res://scripts/world/square_layout.gd")
const ALL := ["square", "fight", "rare", "road", "whiteout", "road_far", "overlook"]

var out_dir := ""
var shots: Array = ALL
var square: Square

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("shots="):
			shots = a.trim_prefix("shots=").split(",")
		elif a == "debug_eyes":
			Tuning.eye_color = Color(0, 1, 0)
			Tuning.eye_glow = 30.0
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_m2: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_m2: watchdog (900 s)")
		get_tree().quit(2))
	Tuning.hit_stop = false
	Tuning.whiteout = false
	square = load("res://scenes/main/square.tscn").instantiate()
	square.save_enabled = false
	square.load_on_start = false
	square.auto_spawn = false
	add_child(square)
	await square.navigation_ready()
	square.player.god = true
	square.player.state.level = 6
	square.player.refill()
	for s: String in shots:
		square.reset_area()
		square.ground.clear()
		square.look.set_whiteout(false)
		Tuning.camera_distance = 16.0
		square.rig.apply_tuning()
		await call("_" + s)
	get_tree().quit()

func _place(at: Vector3, face: Vector3) -> void:
	var hero := square.player
	var map := square.get_world_3d().navigation_map
	hero.global_position = square.crowd.ground(NavigationServer3D.map_get_closest_point(map, at))
	hero.reset_physics_interpolation()
	hero.face_toward(face)
	square.rig.snap()

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_m2: ", path)

func _hostiles_near(p: Vector3, r: float) -> Array[Enemy]:
	return square.crowd.hostiles_near(p, r)

# --- The shots -----------------------------------------------------------------------------------

func _square() -> void:
	# He walks in towards the fire first, so his footprints show behind him.
	var goal := L.HERO_START + Vector3(1.2, 0, 1.5)
	_place(goal + Vector3(4.5, 0, 4.0), Vector3(-1, 0, -1))
	var hero := square.player
	for i in 150:
		var to := Vector3(goal.x - hero.global_position.x, 0, goal.z - hero.global_position.z)
		if to.length() < 0.4:
			break
		var d := to.normalized()
		hero.scripted_stick = Vector2(d.dot(square.rig.ground_right()), -d.dot(square.rig.ground_forward())).normalized()
		await _wait(1)
	hero.scripted_stick = Vector2.ZERO
	hero.face_toward(Vector3(-1, 0, -1))
	await _wait(60)
	await _shot("m2_1_square")

func _fight() -> void:
	_place(Vector3(0.6, 0, -24.0), Vector3(0, 0, -1))
	await _wait(20)
	for e in _hostiles_near(Vector3(-0.5, 0, -31), 5.0):
		square.crowd.wake(e)
	var hero := square.player
	# Bolts into the pack (kills: blood on the snow), then Open Vein held on one of the rest.
	for i in 14:
		var near := _hostiles_near(hero.global_position, 14.0)
		if near.size() > 0:
			hero.skills.cast("leech_bolt", near[0])
		await _wait(20)
		if square.crowd.kills >= 2:
			break
	var near2 := _hostiles_near(hero.global_position, 12.0)
	if near2.size() > 0:
		hero.lock_target = near2[near2.size() - 1]      # the farthest in reach: the whole beam shows
	hero.skills.hold_channel = true
	hero.skills.cast("open_vein")
	await _wait(30)
	await _shot("m2_2_fight_blood_on_snow")
	hero.skills.hold_channel = false
	hero.skills.end_channel()
	hero.lock_target = null

func _rare() -> void:
	_place(Vector3(0.5, 0, -24.5), Vector3(0, 0, -1))
	for e in square.crowd.enemies:
		e.global_position += Vector3(0, -50, 0)       # out of the way for this shot
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	square.ground.hero_level = square.player.state.level
	square.ground.drop(Loot.make_item("wool_hood", "rare", 3, rng), 0, Vector3(-1.2, 0, -27.0))
	square.ground.drop(Loot.make_item("quilted_coat", "magic", 3, rng), 0, Vector3(1.6, 0, -28.4))
	square.ground.drop(Item.make_equip("gutting_lancet", "plain", 3, 2), 0, Vector3(0.6, 0, -26.0))
	square.ground.drop(null, 23, Vector3(-0.4, 0, -29.6))
	await _wait(60)
	await _shot("m2_3_rare_label_and_beam")

func _road() -> void:
	_place(Vector3(-2.4, 0, -36.0), Vector3(-0.5, 0, -1))
	for e in square.crowd.enemies:
		e.global_position += Vector3(0, -50, 0)
	await _wait(60)
	await _shot("m2_4_road_and_horizon")

func _road_far() -> void:
	Tuning.camera_distance = Tuning.camera_zoom_max
	square.rig.apply_tuning()
	_place(Vector3(-2.2, 0, -30.0), Vector3(-0.5, 0, -1))
	await _wait(60)
	await _shot("m2_x_road_zoomed_out")

func _overlook() -> void:
	_place(Vector3(-4.6, 0, -60.5), Vector3(-1, 0, -1))
	for e in square.crowd.enemies:
		e.global_position += Vector3(0, -50, 0)
	await _wait(60)
	await _shot("m2_x_overlook")

## Extra: a close look at the Hollowed's night material (eyes, rim) and the hero's lights.
func _closeup() -> void:
	Tuning.camera_distance = 7.0
	square.rig.apply_tuning()
	_place(Vector3(2.0, 0, -4.0), Vector3(-1, 0, -1))
	var e := square.crowd.spawn_enemy(load("res://data/enemies/hollowed.tres"), Vector3(0.6, 0, -5.4), {"level": 1, "aggro": false})
	e.facing = Vector3(0.7, 0, 0.7)
	e.model.rotation.y = atan2(0.7, 0.7)
	var m := e.mesh
	print("closeup: surfaces %d, override %s" % [m.mesh.get_surface_count(), m.material_override])
	for s in m.mesh.get_surface_count():
		var uv: PackedVector2Array = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for u in uv:
			lo = lo.min(u)
			hi = hi.max(u)
		print("closeup: surface %d uv %s..%s" % [s, lo, hi])
	await _wait(40)
	await _shot("m2_x_closeup")

func _whiteout() -> void:
	_place(Vector3(0.0, 0, -25.0), Vector3(0, 0, -1))
	square.look.set_whiteout(true)
	var pack := _hostiles_near(Vector3(-0.5, 0, -31), 5.0)
	for e in pack:
		square.crowd.wake(e)
	# Wait until one of them is winding up a blow (its tell) near the hero, so the shot shows a tell.
	for i in 400:
		await _wait(1)
		var tell := false
		for e in square.crowd.enemies:
			if e.state == Enemy.State.WINDUP and e.state_t > 0.15:
				tell = true
		if tell and i > 60:
			break
	await _shot("m2_5_whiteout")
	square.look.set_whiteout(false)
