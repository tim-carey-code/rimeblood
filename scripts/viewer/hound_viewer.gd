class_name HoundViewer
extends Node3D
## M3's boss clip review (GAME_PLAN §7: "the owner checks every clip by eye"): the Sledge-Hound
## (assets/art/hound/sledge_hound.glb, made by tools/art/build_hound.py) under a night key light with the hero
## beside it for scale. One key per clip; the d-pad or arrows step through them; A or Enter replays. Clips that end
## (bite, hit, death, pounce, the chain lash) replay after a short pause. No AI, no fight (M4).
##   tools/play.sh hound

const HOUND := "res://assets/art/hound/sledge_hound.glb"
const HERO := "res://assets/art/hero/leechwright.glb"
## [clip, how it is made]. The last is code-driven (§7's fallback): the bite clip plus a code-swung chain.
const CLIPS := [
	[&"idle", "library clip (Quaternius Wolf: Idle)"],
	[&"run", "library clip (Wolf: Gallop)"],
	[&"walk", "library clip (Wolf: Walk)"],
	[&"bite", "library clip (Wolf: Attack)"],
	[&"hit", "library clip (Wolf: Idle_HitReact1)"],
	[&"death", "library clip (Wolf: Death)"],
	[&"pounce", "library clip (Wolf: Gallop_Jump)"],
	[&"chain_lash", "code-driven: the bite clip + a code-swung chain (tell 0.9 s, 120° sweep)"],
]
const LOOPED := [&"idle", &"run", &"walk"]
const PAUSE := 0.8           ## s between replays of a clip that ends

var hound: Node3D
var hero: Node3D
var anim: AnimationPlayer
var skeleton: Skeleton3D
var lash: ChainLash
var camera: Camera3D
var label: Label
var current := 0
var plays := 0               ## how many times the current clip has started (tests)
var orbit_speed := 0.12      ## rad/s round the hound (the capture sets 0 and a fixed angle)
var orbit := 0.0
var tour := false            ## `-- tour`: step through every clip by itself (the review clip is recorded this way)
var _tour_t := 0.0
var _wait := -1.0

func _ready() -> void:
	tour = "tour" in OS.get_cmdline_user_args()
	_build_stage()
	hound = (load(HOUND) as PackedScene).instantiate()
	hound.name = "SledgeHound"
	add_child(hound)
	anim = hound.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = hound.find_children("*", "Skeleton3D", true, false)[0]
	for c: StringName in LOOPED:
		anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	anim.animation_finished.connect(_on_finished)
	lash = ChainLash.new()
	lash.name = "ChainLash"
	add_child(lash)
	lash.setup(hound, anim)
	lash.finished.connect(_on_finished.bind(&"chain_lash"))
	hero = (load(HERO) as PackedScene).instantiate()
	hero.name = "HeroForScale"
	hero.position = Vector3(-3.0, 0, -2.2)
	hero.rotation.y = deg_to_rad(60)
	add_child(hero)
	var hap: AnimationPlayer = hero.find_children("*", "AnimationPlayer", true, false)[0]
	hap.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	hap.play(&"idle")
	for n in hero.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and m.resource_name == "hood_inner":
				mi.set_surface_override_material(i, Player.hood_inner_material())
	_build_ui()
	select(0)

func clip_count() -> int:
	return CLIPS.size()

func clip_name(i: int) -> StringName:
	return CLIPS[i][0]

func select(i: int) -> void:
	current = posmod(i, CLIPS.size())
	plays = 0
	_start()

func _start() -> void:
	_wait = -1.0
	plays += 1
	var c: StringName = CLIPS[current][0]
	if c == &"chain_lash":
		anim.play(&"idle", 0.2)
		lash.play()
	else:
		anim.play(c, 0.15)
		anim.seek(0.0, true)
	_update_label()

func _on_finished(c: StringName) -> void:
	if c == CLIPS[current][0]:
		_wait = PAUSE

func _process(delta: float) -> void:
	if _wait >= 0.0:
		_wait -= delta
		if _wait < 0.0:
			_start()
	if tour:
		_tour_t += delta
		var c: StringName = CLIPS[current][0]
		var span := 5.0 if c in LOOPED else (ChainLash.length() if c == &"chain_lash" else anim.get_animation(c).length) * 2.0 + PAUSE * 2.0
		if _tour_t > span:
			_tour_t = 0.0
			if current == CLIPS.size() - 1:
				get_tree().quit()
				return
			select(current + 1)
	orbit += delta * orbit_speed
	var d := Vector3(sin(orbit) * 9.5, 4.2, cos(orbit) * 9.5)
	camera.position = d + Vector3(0, 0, 0.6)
	camera.look_at(Vector3(0, 1.2, 0.6), Vector3.UP)

func _unhandled_input(e: InputEvent) -> void:
	for k in CLIPS.size():
		if e.is_action_pressed("viewer_clip_%d" % (k + 1)):
			select(k)
			return
	if e.is_action_pressed("viewer_next"):
		select(current + 1)
	elif e.is_action_pressed("viewer_prev"):
		select(current - 1)
	elif e.is_action_pressed("viewer_replay"):
		select(current)

func _update_label() -> void:
	if label == null:
		return
	var lines := PackedStringArray()
	for k in CLIPS.size():
		lines.append("%s %d  %s" % [">" if k == current else " ", k + 1, String(CLIPS[k][0])])
	var c: StringName = CLIPS[current][0]
	var length := ChainLash.length() if c == &"chain_lash" else anim.get_animation(c).length
	label.text = "Sledge-Hound clips: keys 1-%d, or the d-pad / arrows; A / Enter replays\n\n%s\n\n%s, %.2f s\n%s" % [
		CLIPS.size(), "\n".join(lines), String(c), length, CLIPS[current][1]]

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	label = Label.new()
	label.position = Vector2(24, 20)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 6)
	layer.add_child(label)

func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0b0f17")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.38, 0.5)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.7, 0.8, 1.0)
	moon.light_energy = 1.3
	moon.shadow_enabled = true
	moon.rotation = Vector3(deg_to_rad(-50), deg_to_rad(35), 0)
	add_child(moon)
	var fire := OmniLight3D.new()
	fire.light_color = Color("#ff8a2a")
	fire.light_energy = 2.5
	fire.omni_range = 9.0
	fire.position = Vector3(-3.5, 1.2, 3.0)
	add_child(fire)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#c9d4e3") * 0.55
	gm.roughness = 0.95
	ground.material_override = gm
	add_child(ground)
	camera = Camera3D.new()
	camera.fov = 50.0
	camera.current = true
	add_child(camera)
