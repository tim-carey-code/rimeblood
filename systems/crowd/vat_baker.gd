@tool
class_name VatBaker
extends RefCounted
## Bakes a skinned, animated model into vertex-animation textures (CPU skinning, sampled at `fps`).
## Used offline by tools/bake_vat.gd; needs the model inside the scene tree while it samples.

## `model` must be in the tree. Returns null if the model has no skinned parts or animations.
static func bake(model: Node3D, anims: Array[StringName], fps: float, source: String) -> VatData:
	var parts := ModelPrep.skinned_parts(model)
	var players := model.find_children("*", "AnimationPlayer")
	if parts.is_empty() or players.is_empty():
		return null
	var ap: AnimationPlayer = players[0]
	var skel := parts[0].get_parent() as Skeleton3D
	var skin := parts[0].skin
	var to_model := model.global_transform.affine_inverse() * skel.global_transform
	# One static surface with every part, in a fixed order; the texture columns follow it.
	var list: Array = []
	for p in parts:
		for s in p.mesh.get_surface_count():
			list.append([p.mesh, s])
	var arrays := ModelPrep.concat_surfaces(list)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var n := verts.size()
	var per := bones.size() / n
	# Bind index -> skeleton bone index.
	var bind_bone := PackedInt32Array()
	for i in skin.get_bind_count():
		var b := skin.get_bind_bone(i)
		if b < 0:
			b = skel.find_bone(skin.get_bind_name(i))
		bind_bone.append(b)
	# Frames per clip.
	var clips := {}
	var rows := 0
	var counts: Array[int] = []
	for a in anims:
		var alen := ap.get_animation(a).length
		var c := maxi(1, int(round(alen * fps)))
		clips[String(a)] = Vector2i(rows, c)
		counts.append(c)
		rows += c
	var pos_img := Image.create_empty(n, rows, false, Image.FORMAT_RGBAF)
	var nrm_img := Image.create_empty(n, rows, false, Image.FORMAT_RGBAF)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var row := 0
	for ai in anims.size():
		ap.play(anims[ai])
		for f in counts[ai]:
			ap.seek(float(f) / fps, true)
			var mats: Array[Transform3D] = []
			for i in bind_bone.size():
				mats.append(to_model * skel.get_bone_global_pose(bind_bone[i]) * skin.get_bind_pose(i))
			for v in n:
				var p := Vector3.ZERO
				var nn := Vector3.ZERO
				for k in per:
					var w := weights[v * per + k]
					if w <= 0.0:
						continue
					var m := mats[bones[v * per + k]]
					p += (m * verts[v]) * w
					nn += (m.basis * norms[v]) * w
				pos_img.set_pixel(v, row, Color(p.x, p.y, p.z, 1.0))
				nn = nn.normalized()
				nrm_img.set_pixel(v, row, Color(nn.x, nn.y, nn.z, 0.0))
			row += 1
	pos_img.convert(Image.FORMAT_RGBAH)
	nrm_img.convert(Image.FORMAT_RGBAH)
	var mesh := ArrayMesh.new()
	var static_arrays := []
	static_arrays.resize(Mesh.ARRAY_MAX)
	for c in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		static_arrays[c] = arrays[c]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, static_arrays)
	# The animated extent is bigger than the rest pose; give the culler room.
	mesh.custom_aabb = AABB(Vector3(-1.5, -0.2, -1.5), Vector3(3.0, 3.0, 3.0))
	var data := VatData.new()
	data.mesh = mesh
	data.pos_tex = ImageTexture.create_from_image(pos_img)
	data.nrm_tex = ImageTexture.create_from_image(nrm_img)
	var mat := parts[0].get_active_material(0)
	if mat is BaseMaterial3D:
		data.albedo = (mat as BaseMaterial3D).albedo_texture
	data.fps = fps
	data.clips = clips
	data.vertex_count = n
	data.source = source
	return data
