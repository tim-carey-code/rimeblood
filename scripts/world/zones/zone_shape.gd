extends RefCounted
## Geometry helpers shared by the M4a zone layouts, tools/build_zones.gd (colliders, navmesh, markers) and the
## run-time dressing (scripts/world/zone_dressing.gd). Pure functions, no autoloads, so the headless builder can
## preload them. A zone's road is a centre line of points [x, z, half width]; its walkable ground is that line
## widened (WALK); the snow beyond reaches a little further (the SHOULDER the dressing fills with trees and rocks).

## The corridor round a centre line: the left side forward, then the right side back (a closed polygon, clockwise
## seen from above with x right and z down). `extra` widens it by that many metres each side.
static func corridor(centre: Array, extra := 0.0) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := centre.size()
	for i in n:
		var p := Vector2(centre[i][0], centre[i][1])
		var w := float(centre[i][2]) + extra
		var dir := Vector2.ZERO
		if i > 0:
			dir += (p - Vector2(centre[i - 1][0], centre[i - 1][1])).normalized()
		if i < n - 1:
			dir += (Vector2(centre[i + 1][0], centre[i + 1][1]) - p).normalized()
		dir = dir.normalized()
		var side := Vector2(-dir.y, dir.x)
		# Keep the width true round a bend (the mitre), within reason.
		var mitre := 1.0
		if i > 0 and i < n - 1:
			var a := (p - Vector2(centre[i - 1][0], centre[i - 1][1])).normalized()
			mitre = clampf(1.0 / maxf(0.5, absf(side.dot(Vector2(-a.y, a.x)))), 1.0, 1.6)
		left.append(p + side * w * mitre)
		right.append(p - side * w * mitre)
	var out := PackedVector2Array(left)
	for i in range(n - 1, -1, -1):
		out.append(right[i])
	return out

