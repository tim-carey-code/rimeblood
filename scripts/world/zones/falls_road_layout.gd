extends ZoneLayout
## The Falls Road (C1 S1; docs/planning/C1_LAYOUTS.md §3, shape approved by Tim 2026-12-03, C1-1): Act 1's road out,
## levels 11-12. The hound's drag marks leave Frostgate Mill's yard by the Mill Head gate and run north along the lip of
## the Rimewater gorge (the gorge below on the left, rule 2), past the ice-cutters' yard (the waypoint, the Ice Mine's
## adit), through the Narrows, to the escarpment where the Leeched lower sledges of the dead down Weeping Falls on a
## windlass, then down the Descent beside the falls to the Mirewold edge (closed until C2). About 520 m of main road:
## - the Gate road (14-16 m) and a champion pack at its first bend;
## - the Drovers' Post spur (right): the tally post (lore, Tim's words) and a cache;
## - the Rimewater Fork: the Gorge Rim (main, left, along the lip) or the Cutters' Track (a loop to the right round a
##   bluff and stacked ice blocks: the cutters' sheds, a champion pack, a cache); they rejoin at the yard;
## - the Cutters' Yard: the waypoint, a lantern, the cutters' ice sledges, and the Ice Mine's door 30 m to the right;
## - the Narrows (13 m between ice-glazed rock): a champion pack;
## - the Haul Camp spur (right): sledges of the dead roped in a ring, the named unique (Old Windlass, working name);
## - Windlass Head (left): the windlass on the falls' lip, the Lowering (the break event), the vista of the falls;
## - the Descent: two switchbacks round rock ribs (flat ground with the gorge as a drop: C1-4's fallback, see
##   docs/C1_FALLS_ROAD.md);
## - the Undercliff spur (left at the foot): a champion pack before the cellar's door behind the lowest ice curtain;
## - the Falls Foot and the Mirewold edge (quest 8's last step).
## Trash: main 150, Cutters' Track 30, Haul Camp 15, Drovers' Post 5 (§3.1's 200). The Undercliff spur is short (about 30 m)
## and its champion pack fills it, so its ~10 trash stand on the main road's last bend instead.

const MILL_HEAD := [[-104.0, -1092.0, 4.5], [-104.0, -1100.0, 4.5], [-104.0, -1108.0, 4.5]]
const MIREWOLD := [[-98.0, -1598.0, 5.0], [-98.0, -1606.0, 5.0], [-98.0, -1614.0, 5.0]]
const YARD := Vector2(-100.0, -1340.0)      ## the Cutters' Yard (the waypoint's clearing)
const MINE_DOOR := Vector2(-55.0, -1352.0)  ## the Ice Mine's adit, at the mine spur's end (the Ice Mine thread's stair comes up here)
const WINDLASS := Vector2(-140.0, -1458.0)  ## Windlass Head: the ledge on the falls' lip (the Lowering; quest 8's "windlass")
const HAUL_CAMP := Vector2(-58.0, -1446.0)  ## the Haul Camp: the named unique's ring of sledges
const UNDERCLIFF_DOOR := Vector2(-144.5, -1584.0)
## The Rimewater gorge and Weeping Falls as the plan's map draws them (docs/planning/c1-maps/falls_road.svg): below the
## road on the left, the falls' cascade down the escarpment from Windlass Head to the foot.
## Its right side follows the road (the clip below leaves a 3 m rock lip), so the Gorge Rim, the yard and Windlass Head
## stand on the edge with the view open below (rule 2); the Narrows keep their rock between road and gorge.
const GORGE := [Vector2(-300, -1180), Vector2(-118, -1180), Vector2(-100, -1208), Vector2(-108, -1235), Vector2(-120, -1268),
		Vector2(-118, -1300), Vector2(-106, -1324), Vector2(-112, -1350), Vector2(-132, -1372), Vector2(-136, -1410),
		Vector2(-126, -1440), Vector2(-128, -1462), Vector2(-118, -1478), Vector2(-117, -1512), Vector2(-130, -1538),
		Vector2(-128, -1560), Vector2(-152, -1570), Vector2(-176, -1600), Vector2(-300, -1600)]

