extends ZoneLayout
## M4e test layout (tools/tests/test_layout_paths.gd): a main road, a loop round a solid island, a spur to a clearing,
## a drop on the left, hand-placed elites. Not a game zone.

const ZONE := {"families": ["hollowed", "frostjaw_hound"], "density": {"trash": 60, "champion_packs": 1, "uniques": 1}}

func _init() -> void:
	id = "test_paths"
	kind = "outdoor"
	seed_value = 77
	centre = [[0.0, 0.0, 7.0], [0.0, -40.0, 11.0], [10.0, -80.0, 11.0], [10.0, -120.0, 11.0], [0.0, -160.0, 11.0], [0.0, -200.0, 7.0]]
	paths = [
		{"id": "loop", "kind": "loop", "trash": 18,
				"centre": [[0.0, -44.0, 5.0], [-20.0, -60.0, 5.0], [-30.0, -85.0, 5.0], [-24.0, -110.0, 5.0], [6.0, -126.0, 5.0]]},
		{"id": "spur", "kind": "spur", "trash": 8, "centre": [[10.0, -100.0, 4.5], [30.0, -104.0, 4.5], [50.0, -108.0, 4.5]]},
	]
	clearings = [{"at": Vector2(52.0, -108.0), "r": 8.0}]
	drops = [{"kind": "sea", "poly": PackedVector2Array([Vector2(-36, 40), Vector2(-36, -240), Vector2(-160, -240), Vector2(-160, 40)])}]
	elites = [{"variant": "champion", "at": Vector2(-29.0, -88.0), "family": "frostjaw_hound"}, {"variant": "unique", "at": Vector2(50.0, -108.0)}]
	edges = [{"id": "south", "to": "saltwick", "at": Vector2(0, -4), "out": Vector2(0, 1), "half": 7.0, "kind": "gate"}]
	waypoint = Vector2(4.0, -150.0)
	hero_start = Vector2(2.0, -146.0)
	cellar_doors = [{"id": "cellar_test", "at": Vector2(56.0, -112.0), "out": Vector2(1, 0)}]
	event = {"id": "test_event", "at": Vector2(0.0, -188.0)}
	tree_count = 60
	near_tree_count = 40
	rock_count = 20
	sea_side = 1                      # the sea ice below the drop (as Drift Road)
	merge_paths()
	add_road_pines(6, 41, [], true)