## The centre line as a polyline (xz).
static func line(centre: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c: Array in centre:
		out.append(Vector2(c[0], c[1]))
	return out

static func length(centre: Array) -> float:
	var l := 0.0
	for i in range(1, centre.size()):
		l += Vector2(centre[i][0], centre[i][1]).distance_to(Vector2(centre[i - 1][0], centre[i - 1][1]))
	return l

## The point and direction at `d` metres along the centre line, and the half width there: [Vector2, Vector2, float].
static func at_distance(centre: Array, d: float) -> Array:
	var walked := 0.0
	for i in range(1, centre.size()):
		var a := Vector2(centre[i - 1][0], centre[i - 1][1])
		var b := Vector2(centre[i][0], centre[i][1])
		var seg := a.distance_to(b)
		if walked + seg >= d or i == centre.size() - 1:
			var t := clampf((d - walked) / maxf(seg, 0.001), 0.0, 1.0)
			return [a.lerp(b, t), (b - a).normalized(), lerpf(float(centre[i - 1][2]), float(centre[i][2]), t)]
		walked += seg
	var last: Array = centre[centre.size() - 1]
	return [Vector2(last[0], last[1]), Vector2.UP, float(last[2])]

## How far along the centre line the point nearest to `p` is (m).
static func distance_along(centre: Array, p: Vector2) -> float:
	var best := INF
	var best_d := 0.0
	var walked := 0.0
	for i in range(1, centre.size()):
		var a := Vector2(centre[i - 1][0], centre[i - 1][1])
		var b := Vector2(centre[i][0], centre[i][1])
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var dd := p.distance_squared_to(q)
		if dd < best:
			best = dd
			best_d = walked + a.distance_to(q)
		walked += a.distance_to(b)
	return best_d

static func in_poly(p: Vector2, poly: PackedVector2Array) -> bool:
	return Geometry2D.is_point_in_polygon(p, poly)

static func edge_distance(p: Vector2, poly: PackedVector2Array) -> float:
	var best := INF
	for i in poly.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return best

## Seeded scatter of points in the band between the walkable edge (+ `clear` m) and the shoulder, avoiding
## `avoid` rectangles: [x, z, model index, scale, rotation]. Deterministic for a seed.
static func scatter(seed_value: int, walk: PackedVector2Array, shoulder: PackedVector2Array, count: int, clear: float,
		spacing: float, models: int, scale_range: Vector2, avoid: Array = [], skip: Array = []) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var box := Rect2(shoulder[0], Vector2.ZERO)
	for p in shoulder:
		box = box.expand(p)
	var out := []
	var grid := {}
	var cell := spacing
	var tries := 0
	while out.size() < count and tries < count * 30:
		tries += 1
		var p := Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
		if not in_poly(p, shoulder) or in_poly(p, walk) or edge_distance(p, walk) < clear:
			continue
		if not skip.is_empty() and in_any(p, skip):
			continue
		var bad := false
		for r: Rect2 in avoid:
			if r.has_point(p):
				bad = true
				break
		if bad:
			continue
		var k := Vector2i(floori(p.x / cell), floori(p.y / cell))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for q: Vector2 in grid.get(k + Vector2i(dx, dz), []):
					if q.distance_to(p) < spacing:
						bad = true
		if bad:
			continue
		if not grid.has(k):
			grid[k] = []
		grid[k].append(p)
		out.append([p.x, p.y, rng.randi_range(0, models - 1), rng.randf_range(scale_range.x, scale_range.y), rng.randf_range(0.0, TAU)])
	return out

## Seeded points in a band beside the walk: between `clear` and `far` m from its edge (what the game camera sees from
## the road), `spacing` apart, avoiding `avoid` rects and the points in `taken`. `land_only`: skip the corridor
## polygon's second half (Drift Road's sea side, where the cliff drops to the ice). [x, z, model, scale, rotation].
static func band(seed_value: int, walk: PackedVector2Array, shoulder: PackedVector2Array, count: int, clear: float, far: float,
		spacing: float, models: int, scale_range: Vector2, avoid: Array = [], land_only := false, skip: Array = []) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := []
	var grid := {}
	var half := walk.size() / 2
	var tries := 0
	while out.size() < count and tries < count * 40:
		tries += 1
		# Pick a walk edge (by length), a point along it, and step out from it.
		var i := rng.randi_range(0, walk.size() - 1)
		if land_only and i >= half:
			continue
		var a: Vector2 = walk[i]
		var b: Vector2 = walk[(i + 1) % walk.size()]
		if a.distance_to(b) < 0.5:
			continue
		var base := a.lerp(b, rng.randf())
		var dir := (b - a).normalized()
		var p := base + Vector2(dir.y, -dir.x) * rng.randf_range(clear, far)
		if in_poly(p, walk):
			p = base - Vector2(dir.y, -dir.x) * (p - base).length()
		if not in_poly(p, shoulder) or in_poly(p, walk):
			continue
		var d := edge_distance(p, walk)
		if d < clear or d > far:
			continue
		if not skip.is_empty() and in_any(p, skip):
			continue
		var bad := false
		for r: Rect2 in avoid:
			if r.has_point(p):
				bad = true
				break
		if bad:
			continue
		var k := Vector2i(floori(p.x / spacing), floori(p.y / spacing))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for q: Vector2 in grid.get(k + Vector2i(dx, dz), []):
					if q.distance_to(p) < spacing:
						bad = true
		if bad:
			continue
		if not grid.has(k):
			grid[k] = []
		grid[k].append(p)
		out.append([p.x, p.y, rng.randi_range(0, models - 1), rng.randf_range(scale_range.x, scale_range.y), rng.randf_range(0.0, TAU)])
	return out

## Seeded points inside the walkable ground, at least `clear` m from its edge and `spacing` apart, avoiding
## `avoid` circles ([Vector2 centre, radius]) and, `clear` m round, the `holes` (M4e islands): obstacles on the road
## (drifts, sledges, rocks).
static func inside(seed_value: int, walk: PackedVector2Array, count: int, clear: float, spacing: float, avoid: Array = [],
		holes: Array = []) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var box := Rect2(walk[0], Vector2.ZERO)
	for p in walk:
		box = box.expand(p)
	var out := []
	var tries := 0
	while out.size() < count and tries < count * 60:
		tries += 1
		var p := Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
		if not in_poly(p, walk) or edge_distance(p, walk) < clear:
			continue
		if not holes.is_empty() and in_any(p, holes, clear):
			continue
		var bad := false
		for a: Array in avoid:
			if p.distance_to(a[0]) < float(a[1]):
				bad = true
				break
		for q: Array in out:
			if p.distance_to(Vector2(q[0], q[1])) < spacing:
				bad = true
				break
		if bad:
			continue
		out.append([p.x, p.y, rng.randf_range(0.0, TAU), rng.randf()])
	return out

# --- M4e: several paths, islands and drops (docs/planning/M4E: "Engineering basis") ------------------------------

## The signed area of a polygon (positive: counter-clockwise as Geometry2D counts it).
static func area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return a * 0.5

## A round patch of ground: `n` points on a circle.
static func disc(at: Vector2, r: float, n := 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(at + Vector2(cos(a), sin(a)) * r)
	return out

## The outline of several overlapping pieces of ground, holes filled: {outer: PackedVector2Array, holes: Array}.
## `holes` are the regions the pieces enclose but do not cover (a loop's middle). `outer` is empty when the pieces do not
## all join.
static func union(pieces: Array) -> Dictionary:
	if pieces.is_empty():
		return {"outer": PackedVector2Array(), "holes": []}
	pieces = pieces.map(func(p: PackedVector2Array) -> PackedVector2Array: return ccw(p))
	var outer: PackedVector2Array = pieces[0]
	var loose := []
	for i in range(1, pieces.size()):
		loose.append(pieces[i])
	# Merge in any order that joins (a side path can touch only a later piece).
	var guard := 0
	while not loose.is_empty() and guard < pieces.size() * pieces.size() + 4:
		guard += 1
		var p: PackedVector2Array = loose.pop_front()
		var merged := Geometry2D.merge_polygons(outer, p)
		var outs := merged.filter(func(q: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(q))
		if outs.size() == 1:
			outer = outs[0]
		else:
			loose.append(p)
	if not loose.is_empty():
		return {"outer": PackedVector2Array(), "holes": []}
	var holes := [outer]
	for p: PackedVector2Array in pieces:
		var next := []
		for h: PackedVector2Array in holes:
			for q: PackedVector2Array in Geometry2D.clip_polygons(h, p):
				if not Geometry2D.is_polygon_clockwise(q) and absf(area(q)) > 1.0:
					next.append(q)
		holes = next
	# What is left of the outline that no piece covers, and that does not reach the outline's edge, is a hole.
	var out := []
	for h: PackedVector2Array in holes:
		var inner := true
		for v in h:
			if edge_distance(v, outer) < 0.05:
				inner = false
				break
		if inner:
			out.append(h)
	return {"outer": outer, "holes": out}

## Rounds every corner that points into the polygon by `r` m (grow, then shrink back, round joins): no snag corners.
static func round_inner(poly: PackedVector2Array, r: float) -> PackedVector2Array:
	if r <= 0.0:
		return poly
	var grown := _largest(offset(ccw(poly), r))
	return clean(_largest(offset(grown, -r)))

## Rounds every corner that points out of the polygon by `r` m (shrink, then grow): an island with no sharp tips.
static func round_outer(poly: PackedVector2Array, r: float) -> PackedVector2Array:
	if r <= 0.0:
		return poly
	var shrunk := _largest(offset(ccw(poly), -r))
	if shrunk.is_empty():
		return shrunk
	return clean(_largest(offset(shrunk, r)))

const ARC_SCALE := 8.0                ## offsets run at this scale, so a round join's arc has a point every ~15-20 degrees

## Geometry2D.offset_polygon with round joins and finer arcs (its arc tolerance is fixed in absolute units).
static func offset(poly: PackedVector2Array, delta: float) -> Array:
	var big := PackedVector2Array()
	for v in poly:
		big.append(v * ARC_SCALE)
	var out := []
	for q: PackedVector2Array in Geometry2D.offset_polygon(big, delta * ARC_SCALE, Geometry2D.JOIN_ROUND):
		var small := PackedVector2Array()
		for v in q:
			small.append(v / ARC_SCALE)
		out.append(small)
	return out

## Drops points closer than `min_len` m to the one before (slivers the offsets leave: a wall a few cm long).
static func clean(poly: PackedVector2Array, min_len := 0.3) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in poly:
		if out.is_empty() or out[out.size() - 1].distance_to(v) >= min_len:
			out.append(v)
	while out.size() > 3 and out[0].distance_to(out[out.size() - 1]) < min_len:
		out.remove_at(out.size() - 1)
	return out

## The polygon wound counter-clockwise (as Geometry2D's outlines are; its holes are clockwise).
static func ccw(p: PackedVector2Array) -> PackedVector2Array:
	if not Geometry2D.is_polygon_clockwise(p):
		return p
	var q := p.duplicate()
	q.reverse()
	return q

static func _largest(polys: Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	var best_a := 0.0
	for p: PackedVector2Array in polys:
		if Geometry2D.is_polygon_clockwise(p) and polys.size() > 1:
			continue
		var a := absf(area(p))
		if a > best_a:
			best_a = a
			best = p
	return best

## Distance from `p` to the nearest of several centre lines (each [[x, z, half], ...]).
static func line_distance(p: Vector2, lines: Array) -> float:
	var best := INF
	for c: Array in lines:
		for i in range(1, c.size()):
			var a := Vector2(c[i - 1][0], c[i - 1][1])
			var b := Vector2(c[i][0], c[i][1])
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best

## Whether `p` lies in any of the polygons, grown by `grow` m (a point that near counts as inside).
static func in_any(p: Vector2, polys: Array, grow := 0.0) -> bool:
	for q: PackedVector2Array in polys:
		if in_poly(p, q) or (grow > 0.0 and edge_distance(p, q) < grow):
			return true
	return false

## The point on a polygon's outline nearest to `p`.
static func closest_on(p: Vector2, poly: PackedVector2Array) -> Vector2:
	var best := INF
	var out := p
	for i in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
		var d := p.distance_squared_to(q)
		if d < best:
			best = d
			out = q
	return out

## Corners of an outline: points where it turns at least `deg` degrees within `span` m (a rounded corner turns
## gradually), at least 5 m apart.
static func corners(poly: PackedVector2Array, deg := 25.0, span := 4.0) -> Array:
	var p := ccw(poly)
	var n := p.size()
	var out := []
	for i in n:
		var turn := 0.0
		var walked := 0.0
		var j := i
		while walked < span and j - i <= n:
			var a: Vector2 = p[j % n]
			var b: Vector2 = p[(j + 1) % n]
			var c: Vector2 = p[(j + 2) % n]
			turn += (b - a).angle_to(c - b)
			walked += b.distance_to(c)
			j += 1
		if absf(rad_to_deg(turn)) >= deg:
			var at: Vector2 = p[(i + 1) % n]
			if out.all(func(q: Vector2) -> bool: return q.distance_to(at) > 5.0):
				out.append(at)
	return out

