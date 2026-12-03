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
var edges: Array = []                 ## {id, to, at: Vector2 (on the edge line), out: Vector2 (leaving this zone), half, kind, closed, opens (a quest id: shut until it is active or done; C1)}
var hero_start := Vector2.ZERO        ## where a waypoint traveller or a new hero stands
var waypoint := Vector2.INF           ## the waypoint stone
var waypoint_on_entry := false        ## coming in by a stair touches the waypoint at once (the Gnawing Hall: its stone is beside the way in)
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

# M4e (roadmap M4E_REGION1_PLAN.md §3 "Engineering basis"): a main road plus side paths, merged into one walkable shape;
# solid islands inside it (the loops go round them); drops where the ground falls away; hand-placed elites; a baked
# ground (the trodden paths and the splat map). All opt-in: a layout with no `paths` builds exactly as before.
var paths: Array = []                 ## side paths: {id, kind: "spur" | "loop", centre: [[x, z, half], ...], trash: int}
var clearings: Array = []             ## round open ground merged into the walk: {at: Vector2, r}
var islands: Array = []               ## PackedVector2Array: solid ground inside the walk (colliders); merge_paths adds one per loop
var island_margin := 2.0              ## m: an island made from a loop's middle stands this far inside it
var drops: Array = []                 ## {kind ("sea"), poly: PackedVector2Array}: the ground falls away here (no snow, no trees)
var elites: Array = []                ## hand-placed elite packs: {variant: "champion" | "unique", at: Vector2, family (optional), affixes (optional, a unique's)}
var corner_round := 2.0               ## m: every inward corner of the merged walk is rounded by this (§2 rule 4)
var shoulder_extra := 30.0            ## m of snow beyond the merged walk
var splat: Array = []                 ## painted ground: {kind: "rock" | "needles" | "ice", poly: PackedVector2Array}
var side_road_width := 2.4            ## the trodden path along a side path (the main road's is road_width)
var corner_spots: Array = []          ## the walk's and islands' corners (merge_paths): no collider stands near one
var caches: Array = []                ## M4e (D6): dead-end rewards, {id, at}: a chest in the open (the cellar row at 1 pick)
var lanterns: Array = []              ## Vector2: warm lanterns at the junctions (§2 rule 9, rule 13): a post and a dim light
## M4e town dressing: the owner's Meshy props set down here, {id, at: Vector2, rot (radians), scale (1), solid (true)}:
## the builder gives each solid one its manifest collider, the dressing draws its glb (scripts/world/ai_props.gd).
var ai_props: Array = []
var guide_rope := false               ## Blackpine (the Whiteout zone): guide-rope posts along the main road (rule 13)
const GUIDE_POST_EVERY := 24.0        ## m between guide-rope posts
const CORNER_CLEAR := 6.0             ## m: road pines and road props keep this far from a corner (no pocket to snag in)

## True for an M4e layout (several paths); false for the M4a single-road layouts.
func multi_path() -> bool:
	return not paths.is_empty()

## Every centre line: the main road first, then each side path.
func lines() -> Array:
	var out := [centre]
	for p: Dictionary in paths:
		out.append(p.centre)
	return out

## Builds `walk` (the main road, side paths and clearings merged, inward corners rounded), an island for each loop's
## middle, and the `shoulder` of snow round it. M4e layouts call this instead of `walk = S.corridor(centre)`.
func merge_paths() -> void:
	var pieces := [S.corridor(centre)]
	for p: Dictionary in paths:
		pieces.append(S.corridor(p.centre))
	for c: Dictionary in clearings:
		pieces.append(S.disc(c.at, float(c.r), 32))
	var u := S.union(pieces)
	var outer: PackedVector2Array = u.outer
	if outer.is_empty():
		push_error("ZoneLayout %s: the paths do not all join" % id)
		walk = S.corridor(centre)
		shoulder = S.corridor(centre, shoulder_extra)
		return
	walk = S.round_inner(outer, corner_round)
	for h: PackedVector2Array in u.holes:
		var isl := h
		if island_margin > 0.0:
			isl = S._largest(S.offset(S.ccw(h), -island_margin))
		isl = S.round_outer(isl, corner_round)
		if isl.size() >= 3 and absf(S.area(isl)) > 20.0:
			islands.append(isl)
	shoulder = S.clean(S._largest(S.offset(walk, shoulder_extra)), 1.0)
	corner_spots = S.corners(walk)
	for isl: PackedVector2Array in islands:
		corner_spots.append_array(S.corners(isl))