func _init() -> void:
	id = "falls_road"
	kind = "outdoor"
	mood = "wood"
	seed_value = 1101
	centre = MILL_HEAD.duplicate(true) + [
		[-105.0, -1118.0, 6.5], [-100.0, -1135.0, 8.0], [-88.0, -1160.0, 8.0], [-84.0, -1188.0, 8.0], [-92.0, -1212.0, 9.0],
		[-110.0, -1240.0, 8.0], [-120.0, -1270.0, 8.0], [-118.0, -1300.0, 8.0], [-106.0, -1322.0, 10.0], [-100.0, -1340.0, 14.0],
		[-102.0, -1362.0, 8.0], [-108.0, -1384.0, 6.5], [-107.0, -1404.0, 6.5], [-104.0, -1424.0, 7.0], [-106.0, -1446.0, 8.0],
		[-96.0, -1468.0, 7.0], [-82.0, -1486.0, 7.0], [-88.0, -1506.0, 7.0], [-106.0, -1520.0, 7.0], [-120.0, -1540.0, 7.0],
		[-116.0, -1562.0, 8.0], [-104.0, -1580.0, 9.0], [-99.0, -1592.0, 6.0],
	] + MIREWOLD.duplicate(true)
	paths = [
		{"id": "drovers_post", "kind": "spur", "trash": 5, "centre": [[-87.0, -1168.0, 4.5], [-70.0, -1172.0, 4.5], [-61.0, -1174.0, 4.5]]},
		{"id": "cutters_track", "kind": "loop", "trash": 30,
				"centre": [[-90.0, -1214.0, 5.0], [-70.0, -1236.0, 5.0], [-60.0, -1266.0, 5.5], [-64.0, -1296.0, 5.0], [-82.0, -1322.0, 5.0], [-96.0, -1334.0, 5.0]]},
		{"id": "mine_adit", "kind": "spur", "trash": 0, "centre": [[-88.0, -1344.0, 4.5], [-70.0, -1350.0, 4.5], [-57.0, -1352.0, 4.5]]},
		{"id": "haul_camp", "kind": "spur", "trash": 15, "centre": [[-104.0, -1432.0, 5.0], [-86.0, -1438.0, 5.0], [-70.0, -1442.0, 5.0], [-60.0, -1446.0, 5.0]]},
		{"id": "windlass_head", "kind": "spur", "trash": 0, "centre": [[-108.0, -1448.0, 5.5], [-122.0, -1452.0, 5.5], [-136.0, -1457.0, 5.5]]},
		{"id": "undercliff", "kind": "spur", "trash": 0, "centre": [[-112.0, -1572.0, 5.0], [-128.0, -1580.0, 5.0], [-142.0, -1584.0, 5.0]]},
	]
	clearings = [
		{"at": Vector2(-61.0, -1174.0), "r": 6.5},      # the Drovers' Post
		{"at": YARD, "r": 14.0},                          # the Cutters' Yard (~28 m)
		{"at": Vector2(-58.0, -1352.0), "r": 5.5},       # the adit's mouth
		{"at": HAUL_CAMP, "r": 9.0},                      # the Haul Camp's ring
		{"at": WINDLASS, "r": 10.0},                      # Windlass Head, on the falls' lip
		{"at": Vector2(-140.0, -1584.0), "r": 6.5},      # the Undercliff's mouth
	]
	island_margin = 2.0
	caches = [
		{"id": "drovers_post", "at": Vector2(-58.0, -1177.0)},     # the post's dead end pays (rule 8)
		{"id": "cutters_track", "at": Vector2(-58.5, -1281.0)},    # behind the sheds on the Cutters' Track
	]
	elites = [
		{"variant": "champion", "at": Vector2(-98.0, -1140.0)},                          # the Gate road's first bend
		{"variant": "champion", "at": Vector2(-62.0, -1258.0)},                          # the Cutters' Track, among the block stacks
		{"variant": "champion", "at": Vector2(-107.0, -1400.0)},                         # the Narrows
		# Old Windlass (unique_falls_road_0): Kin-Called (his haul crew) and Iceskin (§3.4).
		{"variant": "unique", "at": HAUL_CAMP + Vector2(1.0, 0.0), "family": "hollowed", "affixes": ["kin_called", "iceskin"]},
		{"variant": "champion", "at": Vector2(-126.0, -1579.0)},                         # before the Undercliff's door
	]
	merge_paths()
	# The gorge and the falls (a drop: no snow, no trees; the rock lip along the walk).
	var gorge := PackedVector2Array(GORGE)
	var clear := S._largest(S.offset(walk, 3.0))
	for q: PackedVector2Array in Geometry2D.clip_polygons(gorge, clear):
		if not Geometry2D.is_polygon_clockwise(q) and absf(S.area(q)) > 50.0:
			drops.append({"kind": "gorge", "poly": q})
	# The Narrows' ice-glazed rock and the rock ribs inside the Descent's bends (painted ground, off the walk's middle).
	for rib: Array in [
			[Vector2(-92, -1476), Vector2(-84, -1494), Vector2(-90, -1504), Vector2(-98, -1490)],
			[Vector2(-112, -1516), Vector2(-108, -1532), Vector2(-102, -1540), Vector2(-104, -1524)],
	]:
		splat.append({"kind": "rock", "poly": PackedVector2Array(rib)})
	splat.append({"kind": "ice", "poly": PackedVector2Array([Vector2(-150, -1446), Vector2(-132, -1446), Vector2(-130, -1470),
			Vector2(-150, -1470)])})   # the falls' lip: glazed ice
	edges = [
		{"id": "mill_head", "to": "frostgate_mill", "at": Vector2(-104, -1100), "out": Vector2(0, 1), "half": 4.5, "kind": "gate", "opens": "the_drag_marks"},
		{"id": "mirewold_edge", "to": "mirewold", "at": Vector2(-98, -1606), "out": Vector2(0, -1), "half": 5.0, "kind": "pass", "closed": "c2"},
	]
	waypoint = Vector2(-104.0, -1344.0)
	hero_start = Vector2(-99.0, -1338.0)
	cellar_doors = [{"id": "cellar_falls_1", "at": UNDERCLIFF_DOOR, "out": Vector2(-1, 0)}]
	# The Lowering (the break template): three rope anchors on the lip (each gets a collider below: no solid on the navmesh).
	event = {"id": "the_lowering", "at": WINDLASS + Vector2(-1.0, 0.0),
			"targets": [Vector2(-146.0, -1452.0), Vector2(-148.0, -1461.0), Vector2(-141.0, -1466.0)]}
	places = [
		{"kind": "windlass", "at": WINDLASS},
		# The Ice Mine's adit (the Ice Mine thread wires the door: use_stair, its hint, the floors).
		{"kind": "mine_door", "at": MINE_DOOR, "to": "ice_mine_1", "arrive": "Start"},
	]
	lanterns = [Vector2(-92.0, -1212.0), Vector2(-88.0, -1334.0), Vector2(-106.0, -1440.0), Vector2(-112.0, -1568.0)]
	tree_count = 760
	tree_spacing = 2.8
	near_tree_count = 240
	near_tree_far = 9.0
	near_tree_spacing = 2.5
	rock_count = 140
	huts = [
		["CuttersShed1", -50.0, -1250.0, 2, 2, 1, "-x", "wood"],     # the ice-cutters' sheds on the Cutters' Track
		["CuttersShed2", -52.0, -1294.0, 2, 2, 1, "-x", "wood"],
	]
	_set_props()
	var spots := S.inside(seed_value + 3, walk, 16, 3.0, 10.0, _keep_clear() + keep_off_corners(), islands)
	for i in spots.size():
		var s: Array = spots[i]
		if i % 2 == 0:
			obstacles.append({"model": "nature/rock_largeA", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 2.2, "size": Vector3(1.6, 1.4, 1.6)})
		else:
			obstacles.append({"model": "nature/log", "at": Vector2(s[0], s[1]), "rot": s[2], "scale": 3.0, "size": Vector3(3.6, 0.9, 1.0)})
	for s: Array in S.inside(seed_value + 5, walk, 14, 1.0, 8.0, _keep_clear(), islands):
		drifts.append(s)
	add_road_pines(50, 41, _keep_clear())

