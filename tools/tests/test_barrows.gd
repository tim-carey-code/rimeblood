extends "res://tools/tests/test_base_m4a.gd"
## M4c: the Thaw Barrows generator and the way down (GAME_PLAN.md §2: a generated dungeon, floors 8 / 9 / 10, 3 floors of
## prefab rooms; §7: 80 trash and 1 unique a floor, Barrow-Kin and Rimelice; M4_PLAN: every room reachable, navmesh
## baked). Checked: the generator is a pure function of its seed (same seed, same floor; another seed, another floor) and
## the built scenes match it; each floor's rooms come from the prefabs, form one polygon with no hole, and every room,
## stair, waypoint and pack is reachable on the baked navmesh from where you come down; §7's density and the floor's
## monster level; the Barrow Door is sealed until the hound is slain; down the three floors to the Gnawing Hall and back
## up; the waypoints on floors 1 and 3 (the menu, a save and a reload there); a floor's packs spawn and fight. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_barrows.tscn
## timeout: 300

const BL := preload("res://scripts/world/zones/barrow_layout.gd")
const SAVE := "user://test_m4c_barrows.json"
const FLOORS := ["barrows_1", "barrows_2", "barrows_3"]

func _init() -> void:
	watchdog_s = 280.0

func run() -> void:
	_generator()
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
	var w := await make_world(SAVE)
	var hero := w.player
	hero.god = true
	# --- The way in: sealed until the hound is slain ---
	hero.state.find_waypoint("frostgate_mill")
	await w.travel_to("frostgate_mill")
	var door := w.current.place("Barrow Door")
	check(door != null and str(door.get_meta("to")) == "barrows_1", "the mill's yard has the Barrow Door (to the first floor)")
	check(reachable(w, w.current.start_point(), door.global_position), "the door is reachable from the mill's fire")
	var sealed := await w.use_stair(door)
	check(not sealed and w.current.zone_id == "frostgate_mill", "the door stays sealed while the Sledge-Hound lives")
	hero.state.quests["sledge_hound_slain"] = true
	var kinds := w._places().map(func(p: Dictionary) -> String: return str(p.kind))
	check(kinds.has("barrow_door"), "the door is a place to use (A / click), with its hint")
	var snowing_outside: bool = w.look == null or w.look.weather_on
	check(await w.use_stair(door) and w.current.zone_id == "barrows_1", "with the hound slain it opens: the first floor (%s)" % w.current.zone_id)
	if w.look:
		await frames(2)
		check(snowing_outside and not w.look.weather_on and not w.look.snow_fine.visible and not w.look.drift_sheets[0].visible,
			"it snows in the mill's yard but not under the barrow's roof")
	# --- Each floor ---
	for i in FLOORS.size():
		var fid: String = FLOORS[i]
		check(w.current.zone_id == fid, "%s: arrived" % fid)
		await _floor(w, fid, 8 + i)
		if i < FLOORS.size() - 1:
			var down := w.current.place("Stair Down")
			check(down != null and str(down.get_meta("to")) == FLOORS[i + 1], "%s: its stair goes down to %s" % [fid, FLOORS[i + 1]])
			await w.use_stair(down)
	var hall_door := w.current.place("Hall Door")
	check(hall_door != null and str(hall_door.get_meta("to")) == "gnawing_hall", "the third floor's deepest room has the Gnawing Hall's door")
	await w.use_stair(hall_door)
	check(w.current.zone_id == "gnawing_hall" and w.current.data.kind == "arena", "down the door: the Gnawing Hall")
	check(hero.state.location == "gnawing_hall" and hero.state.waypoints.has("gnawing_hall") and w.current.place("Waypoint") != null
		and Overworld._xz(w.current.place("Waypoint").global_position).distance_to(Overworld._xz(w.current.start_point())) < 12.0,
		"coming in touches the hall's waypoint, just inside its door (owner 2026-12-01)")
	var hall := w.current
	check(reachable(w, hall.start_point(), hall.place("Boss").global_position), "the hall's middle is reachable from its door")
	check((hall.layout.get("bowls") as Array).size() == 4, "the hall has four fire bowls (§2)")
	check(hall.monster_level(1.0) == 11, "the hall is level 11")
	# --- Back up ---
	var up := hall.place("Stair Up")
	await w.use_stair(up)
	check(w.current.zone_id == "barrows_3" and _on_nav(w, hero.global_position), "up from the hall: the third floor, beside its door, on the navmesh")
	for fid: String in ["barrows_2", "barrows_1"]:
		await w.use_stair(w.current.place("Stair Up"))
		check(w.current.zone_id == fid and _on_nav(w, hero.global_position), "up: %s, beside its stair down" % fid)
	await w.use_stair(w.current.place("Stair Up"))
	check(w.current.zone_id == "frostgate_mill" and _on_nav(w, hero.global_position) and hero.global_position.distance_to(door.global_position) < 6.0 if is_instance_valid(door) else w.current.zone_id == "frostgate_mill",
		"up from the first floor: back in the mill's yard by the Barrow Door")
	check(w.stairs_taken == 8, "%d stairs and doors taken" % w.stairs_taken)
	# --- Waypoints on floors 1 and 3, and a save there ---
	check(w.waypoint_menu.ORDER.has("barrows_1") and w.waypoint_menu.ORDER.has("barrows_3"), "the waypoint menu lists the first and third floors")
	hero.state.find_waypoint("barrows_3")
	await w.travel_to("barrows_3")
	check(w.current.zone_id == "barrows_3" and hero.state.location == "barrows_3", "travel to the third floor's waypoint")
	w.save_game()
	w.queue_free()
	await frames(3)
	var w2 := await make_world(SAVE, true)
	check(w2.current.zone_id == "barrows_3" and w2.player.state.quests.get("sledge_hound_slain", false), "quit and reload: he wakes on the third floor (%s)" % w2.current.zone_id)
	w2.queue_free()
	await frames(2)
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
	await _play_modes()

