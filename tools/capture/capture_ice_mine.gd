extends Node
## C1: the Ice Mine's evidence on a virtual display (never the owner's desktop), silent: the top of floor 1 (the stair up
## to the Falls Road), a cutting with its block stacks and a pack, Splitmaul's room, the Sealed Cutters event (its card, a thaw, the cutters fighting and a re-seal beam, the Rime-Warden, the bonus chest), a hall's roof-ice pillars on floor 2,
## the floor-2 waypoint, and the Red Seam with Mother Seamfast and the chest. A new level 12 hero, never saved. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --display-driver x11 --audio-driver Dummy --resolution 1280x720 \
##     --fixed-fps 60 --path . res://tools/capture/capture_ice_mine.tscn -- out=<absolute dir outside the repo> [shots=a,b]

const ALL := ["stair", "cutting", "splitmaul", "event", "hall", "waypoint", "seam"]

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
		push_error("capture_ice_mine: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_ice_mine: watchdog")
		get_tree().quit(2))
	Tuning.hit_stop = false
	Tuning.whiteout = false
	w = load("res://scenes/main/world.tscn").instantiate()
	w.save_enabled = false
	w.load_on_start = false
	w.ice_mine_practice = true
	add_child(w)
	while not w.ready_done:
		await get_tree().process_frame
	w.player.god = true
	for s: String in shots:
		await call("_" + s)
	get_tree().quit()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join("ice_mine_" + name + ".png")
	img.save_png(path)
	print("capture_ice_mine: ", path)

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _put(at: Vector3, face := Vector3(0, 0, -1)) -> void:
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, at)))
	w.player.face_toward(face)

func _go(fid: String) -> void:
	if w.current.zone_id != fid:
		await w.take_stair(fid)
	w.crowd.clear_hostiles()

func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)

## The room of the given prefab nearest the stair (by depth), and the pack marker in it if any.
func _room(prefab: String) -> Dictionary:
	var rooms: Array = w.current.layout.gen.rooms
	var best: Dictionary = {}
	for r: Dictionary in rooms:
		if str(r.prefab) == prefab and (best.is_empty() or int(r.depth) < int(best.depth)):
			best = r
	return best

func _pack_in(r: Dictionary) -> Marker3D:
	for m in w.current.spawn_markers():
		if m.get_meta("variant") == "normal" and Vector2(m.global_position.x, m.global_position.z).distance_to(r.at) < 8.0:
			return m
	return null

func _stair() -> void:
	await _go("ice_mine_1")
	_put(w.current.start_point())
	await _wait(90)
	await _shot("stair")

func _cutting() -> void:
	await _go("ice_mine_1")
	var r := _room("cutting")
	var m := _pack_in(r)
	if m:
		w.spawn_pack(w.current, m)
	_put(_v3(r.at) + Vector3(0, 0, 4))
	await _wait(60)
	await _shot("cutting")
	w.crowd.clear_hostiles()

func _splitmaul() -> void:
	await _go("ice_mine_1")
	var u: Marker3D = w.current.spawn_markers().filter(func(m: Marker3D) -> bool: return m.get_meta("variant") == "unique")[0]
	w.spawn_pack(w.current, u)
	_put(u.global_position + Vector3(0, 0, 7))
	await _wait(60)
	await _shot("splitmaul")
	w.crowd.clear_hostiles()

func _hall() -> void:
	await _go("ice_mine_2")
	var r := _room("hall")
	var m := _pack_in(r)
	if m:
		w.spawn_pack(w.current, m)
	_put(_v3(r.at) + Vector3(0, 0, 5))
	await _wait(60)
	await _shot("hall")
	w.crowd.clear_hostiles()

func _waypoint() -> void:
	await _go("ice_mine_2")
	_put(w.current.place("Waypoint").global_position + Vector3(2, 0, 4))
	await _wait(90)
	await _shot("waypoint")

func _seam() -> void:
	await _go("ice_mine_2")
	var lay = w.current.layout
	var u: Marker3D = w.current.spawn_markers().filter(func(m: Marker3D) -> bool: return m.get_meta("variant") == "unique")[0]
	w.spawn_pack(w.current, u)
	# The camera looks along -x -z: stand on the seam's room side, offset so the seam is up the screen from the hero.
	var seam: Vector2 = lay.seam_at
	var dir: Vector2 = lay.seam_dir
	_put(_v3(seam - dir * 9.0 + Vector2(4.0, 4.0)), _v3(dir))
	await _wait(60)
	await _shot("seam")
	w.crowd.clear_hostiles()

## Floor 1's event, The Sealed Cutters: the three cutters in the ice with the Rime-Callers come, then the chest it leaves.
func _event() -> void:
	await _go("ice_mine_1")
	var ev := w.events
	var sp := ev.start_point("ice_mine_1")
	var figs := w.current.dressing.event_nodes
	# The card near the start stone.
	_put(sp + Vector3(1.5, 0, 3.0), Vector3(0, 0, -1))
	await _wait(30)
	await _shot("event_card")
	# Begun: a thaw under way on the middle cutter (the bar over the ice, the tracker).
	w.use({"kind": "event"})
	await _wait(20)
	ev._undo_t = 1.0e6
	_put(figs[1].global_position + Vector3(1.4, 0, 0.4), Vector3(-1, 0, 0))
	await _wait(5)
	w.use(w.nearest_use(w.player))
	await _wait(100)
	await _shot("event_thaw")
	for i in 120:
		await _wait(1)
		if not ev.sealed(1):
			break
	# A freed cutter fighting beside the hero, and a re-seal beam at it.
	await _wait(90)
	ev._undo_t = 0.0
	await _wait(60)
	await _shot("event_fight")
	var rs := ev.reseal()
	if not rs.is_empty():
		w.crowd.damage_enemy(rs.caller, 1.0, w.player)
	ev._undo_t = 1.0e6
	# The other two, then the Rime-Warden.
	for k in [0, 2]:
		w.crowd.clear_hostiles()
		_put(figs[k].global_position + Vector3(1.4, 0, 0))
		await _wait(5)
		w.use(w.nearest_use(w.player))
		for i in 220:
			await _wait(1)
			if not ev.sealed(k):
				break
	var lead := ev.leader()
	if lead:
		_put(lead.global_position + Vector3(4.0, 0, 4.0), Vector3(-1, 0, -1))
		await _wait(45)
		await _shot("event_warden")
		w.crowd.damage_enemy(lead, 999999.0, w.player)
	await _wait(20)
	var chest := w.current.place("Cache_event_the_sealed_cutters")
	if chest:
		_put(chest.global_position + Vector3(2.5, 0, 2.5))
		await _wait(30)
		await _shot("event_chest")
	w.crowd.clear_hostiles()
