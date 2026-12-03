extends SceneTree
## The night look's glowing eyes for a creature whose eyes are painted into its texture (the Meshy Leeched), not a mesh
## of their own (the KayKit minion's eyes are a texture cell: enemy_night.gdshader's eye_cell). For each creature in
## tools/art/creatures.json with an "eyes" entry, rasterises the rest-pose face into UV space and writes a mask
## (assets/art/creatures/<id>_eyes.png, white = eye, a soft disc of "radius" metres round each centre on front-facing
## triangles) that EnemyDef.eye_mask hands the shader. Deterministic: a rerun on an unchanged model is byte-identical.
## Run after the creature or its "eyes" change, then --import:
##   godot --headless --audio-driver Dummy --path . -s res://tools/bake_eye_mask.gd

const CREATURES := "res://tools/art/creatures.json"

var _done := false

func _process(_d: float) -> bool:
	if _done:
		return true
	_done = true
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CREATURES))
	for c: Dictionary in cfg.creatures:
		if c.has("eyes"):
			_bake(c, "res://assets/art/%s/" % cfg.out_dir)
	quit()
	return true

func _bake(c: Dictionary, dir: String) -> void:
	var model: Node3D = load(dir + "%s.glb" % c.id).instantiate()
	root.add_child(model)
	var mi: MeshInstance3D = model.find_children("*", "MeshInstance3D")[0]
	# The mesh's own transform up to the model root (the bind pose is the rest pose: Meshy's rig is applied as-is).
	var acc := Transform3D()
	var nd: Node = mi
	while nd != model:
		acc = (nd as Node3D).transform * acc
		nd = nd.get_parent()
	var eyes: Dictionary = c.eyes
	var px := int(eyes.px)
	var r := float(eyes.radius)
	var min_z := float(eyes.min_z)
	var centres: Array[Vector2] = []
	for e: Array in eyes.centres:
		centres.append(Vector2(float(e[0]), float(e[1])))
	var mask := PackedFloat32Array()
	mask.resize(px * px)
	var lit := 0
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var p0 := acc * v[idx[t]]
			var p1 := acc * v[idx[t + 1]]
			var p2 := acc * v[idx[t + 2]]
			var n := (p1 - p0).cross(p2 - p0)
			# Front-facing (either winding: only the facing axis matters), on the face's front, near an eye.
			if absf(n.normalized().z) < 0.3 or minf(p0.z, minf(p1.z, p2.z)) < min_z:
				continue
			var near := false
			for e in centres:
				for p in [p0, p1, p2]:
					if Vector2(p.x, p.y).distance_to(e) < r * 2.5:
						near = true
			if not near:
				continue
			var a := uv[idx[t]] * px
			var b := uv[idx[t + 1]] * px
			var cc := uv[idx[t + 2]] * px
			var lo := Vector2i(floori(minf(a.x, minf(b.x, cc.x))) - 1, floori(minf(a.y, minf(b.y, cc.y))) - 1)
			var hi := Vector2i(ceili(maxf(a.x, maxf(b.x, cc.x))) + 1, ceili(maxf(a.y, maxf(b.y, cc.y))) + 1)
			var den := (b.y - cc.y) * (a.x - cc.x) + (cc.x - b.x) * (a.y - cc.y)
			if absf(den) < 1e-9:
				continue
			for y in range(maxi(lo.y, 0), mini(hi.y, px - 1) + 1):
				for x in range(maxi(lo.x, 0), mini(hi.x, px - 1) + 1):
					var q := Vector2(x + 0.5, y + 0.5)
					var w0 := ((b.y - cc.y) * (q.x - cc.x) + (cc.x - b.x) * (q.y - cc.y)) / den
					var w1 := ((cc.y - a.y) * (q.x - cc.x) + (a.x - cc.x) * (q.y - cc.y)) / den
					var w2 := 1.0 - w0 - w1
					# A texel whose centre sits just outside still counts (half a texel), so the seams do not show; no more, or it bleeds into a neighbouring island.
					var m := 0.5 / maxf(1.0, (hi - lo).length())
					if w0 < -m or w1 < -m or w2 < -m:
						continue
					var p3 := p0 * w0 + p1 * w1 + p2 * w2
					var best := 1e9
					for e in centres:
						best = minf(best, Vector2(p3.x, p3.y).distance_to(e))
					var val := 1.0 - smoothstep(r * 0.55, r, best)
					if val > mask[y * px + x]:
						if mask[y * px + x] == 0.0:
							lit += 1
						mask[y * px + x] = val
	model.queue_free()
	var img := Image.create(px, px, false, Image.FORMAT_L8)
	for y in px:
		for x in px:
			img.set_pixel(x, y, Color(mask[y * px + x], mask[y * px + x], mask[y * px + x]))
	var out := dir + "%s_eyes.png" % c.id
	img.save_png(out)
	print("bake_eye_mask: wrote %s (%d texels lit)" % [out, lit])
