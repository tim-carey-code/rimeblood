class_name ActCard
extends CanvasLayer
## C1 (docs/planning/briefs/C1_BRIEF.md §4.2; story bible §11; QUESTS_PLAN §7): the act card. A still picture and a few
## lines between acts, spoken by an unnamed Saltwick voice telling its own version. Shown when an act's last quest is done
## (a quest reward's "card"), and again from the Journal's Cards page. Data: data/quests/talk.json "cards" (title,
## picture, line ids); words in strings/talk_en.json (Tim writes them: until he signs a line off in talk.json "final" it
## shows a DRAFT tag). Each line's voice is assets/voice/<line id>.ogg, on the Voice bus; with no file the card is silent.
## The picture is the card's file when it exists; until the Art Director's (A1) a stand-in is drawn in code (the falls'
## dark, the fog, the wound's red on the skyline).
## Gamepad: A turns the line, B skips the card. Mouse: a click turns the line. Keyboard: Enter / Escape. It pauses the
## world while it shows, takes the buttons (Player.input_locked) and gives them back only once every button is let go,
## so the press that ends it never also acts in the game or in the menu under it (the Journal's replay).

signal finished(id: String)

const HELD := ["inv_select", "ui_cancel", "interact", "basic_attack", "move_click", "dodge", "pause", "journal"]
const FADE_S := 0.6                     ## the picture's fade in
const TEXT_W := 1240.0

var world: Node                         ## the Overworld (ui_sound, player)
var is_open := false
var card_id := ""
var lines: Array = []
var line := 0
var voice: AudioStreamPlayer
var voice_dir := "res://assets/voice/"  ## <line id>.ogg here is that line's recorded voice (tests point it elsewhere)
var voice_log: Array[String] = []       ## every line shown, in order, "id" or "id:voice" (tests)
var picture: Texture2D                  ## the card's file, or null (the stand-in is drawn)
var _t := 0.0
var _armed := false
var _unlock_pending := false
var _was_paused := false
var _root: Control

func _ready() -> void:
	layer = 22                          # over the menu (20) and the talk panel (12): the Journal replays it over itself
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	_root.draw.connect(_draw_card)
	_root.gui_input.connect(_on_gui_input)
	add_child(_root)
	voice = AudioStreamPlayer.new()
	voice.name = "Voice"
	voice.bus = "Voice"                 # Options > Audio > Voices (systems/settings.gd)
	add_child(voice)

## Shows a card from its first line. Returns false when there is no such card (nothing shows).
func show_card(id: String) -> bool:
	var c := QuestBook.card(id)
	if c.is_empty() or (c.get("lines", []) as Array).is_empty():
		return false
	card_id = id
	lines = (c.lines as Array).duplicate()
	line = 0
	var pic := str(c.get("picture", ""))
	picture = load(pic) as Texture2D if pic != "" and ResourceLoader.exists(pic) else null
	is_open = true
	_armed = false
	_unlock_pending = false
	_t = 0.0
	_was_paused = get_tree().paused
	get_tree().paused = true
	_lock(true)
	_root.visible = true
	_show_line()
	_ui_sound("ui_open")
	return true

## Past the last line, or B: the card ends (the buttons come back once all are let go).
func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.visible = false
	voice.stop()
	get_tree().paused = _was_paused
	_unlock_pending = true
	_ui_sound("ui_close")
	finished.emit(card_id)

func next_line() -> void:
	if not is_open:
		return
	if line + 1 < lines.size():
		line += 1
		_show_line()
		_ui_sound("ui_select")
	else:
		close()

func current_line() -> String:
	return str(lines[line]) if is_open and line < lines.size() else ""

func _show_line() -> void:
	var id := current_line()
	voice.stop()
	var path := voice_dir + id + ".ogg"
	if ResourceLoader.exists(path):
		voice.stream = load(path)
		voice.play()
		voice_log.append(id + ":voice")
	else:
		voice_log.append(id)
	_root.queue_redraw()

func _lock(on: bool) -> void:
	var p: Variant = world.get("player") if world else null
	if p:
		p.input_locked = on
		if on:
			p.path = PackedVector3Array()

func _ui_sound(slot: String) -> void:
	if world and world.has_method("ui_sound"):
		world.ui_sound(slot)

# --- Input ---------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _unlock_pending:
		var held := false
		for a: String in HELD:
			held = held or (InputMap.has_action(a) and Input.is_action_pressed(a))
		if not held:
			_unlock_pending = false
			var menu: Variant = world.get("menu") if world else null
			if not (menu and menu.is_open()):
				_lock(false)
	if not is_open:
		return
	_t += delta
	_root.queue_redraw()
	if not _armed:
		_armed = true
		for a: String in HELD:
			_armed = _armed and not (InputMap.has_action(a) and Input.is_action_pressed(a))
		return
	if Input.is_action_just_pressed("inv_select") or Input.is_action_just_pressed("interact"):
		next_line()
	elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pause"):
		close()

