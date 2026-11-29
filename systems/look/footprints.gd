class_name Footprints
extends Node3D
## M2's footprints in the snow (GAME_PLAN.md "M2", first in the cut order): the hero leaves a trail of boot prints, a
## cold blue shadow pressed into the snow, left and right of where he walks. Pooled decals (the oldest is reused),
## each fading out over Tuning.footprint_life; in the Whiteout the storm fills them in faster
## (Tuning.whiteout_footprint_life). None while he is Red Mist (he has no feet then) or dead. Visual only.

const COLOR := Color(0.24, 0.32, 0.52)     ## blue shadow in the snow (the palette's "snow with blue shadows")
const SIZE := Vector3(0.24, 0.8, 0.44)      ## m: a boot, a little larger than life so it reads from the camera

var placed := 0                             ## prints placed so far (tests)
var _decals: Array[Decal] = []
var _life: Array[float] = []                ## seconds left per decal
var _full: Array[float] = []                ## the life each print started with
var _next := 0
var _walked := 0.0
var _last := Vector3.INF
var _left := false

func _ready() -> void:
	var tex := _boot_texture()
	for i in Tuning.footprint_pool:
		var d := Decal.new()
		d.size = SIZE
		d.texture_albedo = tex
		d.modulate = COLOR
		d.albedo_mix = Tuning.footprint_strength
		d.top_level = true
		d.visible = false
		d.cull_mask = 1
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		add_child(d)
		_decals.append(d)
		_life.append(0.0)
		_full.append(1.0)

## Called every frame by the night look with the hero.
func update(hero: Player, delta: float) -> void:
	var at := hero.global_position
	var ok := hero.alive and hero.mode != Player.Mode.MISTING
	if _last == Vector3.INF or not ok:
		_last = at
	var step := Vector3(at.x - _last.x, 0, at.z - _last.z)
	if ok and step.length() > 0.0005:
		_walked += step.length()
		if _walked >= Tuning.footprint_every:
			_walked = 0.0
			place(at, step.normalized())
	_last = at
	for i in _decals.size():
		if _life[i] <= 0.0:
			continue
		_life[i] -= delta
		var d := _decals[i]
		if _life[i] <= 0.0:
			d.visible = false
			continue
		d.albedo_mix = Tuning.footprint_strength * clampf(_life[i] / maxf(_full[i], 0.01) * 1.5, 0.0, 1.0)

## One print at `at`, heading `dir`, alternating left and right of the line walked.
func place(at: Vector3, dir: Vector3) -> void:
	_left = not _left
	var side := Vector3(-dir.z, 0, dir.x) * (0.13 if _left else -0.13)
	var i := _next
	_next = (_next + 1) % _decals.size()
	var d := _decals[i]
	d.global_position = Vector3(at.x, at.y + 0.2, at.z) + side
	d.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)   # the decal's -z (the toe) along dir
	d.albedo_mix = Tuning.footprint_strength
	d.visible = true
	var life := Tuning.whiteout_footprint_life if Tuning.whiteout else Tuning.footprint_life
	_life[i] = life
	_full[i] = life
	placed += 1

## Prints on the snow now (tests).
func showing() -> int:
	var n := 0
	for d in _decals:
		if d.visible:
			n += 1
	return n

func pool_size() -> int:
	return _decals.size()

## The seconds left on the print placed most recently (tests).
func newest_life() -> float:
	return _life[(_next - 1 + _decals.size()) % _decals.size()]

## A boot print (made in code): a sole and a heel, soft-edged, toe at the image's top (the decal's -z).
static func _boot_texture() -> ImageTexture:
	var w := 24
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w * 2.0 - 1.0          # -1..1 across
			var v := (y + 0.5) / h                       # 0 (toe, image top) .. 1 (heel)
			var sole := Vector2(u / 0.92, (v - 0.33) / 0.30).length()
			var heel := Vector2(u / 0.72, (v - 0.80) / 0.16).length()
			var a := maxf(clampf((1.0 - sole) * 4.0, 0.0, 1.0), clampf((1.0 - heel) * 4.0, 0.0, 1.0))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)
