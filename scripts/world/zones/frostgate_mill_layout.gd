extends ZoneLayout
## Frostgate Mill (GAME_PLAN.md §2: a stronghold, level 7; §7: 60 trash and the Sledge-Hound, about 4 minutes): a frozen
## watermill at the end of a short climb from Blackpine Wood's pass. The road (about 110 m, black pines close on both
## sides) carries the trash; it opens into the mill yard (about 40 x 60 m), where the hound waits harnessed to its
## sledge of corpses, round the mill's great fire, cold. The millrace crosses the yard frozen (walkable ice); the mill
## house and its wheel stand on the yard's east side. Kill the hound and relight the fire: the waypoint wakes, the yard
## becomes a second town (Edda the miller heals and sells draughts; a stash) and the hero gets a quest skill point.

const PASS := [[-98.5, -907.0, 4.0], [-99.0, -915.0, 4.0], [-99.5, -923.0, 4.0]]
const YARD := Vector2(-95.0, -1056.0)      ## the yard's middle: the boss's home and the leash's centre
const YARD_RADIUS := 30.0                  ## no trash pack stands within this of the yard's middle
const FIRE := Vector2(-95.0, -1080.0)      ## the mill's great fire (cold until relit)
const WHEEL := Vector2(-70.5, -1046.0)     ## the water wheel, against the mill house
const BARROW_DOOR := Vector2(-88.0, -1087.0) ## M4c: the barrow mound's door behind the fire (the Thaw Barrows)

## The yard's edge clutter (log stacks and a broken cart by the west wall): one table for the dressing (what you see) and
## the builder (owner bug 2026-11-30: they had no colliders). [model, at, rotation, collider size].
static func yard_props() -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1077
	for k in 5:
		var p := Vector2(-115.0 + rng.randf_range(-2, 2), -1030.0 - k * 9.0)
		var cart := k == 2
		out.append(["town/cart" if cart else "nature/log_stack", p, rng.randf() * TAU, Vector3(1.7, 1.3, 3.3) if cart else Vector3(1.1, 0.9, 1.7)])
	return out

func _init() -> void:
	id = "frostgate_mill"
	kind = "stronghold"
	mood = "wood"
	seed_value = 7307
	centre = PASS.duplicate(true) + [
		[-100.5, -935.0, 6.0], [-103.0, -955.0, 9.0], [-101.0, -978.0, 10.0], [-97.0, -1000.0, 9.0], [-96.0, -1018.0, 12.0],
		[-95.0, -1034.0, 19.0], [-95.0, -1052.0, 21.0], [-95.0, -1068.0, 20.0], [-95.0, -1082.0, 14.0], [-95.0, -1090.0, 8.0],
	]
	walk = S.corridor(centre)
	shoulder = S.corridor(centre, 24.0)
	edges = [
		{"id": "frostgate_pass", "to": "blackpine", "at": Vector2(-99, -915), "out": Vector2(0.5, 8).normalized(), "half": 4.0, "kind": "pass"},
	]
	waypoint = Vector2(-104.0, -1077.0)
	hero_start = Vector2(-91.0, -1075.0)
	places = [
		{"kind": "mill_fire", "at": FIRE},
		{"kind": "boss", "at": YARD},
		{"kind": "stash", "at": Vector2(-84.0, -1072.0)},
		{"kind": "edda", "at": Vector2(-106.0, -1066.0)},
		# M4c: the way down into the Thaw Barrows (open once the hound is slain).
		{"kind": "barrow_door", "at": BARROW_DOOR, "to": "barrows_1", "arrive": "Start"},
	]
	tree_count = 420
	tree_spacing = 2.8
	near_tree_count = 160
	near_tree_far = 9.0
	near_tree_spacing = 2.5
	rock_count = 50
	huts = [
		["Mill", -73.0, -1062.0, 3, 4, 2, "-x", "wood"],
		["Granary", -121.5, -1046.0, 2, 2, 1, "+x", "wood"],
		["MillerHouse", -121.0, -1074.0, 2, 3, 1, "+x", "plaster"],
	]
	streams.append({"a": Vector2(-124.0, -1040.0), "b": Vector2(-66.0, -1040.0), "width": 3.5})
	# Logs and stones on the climb (walk round them); nothing in the yard, where the hound fights.
	var spots := S.inside(seed_value + 3, walk, 10, 3.0, 10.0, _keep_clear())
	for i in spots.size():
		var s: Array = spots[i]
		if Vector2(s[0], s[1]).distance_to(YARD) < YARD_RADIUS + 4.0:
			continue
		if i % 2 == 0:
			obstacles.append({"model": "nature/log", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 3.0, "size": Vector3(3.6, 0.9, 1.0)})
		else:
			obstacles.append({"model": "nature/rock_largeA", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 2.2, "size": Vector3(1.6, 1.4, 1.6)})
	for s: Array in S.inside(seed_value + 5, walk, 10, 1.0, 8.0, _keep_clear()):
		drifts.append(s)

func _keep_clear() -> Array:
	var out := []
	for e: Dictionary in edges:
		out.append([e.at, 14.0])
	out.append([waypoint, 6.0])
	out.append([FIRE, 6.0])
	out.append([BARROW_DOOR, 5.0])
	return out

## The yard stays clear of packs: only the hound fights there.
func quiet_spots() -> Array:
	var out := super.quiet_spots()
	out.append([YARD, YARD_RADIUS])
	return out
