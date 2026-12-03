extends "res://tools/tests/test_base_m4a.gd"
## M4a, the world's zones (GAME_PLAN.md §2, §7 Density, §10 data/world/zones): the zone data, every zone as the
## game loads it (Saltwick Hold, Drift Road, Blackpine Wood, the four cellars), every waypoint, edge, cellar door,
## cellar chest and exit and every pack's spawn reachable on the navmesh, the density the plan's table asks for, the
## monster levels the data gives (and item level = monster level), the Rime-Callers' shard and shield, and 900+
## frames in each outdoor zone and the town with the hero walking and fighting through the real input actions. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_world.tscn

const ZONES := ["saltwick", "drift_road", "blackpine"]
const CELLARS := ["cellar_drift_1", "cellar_drift_2", "cellar_blackpine_1", "cellar_blackpine_2"]

func _init() -> void:
	watchdog_s = 400.0

func run() -> void:
	_data()
	var w := await make_world()
	check(w.current.zone_id == "saltwick" and w.player.state.location == "saltwick", "a new hero starts in Saltwick Hold")
	check(w.night_look and w.look != null, "the night look is on in the world (every zone: town, road, wood and cellars)")
	for zid: String in ZONES:
		w.player.state.find_waypoint(zid)
		await w.travel_to(zid)
		await frames(5)
		check(w.current.zone_id == zid and w.zones.has(zid), "%s loads (by waypoint travel)" % zid)
		check(w.current.chapter() == 1 and w.death_chapter() == 1 and is_zero_approx(w.death_xp_loss()),
			"%s is Chapter I: a death there costs no XP (§4.1)" % zid)
		await _reach(w, w.current)
		_density(w, w.current)
		await _levels(w, w.current)
	await _casters(w)
	for cid: String in CELLARS:
		await _cellar(w, cid)
	for zid: String in ZONES:
		await _frames_in(w, zid)
	w.queue_free()
	await frames(2)

func _data() -> void:
	var d := GameData.world()
	check(d.has("zones") and d.has("packs") and d.has("events"), "data/world/zones.json loads (zones, packs, events)")
	var ok := true
	for zid: String in ZONES + CELLARS:
		var z := GameData.zone(zid)
		ok = ok and z.has("levels") and z.has("scene") and ResourceLoader.exists(str(z.scene)) and z.levels is Array and (z.levels as Array).size() == 2
	check(ok, "every zone has a scene, a layout and one monster-level band (no world tiers)")
	check(not GameData.world().has("tiers") and not ("world_tier" in Tuning) and (GameData.zone("drift_road").get("chapter", 1) == 1),
		"world tiers are retired: no tier table or Tuning.world_tier; Act 1's zones are Chapter I")
	check(_band("drift_road") == [1, 3] and _band("blackpine") == [4, 7] and GameData.zone("saltwick").families.is_empty(),
		"Chapter I levels are §2's: Drift Road 1-3, Blackpine Wood 4-7, the town has no monsters")
	check(GameData.zone("drift_road").edges.size() == 2 and GameData.zone("blackpine").edges[1].get("closed", "") == "" and GameData.zone("blackpine").edges[1].to == "frostgate_mill",
		"edges: the town gate and the bridge on Drift Road; the bridge and the pass (open to Frostgate Mill since M4b) in Blackpine Wood")
	check(GameData.zone("drift_road").cellars.size() == 2 and GameData.zone("blackpine").cellars.size() == 2 and GameData.zone("drift_road").event != "" and GameData.zone("blackpine").event != "",
		"2 cellars and 1 event per outdoor zone (§2, §8)")
	check(GameData.zone("blackpine").families.has("rime_caller") and GameData.zone("drift_road").families == ["hollowed", "frostjaw_hound"],
		"the families §7 places outdoors: the Leeched and Frostjaw Hounds on the road, Rime-Callers join them in the wood")
	var caller := GameData.enemy_def("rime_caller")
	check(caller != null and is_equal_approx(caller.life_mult, 0.8) and is_equal_approx(caller.hit_share, 0.07) and is_equal_approx(caller.tell, 1.0) and is_equal_approx(caller.attack_interval, 2.5) and is_equal_approx(caller.speed, 3.0) and is_equal_approx(caller.xp_mult, 1.3) and caller.ranged,
		"the Rime-Caller's §7 numbers: life 0.8 x T, a 7% shard with a 1.0 s tell every 2.5 s, 3.0 m/s, XP x1.3, ranged")

