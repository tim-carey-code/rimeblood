extends Node
## M4c's evidence on a virtual display (never the owner's desktop), silent: the Barrow Door in the mill's yard, a room of
## each floor with its pack, the Gnawing Hall with its fire bowls, Skarrow asleep, and a frame of each of his moves' tells
## (swipe, slam, ice hurl, belly roar, hollow call, feast, split hurl, triple slam, ceiling fall, grab, the grab's hold) and
## a corpse burning by a bowl. Software rendering (lavapipe): fine for looking, useless for GPU numbers. A new hero, never
## saved. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --display-driver x11 --audio-driver Dummy --resolution 1280x720 \
##     --fixed-fps 60 --path . res://tools/capture/capture_m4c.tscn -- out=<absolute dir outside the repo> [shots=a,b]

const ALL := ["door", "barrows_1", "barrows_2", "barrows_3", "hall", "moves", "burn"]
const MOVES := ["swipe", "two_fist_slam", "ice_hurl", "belly_roar", "hollow_call", "split_hurl", "triple_slam", "ceiling_fall", "grab", "feast"]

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
		push_error("capture_m4c: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(1500.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_m4c: watchdog")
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
	var st := w.player.state
	st.add_xp(Rules.xp_for_level(10) - st.xp)
	st.quests["sledge_hound_slain"] = true
	st.quests["frostgate_relit"] = true
	st.find_waypoint("frostgate_mill")
	w.player.refill()
	for s: String in shots:
		await call("_" + s)
	get_tree().quit()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join("m4c_" + name + ".png")
	img.save_png(path)
	print("capture_m4c: ", path)

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _put(at: Vector3, face := Vector3(0, 0, -1)) -> void:
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, at)))
	w.player.face_toward(face)

func _door() -> void:
	await w.travel_to("frostgate_mill")
	var d := w.current.place("Barrow Door")
	_put(d.global_position + Vector3(0, 0, 5))
	await _wait(90)
	await _shot("door")

func _floor(fid: String) -> void:
	if w.current.zone_id != fid:
		await w.take_stair(fid)
	var z := w.current
	var m: Marker3D = null
	for s in z.spawn_markers():
		if s.get_meta("variant") == "normal":
			m = s
			if (s.get_meta("mix") as Dictionary).has("rimelice"):
				break
	w.spawn_pack(z, m)
	_put(m.global_position + Vector3(0, 0, 9))
	await _wait(60)
	await _shot(fid)
	w.crowd.clear_hostiles()

func _barrows_1() -> void:
	await _floor("barrows_1")

func _barrows_2() -> void:
	await _floor("barrows_2")

func _barrows_3() -> void:
	await _floor("barrows_3")

func _hall() -> void:
	if w.current.zone_id != "gnawing_hall":
		await w.take_stair("gnawing_hall")
	if w.boss == null:
		w.spawn_boss(w.current)
	_put(w.current.start_point() + Vector3(0, 0, -8))
	await _wait(90)
	await _shot("hall")

## Each move's tell, half way through it, Skarrow facing the hero 7 m off.
func _moves() -> void:
	await _hall()
	var b := w.skarrow_brain
	var boss := w.boss
	for id: String in MOVES:
		b.reset()
		b.wake()
		boss.health = boss.max_health * (0.25 if id in ["triple_slam", "ceiling_fall", "grab"] else (0.6 if id in ["hollow_call", "split_hurl", "feast"] else 1.0))
		b._update_phase()
		b.call_t = 999.0
		_put(boss.global_position + Vector3(0, 0, 4.5 if id in ["swipe", "grab", "belly_roar", "triple_slam"] else 8.0))
		await _wait(5)
		if b.move != "":
			b._end()                    # he may have started a move of his own in those frames
		b._begin(id)
		var tell := float(b.data.moves[id].tell)
		var t := 0.0
		while t < (2.5 if id == "feast" else tell * 0.6) and b.move == id:
			await _wait(1)
			t += 1.0 / 60.0
		await _shot("skarrow_" + id)
		if id == "grab":
			while b.move == "grab" and not w.player.held and b.move_t < tell + 0.3:
				await _wait(1)
			await _wait(20)
			await _shot("skarrow_grab_held")
		while b.move != "":
			await _wait(1)

func _burn() -> void:
	await _hall()
	var b := w.skarrow_brain
	var bowl: Vector3 = b.bowls[0]
	var to := b.home - bowl
	to.y = 0.0
	w.crowd.corpses.add(GameData.enemy_def("hollowed"), "normal", 11, w.crowd.ground(bowl + to.normalized() * 2.4), 0.0, 1.0)
	_put(bowl + to.normalized() * 7.0)
	await _wait(220)
	await _shot("burn")
