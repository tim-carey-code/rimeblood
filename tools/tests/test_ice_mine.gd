extends "res://tools/tests/test_base_m4a.gd"
## C1: the Ice Mine (C1_LAYOUTS.md §4; owner C1-2 and C1-5, 2026-12-03): two fixed floors at level 12 on the Barrows
## generator with the mine's room set. Checked: 40+ seeds of the mine's set are pure, one polygon, every room a mine
## prefab, the store at the stair and the end prefab only in the deepest room; the furniture (roof-ice pillars, block
## stacks, timber props) stands clear of the walls and the passage mouths; the built floors match the generator; on each
## floor every room, stair, waypoint, chest and pack is reachable from the stair you come down; 80 trash and the named
## unique (Splitmaul halfway down floor 1, Mother Seamfast at the Red Seam), the Leeched, Rimelice and Rime-Callers only,
## level 12; floor 1's stair goes down to floor 2 and back; floor 2 has no way down, a waypoint at its stair, the seam and
## its chest; the "mine" look builds (lanterns, the seam's light); the waypoint menu, a save and a reload on floor 2; the
## `tools/play.sh ice_mine` start. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_ice_mine.tscn
## timeout: 300

const BL := preload("res://scripts/world/zones/barrow_layout.gd")
const IM := preload("res://scripts/world/zones/ice_mine_layout.gd")
const SAVE := "user://test_c1_ice_mine.json"
const FLOORS := ["ice_mine_1", "ice_mine_2"]

func _init() -> void:
	watchdog_s = 280.0

func run() -> void:
	_generator()
	_floors_as_built()
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
	var w := await make_world(SAVE)
	var hero := w.player
	hero.god = true
	hero.state.quests["skarrow_slain"] = true
	# --- The way in: the adit on the Falls Road (the Falls Road's thread builds the yard; until it lands, take the stair).
	var falls := GameData.zone("falls_road")
	var adit: Marker3D = null
	if not falls.is_empty():
		await w.take_stair("falls_road")
		adit = w.current.place("Mine Door")
		check(adit != null and str(adit.get_meta("to")) == "ice_mine_1", "the Falls Road has the Mine Door (to the first floor)")
		check(adit != null and reachable(w, w.current.start_point(), adit.global_position), "the Mine Door is reachable on the Falls Road")
		check(await w.use_stair(adit) and w.current.zone_id == "ice_mine_1", "in through the Mine Door: the first floor")
	else:
		await w.take_stair("ice_mine_1")
		check(w.current.zone_id == "ice_mine_1", "the first floor loads (the Falls Road's Mine Door is not built yet: taken by its stair)")
	# --- Floor 1 ---
	await _floor(w, "ice_mine_1")
	if IM.ICE_FLOORS.ice_mine_1.has("event"):
		await _sealed_cutters(w)
	else:
		check(w.current.place("Event") == null and str(GameData.zone("ice_mine_1").event) == "", "ice_mine_1: The Sealed Cutters is off until its redesign (no event placed)")
	var down := w.current.place("Stair Down")
	check(down != null and str(down.get_meta("to")) == "ice_mine_2", "ice_mine_1: its stair goes down to the second floor")
	var up1 := w.current.place("Stair Up")
	check(up1 != null and str(up1.get_meta("to")) == "falls_road" and str(up1.get_meta("arrive")) == "Mine Door", "ice_mine_1: its stair goes up to the Falls Road's Mine Door")
	if falls.is_empty():
		var shut := await w.use_stair(up1)
		check(not shut and w.current.zone_id == "ice_mine_1" and is_instance_valid(w.current) and not w._busy,
			"ice_mine_1: until the Falls Road is built, its stair up stays shut (no black screen)")
		var up_use: Array = w._places().filter(func(p: Dictionary) -> bool: return str(p.kind) == "stair_up")
		check(up_use.size() == 1 and str(up_use[0].get("hint", "")) == GameData.text("msg_way_blocked") and w.hud.message_label.text == GameData.text("msg_way_blocked"),
			"ice_mine_1: its hint and its message both say it is not open yet (%s)" % w.hud.message_label.text)
	await w.use_stair(down)
	# --- Floor 2 ---
	check(w.current.zone_id == "ice_mine_2", "down the stair: the second floor")
	await _floor(w, "ice_mine_2")
	check(w.current.place("Stair Down") == null and w.current.place("Hall Door") == null, "ice_mine_2: no way further down")
	var seam := w.current.place("Cache_red_seam")
	check(seam != null and str(seam.get_meta("kind")) == "cache", "ice_mine_2: the chest at the Red Seam")
	var d := w.current.dressing
	check(d.seam_light != null and is_instance_valid(d.seam_light) and d.mine_lanterns.size() >= 10 and d.mine_pieces > 50,
		"ice_mine_2: the mine's look: the seam's red light, %d lanterns, %d pieces of ice and timber" % [d.mine_lanterns.size(), d.mine_pieces])
	# --- Back up ---
	await w.use_stair(w.current.place("Stair Up"))
	check(w.current.zone_id == "ice_mine_1" and _on_nav(w, hero.global_position) and hero.global_position.distance_to(w.current.place("Stair Down").global_position) < 6.0,
		"up from the second floor: the first floor, beside its stair down, on the navmesh")
	if adit != null:
		await w.use_stair(w.current.place("Stair Up"))
		check(w.current.zone_id == "falls_road" and hero.global_position.distance_to(w.current.place("Mine Door").global_position) < 6.0,
			"up from the first floor: the Falls Road, by the Mine Door")
	# --- The waypoint on floor 2, a save and a reload there ---
	check(w.waypoint_menu.ORDER.has("ice_mine_2") and not w.waypoint_menu.ORDER.has("ice_mine_1"), "the waypoint menu lists the second floor only")
	hero.state.find_waypoint("ice_mine_2")
	await w.travel_to("ice_mine_2")
	check(w.current.zone_id == "ice_mine_2" and hero.state.location == "ice_mine_2", "travel to the second floor's waypoint")
	w.save_game()
	w.queue_free()
	await frames(3)
	var w2 := await make_world(SAVE, true)
	check(w2.current.zone_id == "ice_mine_2", "quit and reload: he wakes on the mine's second floor (%s)" % w2.current.zone_id)
	w2.queue_free()
	await frames(2)
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
	await _play_mode()