func _band(zid: String) -> Array:
	return (GameData.zone(zid).levels as Array).map(func(v: Variant) -> int: return int(v))

## Every waypoint, edge (both sides), cellar door and pack spawn reachable from where a traveller arrives.
func _reach(w: Overworld, z: Zone) -> void:
	var from := z.start_point()
	var bad: Array[String] = []
	var n := 0
	for m in z.places():
		n += 1
		var target := m.global_position
		if m.name == "Fire":      # the fire stands in its stone ring: reach the ring's edge (rest reach 3.2 m)
			target += Vector3(0, 0, 2.2)
		elif m.name == "Waypoint":   # its carved stone and ring stones are solid: the gap where you touch it
			target = waypoint_spot(target)
		elif m.name == "Event" and z.find_child("EventCairn", true, false):
			# The cairn is solid (prop plan batch 1): the nearest walkable spot, well inside the event's 3.4 m reach.
			var q := NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, target)
			if Vector2(q.x - target.x, q.z - target.z).length() > 2.0:
				bad.append("Event (nearest ground %.1f m)" % Vector2(q.x - target.x, q.z - target.z).length())
			target = q
		if not reachable(w, from, target):
			bad.append(m.name)
	for e in z.edge_markers():
		n += 1
		var inside := z.layout.arrival(e.name)
		if not reachable(w, from, Vector3(inside.x, 0, inside.y)):
			bad.append("edge " + e.name)
	for m in z.spawn_markers():
		n += 1
		if not reachable(w, from, m.global_position):
			bad.append(m.name)
	check(bad.is_empty() and n > 3, "%s: every place (waypoint, doors, event, people), edge and pack spawn is reachable on the navmesh (%d; unreachable: %s)" % [z.zone_id, n, ", ".join(bad)])
	if z.zone_id != "saltwick":
		var len := z.layout.length()
		check(len >= 400.0 and len <= 520.0, "%s is %.0f m along its road (about 400-500)" % [z.zone_id, len])
		var map := w.get_world_3d().navigation_map
		var a := NavigationServer3D.map_get_closest_point(map, Vector3(z.layout.arrival(z.layout.edges[0].id).x, 0, z.layout.arrival(z.layout.edges[0].id).y))
		var b2: Vector2 = z.layout.arrival(z.layout.edges[1].id)
		var path := NavigationServer3D.map_get_path(map, a, NavigationServer3D.map_get_closest_point(map, Vector3(b2.x, 0, b2.y)), true)
		var walked := 0.0
		for i in range(1, path.size()):
			walked += path[i - 1].distance_to(path[i])
		check(walked >= 380.0, "%s: a walk from one edge to the other is %.0f m" % [z.zone_id, walked])
		await _pines(w, z)
		if z.layout.multi_path():
			_paths(w, z)
			await _caches(w, z)

