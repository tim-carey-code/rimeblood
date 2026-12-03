extends Node
## Brannoc pulls coals (owner 2026-12-03) for the owner's review: a lancet set Soot then Tallow, the tracker's "wrong order"
## line, Brannoc's menu with Pull coals, his list with the fee, and after the pull. Software rendering (lavapipe), silent,
## a new hero, never saved. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_pull.tscn -- out=<absolute dir outside the repo>

var out_dir := ""
var w: Overworld

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_pull: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(300.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_pull: watchdog")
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
	for ev: Array in [["talk", ["tova"]], ["near", ["sledge"]], ["waypoint", ["drift_road"]], ["home", ["town"]], ["talk", ["tova"]],
			["talk", ["brannoc"]], ["open_panel", ["pot"]], ["stoke", ["kindle_up"]], ["stoke", ["brighten"]], ["talk", ["brannoc"]], ["talk", ["brannoc"]]]:
		w.quest_event(ev[0], ev[1])
	st.gold = 180
	var lancet: Item = null
	for it: Item in st.backpack.items():
		if it.id == "gutting_lancet" and it.sockets == 2:
			lancet = it
	if lancet == null:
		lancet = st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 2))
		st.backpack.add(lancet)
	var r := RandomNumberGenerator.new()
	Forging.insert(lancet, st.new_item(Item.make("cinder", "soot")), r)
	Forging.insert(lancet, st.new_item(Item.make("cinder", "tallow")), r)
	w.refresh_tracker()
	w.tracker.refresh(true)
	var bp := w.current.place("Brannoc").global_position
	var up := w.rig.ground_forward()
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, bp - up * 2.0)))
	w.player.face_toward(up)
	await _settle(60)
	await _shot("pull_tracker")
	w.talk.open("brannoc")
	while w.talk.mode == "pages":
		w.talk.next_page()
	w.talk.cursor = w.talk.options.find("pull")
	await _settle(10)
	await _shot("pull_menu")
	w.talk.choose(w.talk.options.find("pull"))
	await _settle(10)
	await _shot("pull_list")
	w.talk.choose(0)
	await _settle(10)
	await _shot("pull_done")
	get_tree().quit(0)

func _settle(frames: int) -> void:
	for i in frames:
		w.crowd.clear_hostiles()
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_pull: ", path)