## Keep-out circles round the corners, for the road props' scatter (§2 rule 4: no pocket between a corner and a collider).
func keep_off_corners() -> Array:
	return corner_spots.map(func(c: Vector2) -> Array: return [c, CORNER_CLEAR])

## Guide-rope posts (rule 13: wayfinding in the Whiteout): along the main road only, every GUIDE_POST_EVERY m, just
## outside its right-hand edge, none within 20 m of an edge line or 5 m of a corner, a door or the waypoint. [Vector2...]
func guide_posts() -> Array:
	if not guide_rope:
		return []
	var out := []
	var d := 20.0
	var total := length()
	while d < total - 20.0:
		var at: Array = S.at_distance(centre, d)
		var side := Vector2(-(at[1] as Vector2).y, (at[1] as Vector2).x)
		var p: Vector2 = (at[0] as Vector2) + side * float(at[2])
		d += GUIDE_POST_EVERY
		# Just outside the walk's edge: the rope line marks it (rule 3) and nothing stands in the way.
		var q := S.closest_on(p, walk)
		var outv := (q - (at[0] as Vector2)).normalized()
		p = q + outv * GUIDE_OUT
		if S.in_poly(p, walk) or S.in_any(p, drop_polys(), 1.0):
			continue
		var bad := edges.any(func(e: Dictionary) -> bool: return (e.at as Vector2).distance_to(p) < 20.0) \
				or corner_spots.any(func(c: Vector2) -> bool: return c.distance_to(p) < 5.0) \
				or cellar_doors.any(func(c: Dictionary) -> bool: return (c.at as Vector2).distance_to(p) < 5.0) \
				or (waypoint != Vector2.INF and waypoint.distance_to(p) < 5.0)
		if not bad:
			out.append(p)
	return out

const GUIDE_OUT := 0.6                ## m outside the walk's edge: guide posts and junction lanterns (no collider needed)

## Where each junction lantern stands: just outside the walk's edge nearest its junction. [Vector2...]
func lantern_spots() -> Array:
	return lanterns.map(func(l: Vector2) -> Vector2:
		var q := S.closest_on(l, walk)
		return q + (q - l).normalized() * GUIDE_OUT if q.distance_to(l) > 0.01 else l)

## A Meshy prop set just outside the walk's edge: `inside` is a point on the walk near where it goes; it stands `out` m
## beyond the nearest edge, its long side (its local x) along the edge. {id, at, rot}
func edge_prop(id: String, inside: Vector2, out: float, turn := 0.0) -> Dictionary:
	var q := S.closest_on(inside, walk)
	var outv := (q - inside).normalized()
	var along := Vector2(-outv.y, outv.x)
	return {"id": id, "at": q + outv * out, "rot": atan2(-along.y, along.x) + turn}

## The polygons trees and rocks keep out of (the drops), for the scatters.
func drop_polys() -> Array:
	return drops.map(func(d: Dictionary) -> PackedVector2Array: return d.poly)

## Where a hero can stand: inside the walk, not on an island (`clear`: at least that far from both).
func on_ground(p: Vector2, clear := 0.0) -> bool:
	if not S.in_poly(p, walk) or S.in_any(p, islands, clear):
		return false
	return clear <= 0.0 or S.edge_distance(p, walk) >= clear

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

var _memo := {}                       ## M4e layouts: the scatters, worked out once (Zone.layout_for shares the layout)

func near_trees() -> Array:
	if multi_path():
		if not _memo.has("near"):
			_memo["near"] = _near_trees()
		return _memo["near"]
	return _near_trees()

