extends Node
## M3's evidence on a virtual display (never the owner's desktop), silent: the hero in the square at night from the
## game camera (bare, and in gear), a close crop of the same frame, the inventory with the pipeline's icons, and one
## frame of every Sledge-Hound clip from the viewer. Software rendering (lavapipe): for looking only. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_m3.tscn -- out=<absolute dir outside the repo> [shots=square,gear]
## Shots: square, gear, inventory, hound; face (the bare hero with the camera pulled in to 5 m, two frames a breath
## apart: the mask up close and the coal in its beak; not in the default set); glows (the Meshy hero's armour in each
## quality, tools/play.sh glows: none, magic, rare, set, unique, at the game camera and the close view; not in the default set).

const L := preload("res://scripts/world/square_layout.gd")
const ALL := ["square", "gear", "inventory", "hound"]

var out_dir := ""
var shots: Array = ALL
var square: Square

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("shots="):
			shots = a.trim_prefix("shots=").split(",")
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_m3: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_m3: watchdog (900 s)")
		get_tree().quit(2))
	Tuning.hit_stop = false
	Tuning.whiteout = false
	for s: String in shots:
		await call("_" + s)
	get_tree().quit()

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String, crop := Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if crop.size.x > 0:
		img = img.get_region(crop)
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_m3: ", path)

func _make_square() -> void:
	if square:
		return
	square = load("res://scenes/main/square.tscn").instantiate()
	square.gear_kit = true
	square.save_enabled = false
	square.auto_spawn = false
	add_child(square)
	await square.navigation_ready()
	square.player.god = true

## The hero by the fire, walking down-screen towards the camera (when the mask shows), at the game's camera distance.
func _pose_hero() -> void:
	var hero := square.player
	var map := square.get_world_3d().navigation_map
	var at := L.HERO_START + Vector3(1.5, 0, 2.0)
	hero.global_position = square.crowd.ground(NavigationServer3D.map_get_closest_point(map, at))
	hero.reset_physics_interpolation()
	hero.face_toward(Vector3(1, 0, 1).normalized())
	Tuning.camera_distance = 16.0
	square.rig.apply_tuning()
	square.rig.snap()
	await _wait(40)

func _glows() -> void:
	await _make_square()
	var st := square.player.state
	await _pose_hero()
	for close in [false, true]:
		if close and square.rig.has_method("toggle_close"):
			square.rig.toggle_close()
			await _wait(60)
		for q: String in ["none", "magic", "rare", "set", "unique"]:
			for e: Array in [["body", "quilted_coat"], ["gloves", "mittens"], ["boots", "fur_boots"], ["belt", "rope_belt"]]:
				if q == "none":
					st.equipment.erase(e[0])
				else:
					var it := Item.make_equip(e[1], "rare" if q == "unique" else q, 3)
					it.quality = q
					st.equipment[e[0]] = st.new_item(it)
			st.gear_changed()
			await _wait(4)
			await _shot("m3_glow_%s_%s" % ["close" if close else "game", q], _hero_crop())

func _hero_crop() -> Rect2i:
	var cam := get_viewport().get_camera_3d()
	var p := cam.unproject_position(square.player.global_position + Vector3(0, 1.0, 0))
	return Rect2i(int(p.x) - 200, int(p.y) - 200, 400, 400)

func _square() -> void:
	await _make_square()
	var st := square.player.state
	st.equipment.erase("body")
	st.gear_changed()
	await _pose_hero()
	await _shot("m3_1_square_night_bare")
	await _shot("m3_1b_square_night_bare_crop", _hero_crop())

func _face() -> void:
	await _make_square()
	var st := square.player.state
	st.equipment.erase("body")
	st.gear_changed()
	await _pose_hero()
	Tuning.camera_distance = 5.0
	square.rig.apply_tuning()
	square.rig.snap()
	await _wait(20)
	var cam := get_viewport().get_camera_3d()
	var p := cam.unproject_position(square.player.global_position + Vector3(0, 1.4, 0))
	var vs := Vector2i(get_viewport().get_visible_rect().size)
	var crop := Rect2i(clampi(int(p.x) - 270, 0, vs.x - 540), clampi(int(p.y) - 270, 0, vs.y - 540), 540, 540)
	await _shot("m3_4_face_close", crop)
	await _wait(int(Tuning.hero_coal_breath * 30.0))       # half a breath later at 60 fps
	await _shot("m3_4b_face_close_half_breath", crop)
	Tuning.camera_distance = 16.0
	square.rig.apply_tuning()

func _gear() -> void:
	await _make_square()
	var st := square.player.state
	for e: Array in [["quilted_coat", "rare", "body"], ["hatchet", "plain", "main_hand"], ["wool_hood", "plain", "helm"],
			["mittens", "rare", "gloves"], ["fur_boots", "rare", "boots"], ["rope_belt", "rare", "belt"]]:
		for it: Item in st.backpack.items():
			if it.id == e[0] and it.quality == e[1]:
				st.backpack.remove(it)
				var old := st.equip(it, e[2])
				if old:
					st.backpack.add(old)
				break
	await _pose_hero()
	await _shot("m3_2_square_night_gear")
	await _shot("m3_2b_square_night_gear_crop", _hero_crop())
	# without the helm: the hood and mask with the rare coat and the hatchet
	var hm: Item = st.unequip("helm")
	if hm:
		st.backpack.add(hm)
	await _wait(10)
	await _shot("m3_2c_square_night_rare_hatchet_crop", _hero_crop())

func _inventory() -> void:
	await _make_square()
	square.menu.open_inventory("")
	square.menu.inventory.set_cursor("pack", Vector2i(0, 0))
	await _wait(6)
	await _shot("m3_3_inventory_icons")
	square.menu.close()
	await _wait(2)

func _hound() -> void:
	if square:
		square.queue_free()
		square = null
		await _wait(2)
	var v: HoundViewer = load("res://scenes/viewer/hound_viewer.tscn").instantiate()
	add_child(v)
	v.orbit_speed = 0.0
	v.orbit = deg_to_rad(-55)
	await _wait(3)
	var at := {&"idle": 1.0, &"run": 0.2, &"walk": 0.4, &"bite": 0.45, &"hit": 0.22, &"death": 0.9, &"pounce": 0.4, &"chain_lash": 1.12}
	for k in v.clip_count():
		var c := v.clip_name(k)
		v.select(k)
		await _wait(int(at[c] * 60.0))
		await _shot("m3_4_hound_%d_%s" % [k + 1, c])
	v.queue_free()
