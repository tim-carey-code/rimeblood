extends SceneTree
## M4e (roadmap M4E_REGION1_PLAN.md §5.4, D7): writes data/world/map_grids_v5.json, the map grid of every zone as save
## version 5 knew it (WorldMap.grid(): cells of WorldMap.CELL m over the walk's bounds grown by one cell): {zone: [origin x,
## origin z, cells x, cells z]}. A v5 save's explored bits are laid on these grids; the v6 migration records them, and the
## map moves each explored cell to the zone's current grid by its place in the world. FROZEN: it was run once, on the
## M4a-M4d layouts (main at 0d41068). Do not re-run it after a layout changes.
##   godot --headless --audio-driver Dummy --path . -s res://tools/world/freeze_map_grids.gd

const OUT := "res://data/world/map_grids_v5.json"
const CELL := 4.0

func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/zones.json"))
	var out := {}
	for zid: String in data.zones:
		var z: Dictionary = data.zones[zid]
		if not z.has("layout"):
			continue
		var script: GDScript = load(z.layout)
		var lay: ZoneLayout = script.new(zid) if z.kind in ["cellar", "dungeon"] else script.new()
		var walk := lay.walk
		var box := Rect2(walk[0], Vector2.ZERO)
		for p in walk:
			box = box.expand(p)
		box = box.grow(CELL)
		out[zid] = [box.position.x, box.position.y, ceili(box.size.x / CELL), ceili(box.size.y / CELL)]
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", true, true) + "\n")
	f.close()
	print("freeze_map_grids: %d zones -> %s" % [out.size(), OUT])
	quit()
