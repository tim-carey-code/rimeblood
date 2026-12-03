extends Node
## The scale pass (docs/planning/ART_DIRECTION.md, "Scale"): the hero beside the town's people and among the
## common monsters, from the game camera (default 16 m and nearest zoom), for before/after checks when
## the hero's or anyone's size changes. Software rendering (lavapipe), silent, a new hero, never saved. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_scale.tscn -- out=<absolute dir outside the repo>
## `shots=a,b` picks shots. Each shot also prints the hero's and its neighbours' height on screen in pixels.

const MONSTERS := ["hollowed", "barrow_kin", "rime_caller", "wailer", "zombie_light", "frostjaw_hound"]

var out_dir := ""
var only: Array = []
var w: Overworld

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("shots="):
			only = Array(a.trim_prefix("shots=").split(","))
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_scale: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(600.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_scale: watchdog")
		get_tree().quit(2))
	Tuning.hit_stop = false
	Tuning.whiteout = false
	w = load("res://scenes/main/world.tscn").instantiate()
	w.save_enabled = false
	w.load_on_start = false
	add_child(w)
	while not w.ready_done:
		await get_tree().process_frame
	w.player.god = true
	w.auto_spawn = false
	w.player.state.find_waypoint("drift_road")
	# Saltwick: beside Brannoc and Tova.
	for zoom in ["", "close"]:
		for kind in ["brannoc", "tova"]:
			var name := "npc_%s%s" % [kind, "_close" if zoom == "close" else ""]
			if _wanted(name):
				await _beside((w.npcs[kind] as Node3D).global_position, zoom)
				_measure([w.npcs[kind]])
				await _shot(name)
	# Drift Road: the common monsters in a line beside the hero, standing still.
	if _wanted("monsters") or _wanted("monsters_close"):
		await w.travel_to("drift_road")
		w.auto_spawn = false
		await _settle(20)
		for zoom in ["", "close"]:
			var name := "monsters" + ("_close" if zoom == "close" else "")
			if not _wanted(name):
				continue
			w.crowd.clear_hostiles()
			var at := w.player.global_position + w.rig.ground_forward() * 14.0   # clear of the waypoint's stones
			await _beside(at, zoom, false)
			var right := _right()
			var bodies: Array = []
			for i in MONSTERS.size():
				var d: EnemyDef = load("res://data/enemies/%s.tres" % MONSTERS[i])
				var p := w.player.global_position + right * (1.6 * (1 + i / 2)) * (1.0 if i % 2 == 0 else -1.0)
				p = w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, p))
				bodies.append(w.crowd.spawn_enemy(d, p, {"level": 1, "aggro": false}))
			for f in 150:
				await get_tree().process_frame
			_measure(bodies)
			await _shot(name)
	get_tree().quit()

func _wanted(name: String) -> bool:
	return only.is_empty() or only.has(name)

func _right() -> Vector3:
	var up := w.rig.ground_forward()
	return Vector3(-up.z, 0, up.x).normalized()

## The hero 1.4 m to the side of `at` (screen right), both facing the camera.
func _beside(at: Vector3, zoom: String, clear := true) -> void:
	Tuning.camera_distance = Tuning.camera_zoom_min if zoom == "close" else 16.0
	w.rig.apply_tuning()
	var map := w.get_world_3d().navigation_map
	var stand := at + _right() * 1.4
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(map, stand)))
	w.player.face_toward(-w.rig.ground_forward())
	await _settle(60, clear)

func _settle(frames: int, clear := true) -> void:
	for i in frames:
		if clear:
			w.crowd.clear_hostiles()
		await get_tree().process_frame

## Prints each body's height on screen (px, the projected span of its meshes' bounds' top and bottom centres).
func _measure(others: Array) -> void:
	var cam := get_viewport().get_camera_3d()
	print("SCALE hero %.0f px" % _px(cam, w.player))
	for o in others:
		if o is Node3D and is_instance_valid(o):
			print("SCALE %s %.0f px" % [(o as Node).name, _px(cam, o)])

func _px(cam: Camera3D, n: Node3D) -> float:
	var lo := INF
	var hi := -INF
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.name == "Mask":
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		lo = minf(lo, b.position.y)
		hi = maxf(hi, b.end.y)
	var base := n.global_position
	return (cam.unproject_position(Vector3(base.x, lo, base.z)) - cam.unproject_position(Vector3(base.x, hi, base.z))).length()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_scale: ", path)
