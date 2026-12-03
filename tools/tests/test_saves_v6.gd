extends "res://tools/tests/test_base_m4a.gd"
## M4e (roadmap M4E_REGION1_PLAN.md §5.4, D7): save version 6. A v5 hero with all three of Saltwick, Drift Road and
## Blackpine explored (tools/tests/fixtures/save_v5_m4e.json) keeps his map: the v6 migration records the frozen v5 grids
## (data/world/map_grids_v5.json), and the map moves each explored cell to a zone's current grid by its place in the
## world when the ground changes. A saved town portal is snapped onto the zone's navmesh as it is now (the fixture's
## spot, (-2, -185) on the Drift Road, lies inside M4e's black-rock bluff); a cellar portal comes back up to that cellar's
## door where the road's layout has it now, not where the save had it (save_v5_m4e_cellar.json: a stale door).
## Only user://test_* files are written, and deleted. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_saves_v6.tscn

const FIX := "res://tools/tests/fixtures/save_v5_m4e.json"
const FIX_CELLAR := "res://tools/tests/fixtures/save_v5_m4e_cellar.json"
const SAVE := "user://test_m4e_v6.json"
## Ground walked in the fixture (within 18 m of where it explored) that is walkable on the zones as they are now (M4e
## moved Drift Road's ground: the fixture's (7, -193) is inside the black-rock bluff now, and the map does not draw it).
const SPOTS := {"drift_road": [Vector2(23, -60), Vector2(18, -190), Vector2(-9, -400)], "blackpine": [Vector2(-40, -520), Vector2(-62, -676)],
		"saltwick": [Vector2(0, 0)]}

var w: Overworld

func _init() -> void:
	watchdog_s = 300.0

func run() -> void:
	_cleanup()
	_migration()
	_remap_rule()
	w = await make_world(SAVE)
	await _map_kept()
	await _portal_snapped()
	await _cellar_portal()
	w.queue_free()
	await frames(3)
	_cleanup()
	check(not FileAccess.file_exists(SAVE), "test save files cleaned up")

func _cleanup() -> void:
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))

func _migration() -> void:
	var st := CharacterState.new()
	var err := st.load_from(FIX)
	var grids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CharacterState.MAP_GRIDS_V5))
	check(err == "" and st.explored.size() == 3 and st.explored_grid.size() == 3, "the v5 fixture (3 zones explored) loads (%s)" % err)
	var same := true
	for z: String in st.explored_grid:
		same = same and WorldMap.same_grid(st.explored_grid[z], grids[z])
	check(same, "v5 -> v6 records each zone's explored bits on its frozen v5 grid")
	var d := st.to_dict()
	check(int(d.save_version) == CharacterState.SAVE_VERSION and (d.explored_grid as Dictionary).size() == 3, "it saves as the current version (%d) with the grids" % CharacterState.SAVE_VERSION)
	var again := CharacterState.new()
	check(again.from_dict(JSON.parse_string(JSON.stringify(d))) == "" and again.explored_grid.size() == 3 and again.explored.size() == 3, "a v6 save round-trips its map and grids")
	var odd := (JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)
	(odd.explored as Dictionary)["no_such_zone"] = "AAAA"
	var st2 := CharacterState.new()
	check(st2.from_dict(odd) == "" and not st2.explored.has("no_such_zone") and st2.explored.size() == 3, "a zone with no frozen grid has its map cleared, the rest kept")

## The rule itself: bits moved from one grid to a shifted one keep their places in the world.
func _remap_rule() -> void:
	var was := [-40.0, -100.0, 10, 10]
	var now := [-48.0, -92.0, 14, 12]
	var b := PackedByteArray()
	b.resize(13)
	var cells := [Vector2i(0, 0), Vector2i(3, 4), Vector2i(9, 9)]
	for c: Vector2i in cells:
		var k := c.y * 10 + c.x
		b[k >> 3] = b[k >> 3] | (1 << (k & 7))
	var nb := WorldMap.remap_bits(b, was, now)
	var ok := nb.size() == ceili(14 * 12 / 8.0)
	var count := 0
	for k in 14 * 12:
		if WorldMap._bit(nb, k):
			count += 1
	for c: Vector2i in cells:
		var world := Vector2(-40.0, -100.0) + (Vector2(c) + Vector2(0.5, 0.5)) * WorldMap.CELL
		var i := floori((world.x + 48.0) / WorldMap.CELL)
		var j := floori((world.y + 92.0) / WorldMap.CELL)
		var inside := i >= 0 and j >= 0 and i < 14 and j < 12
		ok = ok and (WorldMap._bit(nb, j * 14 + i) if inside else true)
	check(ok and count == 2, "remapping moves each explored cell to the cell under the same place (one falls off the new grid: %d of 3 kept)" % count)

