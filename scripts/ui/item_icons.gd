class_name ItemIcons
extends RefCounted
## Placeholder item icons, drawn in code (no image files, no AI art): one simple silhouette per base or kind,
## on transparent, in warm browns, bone, rust and iron (ART_DIRECTION: gear is warm, the world is cold; the
## rarity colour belongs to the UI frame, never the icon). Gems keep to the palette: amber brown, bone-white
## rimequartz, blood-red garnet, iron-black jet. The Frozen block is the one cold icon (it is ice).

const IRON := Color(0.58, 0.56, 0.53)
const DARK_IRON := Color(0.32, 0.31, 0.3)
const WOOD := Color(0.42, 0.28, 0.17)
const LEATHER := Color(0.47, 0.33, 0.22)
const CLOTH := Color(0.5, 0.4, 0.3)
const BONE := Color(0.87, 0.83, 0.74)
const RUST := Color(0.58, 0.27, 0.15)
const BLOOD := Color(0.62, 0.1, 0.1)
const EMBER := Color(0.85, 0.42, 0.16)
const GEMS := {"amber": Color(0.78, 0.5, 0.2), "rimequartz": Color(0.9, 0.88, 0.82), "garnet": Color(0.6, 0.08, 0.1), "jet": Color(0.16, 0.15, 0.15)}

const ICON_DIR := "res://assets/art/icons/"   ## M3: icons rendered by the Blender pipeline (tools/art/render_icons.py)
const AI_ICON_DIR := "res://assets/art/ai/icons/"   ## M4a: the owner's AI icons (assets/AI_ASSETS.md); Tuning.ai_icons
static var _textures := {}

## The icon for an equipment base: the AI set when Tuning.ai_icons is on and it has one, else the pipeline's, else null
## (then the code-drawn shape is used).
static func texture(it: Item) -> Texture2D:
	if it.kind != "equip":
		return null
	var key := ("ai:" if Tuning.ai_icons else "") + it.id
	if not _textures.has(key):
		var path := (AI_ICON_DIR if Tuning.ai_icons else ICON_DIR) + it.id + ".png"
		if not ResourceLoader.exists(path):
			path = ICON_DIR + it.id + ".png"
		_textures[key] = load(path) if ResourceLoader.exists(path) else null
	return _textures[key]

