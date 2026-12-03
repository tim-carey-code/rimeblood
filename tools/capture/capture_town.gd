extends Node
## M4e town dressing (the owner's Meshy props set down in the world, Saltwick's lanterns and chimney smoke): shots for
## the owner's art review from the game camera at night. Saltwick's market (the stash chest, the Hearth-Pot, Brannoc's
## anvil), the forge's boat shed, the gate's whale bones and lanterns, the square's chimney smoke, the overlook road;
## Drift Road's Whale Strand (the ward stone waypoint, whale bones), the Shore path's boats, the Salting Shed; Frostgate
## Mill's great hearth and braziers cold, then relit. Each at the default zoom (16 m); `close` shots at the nearest zoom.
## Software rendering (lavapipe), silent, a new hero, never saved. Run:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --fixed-fps 60 --path . res://tools/capture/capture_town.tscn -- out=<absolute dir outside the repo> [shots=a,b] [whiteout]

## [shot name, zone, what to frame (x, z), zoom ("" default, "close" nearest, "wide" widest), "lit" (the mill relit)]:
## the hero stands a few metres below the subject on screen (on the camera's side, so nothing he walks behind hides it).
const SHOTS := [
	["saltwick_market", "saltwick", Vector2(17.0, -4.0), ""],
	["saltwick_stash_close", "saltwick", Vector2(15.3, -4.7), "close"],
	["saltwick_anvil_close", "saltwick", Vector2(29.3, -5.6), "close"],
	["saltwick_forge_boat", "saltwick", Vector2(35.6, 2.6), "wide"],
	["saltwick_boat_close", "saltwick", Vector2(35.6, 2.6), "close"],
	["saltwick_gate", "saltwick", Vector2(23.0, -28.0), ""],
	["saltwick_gate_bones_close", "saltwick", Vector2(17.2, -25.6), "close"],
	["saltwick_square", "saltwick", Vector2(0.0, -4.0), "wide"],
	["saltwick_smoke", "saltwick", Vector2(6.0, -16.0), "wide"],
	["saltwick_overlook", "saltwick", Vector2(1.0, -40.0), ""],
	["drift_whale_strand", "drift_road", Vector2(4.0, -232.0), ""],
	["drift_ward_stone_close", "drift_road", Vector2(12.0, -226.0), "close"],
	["drift_shore_boats", "drift_road", Vector2(-25.0, -195.0), "wide"],
	["drift_salting_shed", "drift_road", Vector2(57.0, -108.0), ""],
	["edge_bridge", "drift_road", Vector2(-33.0, -474.0), "wide"],
	["edge_gate", "drift_road", Vector2(23.0, -40.0), "wide"],
	["mill_hearth_cold", "frostgate_mill", Vector2(-95.0, -1080.0), ""],
	["mill_braziers_cold", "frostgate_mill", Vector2(-84.0, -1072.0), ""],
	["mill_hearth_lit", "frostgate_mill", Vector2(-95.0, -1080.0), "", "lit"],
	["mill_braziers_lit", "frostgate_mill", Vector2(-84.0, -1072.0), "", "lit"],
	["mill_hearth_close", "frostgate_mill", Vector2(-95.0, -1080.0), "close", "lit"],
	# Prop plan batch 1 (2026-12-03, the owner's TRELLIS stones and rocks; `shots=b1_*`). A name in place of the spot is
	# found in the zone's layout (_spot).
	["b1_drift_waypoint", "drift_road", Vector2(12.0, -226.0), ""],
	["b1_drift_waypoint_close", "drift_road", Vector2(12.0, -225.0), "close"],   # the hero just outside the ring
	["b1_drift_waypoint_unlit", "drift_road", Vector2(12.0, -226.0), "", "unlit"],
	["b1_saltwick_waypoint", "saltwick", Vector2(20.0, 1.0), ""],
	["b1_drift_road_rocks", "drift_road", "rocks", ""],
	["b1_drift_road_boulder", "drift_road", "boulder", ""],
	["b1_saltwick_cliff_lip", "saltwick", "lip", "wide"],
	["b1_drift_island", "drift_road", "island", "wide"],
	["b1_drift_cairn", "drift_road", Vector2(-43.0, -315.0), ""],
	["b1_drift_cairn_close", "drift_road", Vector2(-43.0, -315.0), "close"],
]

