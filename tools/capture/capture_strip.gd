extends Node
## Renders the M1a strip to PNG frames on a virtual display (never the owner's desktop), for agents and
## reviewers to look at: the fire, a fight with Leech Bolts in the air, the champions, the unique with its
## bar, Thralls, and the skill tree. Silent; the owner's save is never touched. Run under Xvfb with
## software Vulkan, frames outside the repo:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --display-driver x11 --audio-driver Dummy --resolution 1280x720 \
##     --path . res://tools/capture/capture_strip.tscn -- out=$HOME/.cache/openclaw/project-scratch/rimeblood-capture

var out_dir := ""
var strip: Strip

func _ready() -> void:
	for action in InputMap.get_actions():
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_strip: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	Tuning.hit_stop = false
	strip = load("res://scenes/main/strip.tscn").instantiate()
	strip.save_enabled = false
	strip.load_on_start = false
	add_child(strip)
	for i in 120:
		await get_tree().physics_frame
		if strip.crowd.enemies.size() > 0:
			break
	var hero := strip.player
	hero.god = true
	hero.state.add_xp(Rules.xp_for_level(4))
	for id in ["clot_shards", "raise_thrall", "red_mist"]:
		hero.state.place_skill(id)
	hero.refill()
	await _wait(30)
	await _shot("01_fire")
	# A fight with the first packs: walk in, lock, Leech Bolt and Clot Shards.
	_place(Vector3(-2, 0, 40))
	await _wait(70)
	hero.toggle_lock()
	for i in 50:
		hero.skills.cast("leech_bolt" if i % 3 else "clot_shards")
		await _wait(4)
	await _shot("02_fight")
	for i in 120:
		hero.skills.cast("leech_bolt" if i % 3 else "clot_shards")
		await _wait(4)
	hero.skills.cast("raise_thrall")
	await _wait(10)
	hero.skills.cast("raise_thrall")
	await _wait(60)
	await _shot("03_thralls_corpses")
	# The champions and the unique (its name and bar at the top).
	_place(Vector3(3, 0, -16))
	await _wait(90)
	await _shot("04_champions")
	_place(Vector3(-2, 0, -36))
	await _wait(80)
	hero.lock_target = strip.unique
	await _wait(10)
	await _shot("05_unique")
	strip.menu.open(GameMenu.TAB_SKILLS)
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("06_skill_tree")
	strip.menu.open(GameMenu.TAB_CHARACTER)
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("07_character")
	strip.menu.close()
	get_tree().quit()

func _place(p: Vector3) -> void:
	var hero := strip.player
	hero.global_position = strip.crowd.ground(p)
	hero.reset_physics_interpolation()
	hero.face_toward(Vector3(0, 0, -1))
	strip.rig.snap()

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_strip: ", path)
