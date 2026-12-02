extends Node
## Perf probe (perf/world-frames): what each M4a zone asks the renderer for, at fixed points along the bench's route.
## The hero stands at each point for a moment (the camera settled, the packs near him spawned and asleep: nobody
## fights) and the probe reads the render monitors (draw calls, objects, primitives) and counts what the zones hold
## (mesh instances, MultiMeshes and their instances, shadowed lights). Draw counts need a real renderer: run it on a
## virtual display with software Vulkan (the numbers are the same on any GPU; the timings are not GPU truth):
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1920x1080x24" \
##     godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 --path . res://tools/bench/zone_draws.tscn
## Headless (dummy renderer) it still prints the counts (draws read 0). Prints ZONE_DRAWS lines and quits.
## User args: settle=<frames> (default 90), json=<path> (write the rows as JSON as well).

const S := preload("res://scripts/world/zones/zone_shape.gd")
const POINTS := [
	["saltwick", Vector3(12, 0, 0)], ["saltwick", Vector3(23, 0, -30)],
	["drift_road", 0.15], ["drift_road", 0.4], ["drift_road", 0.65], ["drift_road", 0.9],
	["edge", Vector3(-34, 0, -470)], ["edge", Vector3(-38, 0, -500)],
	["blackpine", 0.15], ["blackpine", 0.35], ["blackpine", 0.5], ["blackpine", 0.7], ["blackpine", 0.9],
	# M4e town dressing: Saltwick's fire, Drift Road's waypoint (the ward stone), the mill's yard and its door.
	["saltwick", Vector3(2, 0, 3)], ["drift_road", Vector3(12, 0, -222)], ["frostgate_mill", Vector3(-95, 0, -1072)],
	["frostgate_mill", Vector3(-80, 0, -1058)],
]

var world: Overworld
var settle := 90
var json_out := ""
var cats: Array = ["trees", "rocks", "obstacles", "huts", "enemies", "moon_shadow", "omni_shadow", "other_dressing"]
var breakdown := false                ## breakdown=1: also measure each category hidden in turn (draws it costs)
var rows: Array = []
var _vp := RID()

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2 and kv[0] == "settle":
			settle = int(kv[1])
		elif kv.size() == 2 and kv[0] == "breakdown":
			breakdown = kv[1] == "1"
		elif kv.size() == 2 and kv[0] == "cats":
			cats = Array(kv[1].split(","))
		elif kv.size() == 2 and kv[0] == "json":
			json_out = kv[1]
	for action in InputMap.get_actions():
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Tuning.hit_stop = false
	Tuning.whiteout = false
	world = load("res://scenes/main/world.tscn").instantiate()
	world.save_enabled = false
	world.load_on_start = false
	add_child(world)
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _point(zone: String, at: Variant) -> Vector3:
	if at is Vector3:
		return at
	var lay: ZoneLayout = load("res://scripts/world/zones/%s_layout.gd" % zone).new()
	var c: Array = S.at_distance(lay.centre, float(at) * lay.length())
	return Vector3((c[0] as Vector2).x, 0, (c[0] as Vector2).y)

func _go(zone: String, p: Vector3) -> void:
	# Each point is reached the way the game would: a waypoint travel into its zone, then a short walk is skipped
	# (put_hero) and the neighbour streams in if it is near.
	var target := "blackpine" if zone == "edge" else zone
	if world.current == null or world.current.zone_id != target:
		if not world.player.state.waypoints.has(target):
			world.player.state.waypoints.append(target)
		await world.travel_to(target)
	var map := world.get_world_3d().navigation_map
	world.put_hero(world.crowd.ground(NavigationServer3D.map_get_closest_point(map, p)))
	await _frames(settle)
	# Wait for any background load in flight to finish (the edge points), then settle again.
	var guard := 0
	while (not world._loading.is_empty() or not world._pending_open.is_empty()) and guard < 2000:
		guard += 1
		await get_tree().process_frame
	await _frames(20)

