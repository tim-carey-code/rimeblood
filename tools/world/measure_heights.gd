extends SceneTree
## Prints the standing height (metres, bind pose, at the scale the game uses) of the hero, the town's people, every
## enemy family and the town's doors, so a new model (the Meshy hero) can be checked against the scale in
## docs/planning/ART_DIRECTION.md ("Scale"). Run: godot --headless --audio-driver Dummy --path . -s res://tools/world/measure_heights.gd
## Read-only; `-s` cannot name autoloads, so the numbers it needs are read from the files the game reads.

func _initialize() -> void:
	var rows: Array = []
	var hs := _number_in("res://scenes/player/player.tscn", "model_scale = ([0-9.]+)", 1.0)
	rows.append(["hero (Leechwright)", _height("res://assets/art/hero/leechwright.glb", hs), hs])
	var npc_scale := _number_in("res://systems/tuning.gd", "var npc_model_scale := ([0-9.]+)", 2.4)
	rows.append(["town NPC (Brannoc, Tova, Hessa, Edda)", _height("res://assets/characters/kenney_mini/character-female-a.glb", npc_scale), npc_scale])
	var dir := DirAccess.open("res://data/enemies")
	for f in dir.get_files():
		if not f.ends_with(".tres"):
			continue
		var def := load("res://data/enemies/" + f)
		var sc = def.get("model_scene")
		if sc == null:
			continue
		var s: float = def.get("model_scale")
		rows.append(["enemy " + f.get_basename(), _height((sc as PackedScene).resource_path, s), s])
	for piece in ["town/wall-door", "town/wall-wood-door"]:
		rows.append(["house wall with door (" + piece + ", one storey)", _height("res://assets/props/kenney_town/" + piece.get_file() + ".glb", 2.6), 2.6])
	rows.append(["cellar door hatch (box)", 2.2, 1.0])
	for r in rows:
		print("%-48s %6.2f m   (scale %.2f)" % [r[0], r[1], r[2]])
	quit()

## The model's height above its lowest point at scale `s`, from its meshes' bind-pose bounds.
func _height(path: String, s: float) -> float:
	if not ResourceLoader.exists(path):
		return -1.0
	var root: Node3D = (load(path) as PackedScene).instantiate()
	var lo := INF
	var hi := -INF
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var xf := _to_root(mi, root)
		var box := xf * mi.mesh.get_aabb()
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.end.y)
	root.free()
	return (hi - lo) * s

func _to_root(n: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf

## The first number `pattern` captures in a file's text (autoload-free), or the fallback.
func _number_in(path: String, pattern: String, fallback: float) -> float:
	var m := RegEx.create_from_string(pattern).search(FileAccess.get_file_as_string(path))
	return float(m.get_string(1)) if m else fallback
