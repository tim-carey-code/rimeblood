class_name EventMarkers
extends Node3D
## World events (owner-approved plan, 2026-12-03): what a running event shows in the world. A faint ember ring on the
## ground for the event's circle; over each target a marker (a diamond and, where it says something, a word) and a
## bar; and the Rime-Callers' re-seal beam. Colours: pale blue = waiting, ember = in progress, green = done or an ally,
## flashing red = under threat, grey-red = an ally down. ZoneEvents drives it every frame and frees it at the end.
## Looks only: nothing here has a collider or touches a rule.

const COLORS := {
	"wait": Color(0.62, 0.82, 1.0), "work": Color(1.0, 0.62, 0.22), "done": Color(0.45, 0.85, 0.55),
	"ally": Color(0.45, 0.85, 0.55), "threat": Color(1.0, 0.25, 0.2), "down": Color(0.85, 0.4, 0.35),
}
const BAR_W := 1.1                    ## m
const BAR_H := 0.12

var _ring: MeshInstance3D
var _marks := {}                      ## index -> {root, icon, word, bar_bg, bar, bar_mesh}
var _beam: MeshInstance3D
var _t := 0.0
var shown := {}                       ## index -> state (tests)

func _process(delta: float) -> void:
	_t += delta

## The event's circle on the ground round `at`.
func ring(at: Vector3, radius: float) -> void:
	if _ring == null:
		_ring = MeshInstance3D.new()
		_ring.name = "Ring"
		var m := TorusMesh.new()
		m.rings = 64
		m.ring_segments = 4
		_ring.mesh = m
		_ring.material_override = _unshaded(Color(1.0, 0.55, 0.2, 0.35), true)
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
	var tm := _ring.mesh as TorusMesh
	tm.inner_radius = maxf(0.5, radius - 0.12)
	tm.outer_radius = radius + 0.12
	_ring.global_position = at + Vector3(0, 0.08, 0)
	_ring.scale = Vector3(1, 0.15, 1)

## The marker over target `i` at `at`: `state` (COLORS' keys), `fill` (0..1, or < 0 for no bar), `word` ("" for none).
func target(i: int, at: Vector3, state: String, fill: float, word: String) -> void:
	var mk: Dictionary = _marks.get(i, {})
	if mk.is_empty():
		mk = _make(i)
		_marks[i] = mk
	var root: Node3D = mk.root
	root.visible = true
	root.global_position = at
	shown[i] = state
	var col: Color = COLORS.get(state, Color.WHITE)
	if state == "threat":
		col.a = 0.45 + 0.55 * absf(sin(_t * 9.0))
	var icon: Label3D = mk.icon
	icon.modulate = col
	icon.text = "◆" if state != "done" else "✓"
	var w: Label3D = mk.word
	w.text = word
	w.modulate = Color(col, 1.0)
	w.visible = word != ""
	var show_bar := fill >= 0.0
	(mk.bar_bg as Node3D).visible = show_bar
	(mk.bar as Node3D).visible = show_bar
	if show_bar:
		var f := clampf(fill, 0.0, 1.0)
		var q: QuadMesh = mk.bar_mesh
		q.size = Vector2(maxf(0.001, BAR_W * f), BAR_H)
		q.center_offset = Vector3(-BAR_W * 0.5 + BAR_W * f * 0.5, 0, 0.001)
		((mk.bar as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(COLORS.get(state, Color.WHITE), 0.95)

func hide_target(i: int) -> void:
	if _marks.has(i):
		(_marks[i].root as Node3D).visible = false
	shown.erase(i)

func _make(i: int) -> Dictionary:
	var root := Node3D.new()
	root.name = "Mark%d" % i
	add_child(root)
	var icon := _label(56)
	icon.name = "Icon"
	root.add_child(icon)
	var word := _label(30)
	word.name = "Word"
	word.position = Vector3(0, 0.42, 0)
	root.add_child(word)
	var bg := MeshInstance3D.new()
	bg.name = "BarBack"
	var bq := QuadMesh.new()
	bq.size = Vector2(BAR_W + 0.06, BAR_H + 0.06)
	bg.mesh = bq
	bg.material_override = _unshaded(Color(0.05, 0.07, 0.09, 0.8), false, true)
	bg.position = Vector3(0, -0.32, 0)
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bg)
	var bar := MeshInstance3D.new()
	bar.name = "Bar"
	var q := QuadMesh.new()
	bar.mesh = q
	bar.material_override = _unshaded(Color(1, 1, 1, 0.95), false, true)
	bar.position = Vector3(0, -0.32, 0)
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bar)
	return {"root": root, "icon": icon, "word": word, "bar_bg": bg, "bar": bar, "bar_mesh": q}

func _label(size: int) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.pixel_size = 0.006
	l.font_size = size
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.render_priority = 2
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return l

## The re-seal beam from `from` to `to`, brighter as it nears landing (`share` 0..1).
func beam(from: Vector3, to: Vector3, share: float) -> void:
	if _beam == null:
		_beam = MeshInstance3D.new()
		_beam.name = "Beam"
		var cm := CylinderMesh.new()
		cm.top_radius = 0.07
		cm.bottom_radius = 0.07
		cm.height = 1.0
		cm.radial_segments = 8
		cm.rings = 1
		_beam.mesh = cm
		_beam.material_override = _unshaded(Color(0.55, 0.85, 1.0, 0.7), true)
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_beam)
	var d := to - from
	var len := d.length()
	if len < 0.05:
		_beam.visible = false
		return
	_beam.visible = true
	var mid := (from + to) * 0.5
	var up := d / len
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up).normalized()
	var w := 0.6 + 1.6 * share + 0.3 * sin(_t * 30.0)
	_beam.global_transform = Transform3D(Basis(side * w, up * len, fwd * w), mid)
	(_beam.material_override as StandardMaterial3D).albedo_color = Color(0.55, 0.85, 1.0, 0.45 + 0.5 * share)

func beam_off() -> void:
	if _beam:
		_beam.visible = false

func beam_shown() -> bool:
	return _beam != null and _beam.visible

func _unshaded(c: Color, additive: bool, billboard := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = billboard
	m.render_priority = 1 if billboard else 0
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return m