func wide_trees() -> Array:
	if multi_path():
		if not _memo.has("wide"):
			_memo["wide"] = _wide_trees()
		return _memo["wide"]
	return _wide_trees()

## M4e: the scatters a zone's dressing reads, worked out now (Overworld.warm_layouts, before the world starts): an M4e
## walk has many more edge points than an M4a corridor, and the scatters measure every candidate against each.
func warm() -> void:
	if multi_path():
		near_trees()
		wide_trees()
		rocks()

## Trees and rocks keep out of the town: the shoulder reaches past the town gate into Saltwick (Drift Road's pines and
## rocks stood among the market's stalls and hid the stash), and the town dresses its own ground. Past the other edges
## (the bridge, the pass) the neighbour's scatter stops at its own edge, so the overlap stays dressed by both.
func _own_side(list: Array) -> Array:
	var gates := edges.filter(func(e: Dictionary) -> bool: return e.kind == "gate")
	if gates.is_empty():
		return list
	return list.filter(func(t: Array) -> bool:
		var p := Vector2(t[0], t[1])
		return gates.all(func(e: Dictionary) -> bool: return past_edge(e, p) < 0.0))

func _near_trees() -> Array:
	return _own_side(_near_trees_all())

func _near_trees_all() -> Array:
	return S.band(seed_value + 31, walk, shoulder, near_tree_count, TREE_CLEAR, near_tree_far, near_tree_spacing, 6,
			Vector2(3.2, 5.6), avoid_rects(), sea_side != 0 and drops.is_empty(), drop_polys()) if near_tree_count > 0 else []

func _wide_trees() -> Array:
	return _own_side(S.scatter(seed_value, walk, shoulder, tree_count, TREE_CLEAR, tree_spacing, 6, Vector2(3.6, 6.2), avoid_rects(), drop_polys()))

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
		if land_only and i >= half and not multi_path():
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
		if multi_path():
			# M4e: off every path's centre line, off the islands, and (land_only) well back from the drops.
			off = S.line_distance(p, lines())
			# land_only: the edge it stands by must not face a drop (the sea side stays open).
			if S.in_any(p, islands, ROAD_PINE_HALF + 2.5) or (land_only and S.in_any(S.closest_on(p, walk), drop_polys(), 6.0)):
				continue
			if corner_spots.any(func(c: Vector2) -> bool: return c.distance_to(p) < CORNER_CLEAR):
				continue
		else:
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
	if multi_path():
		if not _memo.has("rocks"):
			_memo["rocks"] = _rocks()
		return _memo["rocks"]
	return _rocks()

func _rocks() -> Array:
	return _own_side(S.scatter(seed_value + 17, walk, shoulder, rock_count, 0.6, 3.5, 5, Vector2(1.2, 2.6), avoid_rects(), drop_polys()))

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
	if multi_path():
		return _packs_on_paths(zone, rules)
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

# --- M4e: packs per path ------------------------------------------------------------------------------------------

const ELITE_CLEAR := 12.0             ## m: no trash station this close to a hand-placed elite
const PACK_EDGE := 3.0                ## m: a pack's centre stays this far inside the walk's edge and off the islands

## Places kept free of trash on an M4e layout: the edges, the waypoint, round each cellar door, the event's clearing.
func quiet_spots_paths() -> Array:
	var out := []
	for e: Dictionary in edges:
		out.append([e.at, 32.0])
	if waypoint != Vector2.INF:
		out.append([waypoint, 12.0])
	for c: Dictionary in cellar_doors:
		out.append([c.at, 6.0])
	if not event.is_empty():
		out.append([event.at, 18.0])
	for e: Dictionary in elites:
		out.append([e.at, ELITE_CLEAR])
	for c: Dictionary in caches:
		out.append([c.at, 5.0])
	return out

## The trash each path carries (§2 rule 7: side paths about 30%): each side path's own `trash`, the main road the rest.
func path_shares(want: int) -> Array:
	var side := 0
	for p: Dictionary in paths:
		side += int(p.get("trash", 0))
	var out := [want - side]
	for p: Dictionary in paths:
		out.append(int(p.get("trash", 0)))
	return out