## Every button press while the card shows is its own: nothing under it (the menu, the game) sees it.
func _input(event: InputEvent) -> void:
	if is_open and not (event is InputEventMouseMotion) and get_viewport():
		if event is InputEventMouseButton:
			return                      # the card's own control takes clicks (gui_input)
		get_viewport().set_input_as_handled()

func _on_gui_input(event: InputEvent) -> void:
	if is_open and _armed and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		next_line()

## A click (tests; the same as the mouse).
func click() -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	_on_gui_input(e)

# --- Drawing -------------------------------------------------------------------------------------

func _draw_card() -> void:
	var size := _root.size
	var a := clampf(_t / FADE_S, 0.0, 1.0)
	_root.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 1))
	if picture:
		# Cover the screen, keeping the picture's shape.
		var ps := picture.get_size()
		var s := maxf(size.x / ps.x, size.y / ps.y)
		var r := Rect2((size - ps * s) * 0.5, ps * s)
		_root.draw_texture_rect(picture, r, false, Color(1, 1, 1, a))
	else:
		_draw_stand_in(size, a)
	# Shade under the words.
	var band := Rect2(0, size.y - 330, size.x, 330)
	_root.draw_rect(band, Color(0, 0, 0, 0.55 * a))
	var c := QuestBook.card(card_id)
	var title := GameData.text(str(c.get("title", "")))
	var cx := size.x * 0.5
	UiSkin.draw_header(_root, Vector2(cx - UiSkin.text_width(title, 34) * 0.5, 120), title, UiSkin.fs(34), Color(UiSkin.HEAD, a))
	var id := current_line()
	if id != "":
		var para := TextParagraph.new()
		para.width = TEXT_W
		para.alignment = HORIZONTAL_ALIGNMENT_CENTER
		para.add_string(GameData.text(id), UiSkin.font(), UiSkin.fs(28))
		para.draw(_root.get_canvas_item(), Vector2(cx - TEXT_W * 0.5, size.y - 270), Color(UiSkin.TEXT, a))
		if not QuestBook.is_final(id):
			var tag := GameData.text("talk_draft")
			UiSkin.draw_text(_root, Vector2(cx + TEXT_W * 0.5 - UiSkin.text_width(tag, 14), size.y - 290), tag, UiSkin.RED, 14)
	var p: Variant = world.get("player") if world else null
	var pad: bool = p != null and p.device == Player.Device.PAD
	var help := GameData.text("card_help_pad" if pad else "card_help_kbm") % [Bindings.label("inv_select", pad), Bindings.label("ui_cancel", pad)]
	UiSkin.draw_text(_root, Vector2(cx - TEXT_W * 0.5, size.y - 40), help, UiSkin.DIM, 15)
	var count := "%d / %d" % [line + 1, lines.size()]
	UiSkin.draw_text(_root, Vector2(cx + TEXT_W * 0.5 - UiSkin.text_width(count, 15), size.y - 40), count, UiSkin.DIM, 15)

## The stand-in picture (until A1's): night over the falls, the fog below, the wound's red on the skyline.
func _draw_stand_in(size: Vector2, a: float) -> void:
	var sky := Color("#06090c")
	var horizon := size.y * 0.42
	var steps := 24
	for i in steps:
		var t := float(i) / steps
		var col := sky.lerp(Color("#2a0d0c"), pow(t, 2.2))
		_root.draw_rect(Rect2(0, horizon * t, size.x, horizon / steps + 1.0), Color(col, a))
	# The wound's glow on the skyline.
	for i in 6:
		var w := size.x * (0.18 + i * 0.07)
		var h := 26.0 + i * 16.0
		_root.draw_rect(Rect2(size.x * 0.62 - w * 0.5, horizon - h * 0.5, w, h), Color(0.55, 0.08, 0.05, 0.08 * a))
	# The cliffs either side and the dark below.
	_root.draw_rect(Rect2(0, horizon, size.x, size.y - horizon), Color(Color("#0a0f13"), a))
	var left := PackedVector2Array([Vector2(0, horizon - 60), Vector2(size.x * 0.36, horizon - 20), Vector2(size.x * 0.44, size.y), Vector2(0, size.y)])
	var right := PackedVector2Array([Vector2(size.x * 0.54, horizon - 10), Vector2(size.x, horizon - 90), Vector2(size.x, size.y), Vector2(size.x * 0.5, size.y)])
	_root.draw_colored_polygon(left, Color(Color("#141b20"), a))
	_root.draw_colored_polygon(right, Color(Color("#11171c"), a))
	# The falls: pale streaks going down into the fog.
	for i in 9:
		var x := size.x * 0.455 + i * 9.0
		_root.draw_line(Vector2(x, horizon - 18), Vector2(x - 6.0 + i, size.y * 0.78), Color(0.72, 0.8, 0.86, (0.10 + 0.03 * (i % 3)) * a), 5.0)
	for i in 5:
		var y := size.y * (0.66 + i * 0.05)
		_root.draw_rect(Rect2(0, y, size.x, 60), Color(0.5, 0.56, 0.6, 0.05 * a))
