extends ZoneLayout
## Saltwick Hold (GAME_PLAN.md §2, the town, no monsters): M2's fire square and its road to the overlook, grown east
## into a market with the waypoint, the stash, Brannoc's forge, Tova the healer's house and Old Hessa the
## ice-cutter's shed, and a lane south to the town gate onto Drift Road. M2's square (scripts/world/square_layout.gd)
## is kept as it is; this table reuses its rows and adds the new ones, and M2's dressing builds it (SquareDressing
## reads these constants the way it reads the square's).

const SQ := preload("res://scripts/world/square_layout.gd")
const FIRE := SQ.FIRE
const HERO_START := SQ.HERO_START
const GATE := [[23.0, -28.0, 4.0], [23.0, -36.0, 4.0], [23.0, -44.0, 4.0]]

## The square's walkable ground with its east side opened into the market (x 9-31) and the gate lane (x 19-27).
## The first 13 points keep the square's order (the cliff fence is drawn along points 4-12, as in M2).
## M4e S7 (roadmap M4E_REGION1_PLAN.md §3.1): the two corners where the gate lane meets the market are chamfered by 1.5 m
## (the bench hero's stuck corner, never cut), and the overlook road ends in the Watch Ledge, about 16 x 10 m over the
## glacier, with a cold signal beacon on it.
const WALK := [
	Vector2(31.0, 9.0), Vector2(-9.0, 9.0), Vector2(-9.0, -9.0), Vector2(-3.6, -9.0),
	Vector2(-3.8, -18.0), Vector2(-2.8, -28.0), Vector2(-4.0, -38.0), Vector2(-2.9, -48.0),
	Vector2(-6.0, -53.0), Vector2(-7.5, -59.5), Vector2(-6.0, -64.2), Vector2(-0.5, -65.5), Vector2(5.5, -65.0),
	Vector2(8.6, -61.5), Vector2(8.4, -55.5), Vector2(3.8, -48.0), Vector2(4.4, -38.0), Vector2(3.6, -28.0), Vector2(4.0, -18.0),
	Vector2(3.6, -9.0), Vector2(17.5, -9.0), Vector2(19.0, -10.5), Vector2(19.0, -44.0), Vector2(27.0, -44.0), Vector2(27.0, -10.5),
	Vector2(28.5, -9.0), Vector2(31.0, -9.0),
]
## The Watch Ledge's cold signal beacon (unlit: the great fire stays the town's only open flame).
const BEACON := Vector2(1.5, -61.0)
## The Bore's plot (GAME_PLAN.md §8, for M5): fenced, snowed over, not walkable in M4e. x 30-44, z -34 to -14.
const BORE_PLOT := Rect2(30.0, -34.0, 14.0, 20.0)
## M4e: the upturned boat roofing a lean-to against the forge (ai_props), and the ground kept clear of pines round it.
const BOAT_AT := Vector2(35.6, 2.6)
const BOAT_SHED := Rect2(31.5, -0.5, 9.0, 7.5)
## The whale-rib gate over the lane, facing Drift Road: the ribs' feet stand just outside the lane's walls.
const WHALE_GATE := Vector2(23.0, -28.0)
const WHALE_GATE_FEET := [Vector2(18.2, -28.0), Vector2(27.8, -28.0)]
const SHELF := SQ.SHELF
const EDGE_FROM := SQ.EDGE_FROM
const EDGE_TO := SQ.EDGE_TO
const FENCE_FROM := 4
const FENCE_TO := 12
const ROAD := SQ.ROAD
## The market's trodden paths: fire to the waypoint, on to the gate (segments ax, az, bx, bz).
const ROAD_EXTRA := [Vector4(0.0, 0.0, 12.0, 0.0), Vector4(12.0, 0.0, 23.0, -4.0), Vector4(23.0, -4.0, 23.0, -44.0)]
## M2's five houses, then Tova's house, Hessa's shed and Brannoc's forge round the market.
const HOUSES := [
	["House1", -15.4, -6.6, 2, 3, 2, "+x", "plaster"],
	["House2", -14.6, 3.4, 2, 2, 1, "+x", "wood"],
	["House3", 4.0, -16.4, 3, 2, 2, "+z", "wood"],
	["House4", -10.4, -17.0, 2, 2, 1, "+z", "plaster"],
	["House5", -7.8, 10.6, 2, 2, 1, "-z", "wood"],
	["Tova", 11.5, 11.0, 2, 2, 2, "-z", "plaster"],
	["Hessa", 21.5, 11.0, 2, 2, 1, "-z", "wood"],
	["Forge", 33.0, -6.5, 2, 3, 1, "-x", "plaster"],
]
## M2's props without the rock that now stands in the market, plus the market's own.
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
	["ai/rock_large_a", 10.8, -57.0, 10.0, 4.0, Vector3.ZERO],
	["ai/rock_tall_a", 11.2, -63.0, 200.0, 4.2, Vector3.ZERO],
	["ai/standing_stone_b", -1.2, -34.0, 0.0, 0.8, Vector3(1.0, 1.4, 1.0)],   # the owner's carved boulder (batch 1), 1.4 m wide
	["nature/log_stack", 29.0, 4.0, 0.0, 3.0, Vector3(1.4, 1.1, 2.2)],
	["town/stall-bench", 14.0, -7.0, 0.0, 2.4, Vector3(2.4, 0.9, 0.9)],
	["town/fence", 17.8, -30.0, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 28.2, -30.0, 90.0, 3.0, Vector3.ZERO],
	# M4e S7: the Watch Ledge's beacon (grey placeholder: a stone base and its iron basket come with the kit).
	["nature/stone_tallA", 1.5, -61.0, 0.0, 2.2, Vector3(1.4, 2.4, 1.4)],
	# M4e S7: the Bore plot's fence (BORE_PLOT; grey placeholders, off the walk: no colliders).
	["town/fence", 31.75, -34.0, 0.0, 3.0, Vector3.ZERO],
	["town/fence", 31.75, -14.0, 0.0, 3.0, Vector3.ZERO],
	["town/fence", 35.25, -34.0, 0.0, 3.0, Vector3.ZERO],
	["town/fence", 35.25, -14.0, 0.0, 3.0, Vector3.ZERO],
	["town/fence", 38.75, -34.0, 0.0, 3.0, Vector3.ZERO],
	["town/fence", 38.75, -14.0, 0.0, 3.0, Vector3.ZERO],
	["town/fence", 42.25, -34.0, 0.0, 3.0, Vector3.ZERO],
	["town/fence", 42.25, -14.0, 0.0, 3.0, Vector3.ZERO],
	["town/fence", 30.0, -32.25, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 44.0, -32.25, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 30.0, -28.75, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 44.0, -28.75, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 30.0, -25.25, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 44.0, -25.25, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 30.0, -21.75, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 44.0, -21.75, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 30.0, -18.25, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 44.0, -18.25, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 30.0, -14.75, 90.0, 3.0, Vector3.ZERO],
	["town/fence", 44.0, -14.75, 90.0, 3.0, Vector3.ZERO],
]
const PACKS := []
const VALLEY_Y := SQ.VALLEY_Y
const GLACIER_CENTRE := SQ.GLACIER_CENTRE
const GLACIER_LENGTH := SQ.GLACIER_LENGTH
const GLACIER_HEIGHT := SQ.GLACIER_HEIGHT
const WOUND_U := SQ.WOUND_U
## The square's groves, the east one cut back so the market and the gate lane stay open (the pines keep clear of
## WALK anyway).
const GROVES := [
	[Rect2(34.0, -40.0, 20.0, 72.0), 40],
	[Rect2(-18.0, 13.0, 50.0, 22.0), 36],
	[Rect2(7.5, -72.0, 11.0, 62.0), 22],
	[Rect2(28.0, -72.0, 20.0, 30.0), 16],
	[Rect2(-18.6, -14.0, 3.6, 34.0), 7],
]

