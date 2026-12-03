extends Node
## The snow pass (ground, falling snow, blowing snow, ground mist): the same spots before and after, for the owner's
## review. Saltwick's market, Drift Road's Whale Strand, Blackpine Wood at night and in the Whiteout, and the close view.
## Software rendering (lavapipe), silent, a new hero, never saved. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_snow.tscn -- out=<absolute dir outside the repo> [shots=a,b]

## [shot name, zone, where the hero stands (x, z) or null for the zone's arrival point, whiteout, close view]
const SHOTS := [
	["saltwick_market", "saltwick", Vector2(15.0, -1.0), false, false],
	["drift_road", "drift_road", Vector2(4.0, -228.0), false, false],
	["drift_road_close", "drift_road", Vector2(4.0, -228.0), false, true],
	["blackpine", "blackpine", null, false, false],
	["blackpine_whiteout", "blackpine", null, true, false],
]

var out_dir := ""
var only: Array = []
var hide: Array = []                  ## hide=drift,near,flakes: leave these out (to look at one part alone)
var w: Overworld

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("shots="):
			only = Array(a.trim_prefix("shots=").split(","))
		elif a.begins_with("hide="):
			hide = Array(a.trim_prefix("hide=").split(","))
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_snow: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(1500.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_snow: watchdog")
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
	for id in ["drift_road", "blackpine"]:
		w.player.state.find_waypoint(id)
	for s: Array in SHOTS:
		if not only.is_empty() and not only.has(s[0]):
			continue
		if w.current == null or w.current.zone_id != s[1]:
			await w.travel_to(str(s[1]))
			w.auto_spawn = false
			await _settle(20)
		if w.look and w.look.whiteout() != bool(s[3]):
			w.look.set_whiteout(bool(s[3]))
		Tuning.camera_distance = 16.0
		w.rig.set_close(bool(s[4]), true)
		if s[2] != null:
			var map := w.get_world_3d().navigation_map
			var at: Vector2 = s[2]
			w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(map, Vector3(at.x, 0, at.y))))
		w.player.face_toward(-w.rig.ground_right() - w.rig.ground_forward() * 0.3)
		# A short walk so the footprints show behind him.
		var start := w.player.global_position
		for i in 70:
			w.player.global_position = start + w.rig.ground_right() * (i * 0.06)
			w.player.face_toward(w.rig.ground_right())
			if i % 10 == 0:
				w.player.foot_planted.emit("l" if (i / 10) % 2 == 0 else "r", w.player.global_position, w.rig.ground_right())
			w.crowd.clear_hostiles()
			await get_tree().process_frame
		# He was put down here: start the snow afresh round him (a moved emitter leaves a dotted trail).
		for sn: GPUParticles3D in [w.look.snow_fine, w.look.snow_big, w.look.snow_near]:
			sn.restart()
		await _settle(60)
		await _hide_parts()
		await _shot(str(s[0]))
	get_tree().quit()

func _hide_parts() -> void:
	var look: NightLook = w.look
	if look == null or hide.is_empty():
		return
	if hide.has("drift"):
		for mi in look.drift_sheets:
			mi.visible = false
	if hide.has("near") and look.snow_near:
		look.snow_near.visible = false
	if hide.has("flakes"):
		look.snow_fine.visible = false
		look.snow_big.visible = false
	await get_tree().process_frame

func _settle(frames: int) -> void:
	for i in frames:
		w.crowd.clear_hostiles()
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_snow: ", path)
