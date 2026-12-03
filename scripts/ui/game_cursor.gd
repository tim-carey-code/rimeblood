class_name GameCursor
extends RefCounted
## The game's own mouse cursor (owner 2026-12-03: "it uses the computer's mouse cursor, that's gotta go"). The art is
## the owner's ChatGPT "Lancet and coal" set (assets/ui/cursor_*.png, cut by tools/art/cut_cursors.py: a grey lancet
## with an ember coal in its socket); the shapes drawn below are the fallback when a slot is missing. Four looks, each one
## of Godot's cursor shapes so Controls and the world pick them the normal way:
##   ARROW          the pointer (menus, open ground: a click walks)
##   POINTING_HAND  something to use under it: an item, a person, a chest, a door, the fire (the pointer and a rune spark)
##   CROSS          an enemy under it: a click attacks (four shards closing on a coal; hotspot in the middle)
##   DRAG           an item in hand in the inventory (the pointer with a slot diamond on its tail)
## Its colour is an option, `Tuning.cursor_color` ("ember", "frost", "bone", "white"; Options). The size follows the
## window (32 px at 1080p, up to 64 at 4K) times the size option (`Tuning.cursor_size`, 100-200%; Options), so it reads
## the same on a 1440p or 4K screen. Call apply() after changing any of them.

const COLORS := {
	"ember": Color("#e8913f"),
	"frost": Color("#8fd0ee"),
	"bone": Color("#e8e0cf"),
	"white": Color(1, 1, 1),
}
const ORDER: Array[String] = ["ember", "frost", "bone", "white"]
const RIM := Color("#0b1116")
const BASE := 32.0                       ## px at 1080p
const MAX_PX := 128                      ## the largest: 4K at the 200% size option

static var size_applied := 0             ## the size last applied (0: never; tests)
static var color_applied := ""

## Builds the four cursors for the current colour and window size and hands them to the engine. Does nothing headless.
static func apply(window_height := 0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var h := window_height
	if h <= 0:
		h = DisplayServer.window_get_size().y
	var px := size_for(h)
	var key := str(Tuning.cursor_color)
	if px == size_applied and key == color_applied:
		return
	var c: Color = COLORS.get(key, COLORS.ember)
	for shape: int in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND, Input.CURSOR_CROSS, Input.CURSOR_DRAG]:
		var img := from_art(shape, px, c)
		if img == null:
			img = image(shape, px, c)
		var hot := Vector2(px * 0.5, px * 0.5) if shape == Input.CURSOR_CROSS else Vector2(1, 1)
		Input.set_custom_mouse_cursor(ImageTexture.create_from_image(img), shape as Input.CursorShape, hot)
	size_applied = px
	color_applied = key

## The cursor's size in px for a window `h` pixels tall.
static func size_for(h: int) -> int:
	var k := float(Tuning.cursor_size)
	return clampi(int(round(BASE * clampf(h / 1080.0, 1.0, 2.0) * k)), 32, MAX_PX)

## The next colour in the Options button's cycle.
static func next_color(current: String) -> String:
	return ORDER[wrapi(ORDER.find(current) + 1, 0, ORDER.size())]

# --- Art slots (owner 2026-12-03: the cursors come from ChatGPT, brief in the project's prompts/cursor-designs.md) -----

## The PNG slot for each look: a neutral grey body with a near-black outline on transparency, square, any size. When a
## slot's file exists it replaces the code-drawn look; the game scales it and tints the greys with the colour option.
const ART := {
	Input.CURSOR_ARROW: "res://assets/ui/cursor_pointer.png", Input.CURSOR_POINTING_HAND: "res://assets/ui/cursor_use.png",
	Input.CURSOR_CROSS: "res://assets/ui/cursor_attack.png", Input.CURSOR_DRAG: "res://assets/ui/cursor_hold.png",
}

## The look from its art slot at `px`, tinted by `c` (greys multiply the colour; the dark outline and the ember coal
## stay as they are), or null.
static func from_art(shape: int, px: int, c: Color) -> Image:
	var path: String = ART.get(shape, "")
	if path == "" or not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	if tex == null:
		return null
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(px, px, Image.INTERPOLATE_LANCZOS)
	var tint := c.lightened(0.15)
	for y in px:
		for x in px:
			var p := img.get_pixel(x, y)
			if p.s > 0.35:
				continue                  # the coal keeps its own ember colour in every colour option
			var v := p.get_luminance()
			img.set_pixel(x, y, Color(tint.r * v, tint.g * v, tint.b * v, p.a))
	return img

