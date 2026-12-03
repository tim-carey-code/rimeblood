class_name WorldMap
extends CanvasLayer
## The map (GAME_PLAN.md §3, M4a): a corner map that is always shown and a full map. Both are turned to match the
## fixed camera (the screen's up is the world's -x -z), and both show only what the hero has explored: the ground
## within EXPLORE_M of where he has walked, per zone, kept in his save (CharacterState.explored, one bit per CELL
## square metres). Icons: the hero, the waypoint (lit when found), the zone's edges with the name beyond, cellar
## doors, the event, and the town's people. Readable on the gamepad: big icons, a legend, and View (Back) or Tab opens
## and closes it (M4a owner playtest: the old 0.4 s hold of View read as "no map on the pad"); B or Escape close it.
## The corner map shows the button under it.

const CELL := 4.0
const _SHAPE := preload("res://scripts/world/zones/zone_shape.gd")
const EXPLORE_M := 18.0
const MINI := Vector2(280, 280)
const MINI_SPAN := 110.0               ## metres across the corner map
const WALK_COLOR := Color(0.55, 0.62, 0.72, 0.85)
const WARD_COLOR := Color(0.62, 0.85, 1.0)        ## the waypoint's icon: a cold blue-white flame on a stone
const FIRE_COLOR := Color(1.0, 0.55, 0.16)        ## the town fire's icon: a warm orange disc

var world: Overworld
var full := false
var _mini: Control
var _mini_content: Control
var _mini_overlay: Control
var _full: Control
var _tex := {}                        ## zone id -> ImageTexture
var _img := {}                        ## zone id -> Image
var _grid := {}                       ## zone id -> {origin: Vector2, size: Vector2i, walk: PackedByteArray}
var _explore_t := 0.0
var _dirty := {}

func _ready() -> void:
	layer = 6
	_mini = Control.new()
	_mini.name = "CornerMap"
	_mini.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_mini.position = Vector2(-MINI.x - 20, 20)
	_mini.size = MINI
	_mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Clip only the map content; the button hint deliberately sits below the frame.
	_mini.clip_contents = true
	add_child(_mini)
	_mini_content = Control.new()
	_mini_content.name = "MapContent"
	_mini_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mini_content.draw.connect(_draw_mini)
	_mini.add_child(_mini_content)
	_mini_overlay = Control.new()
	_mini_overlay.name = "MapOverlay"
	_mini_overlay.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_mini_overlay.position = Vector2(-MINI.x - 20, 20)
	_mini_overlay.size = MINI
	_mini_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mini_overlay.draw.connect(_draw_mini_overlay)
	add_child(_mini_overlay)
	_full = Control.new()
	_full.name = "FullMap"
	_full.set_anchors_preset(Control.PRESET_FULL_RECT)
	_full.mouse_filter = Control.MOUSE_FILTER_STOP
	_full.visible = false
	_full.draw.connect(_draw_full)
	_full.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			set_full(false))
	add_child(_full)

## The grid for a zone: cells over its walkable ground's bounds, which of them are walkable.
func grid(zone_id: String) -> Dictionary:
	if _grid.has(zone_id):
		return _grid[zone_id]
	var z: Zone = world.zones.get(zone_id)
	if z == null:
		return {}
	var walk := z.layout.walk
	var box := Rect2(walk[0], Vector2.ZERO)
	for p in walk:
		box = box.expand(p)
	box = box.grow(CELL)
	var size := Vector2i(ceili(box.size.x / CELL), ceili(box.size.y / CELL))
	var mask := PackedByteArray()
	mask.resize(size.x * size.y)
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var expanded: PackedVector2Array = Geometry2D.offset_polygon(walk, 1.0)[0]
	var islands: Array = z.layout.islands     # M4e: solid ground inside the walk is not drawn as ground
	for j in size.y:
		for i in size.x:
			var c := box.position + Vector2(i + 0.5, j + 0.5) * CELL
			var on := Geometry2D.is_point_in_polygon(c, expanded)
			if on and not islands.is_empty():
				for isl: PackedVector2Array in islands:
					if Geometry2D.is_point_in_polygon(c, isl) and _SHAPE.edge_distance(c, isl) > 1.0:
						on = false
			mask[j * size.x + i] = 1 if on else 0
	var g := {"origin": box.position, "size": size, "walk": mask}
	_grid[zone_id] = g
	_img[zone_id] = img
	var bits := _bits(zone_id)
	for k in size.x * size.y:
		if mask[k] == 1 and _bit(bits, k):
			img.set_pixel(k % size.x, k / size.x, WALK_COLOR)
	_tex[zone_id] = ImageTexture.create_from_image(img)
	return g