## M4e (roadmap M4E plan §5.2 S2): every path of a several-path layout is walkable end to end (sampled every 6 m on the
## navmesh, reachable from the waypoint), both ways round each island are open (a hero can go round it), every pack
## stands on ground with fight room, and each side path carries its share of the trash.
func _paths(w: Overworld, z: Zone) -> void:
	var S := preload("res://scripts/world/zones/zone_shape.gd")
	var lay := z.layout
	var from := z.start_point()
	var bad: Array[String] = []
	var n := 0
	var all := lay.lines()
	for li in all.size():
		var c: Array = all[li]
		var name := "main" if li == 0 else str(lay.paths[li - 1].id)
		var d := 2.0
		while d < S.length(c) - 1.0:
			var p: Vector2 = S.at_distance(c, d)[0]
			d += 6.0
			if lay.edges.any(func(e: Dictionary) -> bool: return lay.past_edge(e, p) > -1.5):
				continue                  # the road's overlap past an edge line is the neighbour's ground
			if lay._near_obstacle(p, 1.0) or (lay.waypoint != Vector2.INF and p.distance_to(lay.waypoint) < 2.6):
				continue                  # under a sledge or a rock on the road, or in the waypoint's stone ring: the walk goes round
			n += 1
			if lay.on_ground(p, 1.0) and not reachable(w, from, Vector3(p.x, 0, p.y)):
				bad.append("%s %.0f m" % [name, d - 6.0])
		var end: Array = c[c.size() - 1]
		if li > 0 and not reachable(w, from, Vector3(end[0], 0, end[1])):
			bad.append(name + " end")
	check(bad.is_empty() and n > 100, "%s: every path is walkable end to end (%d points on %d paths; unreachable: %s)" % [z.zone_id, n, all.size(), ", ".join(bad)])
	# Round each island: a path round its left and its right that does not cross it, each reachable.
	var map := w.get_world_3d().navigation_map
	for k in lay.islands.size():
		var isl: PackedVector2Array = lay.islands[k]
		var ring: PackedVector2Array = S._largest(S.offset(S.ccw(isl), 4.0))
		var open := 0
		for v in ring:
			if lay.on_ground(v, 0.5) and reachable(w, from, Vector3(v.x, 0, v.y)):
				open += 1
		var c := Vector2.ZERO
		for v in isl:
			c += v
		c /= isl.size()
		var q := NavigationServer3D.map_get_closest_point(map, Vector3(c.x, 0, c.y))
		check(open >= ring.size() * 0.8 and Vector2(q.x - c.x, q.z - c.y).length() > 2.0,
			"%s: island %d is solid (off the navmesh) and the ground round it is open on every side (%d of %d points 4 m out)" % [z.zone_id, k, open, ring.size()])
	# Fight room and shares.
	var cramped: Array[String] = []
	var per := {}
	for m in z.spawn_markers():
		var p := Vector2(m.global_position.x, m.global_position.z)
		if str(m.get_meta("variant")) == "normal" and not lay.on_ground(p, ZoneLayout.PACK_EDGE - 0.05):
			cramped.append(m.name)
		if m.has_meta("path"):
			var t := 0
			for f: String in (m.get_meta("mix") as Dictionary):
				t += int(m.get_meta("mix")[f])
			per[int(m.get_meta("path"))] = int(per.get(int(m.get_meta("path")), 0)) + t
	check(cramped.is_empty(), "%s: every trash pack has fight room (%.0f m inside the walk, off the islands; cramped: %s)" % [z.zone_id, ZoneLayout.PACK_EDGE, ", ".join(cramped)])
	var shares := lay.path_shares(int(z.data.density.trash))
	var ok := true
	for li in shares.size():
		ok = ok and int(per.get(li, 0)) == int(shares[li])
	var main_share := float(per.get(0, 0)) / float(z.data.density.trash)
	check(ok and main_share >= 0.6 and main_share <= 0.8, "%s: trash per path as the layout gives it %s, the main road %.0f%% (§2 rule 7: about 70%%)" % [z.zone_id, str(per), main_share * 100.0])

