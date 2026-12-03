extends SceneTree
## M4e: draws a zone's layout as built (the walk, islands, drops, every path's centre line, packs, elites, doors, the
## event, the waypoint, the edges, road obstacles) as an SVG, 2 px a metre, north (-z) up, for review beside the plan's
## maps (roadmap m4e-maps/). Deterministic. Run:
##   godot --headless --audio-driver Dummy --path . -s res://tools/world/layout_map.gd -- zone=drift_road out=res://docs/m4e/drift_road.svg

const S := preload("res://scripts/world/zones/zone_shape.gd")
const PX := 2.0

var _box: Rect2

func _init() -> void:
	var zid := "drift_road"
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("zone="):
			zid = a.trim_prefix("zone=")
		elif a.begins_with("out="):
			out = a.trim_prefix("out=")
	if out == "":
		out = "res://docs/m4e/%s.svg" % zid
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/zones.json"))
	var z: Dictionary = data.zones[zid]
	var lay: ZoneLayout = load(z.layout).new(zid) if z.kind in ["cellar", "dungeon"] else load(z.layout).new()   # C1: a generated floor by its id
	_box = Rect2(lay.walk[0], Vector2.ZERO)
	for v in lay.walk:
		_box = _box.expand(v)
	_box = _box.grow(30.0)
	var w := int(_box.size.x * PX)
	var h := int(_box.size.y * PX)
	var svg := PackedStringArray()
	svg.append('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % [w + 260, h, w + 260, h])
	svg.append('<rect width="%d" height="%d" fill="#0f141c"/>' % [w + 260, h])
	for d: Dictionary in lay.drops:
		svg.append(_poly(d.poly, "#1d3550", "#3b5a7a"))
	svg.append(_poly(lay.walk, "#8a93a0", "#ffffff"))
	for isl: PackedVector2Array in lay.islands:
		svg.append(_poly(isl, "#2f4034", "#6c8a6f"))
	var all := lay.lines()
	for li in all.size():
		svg.append(_line(all[li], "#ff9d5c" if li == 0 else "#bfe3ff", 2.4 if li == 0 else 1.6))
	for o: Dictionary in lay.obstacles:
		var r := 1.3 if o.get("road_pine", false) else maxf((o.size as Vector3).x, (o.size as Vector3).z) * 0.5
		svg.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % [_x(o.at), _y(o.at), r * PX, "#1f5a3a" if o.get("road_pine", false) else "#4a4f57"])
	var packs := lay.packs(z, data.packs)
	for p: Dictionary in packs:
		var n := 0
		for f: String in p.mix:
			n += int(p.mix[f])
		match str(p.variant):
			"normal":
				svg.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#d24b4b" fill-opacity="0.8"/>' % [_x(p.at), _y(p.at), 1.2 + 0.35 * n])
			"champion":
				svg.append(_diamond(p.at, 7.0, "#4b7bff"))
			"unique":
				svg.append(_diamond(p.at, 8.0, "#e3b341"))
	for c: Dictionary in lay.cellar_doors:
		svg.append('<rect x="%.1f" y="%.1f" width="12" height="12" fill="#8a5a2b" stroke="#f0d2a8"/>' % [_x(c.at) - 6, _y(c.at) - 6])
	if not lay.event.is_empty():
		svg.append('<circle cx="%.1f" cy="%.1f" r="8" fill="none" stroke="#ffd24a" stroke-width="2.5"/>' % [_x(lay.event.at), _y(lay.event.at)])
	if lay.waypoint != Vector2.INF:
		svg.append('<circle cx="%.1f" cy="%.1f" r="7" fill="#9eccff" stroke="#ffffff" stroke-width="1.5"/>' % [_x(lay.waypoint), _y(lay.waypoint)])
	for e: Dictionary in lay.edges:
		var side := Vector2(-(e.out as Vector2).y, (e.out as Vector2).x) * float(e.half)
		svg.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#e05cf0" stroke-width="4"/>' % [_x(e.at - side), _y(e.at - side), _x(e.at + side), _y(e.at + side)])
	var trash := 0
	for p: Dictionary in packs:
		if p.variant == "normal":
			for f: String in p.mix:
				trash += int(p.mix[f])
	var lx := w + 12
	var lines := [
		"%s (built)" % zid, "main road %.0f m" % lay.length(),
		"side paths %.0f m" % lay.paths.reduce(func(a: float, p: Dictionary) -> float: return a + S.length(p.centre), 0.0),
		"walk %.0f m2, %d island(s)" % [absf(S.area(lay.walk)), lay.islands.size()],
		"%d packs, %d trash" % [packs.size(), trash],
		"grey: walkable; green: island", "blue: drop (sea ice below)", "orange: main road; pale: side paths",
		"red: trash packs; blue/gold: elites", "brown: cellar doors; yellow: event", "pale blue: waypoint; magenta: edges",
		"dark green dots: road pines", "2 px = 1 m; -z (north) up",
	]
	for i in lines.size():
		svg.append('<text x="%d" y="%d" font-family="DejaVu Sans" font-size="12" fill="#e8ecf2">%s</text>' % [lx, 24 + i * 18, lines[i]])
	svg.append("</svg>")
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(svg) + "\n")
	f.close()
	print("layout_map: %s -> %s" % [zid, out])
	quit()

func _x(p: Vector2) -> float:
	return (p.x - _box.position.x) * PX

func _y(p: Vector2) -> float:
	return (p.y - _box.position.y) * PX

func _poly(poly: PackedVector2Array, fill: String, stroke: String) -> String:
	var pts := PackedStringArray()
	for v in poly:
		pts.append("%.1f,%.1f" % [_x(v), _y(v)])
	return '<polygon points="%s" fill="%s" fill-opacity="0.85" stroke="%s" stroke-width="1"/>' % [" ".join(pts), fill, stroke]

func _line(c: Array, stroke: String, width: float) -> String:
	var pts := PackedStringArray()
	for p: Array in c:
		pts.append("%.1f,%.1f" % [_x(Vector2(p[0], p[1])), _y(Vector2(p[0], p[1]))])
	return '<polyline points="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % [" ".join(pts), stroke, width]

func _diamond(at: Vector2, r: float, fill: String) -> String:
	var x := _x(at)
	var y := _y(at)
	return '<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="%s" stroke="#ffffff"/>' % [x, y - r, x + r, y, x, y + r, x - r, y, fill]
