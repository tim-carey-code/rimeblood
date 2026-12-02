extends Node
## M4f's leftovers for the owner's review: the ember rune over Brannoc (a new hero), the corner and full maps with the
## quest marker (Brannoc's place, then Saltwick's gate as the way to Drift Road's sledges), and the Journal's pages (Quests
## with a quest open, the done fold, Recipes, Lore, and Quests at 150% text). Software rendering (lavapipe), silent, a
## new hero, never saved. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_m4f.tscn -- out=<absolute dir outside the repo>

var out_dir := ""
var w: Overworld

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_m4f: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(600.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_m4f: watchdog")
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
	# The rune over Brannoc, the hero a few metres off; the corner map shows the marker on him.
	var bp := w.current.place("Brannoc").global_position
	var up := w.rig.ground_forward()
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, bp - up * 5.0)))
	w.player.face_toward(up)
	await _settle(90)
	await _shot("rune_brannoc")
	Tuning.camera_distance = Tuning.camera_zoom_min
	w.rig.apply_tuning()
	await _settle(30)
	await _shot("rune_brannoc_close")
	Tuning.camera_distance = 16.0
	w.rig.apply_tuning()
	w.world_map.set_full(true)
	await _settle(10)
	await _shot("map_full_brannoc")
	w.world_map.set_full(false)
	# The Quay Pot done, Tova's job taken: the marker is Saltwick's gate (the way to the sledges).
	for ev: Array in [["talk", ["brannoc"]], ["open_panel", ["pot"]], ["stoke", ["kindle_up"]], ["stoke", ["brighten"]], ["talk", ["brannoc"]], ["talk", ["tova"]]]:
		w.quest_event(ev[0], ev[1])
	var block := Loot.make_frozen("lancet", 5, 0.0, "normal")
	st.backpack.add(block)
	w.quest_event("pickup", QuestBook.item_tags(block))
	await _settle(30)
	await _shot("map_corner_gate")
	w.world_map.set_full(true)
	await _settle(10)
	await _shot("map_full_gate")
	w.world_map.set_full(false)
	# The Journal.
	var j := w.menu.journal
	w.menu.open(GameMenu.TAB_JOURNAL)
	await _settle(4)
	j.set_cursor("list", "the_relief_sledge")
	await _settle(4)
	await _shot("journal_quests")
	j.set_cursor("list", "what_the_ice_keeps")
	j.select()
	j.set_cursor("list", "fold:done")
	j.select()
	j.set_cursor("list", "the_quay_pot")
	await _settle(4)
	await _shot("journal_done_open")
	j.set_page("recipes")
	st.forgings_known.append("banked_fire")
	j.build_nodes()
	j.set_cursor("list", "forging:banked_fire")
	await _settle(4)
	await _shot("journal_recipes")
	j.set_page("lore")
	await _settle(4)
	await _shot("journal_lore")
	j.set_page("quests")
	w.menu.set_text_size(1.5)
	j.build_nodes()
	j.set_cursor("list", "the_relief_sledge")
	await _settle(4)
	await _shot("journal_text150")
	w.menu.set_text_size(1.0)
	get_tree().quit()

func _settle(frames: int) -> void:
	for i in frames:
		w.crowd.clear_hostiles()
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_m4f: ", path)