## Grey-box props (Kenney placeholders until A1's art): the drovers' tally post, the cutters' sledges and stacked ice
## blocks in the yard, the windlass, the Haul Camp's ring of sledges. Each stands at a walk's edge with a collider.
func _set_props() -> void:
	var blocks := [Vector2(-114.0, -1332.0), Vector2(-112.0, -1350.0), Vector2(-90.0, -1328.0)]
	for b: Vector2 in blocks:
		obstacles.append({"model": "nature/cliff_block_rock", "at": b, "rot": b.x * 0.37, "scale": 1.6, "size": Vector3(1.8, 1.6, 1.8)})
	for c: Array in [[Vector2(-110.0, -1340.0), 0.3], [Vector2(-92.0, -1350.0), 1.6]]:      # the cutters' ice sledges
		obstacles.append({"model": "town/cart", "at": c[0], "rot": c[1], "scale": 2.2, "size": Vector3(2.0, 1.2, 3.0)})
	obstacles.append({"model": "town/poles", "at": Vector2(-63.0, -1170.0), "rot": 0.0, "scale": 3.2, "size": Vector3(0.6, 3.0, 0.6)})   # the tally post
	for t: Vector2 in event.targets:      # the anchors' stakes (the event's bodies stand on them; the stand-in has no collider)
		obstacles.append({"model": "pillar", "at": t, "rot": 0.0, "scale": 1.0, "size": Vector3(0.8, 1.2, 0.8)})
	obstacles.append({"model": "town/wheel", "at": WINDLASS + Vector2(2.0, -5.0), "rot": 1.2, "scale": 2.4, "size": Vector3(0.8, 1.2, 1.2)})  # the windlass
	for k in 5:                       # the Haul Camp's sledges, roped in a ring open to the west (where the spur comes in)
		var a := PI + deg_to_rad([50.0, 120.0, 180.0, -120.0, -50.0][k])
		var p := HAUL_CAMP + Vector2(cos(a), sin(a)) * 6.5
		obstacles.append({"model": "town/cart", "at": p, "rot": -a, "scale": 2.2, "size": Vector3(2.0, 1.2, 3.0)})

func _keep_clear() -> Array:
	var out := []
	for e: Dictionary in edges:
		out.append([e.at, 14.0])
	out.append([waypoint, 6.0])
	for c: Dictionary in cellar_doors:
		out.append([c.at, 5.0])
	out.append([event.at, 14.0])
	for e: Dictionary in elites:
		out.append([e.at, 7.0])
	for l: Vector2 in lanterns:
		out.append([l, 4.0])
	for p: Dictionary in places:
		out.append([p.at, 6.0])
	for o: Dictionary in obstacles:
		out.append([o.at, 4.0])
	return out

## The Cutters' Yard (the waypoint) and Windlass Head (the event's waves) stay clear of trash packs.
func quiet_spots() -> Array:
	var out := super.quiet_spots()
	out.append([YARD, 12.0])
	out.append([WINDLASS, 10.0])
	return out

func quiet_spots_paths() -> Array:
	var out := super.quiet_spots_paths()
	out.append([YARD, 12.0])
	out.append([WINDLASS, 10.0])
	return out
