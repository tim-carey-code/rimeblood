extends Node
## Perf look check (perf/world-frames, docs/PERF_RESULTS.md): renders fixed views of the M4a world with the random
## things hidden (falling snow, flames: particles) and the world paused, so two renders of the same view can be compared
## pixel by pixel. Software Vulkan on a virtual display, frames written outside the repo:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1920x1080x24" \
##     godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 --fixed-fps 60 --path . \
##     res://tools/capture/perf_look.tscn -- out=$HOME/.cache/rimeblood-agents/scratch/rimeblood-look [tag=new] [toggle=1] [ref=<dir>]
## toggle=1: each view twice in the same run, the perf switches (Tuning.enemy_shadow_cull, moon_shadow_fit) off then on,
## and their difference. ref=<dir>: compares each frame with the same name in <dir> (an earlier run, e.g. of the
## commit before); perf=0 takes the shots with both switches off. enemies=1 (part 2): bodies one merged surface against one per material. Prints PERF_LOOK lines (mean and max channel difference, share of pixels off by more than 8/255).

const S := preload("res://scripts/world/zones/zone_shape.gd")
const VIEWS := [
	["saltwick_fire", "saltwick", Vector3(12, 0, 0), 16.0],
	["saltwick_gate", "saltwick", Vector3(23, 0, -40), 16.0],
	["drift_sea", "drift_road", 0.3, 16.0],
	["drift_sea_far", "drift_road", 0.3, 22.0],
	["drift_mid", "drift_road", 0.6, 16.0],
	["bridge", "blackpine", Vector3(-34, 0, -470), 16.0],
	["blackpine_a", "blackpine", 0.2, 16.0],
	["blackpine_b", "blackpine", 0.5, 16.0],
	["blackpine_far", "blackpine", 0.7, 22.0],
]

var world: Overworld
var out_dir := ""
var tag := "now"
var toggle := false
var ref_dir := ""
var only := ""
var ab := false                       ## ab=1: in one run, a control pair (same frame twice), the perf switches off/on, and M4a's dressing (zone-wide MultiMeshes, kit nodes) against the merged cells
var perf := true                      ## perf=0: both perf switches off for the shots (a cross-run comparison of the dressing)
var enemies := false                  ## enemies=1 (part 2): enemies of each family in view, their bodies one merged surface against one per material (same skeleton, same pose), with a control pair

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() != 2:
			continue
		match kv[0]:
			"out": out_dir = kv[1]
			"tag": tag = kv[1]
			"toggle": toggle = kv[1] == "1"
			"ref": ref_dir = kv[1]
			"only": only = kv[1]
			"perf": perf = kv[1] != "0"
			"ab": ab = kv[1] == "1"
			"enemies": enemies = kv[1] == "1"
	if out_dir == "":
		push_error("perf_look: out=<dir> is required (outside the repo)")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	Tuning.hit_stop = false
	Tuning.whiteout = false
	world = load("res://scenes/main/world.tscn").instantiate()
	world.save_enabled = false
	world.load_on_start = false
	world.process_mode = Node.PROCESS_MODE_PAUSABLE   # this probe runs while paused; the world must stop
	add_child(world)
	process_mode = Node.PROCESS_MODE_ALWAYS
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