func _bits(zone_id: String) -> PackedByteArray:
	var st := world.player.state
	var g: Dictionary = _grid[zone_id]
	var n := ceili((g.size as Vector2i).x * (g.size as Vector2i).y / 8.0)
	var b: PackedByteArray = st.explored.get(zone_id, PackedByteArray())
	# M4e (save v6): the bits were laid on the grid the save names; if the zone's ground has moved since, each explored
	# cell moves to the cell under the same place in the world (a v5 save's grids are frozen: data/world/map_grids_v5.json).
	var now := [(g.origin as Vector2).x, (g.origin as Vector2).y, (g.size as Vector2i).x, (g.size as Vector2i).y]
	var was: Array = st.explored_grid.get(zone_id, [])
	if not b.is_empty() and was.size() == 4 and not same_grid(was, now):
		b = remap_bits(b, was, now)
		st.explored[zone_id] = b
	st.explored_grid[zone_id] = now
	if b.size() != n:
		var nb := PackedByteArray()
		nb.resize(n)
		for i in mini(b.size(), n):
			nb[i] = b[i]
		b = nb
		st.explored[zone_id] = b
	return b

static func same_grid(a: Array, b: Array) -> bool:
	return a.size() == 4 and b.size() == 4 and absf(float(a[0]) - float(b[0])) < 0.01 and absf(float(a[1]) - float(b[1])) < 0.01 \
			and int(a[2]) == int(b[2]) and int(a[3]) == int(b[3])

## Explored bits laid on grid `was` ([origin x, origin z, cells x, cells z]) moved onto grid `now` by world position:
## each explored cell's centre marks the new cell it falls in. Cells off the new grid are dropped.
static func remap_bits(b: PackedByteArray, was: Array, now: Array) -> PackedByteArray:
	var wo := Vector2(float(was[0]), float(was[1]))
	var ws := Vector2i(int(was[2]), int(was[3]))
	var no := Vector2(float(now[0]), float(now[1]))
	var ns := Vector2i(int(now[2]), int(now[3]))
	var out := PackedByteArray()
	out.resize(ceili(ns.x * ns.y / 8.0))
	for k in mini(ws.x * ws.y, b.size() * 8):
		if not _bit(b, k):
			continue
		var c := wo + Vector2(k % ws.x + 0.5, k / ws.x + 0.5) * CELL
		var i := floori((c.x - no.x) / CELL)
		var j := floori((c.y - no.y) / CELL)
		if i < 0 or j < 0 or i >= ns.x or j >= ns.y:
			continue
		var nk := j * ns.x + i
		out[nk >> 3] = out[nk >> 3] | (1 << (nk & 7))
	return out

static func _bit(b: PackedByteArray, k: int) -> bool:
	return (b[k >> 3] >> (k & 7)) & 1 == 1

