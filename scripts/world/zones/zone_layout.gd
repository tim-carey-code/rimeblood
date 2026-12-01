class_name ZoneLayout
extends RefCounted
## One M4a zone's layout (GAME_PLAN.md §2 "How the world joins"): its road, the walkable ground, its edges, the
## waypoint, cellar doors, the event's clearing, obstacles, trees, huts and streams, and where its packs stand.
## One table, two readers: tools/build_zones.gd makes the colliders, bakes the navmesh and places the markers from
## it; scripts/world/zone_dressing.gd builds what you see from it at run time. No autoloads (the headless builder
## loads it). Coordinates are the world's: zones sit where they join, so an edge is the same line in both zones.
## Subclasses (drift_road_layout.gd, blackpine_layout.gd, saltwick_layout.gd, cellar_layout.gd) fill it in _init().

const S := preload("res://scripts/world/zones/zone_shape.gd")
const OVERLAP := 8.0                  ## m: each zone's road runs this far past an edge into its neighbour
const CELL := 2.6                     ## m: one kit wall module (as M2's square)

var id := ""
var kind := "outdoor"                 ## town, outdoor, cellar
var centre: Array = []                ## [x, z, half width] along the road
var walk := PackedVector2Array()      ## the walkable ground (invisible walls along it)
var shoulder := PackedVector2Array()  ## the snow you see beyond it (trees and rocks stand here)
var edges: Array = []                 ## {id, to, at: Vector2 (on the edge line), out: Vector2 (leaving this zone), half, kind, closed}
var hero_start := Vector2.ZERO        ## where a waypoint traveller or a new hero stands
var waypoint := Vector2.INF           ## the waypoint stone
var cellar_doors: Array = []          ## {id, at: Vector2}
var event := {}                       ## {id, at: Vector2}
var places: Array = []                ## town: {kind, at: Vector2} (fire, stash, brannoc, tova, hessa, chest)
var obstacles: Array = []             ## {model, at: Vector2, rot, scale, size: Vector3 (collider; ZERO = none)}
var huts: Array = []                  ## [name, min x, min z, cells x, cells z, floors, door side, style] (M2's house rows)
var streams: Array = []               ## {a: Vector2, b: Vector2, width}: frozen water across the ground (walkable ice)
var drifts: Array = []                ## [x, z, rot, size 0-1]: snow mounds on the road (no collider; looks)
var tree_count := 0
var tree_spacing := 3.0
var near_tree_count := 0              ## M4a owner playtest: extra pines in a band beside the road, on screen from it
var near_tree_far := 9.0              ## m from the walk's edge (the 2.5 m clearance still holds)
var near_tree_spacing := 3.0
var rock_count := 0
var seed_value := 1
var road_width := 3.4                 ## the trodden path the snow shader draws along the centre line
var sea_side := 0                     ## Drift Road: the sea ice and black rock lie on this side (-1 left, +1 right, 0 none)
var mood := "coast"                   ## coast, wood, town, cellar: the dressing's palette

func avoid_rects() -> Array:
	var out := []
	for h: Array in huts:
		out.append(Rect2(float(h[1]), float(h[2]), float(h[3]) * CELL, float(h[4]) * CELL).grow(2.0))
	for c: Dictionary in cellar_doors:
		out.append(Rect2(c.at - Vector2(4, 4), Vector2(8, 8)))
	return out

## Trees: [x, z, model 0-5, scale, rotation].
## The near band first (M4a owner playtest: the zones read empty from the road), then the wide scatter, which drops
## any tree closer than tree_spacing to a near one. Looks only: trees stand beyond the walk (no colliders, no navmesh).
## (Split in three for the background dressing's frame budget: near_trees(), wide_trees(), merge_trees().)
func trees() -> Array:
	return merge_trees(near_trees(), wide_trees())

func near_trees() -> Array:
	return S.band(seed_value + 31, walk, shoulder, near_tree_count, TREE_CLEAR, near_tree_far, near_tree_spacing, 6,
			Vector2(3.2, 5.6), avoid_rects(), sea_side != 0) if near_tree_count > 0 else []

func wide_trees() -> Array:
	return S.scatter(seed_value, walk, shoulder, tree_count, TREE_CLEAR, tree_spacing, 6, Vector2(3.6, 6.2), avoid_rects())

func merge_trees(near: Array, wide: Array) -> Array:
	if near.is_empty():
		return wide
	var cell := tree_spacing
	var grid := {}
	for t: Array in near:
		var k := Vector2i(floori(t[0] / cell), floori(t[1] / cell))
		if not grid.has(k):
			grid[k] = []
		grid[k].append(Vector2(t[0], t[1]))
	var out := near.duplicate()
	for t: Array in wide:
		var p := Vector2(t[0], t[1])
		var k := Vector2i(floori(p.x / cell), floori(p.y / cell))
		var ok := true
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for q: Vector2 in grid.get(k + Vector2i(dx, dz), []):
					if q.distance_to(p) < tree_spacing:
						ok = false
		if ok:
			out.append(t)
	return out