## M4a owner playtest ("the zones read empty"): pines on the road's own ground near its edges (colliders, the navmesh
## round them) and a denser band just beyond it; the 2.5 m clearances hold, each road pine has walkable ground round it,
## and the needles carry the faint cold rim.
func _pines(w: Overworld, z: Zone) -> void:
	var lay := z.layout
	var S := preload("res://scripts/world/zones/zone_shape.gd")
	var road: Array = lay.obstacles.filter(func(o: Dictionary) -> bool: return o.get("road_pine", false))
	var min_edge := INF
	var min_gap := INF
	for o: Dictionary in road:
		min_edge = minf(min_edge, S.edge_distance(o.at, lay.walk) - ZoneLayout.ROAD_PINE_HALF)
		for q: Dictionary in lay.obstacles:
			if q != o:
				min_gap = minf(min_gap, (o.at as Vector2).distance_to(q.at) - ZoneLayout.ROAD_PINE_HALF - maxf((q.size as Vector3).x, (q.size as Vector3).z) * 0.5)
	# M4e layouts: narrower roads (14-24 m) and no collider near a corner (§2 rule 4) leave room for fewer road pines; the
	# near band of pines beside the road (below) carries the "not empty" look.
	var want_road := 20 if lay.multi_path() else 30
	var corner_gap := INF
	for o: Dictionary in road:
		for c: Vector2 in lay.corner_spots:
			corner_gap = minf(corner_gap, (o.at as Vector2).distance_to(c))
	check(corner_gap >= ZoneLayout.CORNER_CLEAR, "%s: no road pine stands within %.0f m of a corner of the ground (nearest %.1f m)" % [z.zone_id, ZoneLayout.CORNER_CLEAR, corner_gap])
	check(road.size() >= want_road and min_edge >= 2.5 and min_gap >= 2.5,
		"%s: %d pines on the road's ground near its edges, at least 2.5 m from the edge (%.1f) and from any obstacle (%.1f)" % [z.zone_id, road.size(), min_edge, min_gap])
	var map := w.get_world_3d().navigation_map
	var stuck := 0
	var from := z.start_point()
	for o: Dictionary in road:
		var p := Vector3((o.at as Vector2).x, 0, (o.at as Vector2).y)
		var q := NavigationServer3D.map_get_closest_point(map, p)
		if Vector2(q.x - p.x, q.z - p.z).length() < 0.55 or not reachable(w, from, q):
			stuck += 1
	check(stuck == 0, "%s: the navmesh goes round every road pine (none under one) and the ground beside each is reachable (%d bad)" % [z.zone_id, stuck])
	var trees := lay.trees()
	var near := 0
	var clear := INF
	for t: Array in trees:
		var d := S.edge_distance(Vector2(t[0], t[1]), lay.walk)
		clear = minf(clear, d)
		if d <= 10.0:
			near += 1
	check(clear >= 2.5 and near >= (150 if z.zone_id == "drift_road" else 350),
		"%s: %d pines within 10 m of the road's edge, none nearer than 2.5 m (%.2f)" % [z.zone_id, near, clear])
	var leafs := z.dressing._materials.get("leafs") as ShaderMaterial
	check(leafs != null and float(leafs.get_shader_parameter("rim")) == Tuning.pine_rim and Tuning.pine_rim > 0.0 and Tuning.pine_rim < Tuning.enemy_rim,
		"%s: the needles have a faint cold rim (%.2f, under the enemies' %.2f)" % [z.zone_id, Tuning.pine_rim, Tuning.enemy_rim])

## M4e S8 (D6): each cache at a dead end is reachable, gives its loot once (the "cache" row: the cellar chest's at 1
## pick), says it is empty after, and fills again when the areas reset (a rest at the town fire).
func _caches(w: Overworld, z: Zone) -> void:
	var caches := z.places().filter(func(m: Marker3D) -> bool: return str(m.get_meta("kind", "")) == "cache")
	check(caches.size() == z.layout.caches.size() and caches.size() >= 1, "%s: %d cache(s) at its dead ends" % [z.zone_id, caches.size()])
	var row: Dictionary = Loot.db().treasure.get("cache", {})
	var cellar_row: Dictionary = Loot.db().treasure.cellar
	var same := int(row.get("picks", 0)) == 1
	for k: String in ["nodrop", "gold", "potion", "equipment", "cinder", "gem"]:
		same = same and is_equal_approx(float(row.get(k, -1.0)), float(cellar_row[k]))
	var was := w.loot_enabled
	w.loot_enabled = true
	var ok := true
	for m: Marker3D in caches:
		var reach := reachable(w, z.start_point(), m.global_position + Vector3(0, 0, 1.0))
		w.put_hero(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, m.global_position + Vector3(0, 0, 1.0)))
		await frames(2)
		w.ground.clear()
		var u := w.nearest_use(w.player)
		var n0 := w.ground.count()
		w.use(u)
		var n1 := w.ground.count()
		w.use(u)
		var n2 := w.ground.count()
		w.rest()
		w.ground.clear()
		w.use(u)
		var n3 := w.ground.count()
		ok = ok and reach and u.get("kind", "") == "cache" and n1 > n0 and n2 == n1 and n3 > 0
		w.ground.clear()
	w.loot_enabled = was
	check(same and ok, "%s: each cache is reachable, gives the cellar chest's row at 1 pick once, then is empty until the areas reset" % z.zone_id)

