extends ZoneLayout
## The Gnawing Hall (GAME_PLAN.md §2: a fixed arena, level 11, Skarrow Hollowbelly's lair with four fire bowls). A round
## burial hall about 40 m across under the Barrows' last floor, reached by its door; a short stair passage at +z (the
## way back up). Four fire bowls stand round the middle: a corpse within 2 m of one burns after 3 s (§7's corpse rule,
## one of the three ways to deny Skarrow his feast). Old bones of his meals lie by the walls: corpses he can feast on.

const ORIGIN := Vector2(2000.0, 1300.0)
const RADIUS := 20.0
const BOWL_RING := 9.5                 ## m from the middle to each fire bowl
const BOWL_SIZE := Vector3(1.6, 1.1, 1.6)
const MEALS := [[-14.0, -6.0], [13.0, -8.0], [-6.0, -15.0], [15.0, 5.0]]   ## old corpses (offsets): his first feasts

var bowls: Array = []                  ## Vector2: the fire bowls
var meals: Array = []                  ## Vector2: where the old corpses lie
var exit_at := Vector2.ZERO
var torches: Array = []

func _init() -> void:
	id = "gnawing_hall"
	kind = "arena"
	mood = "barrow"
	seed_value = 1111
	var o := ORIGIN
	var hall := PackedVector2Array()
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		hall.append(o + Vector2(cos(a), sin(a)) * RADIUS)
	var passage := PackedVector2Array([o + Vector2(-2.6, RADIUS - 2.0), o + Vector2(2.6, RADIUS - 2.0), o + Vector2(2.6, RADIUS + 12.0), o + Vector2(-2.6, RADIUS + 12.0)])
	walk = Geometry2D.merge_polygons(hall, passage)[0]
	shoulder = Geometry2D.offset_polygon(walk, 4.0)[0]
	centre = [[o.x, o.y + RADIUS + 10.0, 2.6], [o.x, o.y, RADIUS], [o.x, o.y - RADIUS + 2.0, RADIUS * 0.5]]
	exit_at = o + Vector2(0, RADIUS + 10.0)
	hero_start = o + Vector2(0, RADIUS + 5.0)
	# Owner 2026-12-01: a waypoint just inside the door (to one side of the way in, clear of the bowls), touched on the way
	# in, so a death to Skarrow wakes the hero at the hall's door, not back on floor 3. He still resets in full.
	waypoint = o + Vector2(-4.5, RADIUS - 5.5)
	waypoint_on_entry = true
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var b := o + Vector2(cos(a), sin(a)) * BOWL_RING
		bowls.append(b)
		obstacles.append({"model": "fire_bowl", "at": b, "rot": 0.0, "scale": 1.0, "size": BOWL_SIZE})
	for m: Array in MEALS:
		meals.append(o + Vector2(m[0], m[1]))
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		torches.append(o + Vector2(cos(a), sin(a)) * (RADIUS - 0.8))
	places = [
		{"kind": "stair_up", "at": exit_at, "to": "barrows_3", "arrive": "Hall Door"},
		{"kind": "boss", "at": o},
	]

func packs(_zone: Dictionary, _rules: Dictionary) -> Array:
	return []

func quiet_spots() -> Array:
	return [[ORIGIN, RADIUS]]