func _run() -> void:
	while not world.ready_done:
		await get_tree().process_frame
	world.player.god = true
	await _frames(30)
	for pt: Array in POINTS:
		var zone: String = pt[0]
		var p := _point("blackpine" if zone == "edge" else zone, pt[1])
		await _go(zone, p)
		# Hold still: everyone asleep, no casts. Average the monitors over 30 frames.
		var m := await _measure()
		var c := _counts()
		var row := {"zone": zone, "at": "%.0f,%.0f" % [p.x, p.z], "draws": m.draws, "objects": m.objects,
			"primitives": m.primitives, "gpu_ms": m.gpu_ms, "frame_max_ms": m.frame_max_ms, "loaded": ",".join(world.zones.keys()),
			"enemies": world.crowd.enemies.size()}
		row.merge(c)
		rows.append(row)
		if breakdown:
			var parts := {}
			for cat: String in cats:
				var undo := _hide(cat)
				var h := await _measure()
				undo.call()
				parts[cat] = [row.draws - h.draws, row.primitives - h.primitives]
			row["breakdown"] = parts
			print("ZONE_PARTS %-10s %-10s %s" % [zone, row.at, " ".join(parts.keys().map(func(k: String) -> String:
				return "%s %.0f/%.0fk" % [k, parts[k][0], parts[k][1] / 1000.0]))])
		print("ZONE_DRAWS %-10s %-10s draws %6.0f objects %6.0f prims %8.0f gpu %6.2f | mesh_inst %4d mm %3d mm_inst %5d shadow_lights %d omni %d | enemies %d | loaded %s" % [
			zone, row.at, row.draws, row.objects, row.primitives, row.gpu_ms, c.mesh_instances, c.multimeshes, c.mm_instances,
			c.shadow_lights, c.omni_lights, row.enemies, row.loaded])
	if json_out != "":
		var f := FileAccess.open(json_out, FileAccess.WRITE)
		f.store_string(JSON.stringify(rows, "  "))
		f.close()
	world.queue_free()
	get_tree().quit()

func _measure() -> Dictionary:
	await _frames(4)
	var draws := 0.0
	var objs := 0.0
	var prims := 0.0
	var gpu := 0.0
	var cpu_max := 0.0
	var last := Time.get_ticks_usec()
	for i in 30:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		cpu_max = maxf(cpu_max, (now - last) / 1000.0)
		last = now
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(_vp)
	return {"draws": draws / 30.0, "objects": objs / 30.0, "primitives": prims / 30.0, "gpu_ms": gpu / 30.0, "frame_max_ms": cpu_max}

## Hides one category of what is drawn; returns a callable that puts it back.
func _hide(cat: String) -> Callable:
	var hidden: Array[Node3D] = []
	var lights: Array[Light3D] = []
	var undo_extra: Array[Callable] = []
	match cat:
		"shadow_40", "shadow_50", "splits_2":
			var sun := world.sun
			var d := sun.directional_shadow_max_distance
			var m := sun.directional_shadow_mode
			if cat == "splits_2":
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			else:
				sun.directional_shadow_max_distance = 40.0 if cat == "shadow_40" else 50.0
			undo_extra.append(func() -> void:
				sun.directional_shadow_max_distance = d
				sun.directional_shadow_mode = m)
		"enemy_shadows":
			var gs: Array[GeometryInstance3D] = []
			for e in world.crowd.enemies:
				for g in e.find_children("*", "GeometryInstance3D", true, false):
					if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
						gs.append(g)
			for g in gs:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			undo_extra.append(func() -> void:
				for g in gs:
					if is_instance_valid(g):
						g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		"enemies":
			for e in world.crowd.enemies:
				if e.visible:
					hidden.append(e)
		"moon_shadow":
			if world.sun and world.sun.shadow_enabled:
				lights.append(world.sun)
		"omni_shadow":
			for n in world.find_children("*", "OmniLight3D", true, false):
				if (n as Light3D).shadow_enabled:
					lights.append(n)
		_:
			for z: Zone in world.zones.values():
				if z.dressing == null:
					continue
				for n in z.dressing.get_children():
					var nm := str(n.name)
					var hit := false
					match cat:
						"trees": hit = nm.begins_with("Trees")
						"rocks": hit = nm.begins_with("Rocks") or nm.begins_with("SeaLip")
						"obstacles": hit = nm == "Obstacles"
						"huts": hit = nm.begins_with("Hut") or nm.begins_with("House")
						"other_dressing": hit = not (nm.begins_with("Trees") or nm.begins_with("Rocks") or nm.begins_with("SeaLip") or nm == "Obstacles" or nm.begins_with("Hut") or nm.begins_with("House") or nm == "Snow")
					if hit and n is Node3D and (n as Node3D).visible:
						hidden.append(n)
	for n in hidden:
		n.visible = false
	for l in lights:
		l.shadow_enabled = false
	return func() -> void:
		for u in undo_extra:
			u.call()
		for n in hidden:
			if is_instance_valid(n):
				n.visible = true
		for l in lights:
			l.shadow_enabled = true

## What the loaded zones hold (visible nodes only).
func _counts() -> Dictionary:
	var out := {"mesh_instances": 0, "multimeshes": 0, "mm_instances": 0, "shadow_lights": 0, "omni_lights": 0}
	for n in world.find_children("*", "VisualInstance3D", true, false):
		var v := n as VisualInstance3D
		if not v.is_visible_in_tree():
			continue
		if v is MeshInstance3D:
			out.mesh_instances += 1
		elif v is MultiMeshInstance3D:
			out.multimeshes += 1
			var mm := (v as MultiMeshInstance3D).multimesh
			out.mm_instances += mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		elif v is Light3D:
			if v is OmniLight3D:
				out.omni_lights += 1
			if (v as Light3D).shadow_enabled:
				out.shadow_lights += 1
	return out