## §7 Density: the trash total, champion packs and uniques per zone; packs every 15-20 m.
func _density(w: Overworld, z: Zone) -> void:
	var dens: Dictionary = z.data.density
	if int(dens.trash) == 0:
		check(z.spawn_markers().is_empty(), "%s has no packs (the town)" % z.zone_id)
		return
	var trash := 0
	var champs := 0
	var uniques := 0
	var champions := 0
	for m in z.spawn_markers():
		match str(m.get_meta("variant")):
			"normal":
				for f: String in (m.get_meta("mix") as Dictionary):
					trash += int(m.get_meta("mix")[f])
			"champion":
				champs += 1
				for f: String in (m.get_meta("mix") as Dictionary):
					champions += int(m.get_meta("mix")[f])
			"unique":
				uniques += 1
				check((m.get_meta("affixes") as Array).size() == 2 and int(m.get_meta("minions")) >= 4 and int(m.get_meta("minions")) <= 6 and str(m.get_meta("minion_affix")) in (m.get_meta("affixes") as Array),
					"%s: unique %s has 2 affixes and 4-6 minions sharing one (%s)" % [z.zone_id, m.name, m.get_meta("affixes")])
	check(trash == int(dens.trash) and champs == int(dens.champion_packs) and uniques == int(dens.uniques) and champions == 3 * champs,
		"%s: %d trash, %d champion packs of 3, %d unique(s), as §7's density table (%d, %d, %d)" % [z.zone_id, trash, champs, uniques, int(dens.trash), int(dens.champion_packs), int(dens.uniques)])
	var len := z.layout.length()
	var packs := z.spawn_markers().size()
	check(len / packs <= 20.0, "%s: %d packs along %.0f m (a pack about every %.1f m; §7: every 15-20 m)" % [z.zone_id, packs, len, len / packs])

## Monster levels from the data per pack, rising along the road; drops at the monster's level.
func _levels(w: Overworld, z: Zone) -> void:
	if z.spawn_markers().is_empty():
		return
	var band: Array = z.data.levels
	var ok := true
	var seen := {}
	var first := -1
	var last := -1
	var markers := z.spawn_markers()
	for m in markers:
		var got := w.spawn_pack(z, m)
		for e in got:
			var want := z.monster_level(float(m.get_meta("progress")))
			ok = ok and e.level == want and e.level >= int(band[0]) and e.level <= int(band[1])
			seen[e.level] = true
	for e in w.crowd.enemies:
		var p: float = z.spawn_markers().filter(func(mm: Marker3D) -> bool: return mm.name == e.get_meta("pack_name"))[0].get_meta("progress")
		if p < 0.1:
			first = e.level
		if p > 0.9:
			last = e.level
	check(ok and seen.has(int(band[0])) and seen.has(int(band[1])), "%s: every monster's level is the data's for its place on the road, from %d to %d (%s)" % [z.zone_id, int(band[0]), int(band[1]), str(seen.keys())])
	check(first <= last, "%s: levels rise along the road (%d near the start, %d near the end)" % [z.zone_id, first, last])
	# Item level = monster level: kill a few and read the drops.
	w.loot_enabled = true
	var before := w.ground.count()
	var matched := true
	var dropped := 0
	var rng_state := w.loot_rng.state
	w.loot_rng.seed = 99
	for e: Enemy in w.crowd.enemies.slice(0, 40):
		var lvl: int = e.level
		var n0 := w.ground.entries().size()
		w.drop_loot(e)
		for en: Dictionary in w.ground.entries().slice(n0):
			if en.item and (en.item as Item).kind == "equip":
				dropped += 1
				matched = matched and (en.item as Item).ilvl == lvl
	w.loot_rng.state = rng_state
	check(matched and dropped > 0, "%s: item level equals monster level on every drop (%d equipment drops)" % [z.zone_id, dropped])
	w.ground.clear()
	w.crowd.clear_hostiles()
	for zz: String in w.memory:
		w.memory[zz].spawned = {}
		w._spawn_queue.clear()