func _init() -> void:
	id = "saltwick"
	kind = "town"
	mood = "town"
	seed_value = 2026
	centre = [[0.0, 0.0, 9.0], [20.0, 0.0, 9.0], [23.0, -9.0, 4.0]] + GATE.duplicate(true)
	walk = vec2_array(WALK)
	shoulder = vec2_array(SHELF)
	edges = [{"id": "saltwick_gate", "to": "drift_road", "at": Vector2(23, -36), "out": Vector2(0, -1), "half": 4.0, "kind": "gate"}]
	waypoint = Vector2(20.0, 1.0)
	hero_start = Vector2(HERO_START.x, HERO_START.z)
	places = [
		{"kind": "fire", "at": Vector2(FIRE.x, FIRE.z)},
		{"kind": "stash", "at": Vector2(14.0, -4.4)},
		{"kind": "chest", "at": Vector2(-5.5, 5.2)},
		{"kind": "brannoc", "at": Vector2(29.0, -2.4)},
		{"kind": "tova", "at": Vector2(14.1, 7.6)},
		{"kind": "hessa", "at": Vector2(24.1, 7.6)},
	]
	# M4e town dressing (plan §3.1 "Life"; the owner's Meshy props, assets/art/props/ai/): the stash's iron-bound chest on
	# its spot, Brannoc's anvil before the forge, the Hearth-Pot beside the stash (the market, not M2's locked square),
	# an upturned boat roofing a lean-to against the forge (the plan's boat shed), and whale bones by the whale-rib gate's
	# feet. Each has its manifest collider (scripts/world/ai_props.gd).
	ai_props = [
		{"id": "stash_chest", "at": Vector2(14.0, -5.0), "rot": deg_to_rad(180.0)},     # just behind the stash spot
		{"id": "smith_anvil", "at": Vector2(29.3, -5.6), "rot": deg_to_rad(-30.0)},
		{"id": "hearth_pot", "at": Vector2(16.6, -5.0), "rot": deg_to_rad(20.0)},
		{"id": "boat_upturned", "at": BOAT_AT, "rot": deg_to_rad(4.0)},
		{"id": "whale_vertebra", "at": Vector2(17.2, -25.6), "rot": deg_to_rad(35.0)},
		{"id": "whale_vertebra", "at": Vector2(28.9, -30.6), "rot": deg_to_rad(-55.0)},
		{"id": "whale_vertebra", "at": Vector2(33.6, 5.2), "rot": deg_to_rad(80.0), "scale": 0.85},
	]
	# Small warm lanterns (plan §3.1): the market's corners, along the gate lane and up the overlook road, just off the
	# walk's edge (each spot is a point on the walk; lantern_spots() steps it out). Dimmer than the great fire.
	lanterns = [Vector2(8.0, -8.5), Vector2(8.0, 8.5), Vector2(19.0, 8.5), Vector2(30.5, -8.5), Vector2(19.5, -18.0),
			Vector2(26.5, -38.0), Vector2(3.0, -28.0), Vector2(3.3, -48.0)]

# --- What M2's dressing calls on its layout (the same as square_layout.gd's) --------------------------

static func vec2_array(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in a:
		out.append(p)
	return out

static func in_walk_static(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, vec2_array(WALK))

static func on_shelf(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, vec2_array(SHELF))

static func edge_distance(p: Vector2, poly: Array) -> float:
	var best := INF
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best

static func house_rect(h: Array) -> Rect2:
	return Rect2(float(h[1]), float(h[2]), float(h[3]) * CELL, float(h[4]) * CELL)

## Every pine (as square_layout.pines(), over these groves, houses and walkable ground).
static func pines() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261129
	var out := []
	var walk_poly := vec2_array(WALK)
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
			if Geometry2D.is_point_in_polygon(p, walk_poly) or edge_distance(p, WALK) < 3.0:
				continue
			if BORE_PLOT.grow(1.5).has_point(p):
				continue                  # M4e: the Bore's plot is snowed over, not wooded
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
	# M4e: no pine stands over the boat shed (taken out afterwards, so every other pine keeps its seeded place).
	return out.filter(func(t: Array) -> bool: return not BOAT_SHED.has_point(Vector2(t[0], t[1])))