## Stations along one centre line, every `spacing` m, off the quiet spots (a side path's stations stand off the main
## road's ground): [[point, direction, half width], ...].
func path_stations(line: Array, main: bool, rng: RandomNumberGenerator, spacing: Array) -> Array:
	var quiet := quiet_spots_paths()
	var main_ground := S.corridor(centre, 2.0)
	var out := []
	var total := S.length(line)
	var d := 22.0 if main else 4.0
	var end := total - (22.0 if main else 2.0)
	while d < end:
		var at: Array = S.at_distance(line, d)
		var p: Vector2 = at[0]
		var ok := true
		for q: Array in quiet:
			if p.distance_to(q[0]) < float(q[1]):
				ok = false
		if not main and S.in_poly(p, main_ground):
			ok = false
		if ok:
			out.append(at)
		d += rng.randf_range(float(spacing[0]), float(spacing[1]))
	return out

## A pack's spot: `want`, pulled back towards `base` (its path's centre line) until it has fight room (§2 rule 6): at
## least PACK_EDGE m inside the walk, off the islands, and clear of the obstacles' colliders by 2.5 m.
func fight_spot(base: Vector2, want: Vector2) -> Vector2:
	for k in 6:
		var p := want.lerp(base, k / 5.0)
		if on_ground(p, PACK_EDGE) and not _near_obstacle(p, 2.5):
			return p
	return base

func _near_obstacle(p: Vector2, gap: float) -> bool:
	for o: Dictionary in obstacles:
		var sz: Vector3 = o.size
		if sz == Vector3.ZERO:
			continue
		if p.distance_to(o.at) < maxf(sz.x, sz.z) * 0.5 + gap:
			return true
	return false

## M4e packs: hand-placed elites (`elites`), then each path's trash at stations along its own centre line, sized from
## the families' ranges until that path's share is met exactly (so the zone's total is §7's).
func _packs_on_paths(zone: Dictionary, rules: Dictionary) -> Array:
	var families: Array = zone.get("families", [])
	var density: Dictionary = zone.get("density", {})
	var want := int(density.get("trash", 0))
	if families.is_empty() or want <= 0:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 7
	var out := []
	var unique_affixes := [["swift", "shattering"], ["iceskin", "swift"], ["shattering", "iceskin"], ["heatless", "swift"]]
	var uk := 0
	var ck := 0
	for e: Dictionary in elites:
		var fam: String = str(e.get("family", families[rng.randi() % families.size()]))
		if fam == "rime_caller":
			fam = "hollowed"
		if e.variant == "unique":
			var aff: Array = e.get("affixes", unique_affixes[(seed_value + uk) % unique_affixes.size()])
			var mins: Array = rules.unique_minions
			out.append({"name": "Unique%d" % uk, "at": e.at, "mix": {fam: 1}, "variant": "unique", "affixes": aff,
					"minions": rng.randi_range(int(mins[0]), int(mins[1])), "minion_affix": aff[0], "radius": 3.4,
					"title": "unique_%s_%d" % [id, uk]})
			uk += 1
		else:
			out.append({"name": "Champions%d" % ck, "at": e.at, "mix": {fam: int(rules.champion)}, "variant": "champion",
					"affixes": [], "minions": 0, "radius": 3.0})
			ck += 1
	var all := lines()
	var shares := path_shares(want)
	for li in all.size():
		var share: int = shares[li]
		if share <= 0:
			continue
		var stations := path_stations(all[li], li == 0, rng, rules.spacing)
		if stations.is_empty():
			push_error("ZoneLayout %s: path %d has %d trash and no station" % [id, li, share])
			continue
		var made := 0
		var i := 0
		var lap := 0
		while made < share:
			var si := i % stations.size()
			var at: Array = stations[si]
			i += 1
			if i % stations.size() == 0:
				lap += 1
			var side := Vector2(-(at[1] as Vector2).y, (at[1] as Vector2).x)
			var off := (-0.3 if lap % 2 == 0 else 0.4) * float(at[2]) * (1.0 if si % 2 == 0 else -1.0)
			var base: Vector2 = (at[0] as Vector2) + (at[1] as Vector2) * (6.0 * lap)
			var p := fight_spot(at[0], base + side * off)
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
			if made + n > share:
				var over := made + n - share
				for f: String in ["rime_caller", "frostjaw_hound", "hollowed"]:
					if mix.has(f):
						var cut := mini(over, int(mix[f]))
						mix[f] = int(mix[f]) - cut
						over -= cut
						if int(mix[f]) == 0:
							mix.erase(f)
				n = share - made
			out.append({"name": "Pack%02d" % out.size(), "at": p, "mix": mix, "variant": "normal", "affixes": [],
					"minions": 0, "radius": 2.6 + 0.15 * n, "path": li})
			made += n
	return out