## A Rime-Caller: a 1.0 s tell, then a shard where the hero stood; it shields a hurt pack-mate.
func _casters(w: Overworld) -> void:
	w.player.state.find_waypoint("blackpine")
	await w.travel_to("blackpine")
	w.crowd.clear_hostiles()
	for zz: String in w.memory:
		w.memory[zz].spawned = {}
		w._spawn_queue.clear()
	w.player.god = true
	var hero := w.player
	var map := w.get_world_3d().navigation_map
	var at := hero.global_position + Vector3(8, 0, 0)
	var c := w.crowd.spawn_enemy(GameData.enemy_def("rime_caller"), w.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), {"level": 5, "aggro": true})
	var mate := w.crowd.spawn_enemy(GameData.enemy_def("hollowed"), w.crowd.ground(NavigationServer3D.map_get_closest_point(map, at + Vector3(1.5, 0, 1.5))), {"level": 5, "aggro": true})
	mate.health = mate.max_health * 0.5
	var tell_t := -1.0
	var shard_t := -1.0
	var t := 0.0
	var hits0 := hero.hits_taken
	var aimed := Vector3.INF
	var shard_hit_after_move := false
	while t < 8.0 and shard_t < 0.0:
		await frames(1)
		t += 1.0 / 60.0
		if tell_t < 0.0 and c.state == Enemy.State.WINDUP:
			tell_t = t
			aimed = c.cast_at
		if c.shards > 0 and shard_t < 0.0:
			shard_t = t
	check(tell_t >= 0.0 and shard_t > 0.0 and absf((shard_t - tell_t) - 1.0) < 0.1, "a Rime-Caller winds up for 1.0 s, then throws its shard (%.2f s)" % (shard_t - tell_t))
	check(aimed != Vector3.INF and aimed.distance_to(hero.global_position) < 1.5, "the shard is aimed where the hero stood when the tell began")
	await frames(60)
	check(w.crowd.shards_hit >= 1 and hero.hits_taken > hits0, "a shard that reaches a hero standing still hits him (%d)" % w.crowd.shards_hit)
	check(c.shields_given >= 1 and mate.has_shield(), "it puts an ice shield on its hurt pack-mate")
	var h0 := mate.health
	var soak := mate.shield
	w.crowd.damage_enemy(mate, soak * 0.5, hero, "blood")
	check(is_equal_approx(mate.health, h0), "the shield soaks the blow before the body takes it")
	# Iceskin and Heatless.
	var ice := w.crowd.spawn_enemy(GameData.enemy_def("hollowed"), c.global_position, {"level": 5, "variant": "unique", "affixes": ["iceskin", "heatless"]})
	check(is_equal_approx(ice.taken(10.0, "physical"), 5.0) and is_equal_approx(ice.taken(10.0, "fire"), 12.5) and is_equal_approx(ice.taken(10.0, "blood"), 10.0),
		"Iceskin halves physical damage, Heatless takes 25% more fire (§7); Blood is untouched")
	hero.god = false
	w.crowd.clear_hostiles()