func _run() -> void:
	while not world.ready_done:
		await get_tree().process_frame
	world.player.god = true
	var lines: Array[String] = []
	for v: Array in VIEWS:
		if only != "" and not str(v[0]).contains(only):
			continue
		var zone: String = v[1]
		if world.current == null or world.current.zone_id != zone:
			if not world.player.state.waypoints.has(zone):
				world.player.state.waypoints.append(zone)
			await world.travel_to(zone)
		var map := world.get_world_3d().navigation_map
		world.put_hero(world.crowd.ground(NavigationServer3D.map_get_closest_point(map, _point(zone, v[2]))))
		Tuning.camera_distance = float(v[3])
		world.rig.apply_tuning()
		await _frames(120)
		while not world._loading.is_empty() or not world._pending_open.is_empty():
			await get_tree().process_frame
		await _frames(30)
		# Pinned again (a hero left standing can be nudged by a waking pack), the camera snapped to him.
		var want := world.crowd.ground(NavigationServer3D.map_get_closest_point(map, _point(zone, v[2])))
		world.put_hero(want)
		await _frames(2)
		world.rig.snap()
		print("PERF_LOOK_AT %s hero %s (%.2f m from the view's point)" % [v[0], world.player.global_position, world.player.global_position.distance_to(want)])
		if enemies:
			_stand_enemies(map)
			await _frames(20)
		_hide_random()
		if not toggle and not enemies:
			_hide_play()
		get_tree().paused = true
		if enemies:
			var one1 := await _shot(str(v[0]) + "_one_a", true)
			var one2 := await _shot(str(v[0]) + "_one_b", true)
			lines.append(_compare(str(v[0]) + " control", one1, one2, "%s/%s_control_diff.png" % [out_dir, v[0]]))
			var swapped := _swap_surfaces(false)
			var per := await _shot(str(v[0]) + "_per_material", true)
			_swap_surfaces(true)
			lines.append(_compare(str(v[0]) + " one/per-material (%d bodies)" % swapped, per, one2, "%s/%s_surfaces_diff.png" % [out_dir, v[0]]))
		elif ab:
			_hide_play()
			var c0 := await _shot(str(v[0]) + "_c0", true)
			var c1 := await _shot(str(v[0]) + "_c1", true)
			lines.append(_compare(str(v[0]) + " control", c0, c1, "%s/%s_control_diff.png" % [out_dir, v[0]]))
			var off := await _shot(str(v[0]) + "_switches_off", false)
			lines.append(_compare(str(v[0]) + " switches off/on", off, c1, "%s/%s_switches_diff.png" % [out_dir, v[0]]))
			var undo := _legacy_dressing()
			var old := await _shot(str(v[0]) + "_m4a_dressing", true)
			undo.call()
			lines.append(_compare(str(v[0]) + " m4a/merged dressing", old, c1, "%s/%s_dressing_diff.png" % [out_dir, v[0]]))
		elif toggle:
			var a := await _shot(str(v[0]) + "_off", false)
			var b := await _shot(str(v[0]) + "_on", true)
			lines.append(_compare(str(v[0]) + " off/on", a, b, "%s/%s_offon_diff.png" % [out_dir, v[0]]))
		else:
			var img := await _shot("%s_%s" % [v[0], tag], perf)
			if ref_dir != "":
				var rp := "%s/%s_%s.png" % [ref_dir, v[0], "ref"]
				if not FileAccess.file_exists(rp):
					rp = _find_ref(str(v[0]))
				if rp != "" and FileAccess.file_exists(rp):
					lines.append(_compare("%s %s/ref" % [v[0], tag], Image.load_from_file(rp), img, "%s/%s_%s_vs_ref_diff.png" % [out_dir, v[0], tag]))
		get_tree().paused = false
	Tuning.camera_distance = 16.0
	for l in lines:
		print(l)
	world.queue_free()
	get_tree().quit()

func _find_ref(view: String) -> String:
	for f in DirAccess.get_files_at(ref_dir):
		if f.begins_with(view + "_") and f.ends_with(".png") and not f.contains("diff") and not f.contains("_off") and not f.contains("_on"):
			return ref_dir + "/" + f
	return ""

## Falling snow, blowing snow and flames are random each run (or move with time); footprints fade with time. Hidden for the comparison.
func _hide_random() -> void:
	if world.look:
		for sn: Node3D in [world.look.snow_fine, world.look.snow_big, world.look.snow_near]:
			if sn:
				sn.visible = false
		for mi in world.look.drift_sheets:
			mi.visible = false
	for n in world.find_children("*", "GPUParticles3D", true, false):
		(n as Node3D).visible = false
	for n in world.find_children("*", "CPUParticles3D", true, false):
		(n as Node3D).visible = false

## M4a's dressing for the loaded outdoor zones, built beside the merged cells (which are hidden): a MultiMesh per
## pine or rock model over the whole zone, a node per kit mesh for the road's props. Returns the undo.
func _legacy_dressing() -> Callable:
	var made: Array[Node] = []
	var hidden: Array[Node3D] = []
	for z: Zone in world.zones.values():
		var d := z.dressing
		if d == null or z.layout.kind in ["town", "cellar"]:
			continue
		for n in d.find_children("*", "MeshInstance3D", true, false):
			var nm := str(n.name)
			if nm.begins_with("Trees_") or nm.begins_with("Rocks_") or nm.begins_with("Road_"):
				hidden.append(n)          # (the sea's rock lip is merged too, but its rebuild needs the dressing's seeded list)
		var holder := Node3D.new()
		holder.name = "LegacyDressing"
		d.add_child(holder)
		made.append(holder)
		var by := {}
		for p: Array in z.layout.trees():
			by.get_or_add(int(p[2]), []).append(p)
		for k: int in by:
			d._multimesh(ZoneDressing.PINE_MODELS[k], by[k], "LegacyTrees%d" % k)
		by = {}
		for p: Array in z.layout.rocks():
			by.get_or_add(int(p[2]), []).append(p)
		for k: int in by:
			d._multimesh(ZoneDressing.ROCK_MODELS[k], by[k], "LegacyRocks%d" % k)
		for o: Dictionary in z.layout.obstacles:
			if str(o.model) in ["sledge", "pillar"]:
				continue
			var at: Vector2 = o.at
			d.place(str(o.model), Vector3(at.x, 0.0, at.y), float(o.rot), float(o.scale), holder)
		for n in d.get_children():
			if str(n.name).begins_with("Legacy") and n != holder:
				made.append(n)
	for n in hidden:
		n.visible = false
	return func() -> void:
		for n in made:
			n.free()
		for n in hidden:
			n.visible = true