var out_dir := ""
var only: Array = []                  ## shots=a,b: just these
var whiteout := false                 ## `whiteout`: every shot in the Whiteout's look
var w: Overworld

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("shots="):
			only = Array(a.trim_prefix("shots=").split(","))
		elif a == "whiteout":
			whiteout = true
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_town: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		push_error("capture_town: watchdog")
		get_tree().quit(2))
	Tuning.hit_stop = false
	Tuning.whiteout = whiteout
	w = load("res://scenes/main/world.tscn").instantiate()
	w.save_enabled = false
	w.load_on_start = false
	add_child(w)
	while not w.ready_done:
		await get_tree().process_frame
	w.player.god = true
	for id in ["drift_road", "frostgate_mill"]:
		w.player.state.find_waypoint(id)
	for s: Array in SHOTS:
		if not only.is_empty() and not only.has(s[0]):
			continue
		if w.current == null or w.current.zone_id != s[1]:
			await w.travel_to(str(s[1]))
			w.auto_spawn = false
			await _settle(20)
		if s.size() > 4 and s[4] == "lit" and not w.current.dressing.fire_lit:
			w.current.dressing.set_fire_lit(true)
		match str(s[3]):
			"close": Tuning.camera_distance = Tuning.camera_zoom_min
			"wide": Tuning.camera_distance = Tuning.camera_zoom_max
			_: Tuning.camera_distance = 16.0
		w.rig.apply_tuning()
		var map := w.get_world_3d().navigation_map
		var at: Vector2 = s[2] if s[2] is Vector2 else _spot(str(s[2]))
		var up := w.rig.ground_forward()
		var back := 2.5 if s[3] == "close" else 4.5
		var stand := Vector3(at.x, 0, at.y) - up * back
		w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(map, stand)))
		w.player.face_toward(up)
		await _settle(90)
		if w.boss and is_instance_valid(w.boss) and w.boss.alive:
			w.crowd.damage_enemy(w.boss, w.boss.max_health * 2.0, w.player)   # the hound falls (it would fight)
			await _settle(150)
		if OS.get_cmdline_user_args().has("probe"):
			_probe(w.player.global_position)
		var unlit: bool = s.size() > 4 and s[4] == "unlit"
		if w.current.dressing.waypoint_fire:
			w.current.dressing.set_waypoint_lit(not unlit)   # `unlit`: the ward flame not yet found (no settle: a
			await get_tree().process_frame                      # touch would light it again)
		await _shot(str(s[0]))
	get_tree().quit()

## A batch-1 subject found in the current zone's layout: "rocks" the shoulder rocks thickest within 30 m of the waypoint,
## "boulder" the first road rock obstacle, "lip" the middle of Saltwick's cliff lip, "island" the first island's centre.
func _spot(what: String) -> Vector2:
	var zl := w.current.layout
	match what:
		"rocks":
			var best := Vector2.ZERO
			var most := -1
			var all := zl.rocks()
			for r: Array in all:
				var p := Vector2(r[0], r[1])
				if p.distance_to(zl.waypoint) > 60.0:
					continue
				var n := all.filter(func(q: Array) -> bool: return p.distance_to(Vector2(q[0], q[1])) < 8.0).size()
				if n > most:
					most = n
					best = p
			return best
		"boulder":
			for o: Dictionary in zl.obstacles:
				if str(o.model).to_lower().replace("_", "").ends_with("rocklargea"):
					return o.at
		"lip":
			var c := (zl.get_script() as Script).get_script_constant_map()
			var i := (int(c.EDGE_FROM) + int(c.EDGE_TO)) / 2
			return ((c.SHELF[i] as Vector2) + (c.SHELF[i + 1] as Vector2)) * 0.5
		"island":
			var box := Rect2((zl.islands[0] as PackedVector2Array)[0], Vector2.ZERO)
			for v: Vector2 in zl.islands[0]:
				box = box.expand(v)
			return box.get_center()
	return Vector2.ZERO

func _settle(frames: int) -> void:
	for i in frames:
		w.crowd.clear_hostiles()
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_town: ", path)

## probe: lists what stands between the camera and the hero, and the hero's spot (framing checks).
func _probe(hero: Vector3) -> void:
	var cam := get_viewport().get_camera_3d().global_position
	print("PROBE hero ", hero, " cam ", cam, " chimney smoke ", get_tree().root.find_children("ChimneySmoke*", "GPUParticles3D", true, false).map(func(n: Node) -> Vector3: return (n as Node3D).global_position))
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var b: AABB = gi.global_transform * gi.get_aabb()
		if b.size.length() < 200.0 and b.intersects_segment(cam, hero + Vector3(0, 1, 0)):
			print("PROBE between: ", gi.get_path(), " ", b)
	for n in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (n as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var t := (n as MultiMeshInstance3D).global_transform * mm.get_instance_transform(i)
			if Vector2(t.origin.x - hero.x, t.origin.z - hero.z).length() < 8.0:
				print("PROBE mm near: ", n.name, " ", t.origin, " scale ", t.basis.get_scale())
	for n in get_tree().root.find_children("Trees_*", "MeshInstance3D", true, false):
		var b: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		if b.position.z + b.size.z > -24.0 and b.position.x < 40.0:
			print("PROBE tree cell in town: ", n.get_path(), " ", b)
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if str(n.get_parent().name) == "AIProps":
			print("PROBE ai: ", n.name, " ", (n as Node3D).global_position)
