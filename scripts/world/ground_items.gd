class_name GroundItems
extends Node3D
## Drops on the ground (GAME_PLAN.md §6 step 7): a small warm-coloured shape, a label in the quality's colour,
## and the loot filter's beam and sound. Gold and potions are picked up by walking over them (§4.1, PROPOSED);
## everything else by A next to it or a click on it or its label. Labels toggle with View / Back (Alt shows
## them while they are off). The oldest drops fade past a cap so a long farm stays cheap.

const CAP := 150
const LABEL_HEIGHT := 0.55
const BEAM_HEIGHT := 7.0
const BEAM_COLOURS := {"rare": Color(1.0, 0.95, 0.35), "unique": Color(0.85, 0.7, 0.4), "set": Color(0.3, 0.95, 0.3),
	"cinder": Color(1.0, 0.45, 0.2), "frozen": Color(0.55, 0.8, 1.0)}
const SOUND_IDS := ["plain", "socketed", "magic", "rare", "unique", "cinder", "gem", "gold", "potion", "frozen"]
## M2 night look: labels are drawn on the screen (scripts/ui/label_overlay.gd), above the fog, the grade and the
## bloom, so rarity colours stay exact; the 3D labels stay (positions, clicks, the tests) on a render layer the
## camera leaves out.
const SCREEN_LABEL_LAYER := 1 << 19

var night := false                  ## M2: labels on the screen, beams drawn without fog
var hero_level := 1
var preset := "default"
var labels_on := true
var sounds := true
var drops := 0                      ## drops made (bench and tests)
var sound_log: Array[String] = []   ## sounds asked for, newest last (tests read it; capped)
var _entries: Array[Dictionary] = []   ## {item, gold, pos, node, label, beam, decision}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _beam_mesh: CylinderMesh
var _beam_mats := {}
var _shape_cache := {}
var _highlight: Dictionary = {}

func _ready() -> void:
	# With the dummy audio driver (every test, bench and capture run) nothing can be heard, and under
	# --fixed-fps the dummy driver never reaps a finished playback (reported as a leak at exit): log the sound
	# the filter chose, but do not play it.
	if AudioServer.get_driver_name() == "Dummy":
		sounds = false
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"                  # Options: the Effects volume (systems/settings.gd)
		add_child(p)
		_players.append(p)
	_beam_mesh = CylinderMesh.new()
	_beam_mesh.top_radius = 0.035
	_beam_mesh.bottom_radius = 0.09
	_beam_mesh.height = BEAM_HEIGHT
	_beam_mesh.radial_segments = 6
	_beam_mesh.rings = 1

## A sound still playing when the game quits would hold its stream past exit: stop them first.
func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null

func entries() -> Array[Dictionary]:
	return _entries

func count() -> int:
	return _entries.size()

func shown_count() -> int:
	var n := 0
	for e in _entries:
		if e.decision.show:
			n += 1
	return n