## `tools/play.sh barrows` (a new slot: a level 8 hero at the mill, the hound slain) and `skarrow_fight` (level 10, in the
## hall's door, unsaved) and `slush_gorge` (level 9, Barrows floor 1, unsaved), as the world starts them (their flags set as the command line would).
func _play_modes() -> void:
	for mode: String in ["barrows_start", "skarrow_fight", "slush_gorge"]:
		Tuning.hit_stop = false
		var w: Overworld = load("res://scenes/main/world.tscn").instantiate()
		w.save_enabled = mode == "barrows_start"
		w.load_on_start = true
		w.save_path = SAVE
		w.set(mode, true)
		add_child(w)
		for i in 600:
			if w.ready_done:
				break
			await frames(1)
		var st := w.player.state
		if mode == "barrows_start":
			check(w.current.zone_id == "frostgate_mill" and st.level == 8 and st.quests.get("sledge_hound_slain", false) and st.quests.get("frostgate_relit", false)
				and st.skill_points == 8 and st.waypoints.has("frostgate_mill") and w.current.place("Barrow Door") != null,
				"play barrows: a level 8 hero at the lit mill, the hound slain, 8 skill points to place (%d), the Barrow Door behind the fire" % st.skill_points)
		elif mode == "slush_gorge":
			check(w.current.zone_id == "barrows_1" and st.level == 9 and st.skill_points == 0 and not w.save_enabled and st.rank("red_slush") == 3
				and st.rank("gorge") == 1 and st.slots.has("red_slush") and st.slots.has("gorge") and st.slots.has("raise_thrall"),
				"play slush_gorge: a level 9 hero on Barrows floor 1 with Red Slush and Gorge placed and slotted, never saved")
		else:
			check(w.current.zone_id == "gnawing_hall" and st.level == 10 and st.skill_points == 0 and not w.save_enabled and st.waypoints.has("barrows_3"),
				"play skarrow_fight: a level 10 hero at the Gnawing Hall's door, skills already placed, never saved")
			check(st.mod("blood_damage") == 20.0 and st.mod("physical_damage") == 12.0 and st.belt_rows() == 2 and st.belt.count("blood") == 4 and st.belt.count("warmth") == 4,
				"practice gear grants real damage bonuses and an eight-potion belt")
			check(st.rank("open_vein") == 4 and st.slots.has("open_vein") and st.slots.has("raise_thrall") and st.slots.has("red_thaw"),
				"the damage and corpse-denial skills are learned and on the hotbar")
		w.queue_free()
		await frames(2)
		CharacterState.delete_save(SAVE)
		SharedStash.delete_save(SharedStash.path_for(SAVE))

