class_name DollFigure
extends SubViewport
## The figure behind the paper doll's slots (UI_STYLE_SHEET "Paper doll slots"): the masked Leechwright, rendered live
## from the hero's own model (assets/art/hero/leechwright.glb, dressed like the Player does: the porcelain mask and the
## near-black inner hood) in its idle clip, on a transparent background. The inventory draws this viewport's texture
## dimmed behind the slots, so it is backdrop only, never a slot and never covering one. A PNG at
## assets/ui/doll_figure.png replaces the render (InventoryView checks it first); with no model (headless runs,
## stand-in heroes) the inventory draws a plain silhouette instead.

const OVERRIDE := "res://assets/ui/doll_figure.png"
## The part of the figure shown, as fractions of its height H from the feet: the top of the view at 1.07 H puts the
## head in the helm box, and 0.62 H of it fills the panel (head to hips: the legs run off the panel's foot, as in PoE).
const VIEW_TOP := 1.07
const VIEW_SPAN := 0.62

var model: Node3D
var ready_ok := false

## Builds the scene for `scene` (the hero's model) at `px` pixels. Returns false if it has no meshes.
func build(scene: PackedScene, px: Vector2i) -> bool:
	size = px
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	if scene == null:
		return false
	model = scene.instantiate() as Node3D
	if model == null:
		return false
	add_child(model)
	_dress()
	var box := _bounds()
	if box.size.y <= 0.01:
		return false
	var h := box.size.y
	var foot := box.position.y
	var players := model.find_children("*", "AnimationPlayer")
	if players.size() > 0:
		var ap := players[0] as AnimationPlayer
		if ap.has_animation(&"idle"):
			ap.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
			ap.play(&"idle")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = VIEW_SPAN * h
	var cy := foot + (VIEW_TOP - VIEW_SPAN * 0.5) * h
	var cx := box.get_center().x
	# The model faces +Z (the Player turns it to face its move); look at its front, slightly from the left.
	add_child(cam)
	cam.look_at_from_position(Vector3(cx, cy, box.get_center().z + 6.0), Vector3(cx, cy, box.get_center().z), Vector3.UP)
	cam.current = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.32, 0.4, 0.46)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	# The hearth behind and below the figure (warm rim), a cold key from the front (the AD's three tones).
	var key := DirectionalLight3D.new()
	key.light_color = Color(0.72, 0.84, 0.95)
	key.light_energy = 0.9
	key.rotation_degrees = Vector3(-25, 20, 0)
	add_child(key)
	var warm := OmniLight3D.new()
	warm.light_color = Color(0.95, 0.55, 0.25)
	warm.light_energy = 2.5
	warm.omni_range = h * 2.0
	warm.position = Vector3(cx, foot + h * 0.45, box.get_center().z - 1.2)
	add_child(warm)
	ready_ok = true
	return true

func set_live(on: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if on and ready_ok else SubViewport.UPDATE_DISABLED

func _dress() -> void:
	for n in model.find_children("*", "MeshInstance3D"):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and m.resource_name == "hood_inner":
				mi.set_surface_override_material(i, Player.hood_inner_material())
			elif m and m.resource_name == "mask" and m is StandardMaterial3D:
				mi.set_surface_override_material(i, Player.mask_material(m as StandardMaterial3D))

func _bounds() -> AABB:
	var box := AABB()
	var first := true
	for n in model.find_children("*", "MeshInstance3D"):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var b := mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
