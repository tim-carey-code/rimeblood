extends RefCounted
## The layout of M2's look-test scene, Saltwick's fire square at night plus 50 m of road (GAME_PLAN.md "M2"; the
## structure of ART_DIRECTION sheet 03, not its detail). One table, two readers: tools/build_square.gd makes the
## colliders and bakes the navmesh from it; scripts/world/square_dressing.gd builds what you see from it at run time.
## Pure data and helpers (no autoloads), so the headless builder can preload it.
##
## World axes: the fixed camera looks along (-x, -z) (screen up). The road leaves the square along -z (screen
## up-right); the cliff runs along its left (-x) side and round the overlook at its end, so the valley, the glacier
## and its red wound (sheet 09) show in the top of the frame along the road. The camera never sees the sky.

const CELL := 2.6                     ## m: one kit wall module (Kenney's 1 m pieces at 2.6x)
const FIRE := Vector3(0.0, 0.0, 0.0)
const HERO_START := Vector3(1.8, 0.0, 2.4)
const ROAD_END := Vector3(-1.5, 0.0, -61.0)   ## the end of the road (the overlook); 50 m from the square's edge

## The walkable ground (xz), clockwise. Invisible walls stand along every edge.
const WALK := [
	Vector2(9.0, 9.0), Vector2(-9.0, 9.0), Vector2(-9.0, -9.0), Vector2(-3.6, -9.0),
	Vector2(-3.8, -18.0), Vector2(-2.8, -28.0), Vector2(-4.0, -38.0), Vector2(-2.9, -48.0),
	Vector2(-6.0, -53.0), Vector2(-7.0, -59.0), Vector2(-5.0, -63.5), Vector2(-0.5, -64.5), Vector2(3.2, -62.5),
	Vector2(3.6, -56.0), Vector2(3.8, -48.0), Vector2(4.4, -38.0), Vector2(3.6, -28.0), Vector2(4.0, -18.0),
	Vector2(3.6, -9.0), Vector2(9.0, -9.0),
]

## The shelf the village stands on (xz): its -x and -z sides are the cliff edge; beyond it the ground drops
## CLIFF_DROP metres to the valley.
const SHELF := [
	Vector2(60.0, 60.0), Vector2(-19.0, 60.0), Vector2(-19.0, -6.0), Vector2(-17.0, -14.0), Vector2(-12.0, -19.5),
	Vector2(-5.8, -21.0), Vector2(-5.0, -28.0), Vector2(-6.0, -38.0), Vector2(-4.9, -48.0), Vector2(-8.0, -53.0),
	Vector2(-9.0, -59.0), Vector2(-7.0, -65.5), Vector2(-1.0, -67.0), Vector2(4.6, -66.0), Vector2(12.0, -66.0),
	Vector2(14.0, -90.0), Vector2(60.0, -90.0),
]
## Which SHELF points are on the cliff edge (the lip gets rocks and a broken fence).
const EDGE_FROM := 2
const EDGE_TO := 14

## The road's centre line (the snow shader treads a path along it, and round the fire).
const ROAD := [Vector2(0.0, 0.0), Vector2(0.2, -9.0), Vector2(-0.4, -18.0), Vector2(0.6, -28.0), Vector2(-0.6, -38.0),
	Vector2(0.4, -48.0), Vector2(-1.6, -58.0), Vector2(-2.0, -62.0)]

## Houses: [name, min x, min z, cells x, cells z, floors, door side, style]. Door side: "+x", "-x", "+z", "-z".
## Windows go on every side the camera can see (+x, +z) and on the side the door is on; they glow warm.
const HOUSES := [
	["House1", -15.4, -6.6, 2, 3, 2, "+x", "plaster"],
	["House2", -14.6, 3.4, 2, 2, 1, "+x", "wood"],
	["House3", 4.0, -16.4, 3, 2, 2, "+z", "wood"],
	["House4", -10.4, -17.0, 2, 2, 1, "+z", "plaster"],
	["House5", -7.8, 10.6, 2, 2, 1, "-z", "wood"],
]

