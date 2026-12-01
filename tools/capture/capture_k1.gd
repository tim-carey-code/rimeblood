extends Node
## M4e K1 (roadmap M4E_REGION1_PLAN.md, owner override of D5): the Rimeblood kit's sample set (tools/art/build_kit_k1.py,
## assets/art/kit/k1/) set down beside Drift Road's gate road at night, from the game camera at its default 16 m and at
## its widest 22 m, among the grey Kenney pieces it would replace, for the owner's art review next to concept sheet 03.
## Software rendering (lavapipe), silent, a new hero, never saved; nothing in the game loads the kit yet. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_k1.tscn -- out=<absolute dir outside the repo>

const KIT := "res://assets/art/kit/k1/"
const HERO := Vector3(19.0, 0.0, -66.0)
## [piece, right (m), up (m) on screen from the hero, yaw (deg; 0: its front to the camera), scale]: a village edge round
## the hero, in view at the default zoom.
const SET := [
	["longhouse", -8.5, 8.0, -15.0, 1.0],
	["palisade", 6.0, 11.0, 0.0, 1.0],
	["frozen_pine", -14.0, -3.0, 0.0, 1.0],
	["frozen_pine", 12.5, 3.0, 40.0, 0.85],
	["rock_a", 4.0, -5.5, 20.0, 1.0],
	["rock_b", -6.5, -7.0, 80.0, 1.0],
	["rock_c", 10.0, -5.0, 140.0, 1.0],
	["ruin_wall", 2.0, 15.0, 10.0, 1.0],
]

var out_dir := ""
var w: Overworld

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_k1: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(600.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_k1: watchdog")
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
	w.player.state.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	w.crowd.clear_hostiles()
	w.auto_spawn = false
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, HERO)))
	for i in 10:
		await get_tree().process_frame
	var hero := w.player.global_position
	var right := w.rig.ground_right()
	var up := w.rig.ground_forward()
	var holder := Node3D.new()
	holder.name = "KitK1"
	w.current.add_child(holder)
	for s: Array in SET:
		var scene: PackedScene = load(KIT + str(s[0]) + ".glb")
		var n: Node3D = scene.instantiate()
		n.position = hero + right * float(s[1]) + up * float(s[2])
		n.position.y = 0.0
		n.rotation.y = w.rig.rotation.y + deg_to_rad(float(s[3]))
		n.scale = Vector3.ONE * float(s[4])
		holder.add_child(n)
		# The longhouse's windows are its warm light (the frame's orange): a small light behind them, no shadow.
		if s[0] == "longhouse":
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.55, 0.2)
			l.light_energy = 1.2
			l.omni_range = 6.0
			l.position = n.position + n.basis * Vector3(2.0, 1.6, -4.0)
			holder.add_child(l)
	w.player.face_toward(Vector3(-1, 0, -1))
	for i in 120:
		w.crowd.clear_hostiles()
		await get_tree().process_frame
	w.crowd.clear_hostiles()
	for i in 4:
		await get_tree().process_frame
	await _shot("k1_16m")
	Tuning.camera_distance = Tuning.camera_zoom_max
	w.rig.apply_tuning()
	for i in 30:
		await get_tree().process_frame
	await _shot("k1_22m")
	get_tree().quit()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_k1: ", path)