## The generator with the mine's room set: pure, one polygon, the mine's prefabs, store first, the end prefab deepest.
func _generator() -> void:
	var ok := true
	var holes := 0
	for end: String in ["store", "seam"]:
		var rset: Dictionary = IM.ICE_SET.duplicate()
		rset.end = end
		for s in 40:
			var count := 10 + s % 3
			var g := BL.generate(5000 + s, count, Vector2(2400, 0), rset)
			var g2 := BL.generate(5000 + s, count, Vector2(2400, 0), rset)
			var rooms: Array = g.rooms
			if g.walk != g2.walk or str(rooms) != str(g2.rooms) or rooms.size() != count:
				ok = false
			if str(rooms[g.start].prefab) != "store" or str(rooms[g.end].prefab) != end:
				ok = false
			for i in rooms.size():
				if not IM.ICE_PREFABS.has(rooms[i].prefab) or not Geometry2D.is_point_in_polygon(rooms[i].at, g.walk):
					ok = false
				if int(rooms[i].depth) > int(rooms[g.end].depth) or (i != g.end and str(rooms[i].prefab) == "seam"):
					ok = false
			# One polygon with no hole: its area is every room and passage less their overlaps (never less than the rooms').
			var room_area := 0.0
			for r: Dictionary in rooms:
				room_area += absf(BL._area(BL.room_polygon(r)))
			if absf(BL._area(g.walk)) < room_area - 1.0:
				holes += 1
	check(ok, "the mine's set over 80 seeds (40 ending in a store, 40 in the seam): pure, its own prefabs only, the store at the stair, the end prefab only in the deepest room")
	check(holes == 0, "every one of those floors is one walkable polygon (%d short)" % holes)
	for fid: String in FLOORS:
		var a = IM.new(fid)
		var b = IM.new(fid)
		check(a.walk == b.walk and str(a.gen.rooms) == str(b.gen.rooms) and str(a.obstacles) == str(b.obstacles), "%s: a fixed floor (seed %d gives the same floor twice)" % [fid, a.seed_value])