## Marks the ground round a point explored. Returns how many new cells.
func explore(zone_id: String, p: Vector3) -> int:
	var g := grid(zone_id)
	if g.is_empty():
		return 0
	var st := world.player.state
	var b := _bits(zone_id)
	var size: Vector2i = g.size
	var o: Vector2 = g.origin
	var mask: PackedByteArray = g.walk
	var c := Vector2i(floori((p.x - o.x) / CELL), floori((p.z - o.y) / CELL))
	var r := ceili(EXPLORE_M / CELL)
	var added := 0
	for dj in range(-r, r + 1):
		for di in range(-r, r + 1):
			if di * di + dj * dj > r * r:
				continue
			var i := c.x + di
			var j := c.y + dj
			if i < 0 or j < 0 or i >= size.x or j >= size.y:
				continue
			var k := j * size.x + i
			if _bit(b, k):
				continue
			b[k >> 3] = b[k >> 3] | (1 << (k & 7))
			added += 1
			if mask[k] == 1:
				(_img[zone_id] as Image).set_pixel(i, j, WALK_COLOR)
	if added > 0:
		st.explored[zone_id] = b
		_dirty[zone_id] = true
	return added

## Explored share of a zone's walkable cells (tests, the legend).
func explored_share(zone_id: String) -> float:
	var g := grid(zone_id)
	if g.is_empty():
		return 0.0
	var b := _bits(zone_id)
	var mask: PackedByteArray = g.walk
	var walk := 0
	var seen := 0
	for k in mask.size():
		if mask[k] == 1:
			walk += 1
			if _bit(b, k):
				seen += 1
	return float(seen) / maxf(1.0, walk)

## Whether the map shows the ground at a world point as explored.
func shows(zone_id: String, p: Vector3) -> bool:
	var g := grid(zone_id)
	if g.is_empty():
		return false
	var o: Vector2 = g.origin
	var size: Vector2i = g.size
	var i := floori((p.x - o.x) / CELL)
	var j := floori((p.z - o.y) / CELL)
	if i < 0 or j < 0 or i >= size.x or j >= size.y:
		return false
	return (_img[zone_id] as Image).get_pixel(i, j).a > 0.5

func set_full(on: bool) -> void:
	full = on
	_full.visible = on
	world.player.input_locked = on or (world.waypoint_menu and world.waypoint_menu.is_open) or (world.menu and world.menu.is_open())
	_full.queue_redraw()

func _process(delta: float) -> void:
	if world == null or world.current == null or world.player == null:
		return
	_explore_t -= delta
	if _explore_t <= 0.0:
		_explore_t = 0.2
		explore(world.current.zone_id, world.player.global_position)
		for zid: String in _dirty:
			if _tex.has(zid):
				(_tex[zid] as ImageTexture).update(_img[zid])
		_dirty.clear()
	# View (Back) on a gamepad or Tab opens and closes it; B or Escape closes it. Not over another screen.
	var other := (world.menu and world.menu.is_open()) or (world.waypoint_menu and world.waypoint_menu.is_open) \
		or (world is Overworld and (world as Overworld).talk != null and (world as Overworld).talk.is_open) \
		or (world is Overworld and (world as Overworld).card != null and (world as Overworld).card.is_open)
	if Input.is_action_just_pressed("map") and (full or not other):
		set_full(not full)
	elif full and Input.is_action_just_pressed("ui_cancel"):
		set_full(false)
	_mini.visible = not full and not (world.menu and world.menu.is_open())
	_mini_overlay.visible = _mini.visible
	_mini_content.queue_redraw()
	_mini_overlay.queue_redraw()
	if full:
		_full.queue_redraw()

## The waypoint's icon: a pointed flame (blue-white when found, grey before) on a small square stone.
func ward_icon(c: Control, p: Vector2, r: float, lit: bool) -> void:
	var col := WARD_COLOR if lit else Color(0.4, 0.42, 0.47)
	var base := Rect2(p + Vector2(-r * 0.8, r * 0.35), Vector2(r * 1.6, r * 0.75))
	c.draw_rect(base.grow(1.5), Color(0, 0, 0, 0.75))
	c.draw_rect(base, Color(0.55, 0.6, 0.68))
	var flame := PackedVector2Array([p + Vector2(0, -r * 1.5), p + Vector2(r * 0.75, -r * 0.1), p + Vector2(0, r * 0.4), p + Vector2(-r * 0.75, -r * 0.1)])
	var rim := PackedVector2Array()
	for q in flame:
		rim.append(p + (q - p) * 1.25)
	c.draw_colored_polygon(rim, Color(0, 0, 0, 0.75))
	c.draw_colored_polygon(flame, col)
	if lit:
		c.draw_circle(p + Vector2(0, -r * 0.3), r * 0.22, Color(1, 1, 1))

