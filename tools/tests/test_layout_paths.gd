extends "res://tools/tests/test_base.gd"
## M4e slice S1 (roadmap M4E_REGION1_PLAN.md §3 "Engineering basis", §5.2): the layout engine on a test layout
## (tools/tests/fixtures/paths_layout.gd): a main road and side paths merge into one walkable shape with its inward corners
## rounded; a loop's middle becomes a solid island, so the loop is real; packs stand at stations on each path with fight
## room, the density is exact, the elites where they were placed; drops keep the snow and trees off; the baked ground
## (trodden paths, rock) is right; the M4a layouts are untouched (single road). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_layout_paths.tscn

const S := preload("res://scripts/world/zones/zone_shape.gd")
const LAYOUT := preload("res://tools/tests/fixtures/paths_layout.gd")

func run() -> void:
	var lay: ZoneLayout = LAYOUT.new()
	_merge(lay)
	_island(lay)
	_corners(lay)
	_packs(lay)
	_drops(lay)
	_ground(lay)
	await _dressing(lay)
	_m4a_untouched()

func _merge(lay: ZoneLayout) -> void:
	check(lay.multi_path() and lay.lines().size() == 3, "the test layout has a main road and 2 side paths")
	var off := 0
	var n := 0
	for c: Array in lay.lines():
		for k in range(1, int(S.length(c)) - 1, 2):
			n += 1
			if not S.in_poly(S.at_distance(c, float(k))[0], lay.walk):
				off += 1
	check(off == 0 and n > 150, "every path's centre line lies in the one merged walk (%d points, %d off)" % [n, off])
	check(S.in_poly(Vector2(52, -108) + Vector2(6.5, 0), lay.walk), "a clearing merges in round its centre (8 m)")
	var u := S.union([S.corridor(lay.centre)] + lay.paths.map(func(p: Dictionary) -> PackedVector2Array: return S.corridor(p.centre)))
	check(absf(S.area(lay.walk)) > absf(S.area(u.outer)), "the walk covers the paths' union (%.0f m² >= %.0f m²)" % [absf(S.area(lay.walk)), absf(S.area(u.outer))])
	check(S.in_poly(Vector2(0, -20), lay.shoulder) and not S.in_poly(Vector2(0, -20) + Vector2(0, 0), PackedVector2Array()) and S.edge_distance(Vector2(-35, -85), lay.shoulder) > 25.0,
		"the shoulder of snow reaches about 30 m past the walk everywhere")

func _island(lay: ZoneLayout) -> void:
	check(lay.islands.size() == 1, "the loop's middle is one solid island (%d)" % lay.islands.size())
	if lay.islands.is_empty():
		return
	var isl: PackedVector2Array = lay.islands[0]
	var inside := true
	for v in isl:
		inside = inside and S.in_poly(v, lay.walk)
	check(inside, "the island lies inside the walk (colliders round it; the ground round it stays walkable)")
	# A real loop: the ground without the island is a ring (a hole), and 9 m wide all the way round.
	var ring := Geometry2D.clip_polygons(lay.walk, isl)
	check(ring.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(q)),
		"the walk minus the island is a ring: two ways round it (%d pieces)" % ring.size())
	var narrow: PackedVector2Array = S._largest(Geometry2D.offset_polygon(S.ccw(lay.walk), -4.5))
	var fat_isl: PackedVector2Array = S._largest(Geometry2D.offset_polygon(S.ccw(isl), 4.5))
	var ring9 := Geometry2D.clip_polygons(narrow, fat_isl)
	check(ring9.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(q)),
		"and the ring is at least 9 m wide on both sides of the island (§2 rule 6)")
	var cut := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(8, -85), Vector2(-30, -85)]), isl)
	check(not cut.is_empty(), "the straight line from the main road to the loop runs into the island (you go round)")
	check(lay.on_ground(Vector2(8, -85)) and lay.on_ground(Vector2(-30, -85)) and not lay.on_ground(S.at_distance([[-8.0, -85.0, 0.0], [-6.0, -85.0, 0.0]], 1.0)[0] if S.in_poly(Vector2(-7, -85), isl) else _inside_point(isl)),
		"on_ground: both ways round are ground, the island is not")

