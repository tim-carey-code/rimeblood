extends Node
## Renders Red Slush and Gorge on a virtual display (never the owner's desktop), on the M1 strip at night: a pool under a
## pack at the default zoom and in the close view, and two Thralls crouched eating corpses (close view, two frames of
## the loop). Silent. Run under Xvfb, frames outside the repo:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --display-driver x11 --audio-driver Dummy --resolution 1280x720 \
##     --fixed-fps 60 --path . res://tools/capture/capture_slush_gorge.tscn -- out=<absolute dir outside the repo>

const HOL := preload("res://data/enemies/hollowed.tres")
const THRALL := preload("res://data/enemies/thrall.tres")

var out_dir := ""
var strip: Strip

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_slush_gorge: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	Tuning.hit_stop = false
	strip = load("res://scenes/main/strip.tscn").instantiate()
	strip.save_enabled = false
	strip.load_on_start = false
	strip.auto_spawn = false
	add_child(strip)
	await strip.navigation_ready()
	var hero := strip.player
	hero.god = true
	var st := hero.state
	st.add_xp(Rules.xp_for_level(8) - st.xp)
	st.ranks = {"clot_shell": 1, "red_slush": 3, "raise_thrall": 1, "gorge": 1}
	var map := strip.get_world_3d().navigation_map
	var c := strip.fire.global_position + Vector3(0, 0, -12)
	hero.global_position = strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, c))
	hero.reset_physics_interpolation()
	hero.face_toward(Vector3(0, 0, -1))
	strip.rig.snap()
	# A pack walking into a pool.
	var pack: Array[Enemy] = []
	for i in 5:
		var p := strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, c + Vector3(-2.4 + 1.2 * i, 0, -7.5 + (i % 2))))
		var e := strip.crowd.spawn_enemy(HOL, p, {"level": 1, "aggro": false})
		e.max_health = 5000.0
		e.health = 5000.0
		e.facing = Vector3(0, 0, 1)
		e.attack_cd = 1e9
		pack.append(e)
	await _wait(20)
	hero.lock_target = pack[2]
	hero.skills.cast("red_slush")
	hero.lock_target = null
	await _wait(50)
	await _shot("slush_default")
	strip.rig.toggle_close()
	await _settle()
	await _shot("slush_close")
	strip.rig.toggle_close()
	await _settle()
	# Gorge: the pack gone, two corpses, two Thralls sent to eat.
	hero.skills.clear_pools()
	strip.crowd.clear()
	strip.crowd.corpses.clear()
	await _wait(5)
	for x: float in [-2.0, 2.0]:
		strip.crowd.corpses.add(HOL, "normal", 6, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, c + Vector3(x, 0, -4.5))), 0.6 * x, 1.0)
		# Each Thrall comes at its corpse from the side, so the close view sees it eat in profile.
		strip.crowd.spawn_minion(THRALL, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, c + Vector3(x * 2.2, 0, -4.5))), 8, 1, "raise_thrall", false)
	await _wait(20)
	hero.face_toward(Vector3(0, 0, -1))
	hero.skills.cast("gorge")
	strip.rig.toggle_close()
	for i in 240:
		await get_tree().process_frame
		var all := strip.crowd.allies.all(func(a: Enemy) -> bool: return a.eating)
		if all:
			break
	await _wait(18)
	await _shot("gorge_eat_a")
	await _wait(14)
	await _shot("gorge_eat_b")
	for i in 120:
		await get_tree().process_frame
		if hero.skills.feasts.is_empty():
			break
	await _wait(20)
	await _shot("gorge_fed")
	get_tree().quit()

func _settle() -> void:
	for i in 240:
		await get_tree().process_frame
		if strip.rig.zoom_settled():
			break

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_slush_gorge: ", path)