## The built scenes match the generator, and the furniture keeps the collider rule (2.5 m from walls, off the passages).
func _floors_as_built() -> void:
	for fid: String in FLOORS:
		var lay = IM.new(fid)
		var rooms: Array = lay.gen.rooms
		var prefabs := {}
		for r: Dictionary in rooms:
			prefabs[r.prefab] = true
		check(rooms.size() == int(IM.ICE_FLOORS[fid].rooms) and prefabs.size() >= 3 and str(rooms[lay.gen.start].prefab) == "store"
			and str(rooms[lay.gen.end].prefab) == str(IM.ICE_FLOORS[fid].end_prefab),
			"%s: %d rooms of %d prefabs (%s), a store at the stair, the %s at the end" % [fid, rooms.size(), prefabs.size(), ", ".join(prefabs.keys()), IM.ICE_FLOORS[fid].end_prefab])
		var bad: Array[String] = []
		var axis_hits := 0
		for ob: Dictionary in lay.obstacles:
			var at: Vector2 = ob.at
			var sz: Vector3 = ob.size
			var reach := maxf(sz.x, sz.z) * 0.5
			# The nearest wall: the walk's boundary.
			var near := INF
			var w: PackedVector2Array = lay.walk
			for i in w.size():
				var q := Geometry2D.get_closest_point_to_segment(at, w[i], w[(i + 1) % w.size()])
				near = minf(near, q.distance_to(at))
			if not Geometry2D.is_point_in_polygon(at, w) or near - reach < 1.4:
				bad.append("%s at %s (%.1f m)" % [ob.model, at, near - reach])
			for l: Array in lay.gen.links:
				var pa: Vector2 = rooms[l[0]].at
				var pb: Vector2 = rooms[l[1]].at
				var q := Geometry2D.get_closest_point_to_segment(at, pa, pb)
				if q.distance_to(at) < 1.5 and q.distance_to(pa) > 6.0 and q.distance_to(pb) > 6.0:
					axis_hits += 1
		check(bad.is_empty() and lay.obstacles.size() > 4, "%s: %d pillars, block stacks and props, each inside the floor and clear of its walls (%s)" % [fid, lay.obstacles.size(), ", ".join(bad) if not bad.is_empty() else "all"])
		check(axis_hits == 0, "%s: nothing stands in a passage (%d)" % [fid, axis_hits])
		var scene: PackedScene = load("res://scenes/zones/%s.tscn" % fid)
		var z: Zone = scene.instantiate()
		var markers := 0
		var matched := 0
		for p: Dictionary in lay.packs(GameData.zone(fid), _pack_rules()):
			markers += 1
			var m := z.get_node_or_null("Spawns/" + str(p.name)) as Marker3D
			if m and Vector2(m.position.x, m.position.z).distance_to(p.at) < 0.01:
				matched += 1
		check(matched == markers and markers > 0, "%s: the built scene is the generator's floor (%d of %d pack markers where the seed puts them)" % [fid, matched, markers])
		z.free()

func _pack_rules() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/world/zones.json")).packs

