class_name Footprints
extends Node3D
## M2's footprints in the snow (GAME_PLAN.md "M2", first in the cut order): the hero leaves a trail of boot prints, a
## cold blue shadow pressed into the snow, left and right of where he walks. Pooled decals (the oldest is reused),
## each fading out over Tuning.footprint_life; in the Whiteout the storm fills them in faster
## (Tuning.whiteout_footprint_life). None while he is Red Mist (he has no feet then) or dead. Visual only.
## The snow pass (2026-12-03): each print is pressed in, a normal map with a sunk sole and heel and a pushed-up rim,
## so the lights rake across it as across the snow round it.

const COLOR := Color(0.24, 0.32, 0.52)     ## blue shadow in the snow (the palette's "snow with blue shadows")
const SIZE := Vector3(0.24, 0.8, 0.44)      ## m: a boot, a little larger than life so it reads from the camera

var placed := 0                             ## prints placed so far (tests)
var _decals: Array[Decal] = []
var _life: Array[float] = []                ## seconds left per decal
var _full: Array[float] = []                ## the life each print started with
var _next := 0
var _left := false

func _ready() -> void:
	var tex := _boot_texture()
	var nrm := _boot_normal()
	for i in Tuning.footprint_pool:
		var d := Decal.new()
		d.size = SIZE
		d.texture_albedo = tex
		d.texture_normal = nrm
		d.normal_fade = 0.3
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

var placed_frame := -1                      ## the frame the newest print went down (tests)

## A foot planted (Player.foot_planted, M3): a print right under it, toe the way he faces. None in Red Mist or dead.
func plant(hero: Player, foot: String, at: Vector3, dir: Vector3) -> void:
	if not hero.alive or hero.mode == Player.Mode.MISTING:
		return
	_left = foot != "l"                 # place() flips it back: the print takes this foot's side
	put(at, dir)

## Called every frame by the night look: the prints fade.
func update(_hero: Player, delta: float) -> void:
	for i in _decals.size():
		if _life[i] <= 0.0:
			continue
		_life[i] -= delta
		var d := _decals[i]
		if _life[i] <= 0.0:
			d.visible = false
			continue
		d.albedo_mix = Tuning.footprint_strength * clampf(_life[i] / maxf(_full[i], 0.01) * 1.5, 0.0, 1.0)

## One print at `at`, heading `dir`, alternating left and right of the line walked (a walk without a gait).
func place(at: Vector3, dir: Vector3) -> void:
	var side := Vector3(-dir.z, 0, dir.x) * (-0.13 if _left else 0.13)
	put(at + side, dir)

## One print exactly at `at`, toe along `dir`.
func put(at: Vector3, dir: Vector3) -> void:
	_left = not _left
	var i := _next
	_next = (_next + 1) % _decals.size()
	var d := _decals[i]
	d.global_position = Vector3(at.x, at.y + 0.2, at.z)
	d.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)   # the decal's -z (the toe) along dir
	d.albedo_mix = Tuning.footprint_strength
	d.visible = true
	var life := Tuning.whiteout_footprint_life if Tuning.whiteout else Tuning.footprint_life
	_life[i] = life
	_full[i] = life
	placed += 1
	placed_frame = Engine.get_process_frames()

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

## How deep the boot pressed at (u, v) (0..1 into the snow; slightly negative on the rim it pushed up). u -1..1 across,
## v 0 (toe) .. 1 (heel).
static func _boot_depth(u: float, v: float) -> float:
	var sole := Vector2(u / 0.92, (v - 0.33) / 0.30).length()
	var heel := Vector2(u / 0.72, (v - 0.80) / 0.16).length()
	var k := minf(sole, heel)
	var press := clampf((1.0 - k) * 3.0, 0.0, 1.0)
	var rim := exp(-pow((k - 1.12) / 0.12, 2.0)) * 0.35
	return press - rim

## The print's normal map (made in code): from _boot_depth, sunk in with a soft rim.
static func _boot_normal() -> ImageTexture:
	var w := 48
	var h := 96
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var depth := 0.035                    ## m the boot sank (larger than life, like the print itself)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w * 2.0 - 1.0
			var v := (y + 0.5) / h
			var du := 2.0 / w
			var dv := 1.0 / h
			var hx := (_boot_depth(u - du, v) - _boot_depth(u + du, v)) * -depth / (2.0 * du * SIZE.x * 0.5)
			var hy := (_boot_depth(u, v - dv) - _boot_depth(u, v + dv)) * -depth / (2.0 * dv * SIZE.z)
			var n := Vector3(-hx, hy, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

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