const TREE_CLEAR := 2.5                ## m: no tree nearer the walk's edge than this

## M4a owner playtest ("the zones read empty"): pines standing on the road's own ground, just inside its edges where it
## is wide, so they are on screen from the road. Obstacles like the sledges: a 1.2 m collider each and the navmesh baked
## round them (tools/build_zones.gd). Every one leaves at least 2.5 m of walkable ground between it and the edge and
## between any two obstacles, stands 5 m or more off the centre line, and keeps clear of the `keep` circles (edges,
## waypoint, doors, event), huts and streams. `land_only`: Drift Road's sea side stays open.
func add_road_pines(count: int, seed_add: int, keep: Array, land_only := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + seed_add
	var line := S.line(centre)
	var half := walk.size() / 2
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 60:
		tries += 1
		var i := rng.randi_range(0, walk.size() - 1)
		if land_only and i >= half:
			continue
		var a: Vector2 = walk[i]
		var b: Vector2 = walk[(i + 1) % walk.size()]
		if a.distance_to(b) < 1.0:
			continue
		var base := a.lerp(b, rng.randf())
		var n := Vector2(-(b - a).normalized().y, (b - a).normalized().x)
		var step := rng.randf_range(ROAD_PINE_HALF + 2.5 + 0.2, ROAD_PINE_HALF + 4.2)
		var p := base + n * step
		if not S.in_poly(p, walk):
			p = base - n * step
		if not S.in_poly(p, walk):
			continue
		var d := S.edge_distance(p, walk)
		if d < ROAD_PINE_HALF + 2.5 or d > ROAD_PINE_HALF + 4.5:
			continue
		var off := INF
		for k in line.size() - 1:
			off = minf(off, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])))
		if off < 5.0:
			continue
		var bad := false
		for c: Array in keep:
			if p.distance_to(c[0]) < float(c[1]):
				bad = true
		for r: Rect2 in avoid_rects():
			if r.grow(2.5).has_point(p):
				bad = true
		for s: Dictionary in streams:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, s.a, s.b)) < float(s.width) * 0.5 + 3.0:
				bad = true
		for o: Dictionary in obstacles:
			var r := maxf((o.size as Vector3).x, (o.size as Vector3).z) * 0.5
			if p.distance_to(o.at) < ROAD_PINE_HALF + r + 2.5:
				bad = true
		if bad:
			continue
		obstacles.append({"model": PINE_ROAD_MODELS[rng.randi_range(0, PINE_ROAD_MODELS.size() - 1)], "at": p,
				"rot": rng.randf_range(0.0, TAU), "scale": rng.randf_range(3.8, 5.2), "size": Vector3(1.2, 4.0, 1.2), "road_pine": true})
		# Owner bug 2026-11-30 ("walks through trees"): the trunk's 1.2 m left most of the canopy walkable. The collider
		# is the canopy's foot (a cylinder, 0.28 x the model's scale, 1.0-1.4 m); placement still uses `size`.
		var last: Dictionary = obstacles[-1]
		last["solid_r"] = clampf(0.28 * float(last.scale), 1.0, 1.4)
		placed += 1

const ROAD_PINE_HALF := 0.6
const PINE_ROAD_MODELS := ["nature/tree_pineTallA", "nature/tree_pineTallB", "nature/tree_pineTallC", "nature/tree_pineTallD"]

## Rocks beyond the walk: [x, z, model 0-4, scale, rotation].
func rocks() -> Array:
	return S.scatter(seed_value + 17, walk, shoulder, rock_count, 0.6, 3.5, 5, Vector2(1.2, 2.6), avoid_rects())

func length() -> float:
	return S.length(centre)

## How far along the road (0-1) a point is: packs take their level from this.
func progress(p: Vector2) -> float:
	return clampf(S.distance_along(centre, p) / maxf(1.0, length()), 0.0, 1.0)

func in_walk(p: Vector2) -> bool:
	return S.in_poly(p, walk)

## Which side of an edge line a point is on: > 0 past it (in the neighbour), < 0 on this zone's side.
func past_edge(e: Dictionary, p: Vector2) -> float:
	return (p - (e.at as Vector2)).dot(e.out as Vector2)

## The edge with this id, or {}.
func edge(edge_id: String) -> Dictionary:
	for e: Dictionary in edges:
		if e.id == edge_id:
			return e
	return {}

## Where a hero arriving through an edge stands (a little inside this zone).
func arrival(edge_id: String) -> Vector2:
	var e := edge(edge_id)
	return (e.at as Vector2) - (e.out as Vector2) * (OVERLAP + 4.0)

## Places along the road kept free of packs (start, edges, waypoint, cellar doors, the event's clearing): [Vector2, radius].
func quiet_spots() -> Array:
	var out := []
	for e: Dictionary in edges:
		out.append([e.at, 32.0])
	if waypoint != Vector2.INF:
		out.append([waypoint, 12.0])
	for c: Dictionary in cellar_doors:
		out.append([c.at, 10.0])
	if not event.is_empty():
		out.append([event.at, 22.0])
	return out