## World xz -> map units (the fixed camera's turn: screen up is -x -z).
static func turn(p: Vector2) -> Vector2:
	return Vector2(p.x - p.y, p.x + p.y) * 0.70710678

func _draw_zone(c: Control, zone_id: String, centre: Vector2, scale_f: float, clip: Rect2) -> void:
	var g := grid(zone_id)
	if g.is_empty():
		return
	var o: Vector2 = g.origin
	# The texture's (0,0) at world `o`, one pixel a cell, turned 45 degrees about the map centre.
	var screen_o := clip.get_center() + (turn(o) - turn(centre)) * scale_f
	c.draw_set_transform(screen_o, PI * 0.25, Vector2.ONE * CELL * scale_f)
	c.draw_texture(_tex[zone_id], Vector2.ZERO)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func to_screen(p: Vector3, centre: Vector2, scale_f: float, clip: Rect2) -> Vector2:
	return clip.get_center() + (turn(Vector2(p.x, p.z)) - turn(centre)) * scale_f

func _icons(c: Control, z: Zone, centre: Vector2, scale_f: float, clip: Rect2, big: bool) -> void:
	var font := ThemeDB.fallback_font
	var r := 9.0 if big else 5.0
	for m in z.places():
		var p := to_screen(m.global_position, centre, scale_f, clip)
		if not clip.has_point(p) or not shows(z.zone_id, m.global_position):
			continue
		if m.name == "Waypoint":
			ward_icon(c, p, r, world.player.state.waypoints.has(z.zone_id))
		elif m.name.begins_with("Door_"):
			c.draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2), Color(0.75, 0.45, 0.2))
		elif m.name == "Event":
			# World events (2026-12-03): an ember circle round a diamond: bright while it can start, pulsing while it runs,
			# dim once done this reset.
			var st := world.events.status(z.zone_id) if world.events else "idle"
			var col := Color(1.0, 0.6, 0.22)
			if st == "done":
				col = Color(0.55, 0.5, 0.45)
			elif st == "running":
				col.a = 0.6 + 0.4 * absf(sin(Time.get_ticks_msec() / 250.0))
			c.draw_arc(p, r * 1.9, 0.0, TAU, 32, col, 2.0 if big else 1.5, true)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 2), p + Vector2(r + 2, 0), p + Vector2(0, r + 2), p + Vector2(-r - 2, 0)]), col)
			if big:
				var label := world.events.title(z.zone_id) if world.events else GameData.text("map_event")
				if st == "done":
					label = GameData.text("map_event_done")
				c.draw_string(font, p + Vector2(r * 2 + 8, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.8, 0.55))
		elif m.has_meta("kind") and m.get_meta("kind") == "fire":
			# The town's great fire: warm orange, round (the waypoint is the cold blue flame).
			c.draw_circle(p, r + 1, Color(0, 0, 0, 0.7))
			c.draw_circle(p, r * 0.85, FIRE_COLOR)
			if big:
				c.draw_string(font, p + Vector2(12, 6), GameData.text("map_fire"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9, 0.88, 0.8))
		elif m.has_meta("kind") and m.get_meta("kind") != "start":
			c.draw_circle(p, r * 0.7, Color(0.95, 0.85, 0.6))
			if big:
				c.draw_string(font, p + Vector2(12, 6), GameData.text("map_" + str(m.get_meta("kind"))), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9, 0.88, 0.8))
	for e in z.edge_markers():
		var p := to_screen(e.global_position, centre, scale_f, clip)
		if not clip.has_point(p) or not shows(z.zone_id, e.global_position):
			continue
		var shut := str(e.get_meta("closed")) != "" or (world != null and world.has_method("edge_passable") and not world.edge_passable(e))
		c.draw_circle(p, r, Color(0.9, 0.9, 0.95) if not shut else Color(0.45, 0.3, 0.3))
		if big:
			var to := str(e.get_meta("to"))
			var label := GameData.text(str(GameData.zone(to).get("name", "zone_" + to)))
			if shut:
				label += " " + GameData.text("map_closed")
			c.draw_string(font, p + Vector2(14, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.95, 1.0))
	quest_mark(c, centre, scale_f, clip, big)
	# The hero: an arrow pointing where he faces.
	var hp := to_screen(world.player.global_position, centre, scale_f, clip)
	var f := turn(Vector2(world.player.facing.x, world.player.facing.z)).normalized()
	var side := Vector2(-f.y, f.x)
	var s := 11.0 if big else 7.0
	c.draw_colored_polygon(PackedVector2Array([hp + f * s, hp - f * s * 0.6 + side * s * 0.7, hp - f * s * 0.6 - side * s * 0.7]), Color(1.0, 0.3, 0.25))