## Props: [model, x, z, rotation y (degrees), scale, collider size (x, y, z) or Vector3.ZERO].
const PROPS := [
	["town/stall-bench", 3.1, 0.6, 90.0, 2.4, Vector3(0.9, 0.9, 2.4)],
	["town/stall-bench", -1.9, 2.6, 215.0, 2.4, Vector3(0.9, 0.9, 2.4)],
	["town/stall-bench", -2.0, -2.5, 325.0, 2.4, Vector3(0.9, 0.9, 2.4)],
	["town/cart", 7.2, -6.8, 30.0, 2.6, Vector3(1.8, 1.4, 3.6)],
	["nature/log_stack", -7.2, 6.2, 0.0, 3.2, Vector3(1.5, 1.2, 2.3)],
	["nature/log_stack", 6.8, 6.4, 90.0, 3.2, Vector3(2.3, 1.2, 1.5)],
	["town/wheel", -10.0, -0.4, 0.0, 2.6, Vector3.ZERO],
	["ai/rock_tall_a", 6.2, -24.0, 20.0, 3.0, Vector3.ZERO],
	["ai/rock_tall_b", 6.8, -35.0, 70.0, 3.4, Vector3.ZERO],
	["ai/rock_tall_c", 6.0, -46.0, 140.0, 3.0, Vector3.ZERO],
	["ai/rock_large_a", 5.6, -58.0, 10.0, 4.0, Vector3.ZERO],
	["ai/rock_tall_a", 7.0, -63.0, 200.0, 4.2, Vector3.ZERO],
	["ai/rock_large_b", 12.0, 8.0, 40.0, 3.6, Vector3.ZERO],
	["ai/standing_stone_b", -1.2, -34.0, 0.0, 0.8, Vector3(1.0, 1.4, 1.0)],   # the owner's carved boulder (batch 1), 1.4 m wide
]

## Packs of the Leeched on the road (20 in all): [name, x, z, count, level, radius].
const PACKS := [
	["Pack1", 0.5, -19.0, 5, 1, 2.6],
	["Pack2", -0.5, -31.0, 5, 1, 2.6],
	["Pack3", 0.6, -43.0, 5, 2, 2.6],
	["Pack4", -1.6, -57.0, 5, 2, 2.8],
]

## The backdrop (sheet 09): the glacier wall across the valley, square to the view, far below the shelf. The red
## wound sits a little to the right of where the road points.
const VALLEY_Y := -300.0
const GLACIER_CENTRE := Vector3(-248.0, -300.0, -283.0)
const GLACIER_LENGTH := 900.0
const GLACIER_HEIGHT := 70.0
const WOUND_U := 0.545

## Pine groves (xz boxes) and how many trees each holds; trees keep clear of WALK, the houses and the cliff.
const GROVES := [
	[Rect2(12.0, -6.0, 24.0, 38.0), 34],
	[Rect2(-18.0, 13.0, 34.0, 22.0), 30],
	[Rect2(7.5, -72.0, 24.0, 62.0), 46],
	[Rect2(-18.6, -14.0, 3.6, 34.0), 7],
]

static func vec2_array(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in a:
		out.append(p)
	return out

static func in_walk(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, vec2_array(WALK))

static func on_shelf(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, vec2_array(SHELF))

## Distance from `p` to the nearest edge of a closed polygon.
static func edge_distance(p: Vector2, poly: Array) -> float:
	var best := INF
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best

## A house's footprint (xz rectangle).
static func house_rect(h: Array) -> Rect2:
	return Rect2(float(h[1]), float(h[2]), float(h[3]) * CELL, float(h[4]) * CELL)

## Every pine: [x, z, model index 0-5, scale, rotation]. Seeded, so the grove is the same every run.
static func pines() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128
	var out := []
	var walk := vec2_array(WALK)
	for g: Array in GROVES:
		var r: Rect2 = g[0]
		var want: int = g[1]
		var tries := 0
		var placed := 0
		while placed < want and tries < want * 40:
			tries += 1
			var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
			if not on_shelf(p) or edge_distance(p, SHELF) < 1.2:
				continue
			if Geometry2D.is_point_in_polygon(p, walk) or edge_distance(p, WALK) < 3.0:
				continue
			var clear := true
			for h: Array in HOUSES:
				if house_rect(h).grow(1.8).has_point(p):
					clear = false
					break
			for o: Array in out:
				if Vector2(o[0], o[1]).distance_to(p) < 2.4:
					clear = false
					break
			if not clear:
				continue
			out.append([p.x, p.y, rng.randi_range(0, 5), rng.randf_range(3.8, 6.0), rng.randf_range(0.0, TAU)])
			placed += 1
	return out