## The generator alone: deterministic, varied, one polygon, rooms from the prefabs.
func _generator() -> void:
	var a := BL.generate(8101, 11, Vector2(2000, 0))
	var b := BL.generate(8101, 11, Vector2(2000, 0))
	var c := BL.generate(4242, 11, Vector2(2000, 0))
	check(a.walk == b.walk and str(a.rooms) == str(b.rooms), "the generator is a pure function of its seed: the same seed gives the same floor")
	check(str(a.rooms) != str(c.rooms), "another seed gives another floor")
	var all_ok := true
	for s in 40:
		var g := BL.generate(9000 + s, 11 + s % 3, Vector2(2000, 0))
		if (g.rooms as Array).size() != 11 + s % 3:
			all_ok = false
		for r: Dictionary in g.rooms:
			if not Geometry2D.is_point_in_polygon(r.at, g.walk) or not BL.PREFABS.has(r.prefab):
				all_ok = false
	check(all_ok, "40 more seeds: each floor has its rooms, every room on the one walkable polygon, every room a prefab")
	_room_set()
	for fid: String in FLOORS:
		var lay = BL.new(fid)
		var rooms: Array = lay.gen.rooms
		var prefabs := {}
		for r: Dictionary in rooms:
			prefabs[r.prefab] = true
		check(rooms.size() == int(BL.FLOORS[fid].rooms) and prefabs.size() >= 3, "%s: %d rooms of %d prefabs (%s)" % [fid, rooms.size(), prefabs.size(), ", ".join(prefabs.keys())])
		var scene: PackedScene = load("res://scenes/zones/%s.tscn" % fid)
		var z: Zone = scene.instantiate()
		var markers := 0
		var matched := 0
		var packs: Array = lay.packs(GameData.zone(fid), _pack_rules())
		for p: Dictionary in packs:
			markers += 1
			var m := z.get_node_or_null("Spawns/" + str(p.name)) as Marker3D
			if m and Vector2(m.position.x, m.position.z).distance_to(p.at) < 0.01:
				matched += 1
		check(matched == markers and markers > 0, "%s: the built scene is the generator's floor (%d of %d pack markers where the seed puts them)" % [fid, matched, markers])
		z.free()

## C1: the room set as a parameter. The default is the Barrows' own (the same floor as passing BARROW_SET); another set
## gives its own prefabs, its start room at the stair and its end prefab in the deepest room, still a pure function.
func _room_set() -> void:
	var a := BL.generate(8101, 11, Vector2(2000, 0))
	var b := BL.generate(8101, 11, Vector2(2000, 0), BL.BARROW_SET)
	check(a.walk == b.walk and str(a.rooms) == str(b.rooms), "room set: passing the Barrows' set gives the same floor as the default")
	var rset := {"prefabs": {
			"store": {"size": Vector2(14, 14), "shape": "rect", "pillars": []},
			"hall": {"size": Vector2(24, 20), "shape": "rect", "pillars": [[-6.0, -5.0], [6.0, -5.0], [-6.0, 5.0], [6.0, 5.0]]},
			"seam": {"size": Vector2(26, 24), "shape": "cross", "arm": 12.0, "pillars": [[-4.0, -4.0], [4.0, 4.0]]}},
		"big": ["hall"], "start": "store", "end": "seam"}
	var ok := true
	for s in 40:
		var g := BL.generate(7000 + s, 10 + s % 3, Vector2(-3000, 0), rset)
		var g2 := BL.generate(7000 + s, 10 + s % 3, Vector2(-3000, 0), rset)
		var rooms: Array = g.rooms
		if g.walk != g2.walk or str(g.rooms) != str(g2.rooms):
			ok = false
		if str(rooms[g.start].prefab) != "store" or str(rooms[g.end].prefab) != "seam":
			ok = false
		for i in rooms.size():
			if not rset.prefabs.has(rooms[i].prefab) or not Geometry2D.is_point_in_polygon(rooms[i].at, g.walk):
				ok = false
			if i != g.end and str(rooms[i].prefab) == "seam":
				ok = false
			if int(rooms[i].depth) > int(rooms[g.end].depth):
				ok = false
	check(ok, "room set: 40 seeds of another set: pure, its own prefabs only, the start prefab at the stair, the end prefab only in the deepest room")

