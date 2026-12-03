extends Node
## C1 S1: the Falls Road's evidence on a virtual display (never the owner's desktop), silent: the Mill Head gate shut and
## open, the Gorge Rim, the Cutters' Yard (the waypoint and the Ice Mine's door), the Narrows' champions, the Haul Camp
## (Old Windlass), Windlass Head over the falls, the Descent, the Undercliff, and the full map. Software rendering
## (lavapipe): fine for looking, useless for GPU numbers. A new level 11 hero, never saved. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_falls_road.tscn -- out=<absolute dir outside the repo> [shots=a,b]

const ALL := ["gate_shut", "gate_open", "gorge_rim", "yard", "narrows", "haul_camp", "windlass", "descent", "undercliff", "map"]

var out_dir := ""
var shots: Array = ALL
var w: Overworld

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("shots="):
			shots = a.trim_prefix("shots=").split(",")
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_falls_road: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(1500.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_falls_road: watchdog")
		get_tree().quit(2))
	Tuning.hit_stop = false
	Tuning.whiteout = false
	w = load("res://scenes/main/world.tscn").instantiate()
	w.save_enabled = false
	w.load_on_start = false
	add_child(w)
	while not w.ready_done:
		await get_tree().process_frame
	var st := w.player.state
	w.player.god = true
	st.add_xp(Rules.xp_for_level(11) - st.xp)
	for f: String in ["sledge_hound_slain", "frostgate_relit", "skarrow_slain"]:
		st.quests[f] = true
	for id in ["frostgate_mill", "falls_road"]:
		st.find_waypoint(id)
	w.player.refill()
	for s: String in shots:
		await call("_" + s)
	get_tree().quit()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join("falls_" + name + ".png")
	img.save_png(path)
	print("capture_falls_road: ", path)

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _go(zid: String, at: Vector3, face := Vector3(-1, 0, -1)) -> void:
	if w.current.zone_id != zid:
		await w.travel_to(zid)
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, at)))
	w.player.face_toward(face)
	await _wait(90)

func _fight(frames: int) -> void:
	for i in frames:
		var best: Enemy = null
		var bd := 196.0
		for e in w.crowd.enemies:
			var d := e.global_position.distance_squared_to(w.player.global_position)
			if e.alive and d < bd:
				bd = d
				best = e
		if best:
			best.aggro = true
			w.player.lock_target = best
			w.player.skills.cast("leech_bolt")
		await get_tree().process_frame

func _gate_shut() -> void:
	w.player.state.quest_steps.erase("the_drag_marks")
	await _go("frostgate_mill", Vector3(-102, 0, -1090), Vector3(0, 0, -1))
	w.player.move_to(Vector3(-104, 0, -1106))
	await _wait(90)
	await _shot("1_mill_head_gate_shut")

func _gate_open() -> void:
	w.player.state.quest_steps["the_drag_marks"] = {"step": 1}
	await _go("frostgate_mill", Vector3(-102, 0, -1092), Vector3(0, 0, -1))
	for i in 600:
		await get_tree().process_frame
		if w.is_zone_ready("falls_road") and w.zones["falls_road"].edge_open("mill_head"):
			break
	w.player.move_to(Vector3(-104, 0, -1112))
	await _wait(120)
	await _shot("2_mill_head_gate_open")

func _gorge_rim() -> void:
	await _go("falls_road", Vector3(-112, 0, -1252), Vector3(-1, 0, -0.3))
	await _shot("3_gorge_rim")

func _yard() -> void:
	await _go("falls_road", Vector3(-96, 0, -1336), Vector3(1, 0, -0.2))
	await _shot("4_cutters_yard")

func _narrows() -> void:
	await _go("falls_road", Vector3(-104, 0, -1388), Vector3(0, 0, -1))
	await _fight(150)
	await _shot("5_narrows")

func _haul_camp() -> void:
	await _go("falls_road", Vector3(-72, 0, -1442), Vector3(1, 0, 0))
	await _fight(120)
	await _shot("6_haul_camp")

func _windlass() -> void:
	await _go("falls_road", Vector3(-134, 0, -1456), Vector3(-1, 0, 0))
	await _shot("7_windlass_head")

func _descent() -> void:
	await _go("falls_road", Vector3(-100, 0, -1515), Vector3(-1, 0, -1))
	await _fight(90)
	await _shot("8_descent")

func _undercliff() -> void:
	await _go("falls_road", Vector3(-134, 0, -1582), Vector3(-1, 0, 0))
	await _shot("9_undercliff_door")

func _map() -> void:
	await _go("falls_road", Vector3(-100, 0, -1340))
	for p in [Vector3(-104, 0, -1130), Vector3(-88, 0, -1190), Vector3(-118, 0, -1280), Vector3(-100, 0, -1340), Vector3(-106, 0, -1420), Vector3(-90, 0, -1500), Vector3(-110, 0, -1570)]:
		w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, p)))
		await _wait(15)
	w.world_map.set_full(true)
	await _wait(20)
	await _shot("10_full_map")
	w.world_map.set_full(false)
