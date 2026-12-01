extends Node
## Renders the arena to PNG frames on a virtual display, for agents to look at without the owner's screen.
## Silent, never on the owner's desktop: run under Xvfb with software Vulkan, frames outside the repo:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --display-driver x11 --audio-driver Dummy --resolution 1280x720 \
##     --path . res://tools/capture/capture.tscn -- out=$HOME/.cache/rimeblood-agents/scratch/rimeblood-capture count=150 preset=c
## User args: out=<dir> (required) count=150 preset=c frames=240 (when to shoot) shots=1 vat_distance=12
##   camera_distance=22 (pull back to see the whole crowd)

var out_dir := ""
var count := 150
var preset := "c"
var frames := 240
var shots := 1
var arena: Arena
var _frame := 0
var _taken := 0

func _ready() -> void:
	for action in InputMap.get_actions():
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() != 2:
			continue
		match kv[0]:
			"out": out_dir = kv[1]
			"count": count = int(kv[1])
			"preset": preset = kv[1]
			"frames": frames = int(kv[1])
			"shots": shots = int(kv[1])
			"vat_distance": Tuning.vat_distance = float(kv[1])
			"camera_distance": Tuning.camera_distance = float(kv[1])
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	Tuning.enemy_health = 160.0
	arena = load("res://scenes/main/arena.tscn").instantiate()
	arena.auto_spawn = false
	add_child(arena)
	await arena.navigation_ready()
	arena.player.god = true
	arena.crowd.respawn = true
	arena.crowd.spawn_ring = Vector2(10.0, 30.0)
	arena.crowd.set_preset(preset)
	arena.crowd.spawn(count)

func _process(_d: float) -> void:
	if not arena or not arena.crowd.enemies.size():
		return
	_frame += 1
	if _frame % 90 == 0:
		arena.skill.cast(arena.player.global_position)
	if _frame >= frames + _taken * 30:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := out_dir.path_join("%s_%d_%02d.png" % [preset, count, _taken])
		img.save_png(path)
		print("capture: ", path)
		_taken += 1
		if _taken >= shots:
			get_tree().quit()
