extends Node
## Renders the Leech Bolt feel pass on a virtual display (never the owner's desktop): a bolt in flight (hand
## start, stretch, trail, light) and an impact with the returning wisp. Silent. Run under Xvfb, frames outside
## the repo (same arguments as tools/capture/capture_strip.tscn).

var out_dir := ""
var strip: Strip

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_feel: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	Tuning.hit_stop = false
	strip = load("res://scenes/main/strip.tscn").instantiate()
	strip.save_enabled = false
	strip.load_on_start = false
	strip.auto_spawn = false
	add_child(strip)
	await strip.navigation_ready()
	var hero := strip.player
	hero.god = true
	var c := strip.fire.global_position + Vector3(0, 0, -12)
	var map := strip.get_world_3d().navigation_map
	hero.global_position = strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, c))
	hero.reset_physics_interpolation()
	hero.face_toward(Vector3(0, 0, -1))
	strip.rig.snap()
	var targets: Array[Enemy] = []
	for i in 3:
		var p := strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, c + Vector3(-1.5 + 1.5 * i, 0, -15)))
		var e := strip.crowd.spawn_enemy(load("res://data/enemies/hollowed.tres"), p, {"level": 1, "aggro": false})
		e.max_health = 1000.0
		e.health = 1000.0
		e.facing = Vector3(0, 0, 1)
		targets.append(e)
	await _wait(20)
	hero.skills.cast("leech_bolt", targets[1])
	await _wait(9)
	await _shot("17_bolt_in_flight")
	# The impact, close enough to frame it with the wisp on its way back.
	var near := strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, c + Vector3(2.0, 0, -6.5)))
	var e2 := strip.crowd.spawn_enemy(load("res://data/enemies/hollowed.tres"), near, {"level": 1, "aggro": false})
	e2.max_health = 1000.0
	e2.health = 1000.0
	await _wait(60)
	var w0 := strip.feel.wisps_spawned
	hero.face_toward(e2.global_position - hero.global_position)
	hero.skills.cast("leech_bolt", e2)
	for i in 40:
		await get_tree().process_frame
		if strip.feel.wisps_spawned > w0:
			break
	await _wait(6)
	await _shot("18_impact_and_wisp")
	get_tree().quit()

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_feel: ", path)
