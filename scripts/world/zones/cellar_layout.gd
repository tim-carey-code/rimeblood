extends ZoneLayout
## A cellar (GAME_PLAN.md §8): one room under an outdoor zone, 30-60 s, one pack and a chest. Loaded as an instance
## when you go down its door and left when you come back up. The four cellars share this shape, each at its own
## place far from the overworld (nothing else is near, so its navmesh and light are its own) and with its own seed.

const ROOMS := {
	"cellar_drift_1": {"origin": Vector2(1000, 0), "seed": 71, "pillars": 4},
	"cellar_drift_2": {"origin": Vector2(1000, 120), "seed": 72, "pillars": 2},
	"cellar_blackpine_1": {"origin": Vector2(1000, 240), "seed": 73, "pillars": 4},
	"cellar_blackpine_2": {"origin": Vector2(1000, 360), "seed": 74, "pillars": 3},
}
const ROOM := Vector2(24.0, 18.0)

var origin := Vector2.ZERO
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
	var o := origin
	# A short stair passage at +z, then the room (x across, z down the screen's left).
	walk = PackedVector2Array([
		o + Vector2(-1.8, 12.0), o + Vector2(-1.8, ROOM.y * 0.5), o + Vector2(-ROOM.x * 0.5, ROOM.y * 0.5),
		o + Vector2(-ROOM.x * 0.5, -ROOM.y * 0.5), o + Vector2(ROOM.x * 0.5, -ROOM.y * 0.5),
		o + Vector2(ROOM.x * 0.5, ROOM.y * 0.5), o + Vector2(1.8, ROOM.y * 0.5), o + Vector2(1.8, 12.0),
	])
	shoulder = PackedVector2Array([o + Vector2(-ROOM.x * 0.5 - 4, 16), o + Vector2(-ROOM.x * 0.5 - 4, -ROOM.y * 0.5 - 4),
		o + Vector2(ROOM.x * 0.5 + 4, -ROOM.y * 0.5 - 4), o + Vector2(ROOM.x * 0.5 + 4, 16)])
	centre = [[o.x, o.y + 11.0, 1.8], [o.x, o.y, 9.0], [o.x, o.y - 7.0, 9.0]]
	exit_at = o + Vector2(0, 10.0)
	hero_start = o + Vector2(0, 7.5)
	chest_at = o + Vector2(0, -ROOM.y * 0.5 + 2.2)
	torches = [o + Vector2(-ROOM.x * 0.5 + 0.6, 0), o + Vector2(ROOM.x * 0.5 - 0.6, 0), o + Vector2(0, -ROOM.y * 0.5 + 0.6)]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in int(r.pillars):
		var p := o + Vector2(rng.randf_range(-7, 7), rng.randf_range(-4, 3))
		obstacles.append({"model": "pillar", "at": p, "rot": rng.randf() * TAU, "scale": 1.0, "size": Vector3(1.4, 3.2, 1.4)})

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
	return [{"name": "Pack00", "at": origin + Vector2(0, -2.0), "mix": mix, "variant": "normal", "affixes": [], "minions": 0, "radius": 4.0}]
