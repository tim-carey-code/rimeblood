extends ZoneLayout
## A cellar (GAME_PLAN.md §8): one room under an outdoor zone, 30-60 s, one pack and a chest. Loaded as an instance
## when you go down its door and left when you come back up. Each cellar stands at its own place far from the overworld
## (nothing else is near, so its navmesh and light are its own), with its own seed. M4e S8 (roadmap M4E plan §3.5): four
## rooms, not one: each takes a shape from the Barrows' prefabs (BarrowLayout.PREFABS) and its own light; a short stair
## passage comes down at +z.

const BARROW := preload("res://scripts/world/zones/barrow_layout.gd")
const ROOMS := {
	"cellar_drift_1": {"origin": Vector2(1000, 0), "seed": 71, "prefab": "gallery", "look": "salting_shed"},
	"cellar_drift_2": {"origin": Vector2(1000, 120), "seed": 72, "prefab": "round", "look": "ice_house"},
	"cellar_blackpine_1": {"origin": Vector2(1000, 240), "seed": 73, "prefab": "crypt", "look": "root_cellar"},
	"cellar_blackpine_2": {"origin": Vector2(1000, 360), "seed": 74, "prefab": "vault", "look": "charcoal_kiln"},
	# C1 S1 (C1_LAYOUTS.md §3.5): the Undercliff, a cave behind the lowest ice curtain at Weeping Falls' foot (the cross
	# prefab until a cave shape comes with A1's art).
	"cellar_falls_1": {"origin": Vector2(1000, 480), "seed": 75, "prefab": "barrow", "look": "undercliff"},
}
const ROOM := Vector2(24.0, 18.0)          ## the M4a room (the largest a cellar is)
const STAIR_HALF := 1.8
const STAIR_LEN := 6.0

var origin := Vector2.ZERO
var room := Vector2.ZERO                  ## this cellar's room size (x, z)
var prefab := ""
var look := ""                            ## salting_shed, ice_house, root_cellar, charcoal_kiln (the dressing's light)
var chest_at := Vector2.ZERO
var exit_at := Vector2.ZERO
var torches: Array = []

func _init(cellar_id := "cellar_drift_1") -> void:
	id = cellar_id
	kind = "cellar"
	mood = "cellar"
	var r: Dictionary = ROOMS[cellar_id]
	origin = r.origin
	seed_value = int(r.seed)
	prefab = str(r.prefab)
	look = str(r.look)
	var pf: Dictionary = BARROW.PREFABS[prefab]
	room = pf.size
	var o := origin
	var h := room * 0.5
	var shape := BARROW.room_polygon({"at": o, "size": room, "shape": pf.shape, "arm": float(pf.get("arm", 0.0))})
	var stair := PackedVector2Array([o + Vector2(-STAIR_HALF, h.y - 1.0), o + Vector2(STAIR_HALF, h.y - 1.0),
		o + Vector2(STAIR_HALF, h.y + STAIR_LEN), o + Vector2(-STAIR_HALF, h.y + STAIR_LEN)])
	walk = BARROW._tidy(Geometry2D.merge_polygons(shape, stair)[0])
	shoulder = Geometry2D.offset_polygon(walk, 4.0)[0]
	centre = [[o.x, o.y + h.y + STAIR_LEN - 1.0, STAIR_HALF], [o.x, o.y, h.x * 0.5], [o.x, o.y - h.y * 0.6, h.x * 0.5]]
	exit_at = o + Vector2(0, h.y + STAIR_LEN - 2.0)
	hero_start = o + Vector2(0, h.y + 1.5)
	chest_at = o + Vector2(0, -h.y + 2.2)
	torches = [o + Vector2(-h.x + 0.6, 0), o + Vector2(h.x - 0.6, 0), o + Vector2(0, -h.y + 0.6)]
	for p: Array in pf.pillars:
		obstacles.append({"model": "pillar", "at": o + Vector2(p[0], p[1]), "rot": 0.0, "scale": 1.0, "size": Vector3(1.4, 3.2, 1.4)})

## One pack (§8): the cellar's families, 6-9 in all, round the room's middle; no champions or uniques.
func packs(zone: Dictionary, _rules: Dictionary) -> Array:
	var fams: Array = zone.get("families", ["hollowed"])
	var mix := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 13
	if fams[0] == "frostjaw_hound":
		mix["frostjaw_hound"] = rng.randi_range(4, 6)
	else:
		mix["hollowed"] = rng.randi_range(5, 7)
	if fams.size() > 1:
		mix[fams[1]] = 2 if fams[1] == "rime_caller" else rng.randi_range(2, 3)
	return [{"name": "Pack00", "at": origin + Vector2(0, -2.0), "mix": mix, "variant": "normal", "affixes": [], "minions": 0, "radius": minf(4.0, room.y * 0.3)}]