## A cross-run comparison: what moves with play (enemies, drops and their beams, the HUD) differs run to run. Hidden.
## Part 2: a dozen sleeping enemies of four families stood 3-9 m in front of the hero (the world then pauses).
func _stand_enemies(map: RID) -> void:
	var fwd := world.rig.ground_forward()
	var side := fwd.cross(Vector3.UP)
	var fams := ["hollowed", "rime_caller", "frostjaw_hound", "rimelice", "barrow_kin"]
	var hero := world.player.global_position
	for i in 15:
		var d := GameData.enemy_def(fams[i % fams.size()])
		if d == null:
			continue
		var p := hero + fwd * (3.0 + 2.0 * (i / 5)) + side * (float(i % 5) - 2.0) * 1.8
		world.crowd.spawn_enemy(d, world.crowd.ground(NavigationServer3D.map_get_closest_point(map, p)), {"level": 4, "aggro": false})

## Puts every enemy's body on the per-material merge (one=false) or the one-surface merge (one=true), in place.
func _swap_surfaces(one: bool) -> int:
	var n := 0
	for e in world.crowd.enemies:
		var key := e.def.model_scene.resource_path
		var data: Dictionary = ModelPrep._merged.get(key + ":one" if one else key, {})
		var mi := e.mesh as MeshInstance3D
		if mi and not data.is_empty() and mi.material_override != null:
			mi.mesh = data.mesh
			n += 1
	return n

func _hide_play() -> void:
	for e in world.crowd.enemies + world.crowd.dying + world.crowd.allies:
		e.visible = false
	if world.ground:
		world.ground.visible = false
	for n in world.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false

## With the world paused: the switches set, the crowd's shadow check and the moon fit run by hand, the fog settled.
func _shot(n: String, perf_on: bool) -> Image:
	Tuning.enemy_shadow_cull = perf_on
	Tuning.moon_shadow_fit = perf_on
	for k in 4:
		world.crowd.frame += 1
		world.crowd._cull_shadows()
	if world.look:
		world.look.fit_moon_shadow()
	await _frames(45)
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, n])
	print("PERF_LOOK_SHOT %s moon %.0f m (depth %.1f) enemies %d shadowless %d draws %d primitives %d" % [n, world.sun.directional_shadow_max_distance,
		world.look.moon_shadow_depth if world.look else 0.0, world.crowd.enemies.size(), world.crowd.shadow_culled,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	return img

func _compare(label: String, a: Image, b: Image, diff_path: String) -> String:
	if a == null or b == null or a.get_size() != b.get_size():
		return "PERF_LOOK %s: cannot compare (sizes differ or missing)" % label
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var w := a.get_width()
	var h := a.get_height()
	var da := a.get_data()
	var db := b.get_data()
	var diff := Image.create(w, h, false, Image.FORMAT_RGB8)
	var total := 0
	var mx := 0
	var off := 0
	var dd := PackedByteArray()
	dd.resize(da.size())
	for i in range(0, da.size(), 3):
		var m := maxi(absi(da[i] - db[i]), maxi(absi(da[i + 1] - db[i + 1]), absi(da[i + 2] - db[i + 2])))
		total += m
		mx = maxi(mx, m)
		if m > 8:
			off += 1
		var v := mini(255, m * 8)
		dd[i] = v
		dd[i + 1] = v
		dd[i + 2] = v
	diff.set_data(w, h, false, Image.FORMAT_RGB8, dd)
	diff.save_png(diff_path)
	return "PERF_LOOK %-28s mean %.3f max %3d pixels >8: %d (%.4f%%)" % [label, float(total) / (w * h), mx, off, 100.0 * off / (w * h)]