## Draws `it` filling `r` (the caller draws the rarity frame).
static func draw(ci: CanvasItem, it: Item, r: Rect2) -> void:
	var tex := texture(it)
	if tex:
		var k := minf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
		var sz := Vector2(tex.get_width(), tex.get_height()) * k
		ci.draw_texture_rect(tex, Rect2(r.get_center() - sz * 0.5, sz), false)
		return
	var c := r.get_center()
	var w := r.size.x
	var h := r.size.y
	var s := minf(w, h)
	var key := it.kind if it.kind != "equip" else str(it.base().get("mesh_id", ""))
	match key:
		"lancet":
			ci.draw_line(c + Vector2(0, h * 0.42), c + Vector2(0, h * 0.18), BONE, w * 0.16)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-w * 0.1, h * 0.18), c + Vector2(w * 0.1, h * 0.18), c + Vector2(w * 0.03, -h * 0.44), c + Vector2(-w * 0.03, -h * 0.44)]), IRON)
		"dagger":
			ci.draw_line(c + Vector2(0, h * 0.42), c + Vector2(0, h * 0.12), WOOD, w * 0.2)
			ci.draw_line(c + Vector2(-w * 0.25, h * 0.12), c + Vector2(w * 0.25, h * 0.12), DARK_IRON, h * 0.04)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-w * 0.14, h * 0.1), c + Vector2(w * 0.14, h * 0.1), c + Vector2(0, -h * 0.42)]), IRON)
		"axe":
			ci.draw_line(c + Vector2(0, h * 0.45), c + Vector2(0, -h * 0.4), WOOD, w * 0.14)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -h * 0.4), c + Vector2(w * 0.42, -h * 0.46), c + Vector2(w * 0.42, -h * 0.18), c + Vector2(0, -h * 0.24)]), IRON)
		"staff":
			ci.draw_line(c + Vector2(0, h * 0.46), c + Vector2(0, -h * 0.36), WOOD, w * 0.16)
			ci.draw_circle(c + Vector2(0, -h * 0.4), w * 0.2, BONE)
		"vessel":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.36, -s * 0.18), c + Vector2(s * 0.36, -s * 0.18), c + Vector2(s * 0.26, s * 0.3), c + Vector2(-s * 0.26, s * 0.3)]), RUST)
			ci.draw_line(c + Vector2(-s * 0.4, -s * 0.18), c + Vector2(s * 0.4, -s * 0.18), BONE, s * 0.06)
		"shield":
			ci.draw_circle(c, s * 0.4, WOOD)
			ci.draw_arc(c, s * 0.4, 0, TAU, 24, DARK_IRON, s * 0.05)
			ci.draw_circle(c, s * 0.1, IRON)
		"hood":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.4), c + Vector2(s * 0.34, s * 0.1), c + Vector2(s * 0.3, s * 0.38), c + Vector2(-s * 0.3, s * 0.38), c + Vector2(-s * 0.34, s * 0.1)]), CLOTH)
			ci.draw_circle(c + Vector2(0, s * 0.12), s * 0.15, Color(0.1, 0.08, 0.07))
		"coat":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-w * 0.2, -h * 0.42), c + Vector2(w * 0.2, -h * 0.42), c + Vector2(w * 0.46, -h * 0.25), c + Vector2(w * 0.36, h * 0.0), c + Vector2(w * 0.25, -h * 0.08), c + Vector2(w * 0.28, h * 0.44), c + Vector2(-w * 0.28, h * 0.44), c + Vector2(-w * 0.25, -h * 0.08), c + Vector2(-w * 0.36, h * 0.0), c + Vector2(-w * 0.46, -h * 0.25)]), LEATHER)
			ci.draw_line(c + Vector2(0, -h * 0.4), c + Vector2(0, h * 0.42), Color(0.3, 0.2, 0.13), w * 0.03)
		"mittens":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.22, -s * 0.3), Vector2(s * 0.42, s * 0.62)), CLOTH)
			ci.draw_circle(c + Vector2(-s * 0.28, -s * 0.02), s * 0.11, CLOTH)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.24, s * 0.24), Vector2(s * 0.46, s * 0.1)), BONE)
		"boots":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.2, -s * 0.4), c + Vector2(s * 0.12, -s * 0.4), c + Vector2(s * 0.12, s * 0.12), c + Vector2(s * 0.4, s * 0.2), c + Vector2(s * 0.4, s * 0.38), c + Vector2(-s * 0.2, s * 0.38)]), LEATHER)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.24, -s * 0.42), Vector2(s * 0.4, s * 0.12)), BONE)
		"belt":
			ci.draw_rect(Rect2(r.position + Vector2(w * 0.06, h * 0.3), Vector2(w * 0.88, h * 0.4)), LEATHER)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.22, -h * 0.26), Vector2(h * 0.44, h * 0.52)), IRON, false, 3.0)
		"ring":
			ci.draw_arc(c, s * 0.28, 0, TAU, 20, IRON, s * 0.1)
			ci.draw_circle(c + Vector2(0, -s * 0.3), s * 0.1, BONE)
		"amulet":
			ci.draw_arc(c + Vector2(0, -s * 0.1), s * 0.32, PI * 1.1, PI * 1.9, 16, LEATHER, s * 0.05)
			ci.draw_arc(c + Vector2(0, -s * 0.1), s * 0.32, -PI * 0.9, -PI * 0.1, 16, LEATHER, s * 0.05)
			ci.draw_circle(c + Vector2(0, s * 0.22), s * 0.15, RUST)
		"cinder":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.3, s * 0.1), c + Vector2(-s * 0.18, -s * 0.26), c + Vector2(s * 0.12, -s * 0.32), c + Vector2(s * 0.34, -s * 0.04), c + Vector2(s * 0.22, s * 0.3), c + Vector2(-s * 0.14, s * 0.32)]), Color(0.2, 0.15, 0.12))
			ci.draw_circle(c + Vector2(0, -s * 0.02), s * (0.08 + 0.015 * int(it.cinder().get("rank", 1))), EMBER)
		"gem":
			var g: Color = GEMS.get(it.gem_type(), BONE)
			var k := 0.2 + 0.06 * maxi(0, it.gem_grade())
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * (k + 0.12)), c + Vector2(s * k, 0), c + Vector2(0, s * (k + 0.12)), c + Vector2(-s * k, 0)]), g)
			ci.draw_line(c + Vector2(-s * k, 0), c + Vector2(s * k, 0), g.lightened(0.3), 1.5)
		"tinder":
			for i in 3:
				var dx := (i - 1) * s * 0.14
				ci.draw_line(c + Vector2(dx - s * 0.1, s * 0.32), c + Vector2(dx + s * 0.1, -s * 0.32), WOOD, s * 0.09)
			ci.draw_line(c + Vector2(-s * 0.25, 0), c + Vector2(s * 0.25, 0), BONE, s * 0.05)
		"potion":
			var pc := BLOOD if it.id.begins_with("blood") else (EMBER if it.id.begins_with("warmth") else BONE)
			ci.draw_circle(c + Vector2(0, s * 0.1), s * 0.25, pc)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.08, -s * 0.36), Vector2(s * 0.16, s * 0.24)), DARK_IRON)
		"frozen":
			ci.draw_rect(Rect2(r.position + r.size * 0.12, r.size * 0.76), Color(0.62, 0.75, 0.85, 0.85))
			ci.draw_line(r.position + r.size * Vector2(0.3, 0.2), r.position + r.size * Vector2(0.6, 0.8), Color(0.9, 0.95, 1.0), 2.0)
		_:
			ci.draw_rect(Rect2(c - Vector2(s, s) * 0.25, Vector2(s, s) * 0.5), IRON)
	if it.kind == "equip" and it.sockets > 0:
		for i in it.sockets:
			var p := r.position + Vector2(6 + i * 11, r.size.y - 9)
			ci.draw_circle(p, 4.0, Color(0.05, 0.05, 0.05))
			if i < it.socketed.size():
				ci.draw_circle(p, 3.0, EMBER if it.socketed[i].kind == "cinder" else GEMS.get(it.socketed[i].gem_type(), BONE))
	if it.kind == "tinder" and it.count > 1:
		ci.draw_string(ThemeDB.fallback_font, r.position + Vector2(4, 14), str(it.count), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, BONE)
