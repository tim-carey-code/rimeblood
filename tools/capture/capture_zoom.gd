extends Node
## The close view (V / L3): the same spot from the normal camera, halfway through the push in, and the close view, for
## the owner's review of the framing. Saltwick's market and Drift Road's Whale Strand, at night. Software rendering (lavapipe), silent, a new hero, never saved. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_zoom.tscn -- out=<absolute dir outside the repo>

## [shot name, zone, where the hero stands (x, z)]: each gives <name>_normal, <name>_half and <name>_close.
const SHOTS := [
	["saltwick_market", "saltwick", Vector2(15.0, -1.0)],
	["drift_whale_strand", "drift_road", Vector2(4.0, -228.0)],
]

var out_dir := ""
var only: Array = []                  ## shots=a,b: just these
var w: Overworld

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("shots="):
			only = Array(a.trim_prefix("shots=").split(","))
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_zoom: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_zoom: watchdog")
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
	for id in ["drift_road", "blackpine_wood"]:
		w.player.state.find_waypoint(id)
	for s: Array in SHOTS:
		if not only.is_empty() and not only.has(s[0]):
			continue
		if w.current == null or w.current.zone_id != s[1]:
			await w.travel_to(str(s[1]))
			w.auto_spawn = false
			await _settle(20)
		Tuning.camera_distance = 16.0
		w.rig.set_close(false, true)
		var map := w.get_world_3d().navigation_map
		var at: Vector2 = s[2]
		w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(map, Vector3(at.x, 0, at.y))))
		w.player.face_toward(-w.rig.ground_right() - w.rig.ground_forward() * 0.3)
		await _settle(90)
		await _shot(str(s[0]) + "_normal")
		w.rig.toggle_close()
		while w.rig.close_blend < 0.5:
			await get_tree().process_frame
		await _shot(str(s[0]) + "_half")
		while not w.rig.zoom_settled():
			await get_tree().process_frame
		await _settle(20)
		await _shot(str(s[0]) + "_close")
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
	print("capture_zoom: ", path)