func _map_kept() -> void:
	var st := w.player.state
	check(st.load_from(FIX) == "", "the fixture hero loads into the world")
	for zid: String in ["saltwick", "drift_road", "blackpine"]:
		st.find_waypoint(zid)
		if w.current.zone_id != zid:
			await w.travel_to(zid)
			await frames(3)
		w.world_map._grid.erase(zid)
		var ok := true
		for p: Vector2 in SPOTS[zid]:
			ok = ok and w.world_map.shows(zid, Vector3(p.x, 0, p.y))
		check(ok, "%s: the map still shows the ground the v5 hero had walked" % zid)
		check(WorldMap.same_grid(st.explored_grid[zid], [(w.world_map.grid(zid).origin as Vector2).x, (w.world_map.grid(zid).origin as Vector2).y, (w.world_map.grid(zid).size as Vector2i).x, (w.world_map.grid(zid).size as Vector2i).y]),
			"%s: and the save now records the zone's current grid" % zid)
	check(not w.world_map.shows("drift_road", Vector3(-30, 0, -470)), "and not ground he never walked (by the bridge)")
	var bluff: Array = w.zones.drift_road.layout.islands if w.zones.has("drift_road") else []
	if not bluff.is_empty():
		var mid := Vector2.ZERO
		for v: Vector2 in (bluff[0] as PackedVector2Array):
			mid += v
		mid /= (bluff[0] as PackedVector2Array).size()
		check(not w.world_map.shows("drift_road", Vector3(mid.x, 0, mid.y)), "the black-rock bluff the hero once walked over (before M4e) is not drawn as ground")
	# A grid that moved (as a changed layout's does): the cells follow the world, not the bytes.
	await w.travel_to("drift_road")
	await frames(3)
	var g: Dictionary = w.world_map.grid("drift_road")
	var now := [(g.origin as Vector2).x, (g.origin as Vector2).y, (g.size as Vector2i).x, (g.size as Vector2i).y]
	var old := [float(now[0]) + 8.0, float(now[1]) - 12.0, int(now[2]) - 2, int(now[3]) + 3]
	st.explored["drift_road"] = WorldMap.remap_bits(st.explored["drift_road"], now, old)
	st.explored_grid["drift_road"] = old
	w.world_map._grid.erase("drift_road")
	w.world_map.grid("drift_road")
	var ok := true
	for p: Vector2 in SPOTS.drift_road:
		if not w.world_map.shows("drift_road", Vector3(p.x, 0, p.y)):
			print("not shown after the move: ", p, " grid ", st.explored_grid.drift_road, " now ", now)
			ok = false
	check(ok and WorldMap.same_grid(st.explored_grid.drift_road, now), "bits saved on an older grid are moved onto the zone's grid by world position")

func _portal_snapped() -> void:
	var st := w.player.state
	var map := w.get_world_3d().navigation_map
	st.find_waypoint("drift_road")
	if w.current.zone_id != "drift_road":
		await w.travel_to("drift_road")
	await w.navigation_ready()
	await frames(3)
	st.portal = (JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary).portal
	st.portal.pos = [float(st.portal.pos[0]), float(st.portal.pos[1]), float(st.portal.pos[2])]
	w.portal.sync_all()
	await frames(3)
	var m := w.current.place("Portal")
	var at := m.global_position if m else Vector3.INF
	var q := NavigationServer3D.map_get_closest_point(map, at)
	check(m != null and Overworld._xz(q).distance_to(Overworld._xz(at)) < 0.1 and reachable(w, w.current.start_point(), at),
		"the v5 portal at (-2, -185) stands on the Drift Road's navmesh as it is now, reachable (%s)" % str(at))
	# A spot off the ground (out past the walk's edge) is moved onto it, and the save keeps the new spot.
	var off := Vector3(-60.0, 0.0, -185.0)
	st.portal = {"zone": "drift_road", "pos": [off.x, off.y, off.z], "town": "saltwick"}
	w.portal.sync_all()
	await frames(3)
	m = w.current.place("Portal")
	at = m.global_position
	q = NavigationServer3D.map_get_closest_point(map, at)
	check(Overworld._xz(at).distance_to(Overworld._xz(off)) > 5.0 and Overworld._xz(q).distance_to(Overworld._xz(at)) < 0.1 and Vector3(float(st.portal.pos[0]), 0, float(st.portal.pos[2])).distance_to(Vector3(at.x, 0, at.z)) < 0.01,
		"a portal saved off the ground is snapped onto the nearest navmesh (%.1f m) and the save keeps that spot" % Overworld._xz(at).distance_to(Overworld._xz(off)))
	# Through it from town: the hero lands on the snapped spot.
	await w.portal.go_to_town()
	await frames(3)
	await w.portal.go_back()
	await frames(3)
	check(w.current.zone_id == "drift_road" and Overworld._xz(w.player.global_position).distance_to(Overworld._xz(at)) < 0.3,
		"the way back lands on the snapped spot (%.2f m)" % Overworld._xz(w.player.global_position).distance_to(Overworld._xz(at)))

func _cellar_portal() -> void:
	var st := w.player.state
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX_CELLAR))
	check(st.load_from(FIX_CELLAR) == "" and st.portal.has("door") and str(st.portal.zone) == "cellar_drift_1", "the v5 cellar-portal fixture loads (a stale door at %s)" % str(raw.portal.door))
	if w.current.zone_id != "saltwick":
		st.find_waypoint("saltwick")
		await w.travel_to("saltwick")
		await frames(3)
	await w.portal.go_back()
	await frames(5)
	var map := w.get_world_3d().navigation_map
	var p := w.player.global_position
	var q := NavigationServer3D.map_get_closest_point(map, p)
	check(w.in_cellar() and w.current.zone_id == "cellar_drift_1" and Overworld._xz(q).distance_to(Overworld._xz(p)) < 0.2,
		"the way back puts the hero in the cellar, on its navmesh (%s)" % str(p))
	var road: Zone = w.zones.get("drift_road")
	var door := road.place("Door_cellar_drift_1").global_position if road else Vector3.INF
	w.put_hero(w.current.place("Exit").global_position)
	await frames(2)
	await w.leave_cellar()
	await frames(3)
	check(w.current.zone_id == "drift_road" and Overworld._flat_dist(w.player.global_position, door) < 1.0,
		"up the stair he comes out at the cellar's door where the layout has it now, not the saved one (%.1f m from it)" % Overworld._flat_dist(w.player.global_position, door))
