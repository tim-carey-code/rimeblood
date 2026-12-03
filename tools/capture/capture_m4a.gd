extends Node
## M4a's evidence on a virtual display (never the owner's desktop), silent: one shot of each zone from the game
## camera, the edge crossing, the waypoint menu, the stash (the material tab), the full map, and a cellar. Software
## rendering (lavapipe): fine for looking, useless for GPU numbers. A new hero, never saved. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_m4a.tscn -- out=<absolute dir outside the repo> [shots=a,b]
## Shots: saltwick, drift_road, blackpine, edge, waypoint_menu, stash, map, cellar; and for the AI files (M4a's AI
## commit): mask (the hero at night from the game camera, with a 3x crop of the face), banner (a ward banner by the fire
## among the Kenney pieces), inventory (the icons); saltwick_waypoint (the town fire and the waypoint in one frame, and the
## full map; M4a owner playtest fix 3: `suffix=_before` / `suffix=_after` names the pair). `noai` takes the same shots with M3's look ("_noai" in the names).

const ALL := ["saltwick", "drift_road", "blackpine", "edge", "waypoint_menu", "stash", "map", "cellar"]

var out_dir := ""
var shots: Array = ALL
var w: Overworld
var tag := ""
var shot_suffix := ""                 ## suffix=<text>: added to some shot names (before/after pairs)

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("shots="):
			shots = a.trim_prefix("shots=").split(",")
		elif a.begins_with("suffix="):
			shot_suffix = a.trim_prefix("suffix=")
		elif a.begins_with("sky="):
			Tuning.look_sky = a.trim_prefix("sky=")     # overcast (the default) or clear: the night-sky A/B
		elif a.begins_with("tune="):
			# tune=name:value,name:value sets float Tuning values for look A/Bs (e.g. tune=hero_radius_energy:0)
			for kv in a.trim_prefix("tune=").split(","):
				var parts := kv.split(":")
				if parts.size() == 2:
					Tuning.set(parts[0], float(parts[1]))
				else:
					push_error("capture_m4a: tune= wants name:value, got '%s'" % kv)
		elif a == "noai":
			# M3's look, for before/after: the pipeline's icons, no wool on the mantle
			Tuning.ai_icons = false
			Tuning.hero_cloth_ai = false
			tag = "_noai"
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_m4a: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(1500.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_m4a: watchdog")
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
	w.player.state.level = 6
	for id in ["drift_road", "blackpine"]:
		w.player.state.find_waypoint(id)
	w.player.refill()
	for s: String in shots:
		await call("_" + s)
	get_tree().quit()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join("m4a_" + name + tag + ".png")
	img.save_png(path)
	print("capture_m4a: ", path)

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _go(zid: String, at: Vector3, face := Vector3(-1, 0, -1)) -> void:
	if w.current.zone_id != zid:
		await w.travel_to(zid)
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, at)))
	w.player.face_toward(face)
	await _wait(90)

## Fights the nearest awake pack a little, so the shot has eyes, bolts and blood.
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
			w.player.skills.cast("leech_bolt" if i % 30 < 24 else "clot_shards")
		await get_tree().process_frame

func _saltwick() -> void:
	await _go("saltwick", Vector3(16, 0, -2))
	await _shot("1_saltwick_market")

func _drift_road() -> void:
	await _go("drift_road", Vector3(14, 0, -100), Vector3(-0.3, 0, -1))
	await _wait(60)
	await _fight(150)
	await _shot("2_drift_road_fight")

func _blackpine() -> void:
	await _go("blackpine", Vector3(-58, 0, -598), Vector3(0.2, 0, -1))
	await _wait(60)
	await _fight(150)
	await _shot("3_blackpine_wood")

func _edge() -> void:
	await _go("drift_road", Vector3(-31, 0, -462), Vector3(-0.2, 0, -1))
	for i in 200:
		await get_tree().process_frame
		if w.is_zone_ready("blackpine") and w.zones["blackpine"].edge_open("drift_bridge"):
			break
	w.player.move_to(Vector3(-35, 0, -486))
	await _wait(60)
	await _shot("4_edge_bridge_crossing")