## One floor: reachability, density, families, level, its named unique.
func _floor(w: Overworld, fid: String) -> void:
	var z := w.current
	var lay = z.layout
	var start := z.start_point()
	check(z.region.navigation_mesh.get_polygon_count() > 50, "%s: the navmesh is baked (%d polygons)" % [fid, z.region.navigation_mesh.get_polygon_count()])
	var bad: Array[String] = []
	for i in (lay.gen.rooms as Array).size():
		var at: Vector2 = lay.gen.rooms[i].at
		if not reachable(w, start, Vector3(at.x, 0, at.y)):
			bad.append("room %d" % i)
	for n: String in ["Stair Up", "Stair Down", "Waypoint", "Cache_red_seam"]:
		var m := z.place(n)
		if m and not reachable(w, start, waypoint_spot(m.global_position) if n == "Waypoint" else m.global_position):
			bad.append(n)
	for m in z.spawn_markers():
		if not reachable(w, start, m.global_position):
			bad.append(m.name)
	check(bad.is_empty(), "%s: every room (%d), stair, waypoint, chest and pack (%d) is reachable from the stair you come down (%s)" % [fid, (lay.gen.rooms as Array).size(), z.spawn_markers().size(), ", ".join(bad) if not bad.is_empty() else "all"])
	check((z.place("Waypoint") != null) == (fid == "ice_mine_2"), "%s: %s" % [fid, "a waypoint by the stair" if fid == "ice_mine_2" else "no waypoint (the yard's is 30 m from the door)"])
	var fams := {}
	for m in z.spawn_markers():
		for f: String in (m.get_meta("mix") as Dictionary):
			fams[f] = true
	var uniques := z.spawn_markers().filter(func(m: Marker3D) -> bool: return m.get_meta("variant") == "unique")
	check(w.pack_total(z, "normal") == 80 and uniques.size() == 1 and w.pack_total(z, "unique") >= 5,
		"%s: 80 trash and 1 named unique (with %d minions)" % [fid, w.pack_total(z, "unique") - 1])
	check(fams.keys().all(func(f: String) -> bool: return f in ["hollowed", "rimelice", "rime_caller"]) and fams.size() == 3,
		"%s: the Leeched, Rimelice and Rime-Callers only (%s)" % [fid, ", ".join(fams.keys())])
	check(z.monster_level(0.0) == 12 and z.monster_level(1.0) == 12, "%s: monster level 12" % fid)
	var u: Marker3D = uniques[0] if not uniques.is_empty() else null
	if u == null:
		return
	var title := str(u.get_meta("title"))
	var fam: String = (u.get_meta("mix") as Dictionary).keys()[0]
	var u2 := Vector2(u.global_position.x, u.global_position.z)
	var rooms: Array = lay.gen.rooms
	if fid == "ice_mine_1":
		var mid: int = lay.unique_room
		var at_path := (lay.gen.path as Array).find(mid)
		check(title == "unique_ice_mine_1_0" and GameData.text(title) == "Splitmaul" and fam == "hollowed" and mid != lay.gen.start and mid != lay.gen.end
			and at_path > 0 and u2.distance_to(rooms[mid].at) < 6.0 and str(rooms[mid].prefab) == "hall",
			"ice_mine_1: Splitmaul, a Leeched, waits in a hall halfway down (room %d of the %d to the stair down)" % [at_path, (lay.gen.path as Array).size()])
		check((u.get_meta("affixes") as Array) == ["swift", "shattering"], "ice_mine_1: Splitmaul is Swift and Shattering (%s)" % [u.get_meta("affixes")])
	else:
		var seam: Vector2 = lay.seam_at
		check(title == "unique_ice_mine_2_0" and GameData.text(title) == "Mother Seamfast" and fam == "rime_caller" and lay.unique_room == lay.gen.end
			and str(rooms[lay.gen.end].prefab) == "seam" and u2.distance_to(seam) < 12.0,
			"ice_mine_2: Mother Seamfast, a Rime-Caller, waits at the Red Seam in the deepest room (%.1f m from it)" % u2.distance_to(seam))
		var aff: Array = u.get_meta("affixes")
		var built: Array = _pack_rules().affixes_built
		check(aff[0] == "iceskin" and aff[1] == ("rime_trail" if built.has("rime_trail") else "heatless"),
			"ice_mine_2: Mother Seamfast is Iceskin and %s (%s)" % ["Rime-Trail" if built.has("rime_trail") else "Heatless until Rime-Trail is built", aff])
	# Her pack spawns on the navmesh at level 12, named.
	var spawned := w.spawn_pack(z, u)
	var boss: Array = spawned.filter(func(e: Enemy) -> bool: return e.variant == "unique")
	check(boss.size() == 1 and (boss[0] as Enemy).level == 12 and str((boss[0] as Enemy).get_meta("title", "")) == title and spawned.all(func(e: Enemy) -> bool: return _on_nav(w, e.global_position)),
		"%s: %s spawns on the navmesh at level 12 with %d minions" % [fid, GameData.text(title), spawned.size() - 1])
	w.crowd.clear_hostiles()
	w.put_hero(z.start_point())
	await frames(2)