## Drops an item (or a pile of gold: item null, gold > 0) at `pos`. Returns the entry.
## `by_hand`: the hero dropped it (the inventory): never faded by the cap, always shown (M4a owner playtest).
func drop(it: Item, gold: int, pos: Vector3, with_sound := true, by_hand := false) -> Dictionary:
	drops += 1
	if _entries.size() >= CAP:
		# The oldest drop fades, never one the hero put down himself (he may have more than CAP of those: kept).
		for i in _entries.size():
			if not _entries[i].get("by_hand", false):
				_free_entry(_entries[i])
				_entries.remove_at(i)
				break
	var e := {"item": it, "gold": gold, "pos": pos, "node": null, "label": null, "beam": null, "decision": {}, "by_hand": by_hand}
	var n := Node3D.new()
	n.name = "Drop"
	add_child(n)
	n.global_position = pos
	var mi := MeshInstance3D.new()
	var shape := _shape(it, gold)
	mi.mesh = shape[0]
	mi.material_override = shape[1]
	mi.position = Vector3(0, 0.08, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0009
	l.font_size = 26
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.position = Vector3(0, LABEL_HEIGHT, 0)
	l.render_priority = 2
	l.text = label_text(it, gold)
	l.layers = SCREEN_LABEL_LAYER if night else GameWorld.SIGN_LAYER
	n.add_child(l)
	e.node = n
	e.label = l
	_entries.append(e)
	_apply(e)
	if with_sound and e.decision.show and str(e.decision.sound) != "":
		play(str(e.decision.sound))
	return e

static func label_text(it: Item, gold: int) -> String:
	if it == null:
		return GameData.text("item_gold") % gold
	var t := it.display_name()
	var sl := it.second_line()
	return t + ("\n" + sl if sl != "" else "")

func _apply(e: Dictionary) -> void:
	e.decision = LootFilter.decide(preset, e.item, hero_level, int(e.gold))
	if e.get("by_hand", false) and not e.decision.show:
		e.decision = e.decision.duplicate()
		e.decision.show = true
	var show: bool = e.decision.show
	(e.node as Node3D).visible = show
	var l: Label3D = e.label
	l.modulate = e.decision.colour
	l.visible = show and labels_on
	var beam_id: String = e.decision.beam
	if show and beam_id != "":
		if e.beam == null:
			var b := MeshInstance3D.new()
			b.mesh = _beam_mesh
			b.material_override = _beam_mat(beam_id)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.position = Vector3(0, BEAM_HEIGHT * 0.5, 0)
			(e.node as Node3D).add_child(b)
			e.beam = b
	elif e.beam:
		(e.beam as Node).queue_free()
		e.beam = null

func _beam_mat(id: String) -> StandardMaterial3D:
	if not _beam_mats.has(id):
		var m := StandardMaterial3D.new()
		var c: Color = BEAM_COLOURS.get(id, Color.WHITE)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(c.r, c.g, c.b, 0.45)
		if night:
			m.disable_fog = true                 # §9: beams draw above the fog
			m.albedo_color = Color(c.r, c.g, c.b, 0.6)
		_beam_mats[id] = m
	return _beam_mats[id]

## Shapes on the ground: warm browns, bone, rust and iron; colour by kind, never by quality (the label carries it).
func _shape(it: Item, gold: int) -> Array:
	var key := "gold" if it == null else (it.kind if it.kind != "equip" else str(it.base().get("mesh_id", "x")))
	if _shape_cache.has(key):
		return _shape_cache[key]
	var mesh: Mesh
	var col := Color(0.45, 0.35, 0.25)
	var glow := false
	match key:
		"gold":
			var c := CylinderMesh.new()
			c.top_radius = 0.14; c.bottom_radius = 0.16; c.height = 0.06
			mesh = c; col = Color(0.75, 0.6, 0.3)
		"cinder":
			var s := SphereMesh.new()
			s.radius = 0.09; s.height = 0.16; s.radial_segments = 6; s.rings = 3
			mesh = s; col = Color(0.9, 0.35, 0.12); glow = true
		"gem":
			var s := SphereMesh.new()
			s.radius = 0.08; s.height = 0.16; s.radial_segments = 4; s.rings = 2
			mesh = s; col = Color(0.75, 0.25, 0.2)
		"potion", "tinder":
			var c := CylinderMesh.new()
			c.top_radius = 0.06; c.bottom_radius = 0.09; c.height = 0.22
			mesh = c; col = Color(0.6, 0.12, 0.12) if key == "potion" else Color(0.5, 0.38, 0.22)
		"frozen":
			var b := BoxMesh.new()
			b.size = Vector3(0.4, 0.3, 0.4)
			mesh = b; col = Color(0.65, 0.78, 0.9)
		_:
			var b := BoxMesh.new()
			b.size = Vector3(0.45, 0.08, 0.22)
			mesh = b; col = Color(0.5, 0.4, 0.3) if key in ["coat", "hood", "mittens", "boots", "belt"] else Color(0.55, 0.52, 0.5)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.7
	if glow:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.5
	_shape_cache[key] = [mesh, m]
	return _shape_cache[key]

func play(id: String) -> void:
	sound_log.append(id)
	if sound_log.size() > 64:
		sound_log.remove_at(0)
	if not sounds or _players.is_empty():
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	if SoundBank.prepare(p, "drop_" + id):    # a slot: the owner's file in assets/audio/sfx/, else the stand-in
		p.play()

## Applies the filter and labels again (after a preset change, a level-up or a label toggle).
func refilter() -> void:
	for e in _entries:
		_apply(e)

func set_labels(on: bool) -> void:
	if on == labels_on:
		return
	labels_on = on
	for e in _entries:
		(e.label as Label3D).visible = on and bool(e.decision.show)

## The nearest shown drop within `radius` of `p` (gold and potions included), or {}.
func nearest(p: Vector3, radius: float, include_auto := true) -> Dictionary:
	var best := {}
	var best_d := radius * radius
	for e in _entries:
		if not e.decision.show:
			continue
		if not include_auto and is_auto(e):
			continue
		var d := Vector2(e.pos.x - p.x, e.pos.z - p.z).length_squared()
		if d <= best_d:
			best_d = d
			best = e
	return best

static func is_auto(e: Dictionary) -> bool:
	return e.item == null or (e.item as Item).kind == "potion"

## The drop whose label (or ground spot) is under a screen point, or {}.
func at_screen(cam: Camera3D, screen_pos: Vector2, ground: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for e in _entries:
		if not e.decision.show:
			continue
		var gd := Vector2(e.pos.x - ground.x, e.pos.z - ground.z).length()
		var hit := gd <= 0.7
		if not hit and labels_on and cam and not cam.is_position_behind(e.pos + Vector3(0, LABEL_HEIGHT, 0)):
			var sp := cam.unproject_position(e.pos + Vector3(0, LABEL_HEIGHT, 0))
			var w := 9.0 * (e.label as Label3D).text.get_slice("\n", 0).length() + 16.0
			hit = absf(screen_pos.x - sp.x) <= w * 0.5 and absf(screen_pos.y - sp.y) <= 22.0
		if hit and gd < best_d:
			best_d = gd
			best = e
	return best

func remove_entry(e: Dictionary) -> void:
	var i := _entries.find(e)
	if i >= 0:
		_entries.remove_at(i)
	_free_entry(e)
	if _highlight == e:
		_highlight = {}

func _free_entry(e: Dictionary) -> void:
	if e.node and is_instance_valid(e.node):
		(e.node as Node).queue_free()

func clear() -> void:
	for e in _entries:
		_free_entry(e)
	_entries.clear()
	_highlight = {}

## The drop A would pick up gets a bigger label (the "highlighted" item of plan §3).
func set_highlight(e: Dictionary) -> void:
	if _highlight == e:
		return
	if not _highlight.is_empty() and _highlight.label and is_instance_valid(_highlight.label):
		(_highlight.label as Label3D).font_size = 26
	_highlight = e
	if not e.is_empty():
		(e.label as Label3D).font_size = 34

func highlighted() -> Dictionary:
	return _highlight