# --- M4e: the baked ground ----------------------------------------------------------------------------------------

const GROUND_CELL := 1.0              ## m a texel
const GROUND_DIST_STEP := 0.1         ## m a step of the trodden distance (R): 255 steps = 25.5 m

## The zone's ground as one RGBA8 map over its shoulder, GROUND_CELL m a texel (roadmap M4E plan §3 "Engineering basis"),
## baked by tools/build_zones.gd into the zone scene for the snow shader: {data: PackedByteArray, box: Rect2, size: Vector2i}.
## R: distance to the nearest trodden path in GROUND_DIST_STEP steps (the main road treads road_width; side paths are
## scaled so they tread side_road_width): this replaces the shader's 16-segment road. G: rock (on and round the islands,
## along the drops' lip, `splat` rock). B: needles (`splat`). A: ice (streams, `splat` ice). Snow is what is left.
func bake_ground() -> Dictionary:
	var box := Rect2(shoulder[0], Vector2.ZERO)
	for p in shoulder:
		box = box.expand(p)
	box = Rect2(Vector2(floorf(box.position.x), floorf(box.position.y)), Vector2(ceilf(box.size.x) + 1.0, ceilf(box.size.y) + 1.0))
	var size := Vector2i(ceili(box.size.x / GROUND_CELL), ceili(box.size.y / GROUND_CELL))
	var segs := []                    # [a, b, scale]
	var all := lines()
	for li in all.size():
		var c: Array = all[li]
		var scale := 1.0 if li == 0 else road_width / maxf(0.5, side_road_width)
		for i in range(1, c.size()):
			segs.append([Vector2(c[i - 1][0], c[i - 1][1]), Vector2(c[i][0], c[i][1]), scale])
	var painted := []                 # [poly, reach m, channel 1-3, bounds grown by reach]
	for isl: PackedVector2Array in islands:
		painted.append([isl, 2.5, 1])
	for d: Dictionary in drops:
		painted.append([d.poly, 4.0, 1])
	for sp: Dictionary in splat:
		painted.append([sp.poly, 2.0, {"rock": 1, "needles": 2, "ice": 3}.get(str(sp.kind), 1)])
	for pt: Array in painted:
		var bb := Rect2((pt[0] as PackedVector2Array)[0], Vector2.ZERO)
		for v in (pt[0] as PackedVector2Array):
			bb = bb.expand(v)
		pt.append(bb.grow(float(pt[1])))
	var data := PackedByteArray()
	data.resize(size.x * size.y * 4)
	var w := [0.0, 0.0, 0.0, 0.0]
	for j in size.y:
		for i in size.x:
			var p := box.position + Vector2(i + 0.5, j + 0.5) * GROUND_CELL
			var d := 25.5
			for sg: Array in segs:
				d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, sg[0], sg[1])) * float(sg[2]))
			w[1] = 0.0
			w[2] = 0.0
			w[3] = 0.0
			for pt: Array in painted:
				if not (pt[3] as Rect2).has_point(p):
					continue
				var reach := float(pt[1])
				var v := 1.0
				if not Geometry2D.is_point_in_polygon(p, pt[0]):
					v = maxf(0.0, 1.0 - _edge_within(p, pt[0], reach) / reach)
				w[pt[2]] = maxf(w[pt[2]], v)
			for st: Dictionary in streams:
				var q := Geometry2D.get_closest_point_to_segment(p, st.a, st.b)
				w[3] = maxf(w[3], clampf(1.0 - (p.distance_to(q) - float(st.width) * 0.5), 0.0, 1.0))
			var k := (j * size.x + i) * 4
			data[k] = clampi(roundi(d / GROUND_DIST_STEP), 0, 255)
			data[k + 1] = clampi(roundi(w[1] * 255.0), 0, 255)
			data[k + 2] = clampi(roundi(w[2] * 255.0), 0, 255)
			data[k + 3] = clampi(roundi(w[3] * 255.0), 0, 255)
	return {"data": data, "box": box, "size": size}