## M4f (QUESTS_PLAN §7): the tracked quest's marker, the ember rune on the step's place, or on the way out towards its
## zone (an edge or a stair). Off the corner map it sits on the rim, pointing the way. `last_mark` is what was drawn
## (tests): {pos, here, quest, screen, on_rim}.
var last_mark := {}

func quest_mark(c: Control, centre: Vector2, scale_f: float, clip: Rect2, big: bool) -> void:
	var m := world.quest_marker() if world.has_method("quest_marker") else {}
	if m.is_empty():
		last_mark = {}
		return
	var p := to_screen(m.pos, centre, scale_f, clip)
	var inner := clip.grow(-16.0)
	var on_rim := not inner.has_point(p)
	if on_rim:
		var mid := clip.get_center()
		var d := p - mid
		var t := minf(absf(inner.size.x * 0.5 / d.x) if absf(d.x) > 0.001 else INF, absf(inner.size.y * 0.5 / d.y) if absf(d.y) > 0.001 else INF)
		p = mid + d * minf(t, 1.0)
		var f := d.normalized()
		var side := Vector2(-f.y, f.x)
		c.draw_colored_polygon(PackedVector2Array([p + f * 12.0, p + side * 7.0, p - side * 7.0]), Color(0.1, 0.04, 0.02, 0.9))
		c.draw_colored_polygon(PackedVector2Array([p + f * 10.0, p + side * 5.0, p - side * 5.0]), UiSkin.FOCUS)
	else:
		c.draw_arc(p, 9.0 if big else 6.0, 0.0, TAU, 20, Color(UiSkin.FOCUS, 0.9), 2.0)
	var tex := UiSkin.texture("ember_rune")
	var h := 40.0 if big else 24.0
	var sz := Vector2(h * tex.get_width() / float(tex.get_height()), h)
	c.draw_texture_rect(tex, Rect2(p - Vector2(sz.x * 0.5, sz.y + (4.0 if on_rim else 6.0)), sz), false)
	if big:
		var label := GameData.text("quest_" + str(m.quest))
		if not m.here:
			label = GameData.text("map_quest_way") % label
		c.draw_string(ThemeDB.fallback_font, p + Vector2(14, -10), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.78, 0.5))
	last_mark = m.merged({"screen": p, "on_rim": on_rim})

