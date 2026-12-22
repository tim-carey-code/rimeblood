class_name QuestTracker
extends CanvasLayer
## M4f (QUESTS_PLAN §7): the tracked quest's step, top right under the corner map. It shows when the step changes (or a
## zone is entered) and fades after SHOW_S; the map button brings it back too. The tracked quest is the active main quest
## of lowest order (QuestBook.tracked).

const SHOW_S := 10.0
const FADE_S := 1.5
const BOX := Rect2(-440, 372, 420, 92)     ## anchored to the top right, under the corner map and its hints

var world: Overworld
var title := ""                 ## shown now (tests)
var line := ""
var _t := 0.0
var _root: Control

func _ready() -> void:
	layer = 6
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_root.position = BOX.position
	_root.size = BOX.size
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_box)
	add_child(_root)
	_root.modulate.a = 0.0

## Re-reads the tracked quest; shows it for SHOW_S when it changed (or when `force`).
func refresh(force := false) -> void:
	var st := world.player.state
	var qid := QuestBook.tracked(st)
	var t := GameData.text("quest_" + qid) if qid != "" else ""
	var l := world.step_line(qid) if qid != "" else ""
	if t != title or l != line or force:
		title = t
		line = l
		_t = SHOW_S if title != "" else 0.0
		_root.queue_redraw()

func visible_now() -> bool:
	return _root.modulate.a > 0.01 and title != ""

func _process(delta: float) -> void:
	if _t > 0.0:
		_t -= delta
	if world and world.player and Input.is_action_just_pressed("map") and not world.player.input_locked:
		_t = SHOW_S
	var a := clampf(_t / FADE_S, 0.0, 1.0) if title != "" else 0.0
	if world and world.event_tracker and world.event_tracker.showing():
		a = 0.0                          # World events: the event's box takes this place while it shows
	if absf(_root.modulate.a - a) > 0.001:
		_root.modulate.a = a

func _draw_box() -> void:
	if title == "":
		return
	var r := Rect2(Vector2.ZERO, BOX.size)
	_root.draw_rect(r, Color(UiSkin.PANEL, 0.82))
	_root.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), UiSkin.FOCUS)
	UiSkin.draw_header(_root, Vector2(14, 28), title, 19)
	var para := TextParagraph.new()
	para.width = r.size.x - 28
	para.add_string(line, UiSkin.font(), UiSkin.fs(16))
	para.draw(_root.get_canvas_item(), Vector2(14, 40), UiSkin.TEXT)