## The packs (§7 Density): stations every 15-20 m along the road, each with one or two packs, sized from the
## families' ranges until the zone's trash total is met exactly; then the champion packs and the uniques spread
## along it. `zone` is this zone's row in data/world/zones.json, `rules` the "packs" table.
## Each: {name, at: Vector2, family (or "mix"), mix: {family: n}, variant, affixes, minions, minion_affix, radius}.
func packs(zone: Dictionary, rules: Dictionary) -> Array:
	var families: Array = zone.get("families", [])
	var density: Dictionary = zone.get("density", {})
	var want := int(density.get("trash", 0))
	if families.is_empty() or want <= 0:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 7
	var spacing: Array = rules.spacing
	var stations := []
	var d := 22.0
	var total := length()
	while d < total - 22.0:
		var at: Array = S.at_distance(centre, d)
		var p: Vector2 = at[0]
		var quiet := false
		for q: Array in quiet_spots():
			if p.distance_to(q[0]) < float(q[1]):
				quiet = true
		if not quiet:
			stations.append(at)
		d += rng.randf_range(float(spacing[0]), float(spacing[1]))
	var out := []
	var made := 0
	var i := 0
	var lap := 0
	# Elites first take their stations, spread evenly; trash fills the rest.
	var champs := int(density.get("champion_packs", 0))
	var uniques := int(density.get("uniques", 0))
	var elite_at := {}
	var n_elite := champs + uniques
	var unique_slots := []
	for j in uniques:
		unique_slots.append(int(floor((j + 0.5) * n_elite / float(uniques))))
	for k in n_elite:
		var si := clampi(int(round((k + 0.6) * stations.size() / float(n_elite + 0.2))), 0, stations.size() - 1)
		while elite_at.has(si):
			si = (si + 1) % stations.size()
		elite_at[si] = "unique" if unique_slots.has(k) else "champion"
	var unique_affixes := [["swift", "shattering"], ["iceskin", "swift"], ["shattering", "iceskin"], ["heatless", "swift"]]
	var uk := 0
	var ck := 0
	for si: int in elite_at:
		var at: Array = stations[si]
		var p: Vector2 = (at[0] as Vector2) + Vector2(-(at[1] as Vector2).y, (at[1] as Vector2).x) * float(at[2]) * 0.35
		var fam: String = families[rng.randi() % families.size()]
		if fam == "rime_caller":
			fam = "hollowed"
		if elite_at[si] == "unique":
			var aff: Array = unique_affixes[(seed_value + uk) % unique_affixes.size()]
			var mins: Array = rules.unique_minions
			out.append({"name": "Unique%d" % uk, "at": p, "mix": {fam: 1}, "variant": "unique", "affixes": aff,
					"minions": rng.randi_range(int(mins[0]), int(mins[1])), "minion_affix": aff[0], "radius": 3.4,
					"title": "unique_%s_%d" % [id, uk]})
			uk += 1
		else:
			out.append({"name": "Champions%d" % ck, "at": p, "mix": {fam: int(rules.champion)}, "variant": "champion",
					"affixes": [], "minions": 0, "radius": 3.0})
			ck += 1
	while made < want and stations.size() > 0:
		var si := i % stations.size()
		var at: Array = stations[si]
		i += 1
		if i % stations.size() == 0:
			lap += 1
		if elite_at.has(si) and lap == 0:
			continue
		var side := Vector2(-(at[1] as Vector2).y, (at[1] as Vector2).x)
		var off := (-0.3 if lap % 2 == 0 else 0.4) * float(at[2]) * (1.0 if si % 2 == 0 else -1.0)
		var p: Vector2 = (at[0] as Vector2) + side * off + (at[1] as Vector2) * (6.0 * lap)
		var fam: String = families[rng.randi() % families.size()]
		var mix := {}
		if fam == "frostjaw_hound":
			mix[fam] = rng.randi_range(int(rules.frostjaw_hound[0]), int(rules.frostjaw_hound[1]))
		else:
			mix["hollowed"] = rng.randi_range(int(rules.hollowed[0]), int(rules.hollowed[1]))
			if families.has("rime_caller"):
				mix["rime_caller"] = rng.randi_range(int(rules.rime_caller[0]), int(rules.rime_caller[1]))
		var n := 0
		for f: String in mix:
			n += int(mix[f])
		if made + n > want:
			# Trim the last pack so the total is exact (callers go last).
			var over := made + n - want
			for f: String in ["rime_caller", "frostjaw_hound", "hollowed"]:
				if mix.has(f):
					var cut := mini(over, int(mix[f]))
					mix[f] = int(mix[f]) - cut
					over -= cut
					if int(mix[f]) == 0:
						mix.erase(f)
			n = want - made
		if n <= 0:
			break
		out.append({"name": "Pack%02d" % out.size(), "at": p, "mix": mix, "variant": "normal", "affixes": [],
				"minions": 0, "radius": 2.6 + 0.15 * n})
		made += n
	return out

static func _count(d: Dictionary, v: String) -> int:
	var n := 0
	for k: Variant in d:
		if d[k] == v:
			n += 1
	return n