func _draw_mini() -> void:
	if world.current == null:
		return
	var clip := Rect2(Vector2.ZERO, MINI)
	_mini_content.draw_rect(clip, Color(0.03, 0.04, 0.06, 0.6))
	var centre := Vector2(world.player.global_position.x, world.player.global_position.z)
	var scale_f := MINI.x / MINI_SPAN
	_draw_zone(_mini_content, world.current.zone_id, centre, scale_f, clip)
	_icons(_mini_content, world.current, centre, scale_f, clip, false)

func _draw_mini_overlay() -> void:
	if world.current == null:
		return
	var clip := Rect2(Vector2.ZERO, MINI)
	_mini_overlay.draw_rect(clip, Color(0.6, 0.5, 0.35, 0.8), false, 2.0)
	_mini_overlay.draw_string(ThemeDB.fallback_font, Vector2(8, MINI.y - 8), GameData.text(str(world.current.data.name)), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 0.88, 0.8))
	_mini_overlay.draw_string(ThemeDB.fallback_font, Vector2(0, MINI.y + 20), hint(), HORIZONTAL_ALIGNMENT_RIGHT, MINI.x, 15, Color(0.85, 0.82, 0.75))
	_mini_overlay.draw_string(ThemeDB.fallback_font, Vector2(0, MINI.y + 40), whiteout_line(), HORIZONTAL_ALIGNMENT_RIGHT, MINI.x, 14, WHITEOUT_COLOR)

const WHITEOUT_COLOR := Color(0.75, 0.88, 1.0)

## M4d: the Whiteout's state and time left (both maps).
func whiteout_line() -> String:
	return world.whiteout_status() if world else ""

## The button hints under the corner map ("Back: map" on a gamepad, "Tab: map" on keyboard and mouse), and the town
## portal's ("Hold D-up: town portal"; owner 2026-11-30), both from the live bindings.
func hint() -> String:
	var pad := world.player.device == Player.Device.PAD
	var h := GameData.text("map_hint") % Bindings.label("map", pad)
	var tp := Bindings.label("town_portal", pad)
	if tp != "" and world.has_method("whiteout_status"):
		h += "   ·   " + GameData.text("portal_hint") % tp
	return h

func _draw_full() -> void:
	var z := world.current
	if z == null:
		return
	var vp := _full.size
	_full.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.05, 0.88))
	var g := grid(z.zone_id)
	var o: Vector2 = g.origin
	var size := Vector2(g.size as Vector2i) * CELL
	# Fit the zone's turned bounds into the screen.
	var corners := [o, o + Vector2(size.x, 0), o + size, o + Vector2(0, size.y)]
	var tb := Rect2(turn(corners[0]), Vector2.ZERO)
	for p: Vector2 in corners:
		tb = tb.expand(turn(p))
	var clip := Rect2(Vector2(80, 90), vp - Vector2(160, 190))
	var scale_f := minf(clip.size.x / tb.size.x, clip.size.y / tb.size.y)
	var centre_t := tb.get_center()
	# Back from the turned centre to world xz (the turn is a rotation: its inverse is its transpose).
	var centre := Vector2(centre_t.x + centre_t.y, centre_t.y - centre_t.x) * 0.70710678
	_draw_zone(_full, z.zone_id, centre, scale_f, clip)
	_icons(_full, z, centre, scale_f, clip, true)
	var font := ThemeDB.fallback_font
	_full.draw_string(font, Vector2(80, 60), GameData.text(str(z.data.name)) + "   " + GameData.text("map_explored") % int(round(explored_share(z.zone_id) * 100.0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 0.88, 0.6))
	_full.draw_string(font, Vector2(80, 86), whiteout_line(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, WHITEOUT_COLOR)
	var legend := GameData.text("map_legend")
	_full.draw_string(font, Vector2(80, vp.y - 60), legend, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.8, 0.78, 0.72))
	var pad := world.player.device == Player.Device.PAD
	var help := (GameData.text("map_help_pad") if pad else GameData.text("map_help_kbm")) % Bindings.label("map", pad)
	_full.draw_string(font, Vector2(80, vp.y - 30), help, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.6, 0.62))