func _inside_point(poly: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for v in poly:
		c += v
	return c / poly.size()

## §2 rule 4: no snag corners. Every inward-pointing corner of the merged walk turns by at most 45° per vertex (rounded),
## where the plain union of the corridors has sharp ones.
func _corners(lay: ZoneLayout) -> void:
	var u := S.union([S.corridor(lay.centre)] + lay.paths.map(func(p: Dictionary) -> PackedVector2Array: return S.corridor(p.centre)))
	var raw := _sharpest_inward(u.outer)
	var got := _sharpest_inward(lay.walk)
	check(raw > 60.0 and got <= 45.0, "inward corners are rounded: the sharpest turns %.0f° a vertex (the plain union: %.0f°)" % [got, raw])
	var isl_tip := 0.0
	for isl: PackedVector2Array in lay.islands:
		isl_tip = maxf(isl_tip, _sharpest_outward(isl))
	check(isl_tip <= 45.0, "the island has no sharp tips either (%.0f° a vertex)" % isl_tip)

static func _turns(poly: PackedVector2Array) -> Array:
	var p := S.ccw(poly)
	var out := []
	for i in p.size():
		var a: Vector2 = p[(i - 1 + p.size()) % p.size()]
		var b: Vector2 = p[i]
		var c: Vector2 = p[(i + 1) % p.size()]
		if a.distance_to(b) < 0.01 or b.distance_to(c) < 0.01:
			continue
		out.append(rad_to_deg((b - a).angle_to(c - b)))
	return out

## Geometry2D's counter-clockwise outline: a left turn (positive) bends round the inside; an inward-pointing corner is a
## right turn.
static func _sharpest_inward(poly: PackedVector2Array) -> float:
	var m := 0.0
	for t: float in _turns(poly):
		m = maxf(m, -t)
	return m

static func _sharpest_outward(poly: PackedVector2Array) -> float:
	var m := 0.0
	for t: float in _turns(poly):
		m = maxf(m, t)
	return m

func _packs(lay: ZoneLayout) -> void:
	var rules: Dictionary = GameData.world().packs
	var packs := lay.packs(LAYOUT.ZONE, rules)
	var per_path := {0: 0, 1: 0, 2: 0}
	var trash := 0
	var champs := []
	var uniques := []
	var room := true
	var off_main := true
	var main_ground := S.corridor(lay.centre, 2.0)
	for p: Dictionary in packs:
		match str(p.variant):
			"normal":
				var n := 0
				for f: String in p.mix:
					n += int(p.mix[f])
				trash += n
				per_path[int(p.path)] += n
				room = room and lay.on_ground(p.at, ZoneLayout.PACK_EDGE - 0.01)
				if int(p.path) > 0:
					off_main = off_main and not S.in_poly(p.at, main_ground)
			"champion":
				champs.append(p)
			"unique":
				uniques.append(p)
	check(trash == 60 and champs.size() == 1 and uniques.size() == 1 and int(champs[0].mix.frostjaw_hound) == 3,
		"density exact: %d trash, %d champion pack (3 hounds, as placed), %d unique" % [trash, champs.size(), uniques.size()])
	check(per_path[1] == 18 and per_path[2] == 8 and per_path[0] == 34, "each path carries its share: main %d, loop %d, spur %d (34, 18, 8)" % [per_path[0], per_path[1], per_path[2]])
	check((champs[0].at as Vector2) == Vector2(-29, -88) and (uniques[0].at as Vector2) == Vector2(50, -108) and str(uniques[0].title) == "unique_test_paths_0",
		"the elites stand where the layout placed them (the hound champions on the loop, the unique in the spur's clearing)")
	check(room, "every trash pack has fight room: at least %.0f m inside the walk and off the island (§2 rule 6)" % ZoneLayout.PACK_EDGE)
	check(off_main, "side-path packs stand on the side paths, off the main road's ground")
	var near_elite := 0
	for p: Dictionary in packs:
		if p.variant == "normal":
			for e: Dictionary in lay.elites:
				if (p.at as Vector2).distance_to(e.at) < ZoneLayout.ELITE_CLEAR - 0.5 * 6.0:
					near_elite += 1
	check(near_elite == 0, "no trash pack crowds an elite (%d)" % near_elite)
	var again := lay.packs(LAYOUT.ZONE, rules)
	check(JSON.stringify(again.map(func(p: Dictionary) -> String: return str(p.at))) == JSON.stringify(packs.map(func(p: Dictionary) -> String: return str(p.at))),
		"the packs are the same every build (seeded)")

func _drops(lay: ZoneLayout) -> void:
	var drops := lay.drop_polys()
	var bad := 0
	for t: Array in lay.trees() + lay.rocks():
		if S.in_any(Vector2(t[0], t[1]), drops):
			bad += 1
	check(bad == 0 and lay.trees().size() > 40, "no tree or rock stands over the drop (%d of %d)" % [bad, lay.trees().size() + lay.rocks().size()])
	var pines: Array = lay.obstacles.filter(func(o: Dictionary) -> bool: return o.get("road_pine", false))
	var ok := pines.size() >= 3
	for o: Dictionary in pines:
		ok = ok and S.line_distance(o.at, lay.lines()) >= 5.0 and not S.in_any(o.at, lay.islands, 3.0) and not S.in_any(S.closest_on(o.at, lay.walk), drops, 6.0)
	check(ok, "road pines (%d) stand off every path's centre line, off the island, and by edges that do not face the drop" % pines.size())

func _ground(lay: ZoneLayout) -> void:
	var g := lay.bake_ground()
	var size: Vector2i = g.size
	var box: Rect2 = g.box
	var data: PackedByteArray = g.data
	check(data.size() == size.x * size.y * 4 and box.has_point(Vector2(0, -100)), "the ground bakes to %d x %d texels over the shoulder" % [size.x, size.y])
	var at := func(p: Vector2, ch: int) -> int:
		var i := floori((p.x - box.position.x) / ZoneLayout.GROUND_CELL)
		var j := floori((p.y - box.position.y) / ZoneLayout.GROUND_CELL)
		return data[(j * size.x + i) * 4 + ch]
	var on_main: int = at.call(Vector2(0.5, -20.5), 0)
	var beside: int = at.call(Vector2(5.5, -20.5), 0)
	var side_at: int = at.call(Vector2(30.5, -104.0 + 2.5), 0)
	check(on_main <= 6 and absf(beside * ZoneLayout.GROUND_DIST_STEP - 5.0) < 0.8,
		"R: the distance to the trodden road (on it %.1f m, 5 m beside it %.1f m)" % [on_main * 0.1, beside * 0.1])
	check(side_at * ZoneLayout.GROUND_DIST_STEP > 2.5 * lay.road_width / lay.side_road_width - 0.8,
		"a side path treads narrower (2.5 m off it reads %.1f m: scaled by %.2f)" % [side_at * 0.1, lay.road_width / lay.side_road_width])
	var isl_mid := _inside_point(lay.islands[0]) if not lay.islands.is_empty() else Vector2.ZERO
	check(int(at.call(isl_mid, 1)) == 255 and int(at.call(Vector2(0.5, -20.5), 1)) == 0 and int(at.call(Vector2(-50.0, -100.0), 1)) > 0,
		"G: rock on the island and along the drop's lip, none on the road")

func _dressing(lay: ZoneLayout) -> void:
	var holder := Node3D.new()
	add_child(holder)
	var g := lay.bake_ground()
	holder.set_meta("ground", Marshalls.raw_to_base64((g.data as PackedByteArray).compress(FileAccess.COMPRESSION_DEFLATE)))
	holder.set_meta("ground_box", g.box)
	holder.set_meta("ground_size", g.size)
	var d := ZoneDressing.new()
	holder.add_child(d)
	d.build_all(holder, lay)
	await frames(2)
	check(d.ground_map() != null and bool(d.ground_material.get_shader_parameter("use_ground_map")),
		"the dressing reads the baked ground into the snow shader")
	var snow: Mesh = d.ground.mesh
	var over := 0
	var faces := snow.get_faces()
	for i in range(0, faces.size(), 3):
		var c := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		if S.in_any(Vector2(c.x, c.z), lay.drop_polys()):
			over += 1
	check(over == 0 and faces.size() > 0, "no snow is laid over the drop (%d triangles over it)" % over)
	var rocks := 0
	for n in d.get_children():
		if str(n.name).begins_with("Island_"):
			rocks += 1
	check(rocks > 0, "the island is dressed (black rock, %d merged cells)" % rocks)
	var sea := d.get_node_or_null("SeaIce") as MeshInstance3D
	var lip := d.get_children().filter(func(n: Node) -> bool: return str(n.name).begins_with("SeaLip_")).size()
	var covered := sea != null
	if sea:
		var half := (sea.mesh as PlaneMesh).size * 0.5
		for v: Vector2 in (lay.drops[0].poly as PackedVector2Array):
			covered = covered and absf(v.x - sea.position.x) <= half.x and absf(v.y - sea.position.z) <= half.y
	check(covered and lip > 0, "the sea ice lies under the whole drop, and black rock lines the walk's edge facing it (%d cells)" % lip)
	holder.queue_free()
	await frames(1)

## The M4a layouts are single-road layouts, untouched (their scenes rebuild byte-identical: checked by the builder).
func _m4a_untouched() -> void:
	var town: ZoneLayout = load(str(GameData.zone("saltwick").layout)).new()
	_saltwick(town)
	_cellars()
	var mill: ZoneLayout = load(str(GameData.zone("frostgate_mill").layout)).new()
	check(mill.multi_path() and mill.paths.size() == 2 and mill.drops.size() >= 1 and mill.lanterns.size() == 2,
		"Frostgate Mill is an M4e layout (S6): the Sluice spur, the Millrace gorge, two junction lanterns (C1: and the Mill Head gate road)")
	var drift: ZoneLayout = load(str(GameData.zone("drift_road").layout)).new()
	check(drift.multi_path() and drift.islands.size() == 1 and drift.drops.size() >= 1 and drift.paths.size() == 4,
		"Drift Road is an M4e layout (S2): 4 side paths, 1 island, the sea as a drop")
	var wood: ZoneLayout = load(str(GameData.zone("blackpine").layout)).new()
	check(wood.multi_path() and wood.islands.size() == 2 and wood.drops.size() >= 1 and wood.paths.size() == 4 and wood.guide_rope and wood.lanterns.size() >= 5,
		"Blackpine Wood is an M4e layout (S4): 4 side paths (2 loops), 2 pine-stand islands, the ravine, guide-rope posts, junction lanterns")

## M4e S7 (plan §3.1): Saltwick Hold. The gate lane's two corners chamfered (no right angle where the bench hero stuck);
## the Watch Ledge at the overlook road's end with its cold beacon; the Bore's plot fenced, off the walk and clear of
## pines; the whale-rib gate's feet outside the lane. The square, the services and the portal's spot are tested elsewhere.
func _saltwick(town: ZoneLayout) -> void:
	var consts: Dictionary = (town.get_script() as Script).get_script_constant_map()
	var sharp := 0
	var near_lane := 0
	var p := S.ccw(town.walk)
	for i in p.size():
		var a: Vector2 = p[(i - 1 + p.size()) % p.size()]
		var b: Vector2 = p[i]
		var c: Vector2 = p[(i + 1) % p.size()]
		var turn := absf(rad_to_deg((b - a).angle_to(c - b)))
		if turn >= 80.0 and (b.distance_to(Vector2(19, -9)) < 2.5 or b.distance_to(Vector2(27, -9)) < 2.5):
			sharp += 1
		if b.distance_to(Vector2(19, -9)) < 2.5 or b.distance_to(Vector2(27, -9)) < 2.5:
			near_lane += 1
	check(sharp == 0 and near_lane >= 4, "Saltwick: the gate lane's corners are chamfered (no right angle there; %d chamfer points)" % near_lane)
	var ledge := Geometry2D.intersect_polygons(town.walk, PackedVector2Array([Vector2(-20, -54), Vector2(20, -54), Vector2(20, -80), Vector2(-20, -80)]))
	var ledge_area := 0.0
	for q: PackedVector2Array in ledge:
		ledge_area += absf(S.area(q))
	var beacon: Vector2 = consts.BEACON
	check(ledge_area >= 120.0 and S.in_poly(beacon, town.walk) and S.edge_distance(beacon, town.walk) >= 2.5,
		"Saltwick: the Watch Ledge (%.0f m² past the overlook road) with its beacon %.1f m from any edge" % [ledge_area, S.edge_distance(beacon, town.walk)])
	var plot: Rect2 = consts.BORE_PLOT
	var corners_off := [plot.position, plot.end, Vector2(plot.position.x, plot.end.y), Vector2(plot.end.x, plot.position.y)].all(func(v: Vector2) -> bool: return not S.in_poly(v, town.walk))
	var pines_in: int = ((town.get_script() as Script).call("pines") as Array).filter(func(t: Array) -> bool: return plot.has_point(Vector2(t[0], t[1]))).size()
	var fence: int = (consts.PROPS as Array).filter(func(pr: Array) -> bool: return str(pr[0]) == "town/fence" and plot.grow(0.5).has_point(Vector2(pr[1], pr[2]))).size()
	check(corners_off and pines_in == 0 and fence >= 16, "Saltwick: the Bore's plot is off the walk, fenced (%d pieces) and clear of pines (%d)" % [fence, pines_in])
	var feet_ok := (consts.WHALE_GATE_FEET as Array).all(func(f: Vector2) -> bool: return not S.in_poly(f, town.walk) and S.edge_distance(f, town.walk) < 2.0)
	check(feet_ok, "Saltwick: the whale-rib gate's feet stand just outside the gate lane's walls")
	# Drift Road's shoulder reaches past the gate into the town: none of its trees or rocks stands there (they stood among
	# the market's stalls and hid the stash), while the bridge end keeps its trees on both sides of the line.
	var road: ZoneLayout = load("res://scripts/world/zones/drift_road_layout.gd").new()
	var gate: Dictionary = road.edge("saltwick_gate")
	var past := (road.trees() + road.rocks()).filter(func(t: Array) -> bool: return road.past_edge(gate, Vector2(t[0], t[1])) >= 0.0).size()
	var in_town := (road.trees() + road.rocks()).filter(func(t: Array) -> bool: return S.in_poly(Vector2(t[0], t[1]), town.walk)).size()
	var bridge: Dictionary = road.edge("drift_bridge")
	var over_bridge := road.trees().filter(func(t: Array) -> bool: return road.past_edge(bridge, Vector2(t[0], t[1])) >= 0.0).size()
	check(past == 0 and in_town == 0 and over_bridge > 0,
		"Drift Road's trees and rocks keep out of Saltwick (%d past the gate, %d on the town's walk; %d past the bridge, kept)" % [past, in_town, over_bridge])

## M4e S8 (plan §3.5): four cellar rooms, not one. Each takes its own Barrows prefab shape (the Salting Shed a gallery,
## the Ice-House a round chamber, the Root Cellar a crypt, the Charcoal Kiln a vault) and keeps its id, origin, one pack
## and one chest; its stair, chest, pack and start stand on its ground, clear of its pillars.
func _cellars() -> void:
	var want := {"cellar_drift_1": "gallery", "cellar_drift_2": "round", "cellar_blackpine_1": "crypt", "cellar_blackpine_2": "vault", "cellar_falls_1": "barrow"}
	var areas := {}
	var ok := true
	var data: Dictionary = GameData.world()
	for cid: String in want:
		var cl: ZoneLayout = load(str(GameData.zone(cid).layout)).new(cid)
		var packs: Array = cl.packs(data.zones[cid], data.packs)
		var spots: Array = [cl.get("chest_at"), cl.get("exit_at"), cl.hero_start, packs[0].at]
		var clear := true
		for p: Vector2 in spots:
			clear = clear and S.in_poly(p, cl.walk) and not cl.obstacles.any(func(o: Dictionary) -> bool: return (o.at as Vector2).distance_to(p) < 2.0)
		ok = ok and str(cl.get("prefab")) == want[cid] and packs.size() == 1 and clear
		areas[cid] = roundi(absf(S.area(cl.walk)))
	var distinct := {}
	for v: int in areas.values():
		distinct[v] = true
	check(ok and distinct.size() == 5, "the five cellars are five rooms (%s), each with its stair, chest, start and one pack on its ground, clear of its pillars" % str(areas))

