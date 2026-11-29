class_name ChainLash
extends Node3D
## The Sledge-Hound's Chain Lash, code-driven (GAME_PLAN §7, "Boss animation budget": "Lash: bite clip + a
## code-swung chain"). The chain hangs from the harness ring (the model's socket_chain bone). The move: the tell
## (0.9 s: the chain is drawn back and glows), the sweep (the bite clip whips the head while the chain swings 120°
## through the front at full reach), the recovery (the chain drops and is dragged back). Visual only: M4's fight
## adds the hit test (`in_arc()` is its shape). Links are pooled meshes laid along a computed curve every frame.

signal finished

const TELL := 0.9
const SWEEP := 0.45
const RECOVER := 0.75
const ARC_DEG := 120.0
const LINKS := 18
const REACH := 6.5          ## m from the ring to the chain's end at full swing
const REST_LEN := 2.6       ## the chain's length lying slack behind the hound

var hound: Node3D           ## the hound model's root (faces +Z)
var skeleton: Skeleton3D
var anim: AnimationPlayer
var bite_clip := &"bite"
var t := -1.0               ## time into the move (-1: idle, the chain hangs slack)
var phase := "idle"         ## idle, tell, sweep, recover
var swept_deg := 0.0        ## how far the chain's end has turned in this move's sweep (tests)
var _links: Array[MeshInstance3D] = []
var _mat: StandardMaterial3D
var _bone := -1
var _last_tip_angle := 0.0

func setup(model: Node3D, ap: AnimationPlayer) -> void:
	hound = model
	anim = ap
	var found := model.find_children("*", "Skeleton3D", true, false)
	skeleton = found[0] if found.size() > 0 else null
	_bone = skeleton.find_bone("socket_chain") if skeleton else -1
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.22, 0.22, 0.24)
	_mat.metallic = 0.8
	_mat.roughness = 0.35
	_mat.emission_enabled = true
	_mat.emission = Color(0.55, 0.85, 1.0)
	_mat.emission_energy_multiplier = 0.0
	var link := TorusMesh.new()
	link.inner_radius = 0.05
	link.outer_radius = 0.11
	link.rings = 8
	link.ring_segments = 6
	for i in LINKS:
		var mi := MeshInstance3D.new()
		mi.mesh = link
		mi.material_override = _mat
		mi.name = "Link%d" % i
		add_child(mi)
		_links.append(mi)
	top_level = true
	_layout(0.0)

func play() -> void:
	t = 0.0
	phase = "tell"
	swept_deg = 0.0
	_last_tip_angle = _tip_angle(0.0)

func busy() -> bool:
	return t >= 0.0

static func length() -> float:
	return TELL + SWEEP + RECOVER

## The ring on the harness, in world space.
func anchor() -> Vector3:
	if skeleton and _bone >= 0:
		return (skeleton.global_transform * skeleton.get_bone_global_pose(_bone)).origin
	return hound.global_position + Vector3(0, 2.2, 0)

func tip() -> Vector3:
	return _links[LINKS - 1].global_position

## True when a point (world) is inside the sweep's 120° arc in front of the hound, within reach (for M4's hit test).
func in_arc(p: Vector3) -> bool:
	var f := _forward()
	var d := p - hound.global_position
	d.y = 0.0
	return d.length() <= REACH + 1.0 and rad_to_deg(f.angle_to(d.normalized())) <= ARC_DEG * 0.5

func _forward() -> Vector3:
	var f := hound.global_transform.basis.z
	f.y = 0.0
	return f.normalized()

func _process(delta: float) -> void:
	if t >= 0.0:
		var before := phase
		t += delta
		if t < TELL:
			phase = "tell"
		elif t < TELL + SWEEP:
			phase = "sweep"
		elif t < length():
			phase = "recover"
		else:
			phase = "idle"
			t = -1.0
			finished.emit()
		if before == "tell" and phase == "sweep":
			_last_tip_angle = _tip_angle(TELL)
			if anim and anim.has_animation(bite_clip):
				anim.play(bite_clip, 0.05, 1.6)
				anim.seek(0.25, true)
		if phase == "sweep" or (before == "sweep" and phase != "sweep"):
			var a := _tip_angle(clampf(t, TELL, TELL + SWEEP))
			swept_deg += absf(rad_to_deg(a - _last_tip_angle))
			_last_tip_angle = a
	_layout(maxf(t, 0.0))

## The angle of the chain's end round the hound (0 = straight ahead): drawn back to one side in the tell, then
## from -60° to +60° through the sweep, then trailing round behind.
func _tip_angle(time: float) -> float:
	var half := deg_to_rad(ARC_DEG * 0.5)
	if time < TELL:
		return lerpf(-PI * 0.8, -half, smoothstep(0.0, TELL, time))
	if time < TELL + SWEEP:
		return lerpf(-half, half, (time - TELL) / SWEEP)
	return lerpf(half, PI * 0.8, smoothstep(0.0, RECOVER, time - TELL - SWEEP))

func _layout(time: float) -> void:
	if hound == null:
		return
	var a0 := anchor()
	var f := _forward()
	var right := f.cross(Vector3.UP).normalized() * -1.0
	var reach := REST_LEN
	var lift := 0.0
	var glow := 0.0
	var tip_a := PI                       # slack: hanging behind
	if t >= 0.0:
		tip_a = _tip_angle(time)
		if time < TELL:
			var k := time / TELL
			reach = lerpf(REST_LEN, REACH * 0.6, k)
			lift = 1.2 * k
			glow = 3.0 * k
		elif time < TELL + SWEEP:
			reach = REACH
			lift = 0.9
			glow = 3.0
		else:
			var k := (time - TELL - SWEEP) / RECOVER
			reach = lerpf(REACH, REST_LEN, k)
			lift = 0.9 * (1.0 - k)
			glow = 3.0 * (1.0 - k)
	_mat.emission_energy_multiplier = glow
	var ground := hound.global_position.y + 0.12
	var prev := a0
	for i in LINKS:
		var s := float(i + 1) / LINKS
		# the links trail the end's angle (a whip), and sag from the ring to the ground at slack
		var ang := lerpf(PI, tip_a, pow(s, 0.6)) if t >= 0.0 else PI
		var dir := (f * cos(ang) + right * sin(ang)).normalized()
		var p := a0 + dir * reach * s
		var h := lerpf(a0.y, ground + lift * sin(s * PI) * 0.6 + lift * s * 0.4, pow(s, 0.5))
		p.y = maxf(h, ground)
		var mi := _links[i]
		mi.global_position = (prev + p) * 0.5
		var along := (p - prev)
		if along.length() > 0.001:
			mi.global_transform.basis = Basis.looking_at(along.normalized(), Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT).rotated(along.normalized(), PI * 0.5 * (i % 2))
		prev = p