## A cellar: its door takes you down, the room's pack, its chest and stair are reachable, the chest opens once, the
## stair takes you back to the door.
func _cellar(w: Overworld, cid: String) -> void:
	var parent := str(GameData.zone(cid).parent)
	if w.current.zone_id != parent:
		w.player.state.find_waypoint(parent)
		await w.travel_to(parent)
	var door := w.current.place("Door_" + cid)
	check(door != null and reachable(w, w.current.start_point(), door.global_position), "%s: its door on %s is reachable" % [cid, parent])
	w.put_hero(door.global_position)
	await frames(2)
	var u := w.nearest_use(w.player)
	check(u.get("kind", "") == "cellar_door", "%s: A at the door would go down" % cid)
	await w.enter_cellar(cid)
	await frames(3)
	var c := w.current
	check(w.in_cellar() and c.zone_id == cid, "%s: down the door, the cellar is loaded as an instance" % cid)
	var packs := w.crowd.enemies.filter(func(e: Enemy) -> bool: return e.get_meta("zone", "") == cid)
	var all_reach := reachable(w, c.start_point(), c.place("Chest").global_position) and reachable(w, c.start_point(), c.place("Exit").global_position)
	for e: Enemy in packs:
		all_reach = all_reach and reachable(w, c.start_point(), e.global_position)
	var band: Array = c.data.levels
	check(packs.size() >= 5 and all_reach and packs.all(func(e: Enemy) -> bool: return e.level == int(band[0])),
		"%s: one pack of %d at level %d, the chest and the stair all reachable" % [cid, packs.size(), int(band[0])])
	w.player.god = true
	for e: Enemy in packs:
		w.crowd.damage_enemy(e, 99999.0, w.player)
	w.put_hero(c.place("Chest").global_position + Vector3(0, 0, 1.0))
	await frames(2)
	# The pack's own drops (loot is on from _levels) can land by the chest, and A takes the nearest thing, an item
	# before the chest (the game's rule): clear them, so this check is about the chest alone.
	w.ground.clear()
	var cu := w.nearest_use(w.player)
	check(cu.get("kind", "") == "cellar_chest", "%s: A next to the chest opens it (nearest: %s)" % [cid, cu.get("kind", "none")])
	var n0 := w.ground.count()
	w.use(cu)
	var n1 := w.ground.count()
	w.open_cellar_chest()
	check(n1 > n0 and w.ground.count() == n1, "%s: the chest gives its hoard once (%d drops)" % [cid, n1 - n0])
	w.put_hero(c.place("Exit").global_position)
	await frames(2)
	var road: Zone = w.zones.get(parent)
	await w.leave_cellar()
	await frames(2)
	check(road != null and is_instance_valid(road) and w.zones.get(parent) == road, "%s: the road above stays loaded while you are in its cellar" % cid)
	check(not w.in_cellar() and w.current.zone_id == parent and Overworld._flat_dist(w.player.global_position, door.global_position) < 1.0 and not w.zones.has(cid),
		"%s: up the stair, back at its door on %s; the cellar is freed (in %s, %.1f m from the door, cellar loaded %s)" % [cid, parent, w.current.zone_id, Overworld._flat_dist(w.player.global_position, door.global_position), w.zones.has(cid)])
	w.player.god = false
	w.ground.clear()

## 900+ frames in a zone through the real input actions: walk (click-to-move), Leech Bolt, the basic attack, a dodge.
func _frames_in(w: Overworld, zid: String) -> void:
	await w.travel_to(zid)
	w.player.god = true
	var start_kills := w.crowd.kills
	var z := w.current
	var goal: Vector3
	if z.is_town():
		goal = z.place("Brannoc").global_position
	else:
		var a: Vector2 = z.layout.arrival(z.layout.edges[0].id)
		goal = Vector3(a.x, 0, a.y)
	var frames_run := 0
	var path_set := false
	while frames_run < 960:
		if frames_run % 120 == 0:
			w.player.move_to(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, goal))
		if frames_run % 40 == 10:
			await press("skill_1", 2)
			frames_run += 3
		elif frames_run % 90 == 30:
			await press("basic_attack", 2)
			frames_run += 3
		elif frames_run % 300 == 150:
			await press("dodge", 2)
			frames_run += 3
		await frames(1)
		frames_run += 1
	check(frames_run >= 900 and is_instance_valid(w.player) and w.current != null, "%s: %d frames of play (walk, Leech Bolt, attack, dodge) run clean (kills %d)" % [zid, frames_run, w.crowd.kills - start_kills])
	w.player.god = false