# --- Drawing (signed distance to simple shapes, antialiased; done once per apply) ----------------------------------

## One cursor image, `px` square, in colour `c`.
static func image(shape: int, px: int, c: Color) -> Image:
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var k := px / 32.0
	var parts: Array = []                # [polygon (PackedVector2Array) or circle [centre, radius], fill colour]
	if shape == Input.CURSOR_CROSS:
		var m := Vector2(16, 16)
		for i in 4:
			var a := PI * 0.5 * i + PI * 0.25
			var d := Vector2.RIGHT.rotated(a)
			var n := d.orthogonal()
			parts.append([_poly([m + d * 13.0 + n * 3.0, m + d * 13.0 - n * 3.0, m + d * 6.0]), c])
		parts.append([[m, 2.6], c.lightened(0.35)])
	else:
		# The shard: a long blade from the tip (1, 1) down to the right, notched at its tail.
		var shard := [Vector2(1.5, 1.5), Vector2(19, 13.5), Vector2(11.5, 14.5), Vector2(15.5, 24), Vector2(11.5, 25.5), Vector2(7.8, 16.3), Vector2(1.8, 21.5)]
		parts.append([_poly(shard), c])
		parts.append([_poly([Vector2(3.2, 4.5), Vector2(9.5, 11.0), Vector2(4.0, 15.5)]), c.lightened(0.45)])   # the lit facet
		parts.append([[Vector2(3.2, 3.2), 1.6], Color(1.0, 0.86, 0.6)])                                       # the coal at the tip
		if shape == Input.CURSOR_POINTING_HAND:
			var s := Vector2(24, 7)
			parts.append([_poly([s + Vector2(0, -5.5), s + Vector2(1.6, -1.6), s + Vector2(5.5, 0), s + Vector2(1.6, 1.6),
				s + Vector2(0, 5.5), s + Vector2(-1.6, 1.6), s + Vector2(-5.5, 0), s + Vector2(-1.6, -1.6)]), c.lightened(0.3)])
		elif shape == Input.CURSOR_DRAG:
			var q := Vector2(23, 25)
			parts.append([_poly([q + Vector2(0, -5), q + Vector2(5, 0), q + Vector2(0, 5), q + Vector2(-5, 0)]), c.darkened(0.15)])
	for y in px:
		for x in px:
			var p := Vector2(x + 0.5, y + 0.5) / k
			var out := Color(0, 0, 0, 0)
			for part: Array in parts:
				var d := _dist(part[0], p) * k            # signed, in output pixels (negative inside)
				var rim := clampf(1.0 - (d - 1.4), 0.0, 1.0)      # a 1.4 px dark rim outside the shape
				var fill := clampf(0.5 - d, 0.0, 1.0)
				if rim > 0.0:
					out = _over(out, Color(RIM, 0.9 * rim))
				if fill > 0.0:
					var col: Color = part[1]
					out = _over(out, Color(col, fill))
			img.set_pixel(x, y, out)
	return img

static func _poly(pts: Array) -> PackedVector2Array:
	return PackedVector2Array(pts)

static func _over(dst: Color, src: Color) -> Color:
	var a := src.a + dst.a * (1.0 - src.a)
	if a <= 0.0:
		return Color(0, 0, 0, 0)
	var rgb := (Vector3(src.r, src.g, src.b) * src.a + Vector3(dst.r, dst.g, dst.b) * dst.a * (1.0 - src.a)) / a
	return Color(rgb.x, rgb.y, rgb.z, a)

## Signed distance from p to a polygon or a circle [centre, radius] (negative inside).
static func _dist(shape: Variant, p: Vector2) -> float:
	if shape is Array:
		return p.distance_to(shape[0]) - float(shape[1])
	var poly := shape as PackedVector2Array
	var d := INF
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return -d if Geometry2D.is_point_in_polygon(p, poly) else d