func _waypoint_menu() -> void:
	await _go("blackpine", w.zones.get("blackpine", w.current).waypoint_point() + Vector3(1.2, 0, 1.2) if w.zones.has("blackpine") else Vector3(-60, 0, -672))
	w.touch_waypoint("blackpine")
	w.waypoint_menu.open()
	w.waypoint_menu.cursor = 1
	await _wait(30)
	await _shot("5_waypoint_menu")
	w.waypoint_menu.close()

func _stash() -> void:
	await _go("saltwick", Vector3(14, 0, -3))
	var st := w.player.state
	for id in ["soot", "peat", "tallow", "flint"]:
		w.shared.deposit(Item.make("cinder", id, 1))
	for i in 40:
		w.shared.deposit(Item.make("cinder", "soot"))
	w.shared.deposit(Item.make("gem", "amber_rough"))
	w.shared.deposit(Item.make("gem", "garnet_cut"))
	w.shared.deposit(Item.make("tinder", "tinder", 14))
	st.backpack.add(st.new_item(Item.make("cinder", "wick")))
	st.backpack.add(st.new_item(Item.make_equip("fur_boots", "magic", 5)))
	w.open_stash()
	await _wait(5)
	w.menu.inventory.cycle_side(1)
	w.menu.inventory.set_cursor("side", Vector2i(0, 0))
	await _wait(20)
	await _shot("6_stash_material_tab")
	w.menu.inventory.cycle_side(1)
	await _wait(10)
	await _shot("6b_stash_shared_tab")
	w.menu.close()

func _map() -> void:
	# Walk a stretch of Drift Road so the map has something explored, then open the full map.
	await _go("drift_road", Vector3(7, 0, -193))
	for p in [Vector3(7, 0, -160), Vector3(17, 0, -80), Vector3(22, 0, -54)]:
		w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, p)))
		await _wait(20)
	await _wait(30)
	await _shot("7b_corner_map")
	w.world_map.set_full(true)
	await _wait(20)
	await _shot("7_full_map")
	w.world_map.set_full(false)

func _cellar() -> void:
	await _go("drift_road", Vector3(22, 0, -80))
	await w.enter_cellar("cellar_drift_1")
	await _wait(60)
	await _fight(120)
	await _shot("8_cellar")
	await w.leave_cellar()

func _mask() -> void:
	await _go("saltwick", Vector3(3.2, 0, 2.6), Vector3(1, 0, 1))
	w.player.face_toward(Vector3(1, 0, 1))
	await _wait(30)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join("m4a_9_mask%s.png" % tag))
	var sp := w.rig.camera.unproject_position(w.player.global_position + Vector3(0, 1.7, 0))
	var crop := img.get_region(Rect2i(int(sp.x) - 60, int(sp.y) - 60, 120, 120))
	crop.resize(360, 360, Image.INTERPOLATE_NEAREST)
	crop.save_png(out_dir.path_join("m4a_9b_mask_crop%s.png" % tag))
	print("capture_m4a: mask", tag)

func _banner() -> void:
	await _go("saltwick", Vector3(8.0, 0, 3.0), Vector3(1, 0, 1))
	await _wait(30)
	await _shot("10_ward_banner")

func _inventory() -> void:
	await _go("saltwick", Vector3(3, 0, 3))
	var st := w.player.state
	for id in ["skinning_knife", "hatchet", "wool_hood", "quilted_coat", "mittens", "fur_boots", "rope_belt"]:
		st.backpack.add(st.new_item(Item.make_equip(id, "magic" if id == "quilted_coat" else "plain", 3)))
	w.menu.open_inventory("pot")
	await _wait(20)
	await _shot("11_inventory_icons")
	w.menu.close()

## The town fire and the waypoint in one frame (the owner confused them; M4a fix 3: before/after).
func _saltwick_waypoint() -> void:
	await _go("saltwick", Vector3(11.0, 0, 3.5), Vector3(1, 0, 1))
	Tuning.camera_distance = 22.0
	w.rig.apply_tuning()
	await _wait(40)
	await _shot("12_saltwick_fire_and_waypoint" + shot_suffix)
	Tuning.camera_distance = 16.0
	w.rig.apply_tuning()
	w.world_map.set_full(true)
	await _wait(20)
	await _shot("12b_saltwick_full_map" + shot_suffix)
	w.world_map.set_full(false)