## Distance from `p` to a polygon's outline, or `cap` if every side is further than that (bounds checked first).
static func _edge_within(p: Vector2, poly: PackedVector2Array, cap: float) -> float:
	var best := cap
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		if minf(a.x, b.x) - cap > p.x or maxf(a.x, b.x) + cap < p.x or minf(a.y, b.y) - cap > p.y or maxf(a.y, b.y) + cap < p.y:
			continue
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best

# --- M4e: routes (the road bot's two styles, the bench's main road plus a loop) -------------------------------------

## The way a player walks a zone, as steps [kind ("go", "cellar", "event"), Vector2, id]. Along the main road; `style`
## "loop": at each loop's fork, out along the loop to its far end, back along the main road to the fork, then on;
## "full": the loops so, and each spur out and back as it is passed (its cellar door or the event at its end);
## "main": the main road only. An M4a single-road layout: its centre line (and, "full", its doors and event as passed).
func route(style := "main") -> Array:
	var main: Array = centre
	var marks := []                   # [distance along the main road of the path's start, path]
	for p: Dictionary in paths:
		var c: Array = p.centre
		marks.append([S.distance_along(main, _v2(c[0])), p])
	marks.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var steps := []
	var walked := 0.0
	for i in range(1, main.size()):
		var next := walked + _v2(main[i]).distance_to(_v2(main[i - 1]))
		for m: Array in marks:
			if float(m[0]) <= walked or float(m[0]) > next:
				continue
			var p: Dictionary = m[1]
			var c: Array = p.centre
			if p.kind == "loop" and style in ["loop", "full"]:
				for k in c.size():
					steps.append(["go", _v2(c[k]), ""])
				var back_to := S.distance_along(main, _v2(c[c.size() - 1]))
				var back := []
				var d := 0.0
				for k in range(1, main.size()):
					d += _v2(main[k]).distance_to(_v2(main[k - 1]))
					if d > float(m[0]) and d < back_to:
						back.append(["go", _v2(main[k]), ""])
				back.reverse()
				steps.append_array(back)
				steps.append(["go", _v2(c[0]), ""])
			elif p.kind != "loop" and style == "full":
				for k in c.size():
					steps.append(["go", _v2(c[k]), ""])
				var tip: Vector2 = _v2(c[c.size() - 1])
				for door: Dictionary in cellar_doors:
					if (door.at as Vector2).distance_to(tip) < 14.0:
						steps.append(["cellar", door.at, str(door.id)])
				if not event.is_empty() and (event.at as Vector2).distance_to(tip) < 14.0:
					steps.append(["event", event.at, str(event.id)])
				for k in range(c.size() - 2, -1, -1):
					steps.append(["go", _v2(c[k]), ""])
		steps.append(["go", _v2(main[i]), ""])
		walked = next
	if not multi_path() and style == "full":
		var out := []
		for st: Array in steps:
			for door: Dictionary in cellar_doors:
				if (st[1] as Vector2).distance_to(door.at) < 30.0 and not out.any(func(o: Array) -> bool: return o[2] == door.id):
					out.append(["cellar", door.at, str(door.id)])
			if not event.is_empty() and (st[1] as Vector2).distance_to(event.at) < 3.0:
				out.append(["event", event.at, str(event.id)])
			out.append(st)
		steps = out
	return steps

static func _v2(c: Array) -> Vector2:
	return Vector2(float(c[0]), float(c[1]))

