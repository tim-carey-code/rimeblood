class_name Zone
extends Node3D
## One loaded M4a zone (scenes/zones/<id>.tscn, built by tools/build_zones.gd): its colliders and baked navmesh,
## the markers for packs, edges, the waypoint, cellar doors, the event and the town's people, and the dressing
## (built at run time, a few steps a frame while it loads near an edge). The Overworld owns zones: it loads them,
## opens the edge caps and links while a neighbour is in, spawns their packs near the hero, and frees them.
## What a zone remembers while the game runs (dead pack members, the cellar chest, the event) lives in the
## Overworld's zone memory, so a zone freed and loaded again comes back the same until the area resets (§8).

@export var zone_id := ""

var data: Dictionary                  ## this zone's row in data/world/zones.json
var layout: ZoneLayout
var region: NavigationRegion3D
var dressing: ZoneDressing
var dressed := false
var _steps: Array[Callable] = []
var _contain_poly := PackedVector2Array()

func _ready() -> void:
	region = $NavRegion
	data = GameData.zone(zone_id)
	layout = layout_for(zone_id)
	_contain_poly = Geometry2D.offset_polygon(layout.walk, 2.0)[0]

static var _layouts := {}             ## zone id -> its ZoneLayout, built once for the whole game

## A zone's layout, built once and shared (layouts are read-only at run time). M4e: a layout with several paths takes
## tens of milliseconds to work out (merging the paths, the islands, placing the road pines), too long for the frame a
## zone joins in while the hero walks to its edge; Overworld.warm_layouts() builds them before the world starts.
static func layout_for(id: String) -> ZoneLayout:
	if not _layouts.has(id):
		var d := GameData.zone(id)
		var script: GDScript = load(str(d.layout))
		_layouts[id] = script.new(id) if d.kind in ["cellar", "dungeon"] else script.new()
	return _layouts[id]

## Starts the dressing; `budget_ms` > 0 spreads it over frames (call step_dressing() each frame), 0 builds it now.
func begin_dressing(world: Node3D, y_offset := 0.0) -> void:
	dressing = ZoneDressing.new()
	dressing.name = "Dressing"
	dressing.y_offset = y_offset
	add_child(dressing)
	_steps = dressing.steps(world, layout)

func add_step(c: Callable) -> void:
	_steps.append(c)
	dressed = false

## Runs dressing steps for up to `budget_us` microseconds (at least one). True when all are done.
func step_dressing(budget_us: int) -> bool:
	var t0 := Time.get_ticks_usec()
	var last := 0
	while not _steps.is_empty():
		# Perf: no second step that would likely overrun the budget (the last step's time as the guess).
		var now := Time.get_ticks_usec() - t0
		if now > 0 and now + last > budget_us:
			break
		var s: Callable = _steps.pop_front()
		var ts := Time.get_ticks_usec()
		s.call()
		last = Time.get_ticks_usec() - ts
		if Time.get_ticks_usec() - t0 >= budget_us:
			break
	dressed = _steps.is_empty()
	return dressed

func finish_dressing() -> void:
	while not step_dressing(1000000):
		pass

func is_town() -> bool:
	return data.kind == "town"

func is_stronghold() -> bool:
	return data.kind == "stronghold"

func is_cellar() -> bool:
	return data.kind == "cellar"

## M4c: the Thaw Barrows' floors and the Gnawing Hall: instances reached by stairs (no edges; the rest of the world is
## freed while you are below).
func is_below() -> bool:
	return data.kind == "dungeon" or data.kind == "arena"

## Opens (or closes) an edge: its cap stops blocking and its navigation link joins the neighbour's mesh.
func set_edge_open(edge_id: String, open: bool) -> void:
	var cap := region.get_node_or_null("Cap_" + edge_id) as StaticBody3D
	if cap:
		cap.collision_layer = 0 if open else 1
	var bar := region.get_node_or_null("Bar_" + edge_id) as StaticBody3D     # C1: a quest-gated edge's bar (the Mill Head gate)
	if bar:
		bar.collision_layer = 0 if open else 1
	for k in 3:
		var link := get_node_or_null("Links/Link_%s_%d" % [edge_id, k]) as NavigationLink3D
		if link:
			link.enabled = open

func edge_open(edge_id: String) -> bool:
	var cap := region.get_node_or_null("Cap_" + edge_id) as StaticBody3D
	return cap != null and cap.collision_layer == 0

func edge_markers() -> Array[Marker3D]:
	var out: Array[Marker3D] = []
	for n in $Edges.get_children():
		out.append(n as Marker3D)
	return out

func spawn_markers() -> Array[Marker3D]:
	var out: Array[Marker3D] = []
	for n in $Spawns.get_children():
		out.append(n as Marker3D)
	return out

func place(n: String) -> Marker3D:
	return get_node_or_null("Places/" + n) as Marker3D

func places() -> Array[Marker3D]:
	var out: Array[Marker3D] = []
	for n in $Places.get_children():
		out.append(n as Marker3D)
	return out

func start_point() -> Vector3:
	return place("Start").global_position

func waypoint_point() -> Vector3:
	var m := place("Waypoint")
	return m.global_position if m else Vector3.INF

## The monster level of a pack at `progress` (0-1 along the road) (§2: fixed area levels; no world tiers).
func monster_level(progress: float) -> int:
	var band: Array = data.get("levels", [1, 1])
	var lo := int(band[0])
	var hi := int(band[1])
	return clampi(lo + int(floor(progress * float(hi - lo + 1))), lo, hi)

## The story chapter this zone belongs to (1-3; zones.json `chapter`, 1 when left out). It sets the Whiteout's cap and
## the XP a death costs (GAME_PLAN §4.1, §8); it is never a difficulty setting.
func chapter() -> int:
	return clampi(int(data.get("chapter", 1)), 1, 3)

## Whether a point is on this zone's side of all its edges and on its walkable ground (with a margin).
func contains(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if not Geometry2D.is_point_in_polygon(q, _contain_poly):
		return false
	for e: Dictionary in layout.edges:
		if layout.past_edge(e, q) > 0.0:
			return false
	return true