## Floor 1's event (Tim's playtest, 2026-12-03): The Sealed Cutters in the deepest dead end, the rescue template; done,
## it leaves a chest that rolls its reward when opened and is then spent.
func _sealed_cutters(w: Overworld) -> void:
	var z := w.current
	var lay = z.layout
	var ev := z.place("Event")
	var rooms: Array = lay.gen.rooms
	var leaf := true
	for l: Array in lay.gen.links:
		if int(l[0]) == lay.event_room:
			leaf = false
	check(ev != null and lay.event_room >= 0 and leaf and lay.event_room != lay.unique_room and lay.event_room != lay.gen.start and lay.event_room != lay.gen.end
		and Vector2(ev.global_position.x, ev.global_position.z).distance_to(rooms[lay.event_room].at) < 0.5,
		"ice_mine_1: The Sealed Cutters stand in a dead end (room %d, a %s)" % [lay.event_room, rooms[lay.event_room].prefab if lay.event_room >= 0 else "-"])
	if ev == null:
		return
	check(reachable(w, z.start_point(), ev.global_position) and z.dressing.event_nodes.size() == 3, "ice_mine_1: the event is reachable, three cutters sealed in ice")
	var spots_ok := true
	for n: Node3D in z.dressing.event_nodes:
		if not _on_nav(w, n.global_position):
			spots_ok = false
	check(spots_ok, "ice_mine_1: each sealed cutter stands where the hero can reach")
	w.crowd.clear_hostiles()
	w.put_hero(ev.global_position)
	await frames(2)
	w.use({"kind": "event"})
	await frames(2)
	check(w.events.running == "ice_mine_1", "ice_mine_1: the event starts")
	for e in w.crowd.enemies.duplicate():
		if e.get_meta("event", "") == "ice_mine_1":
			w.crowd.damage_enemy(e, 99999.0, w.player)
	for k in 3:
		var v: Node3D = z.dressing.event_nodes[k]
		w.put_hero(v.global_position + Vector3(1.2, 0, 0))
		for i in 200:
			await frames(1)
			if w.events.running == "" or w.events.freed_count() > k:
				break
	for i in 30:
		await frames(1)
	var chest := z.place("Cache_event_the_sealed_cutters")
	check(w.events.status("ice_mine_1") == "done" and chest != null and _on_nav(w, chest.global_position, 1.6),
		"ice_mine_1: all three thawed and the Callers dead: done, and a chest stands at the event")
	if chest == null:
		return
	w.put_hero(chest.global_position + Vector3(1.0, 0, 0))
	await frames(2)
	var kinds := w._places().map(func(p: Dictionary) -> String: return str(p.kind))
	check(kinds.has("cache"), "ice_mine_1: the chest is a thing to use (A / click)")
	var before := w.ground.drops
	w.open_cache(chest)
	await frames(2)
	check(z.place("Cache_event_the_sealed_cutters") == null and w.ground.drops > before,
		"ice_mine_1: opened, the chest drops its reward (%d drops) and is spent" % (w.ground.drops - before))
	w.crowd.clear_hostiles()
	w.put_hero(z.start_point())
	await frames(2)

## `tools/play.sh ice_mine`: a level 12 hero on the mine's first floor, never saved.
func _play_mode() -> void:
	Tuning.hit_stop = false
	var w: Overworld = load("res://scenes/main/world.tscn").instantiate()
	w.save_enabled = true
	w.load_on_start = true
	w.save_path = SAVE
	w.set("ice_mine_practice", true)
	add_child(w)
	for i in 600:
		if w.ready_done:
			break
		await frames(1)
	var st := w.player.state
	check(w.current.zone_id == "ice_mine_1" and st.level == 12 and st.skill_points == 0 and st.stat_points == 0 and st.waypoints.has("ice_mine_2")
		and st.quests.get("skarrow_slain", false) and st.equipment.has("main_hand") and _on_nav(w, w.player.global_position),
		"play ice_mine: a geared level 12 hero at the top of floor 1, Skarrow slain, the floor-2 waypoint found")
	check(not w.save_enabled and not FileAccess.file_exists(SAVE), "play ice_mine: never saved")
	w.queue_free()
	await frames(2)
	CharacterState.delete_save(SAVE)

func _on_nav(w: Node3D, p: Vector3, tol := 0.8) -> bool:
	var q := NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, p)
	return Vector2(q.x - p.x, q.z - p.z).length() < tol