func _pack_rules() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/world/zones.json")).packs

## One floor: reachability, density, level, families, a pack spawned and fighting.
func _floor(w: Overworld, fid: String, lvl: int) -> void:
	var z := w.current
	var lay = z.layout
	var start := z.start_point()
	check(z.region.navigation_mesh.get_polygon_count() > 50, "%s: the navmesh is baked (%d polygons)" % [fid, z.region.navigation_mesh.get_polygon_count()])
	var bad: Array[String] = []
	for i in (lay.gen.rooms as Array).size():
		var at: Vector2 = lay.gen.rooms[i].at
		if not reachable(w, start, Vector3(at.x, 0, at.y)):
			bad.append("room %d" % i)
	for n: String in ["Stair Up", "Stair Down", "Hall Door", "Waypoint"]:
		var m := z.place(n)
		if m and not reachable(w, start, waypoint_spot(m.global_position) if n == "Waypoint" else m.global_position):
			bad.append(n)
	for m in z.spawn_markers():
		if not reachable(w, start, m.global_position):
			bad.append(m.name)
	check(bad.is_empty(), "%s: every room (%d), stair, waypoint and pack (%d) is reachable from the stair you come down (%s)" % [fid, (lay.gen.rooms as Array).size(), z.spawn_markers().size(), ", ".join(bad) if not bad.is_empty() else "all"])
	var wp := z.place("Waypoint")
	check((wp != null) == (fid != "barrows_2"), "%s: %s" % [fid, "a waypoint by the stair" if fid != "barrows_2" else "no waypoint (floors 1 and 3 have them)"])
	var fams := {}
	for m in z.spawn_markers():
		for f: String in (m.get_meta("mix") as Dictionary):
			fams[f] = true
	check(w.pack_total(z, "normal") == 80 and w.pack_total(z, "unique") >= 5 and z.spawn_markers().filter(func(m: Marker3D) -> bool: return m.get_meta("variant") == "unique").size() == 1,
		"%s: §7's density: 80 trash and 1 unique (with %d minions)" % [fid, w.pack_total(z, "unique") - 1])
	check(fams.keys().all(func(f: String) -> bool: return f in ["barrow_kin", "rimelice"]) and fams.size() == 2, "%s: Barrow-Kin and Rimelice only (%s)" % [fid, ", ".join(fams.keys())])
	check(z.monster_level(0.0) == lvl and z.monster_level(1.0) == lvl, "%s: monster level %d" % [fid, lvl])
	# A swarm and a Kin pack spawn on the navmesh and wake when the hero comes.
	var swarm: Marker3D = null
	var kin: Marker3D = null
	for m in z.spawn_markers():
		if m.get_meta("variant") != "normal":
			continue
		if (m.get_meta("mix") as Dictionary).has("rimelice") and swarm == null:
			swarm = m
		if (m.get_meta("mix") as Dictionary).has("barrow_kin") and kin == null:
			kin = m
	var spawned := w.spawn_pack(z, swarm)
	var n := int((swarm.get_meta("mix") as Dictionary).rimelice)
	check(spawned.size() == n and n >= 15 and n <= 25 and spawned.all(func(e: Enemy) -> bool: return e.level == lvl and _on_nav(w, e.global_position)),
		"%s: a Rimelice swarm of %d spawns on the navmesh at level %d" % [fid, n, lvl])
	var kins := w.spawn_pack(z, kin)
	check(kins.size() >= 3 and kins.size() <= 5 and kins.all(func(e: Enemy) -> bool: return e.def.id == &"barrow_kin"), "%s: a Barrow-Kin pack of %d" % [fid, kins.size()])
	w.put_hero(swarm.global_position + Vector3(4, 0, 0))
	var woke := false
	for k in 60:
		await frames(1)
		if spawned.any(func(e: Enemy) -> bool: return is_instance_valid(e) and e.aggro):
			woke = true
			break
	check(woke, "%s: the swarm wakes when the hero comes" % fid)
	w.crowd.clear_hostiles()
	w.put_hero(z.start_point())
	await frames(2)

func _on_nav(w: Node3D, p: Vector3) -> bool:
	var q := NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, p)
	return Vector2(q.x - p.x, q.z - p.z).length() < 0.8
