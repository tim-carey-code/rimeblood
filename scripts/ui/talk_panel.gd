class_name TalkPanel
extends CanvasLayer
## M4f, the talk panel (docs/planning/QUESTS_PLAN.md §7, story bible §11): people speak. The speaker's name, the words, a
## page count; a recorded voice plays when its file exists (assets/voice/<line id>.ogg) and the panel works without one
## (lines ship before voices). Town talk the Diablo II way: if a quest conversation waits for this person it plays first;
## then their greeting over a short list: Talk (what they think is happening this act, chosen by the save's act), their
## service (Trade, Rest and trade, Gamble), Leave. A line Tim has not signed off (data/quests/talk.json "final") shows a
## DRAFT tag. Brannoc also pulls coals (owner 2026-12-03, a town entry's "pull"): his menu gains Pull coals, which lists
## every carried item with something in a socket and its fee (Smith); choosing one empties it into the backpack. B / Escape
## there goes back to his menu.
## Gamepad: A turns the page or chooses, d-pad up / down picks, B closes. Mouse: a click turns the page, hover picks, a
## click on an option chooses, a click outside closes. Keyboard: Enter / Escape. Opening it takes the buttons from play
## (Player.input_locked) and they come back only once every button is let go, so a press that closes the panel never
## also acts in the game, and the A that chooses a service must be let go before the shop acts (InventoryView._armed).

signal conversation_finished(npc: String, quest: String)

const PANEL := Rect2(360, 560, 1200, 340)
const OPTION := Vector2(380, 50)
## The buttons that must be up before the hero gets them back after the panel closes.
const HELD := ["inv_select", "ui_cancel", "interact", "basic_attack", "move_click", "dodge"]

var world: Overworld
var is_open := false
var npc := ""
var mode := "menu"                  ## "pages" (a conversation), "menu" (greeting and options) or "pull" (Brannoc's coals)
var pages: Array = []               ## line ids of the conversation being read
var page := 0
var quest := ""                     ## the quest whose conversation is on screen ("" for town talk)
var options: Array[String] = []     ## "talk", "service", "pull" (Brannoc), "leave"; in "pull" mode "item" per row, "back"
var cursor := 0
var voice: AudioStreamPlayer
var voice_dir := "res://assets/voice/"   ## <line id>.ogg here is that line's recorded voice (tests point it elsewhere)
var voice_log: Array[String] = []   ## every line shown, in order, and whether its voice played: "id" or "id:voice" (tests)
var pages_shown: Array[String] = [] ## line ids shown since the panel opened (tests)
var pull_items: Array[Item] = []    ## "pull" mode: the items listed, in row order
var pull_line := ""                 ## "pull" mode: what Brannoc says over the list
var _top := 0                       ## "pull" mode: the first row on screen
var _armed := false
var _unlock_pending := false
var _root: Control

func _ready() -> void:
	layer = 12
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	_root.draw.connect(_draw_panel)
	_root.gui_input.connect(_on_gui_input)
	add_child(_root)
	voice = AudioStreamPlayer.new()
	voice.name = "Voice"
	voice.bus = "Voice"                    # Options > Audio > Voices (systems/settings.gd)
	add_child(voice)

# --- Opening and closing ------------------------------------------------------------------------

## Talks to a town person: their quest conversation first, if one waits, else the menu.
func open(who: String) -> void:
	npc = who
	is_open = true
	_armed = false
	_unlock_pending = false
	pages_shown.clear()
	world.player.input_locked = true
	world.player.path = PackedVector3Array()
	_root.visible = true
	options = menu_options()
	cursor = 0
	var qt := QuestBook.talk_for(world.player.state, who)
	if not qt.is_empty() and not QuestBook.conversation(str(qt.talk)).is_empty():
		_start_pages(QuestBook.conversation(str(qt.talk)), str(qt.quest))
	elif not qt.is_empty():
		_finish_quest_talk(str(qt.quest))      # a talk step with no lines yet still counts
		_show_menu()
	else:
		_show_menu()
	world.ui_sound("ui_open")

func close() -> void:
	if not is_open:
		return
	if mode == "pages" and quest != "":
		_finish_quest_talk(quest)               # B on a quest conversation: it was told (the step goes on)
	is_open = false
	_root.visible = false
	voice.stop()
	_unlock_pending = true
	world.ui_sound("ui_close")

## The service: Brannoc's shop, Tova's or Edda's healing and draughts, Hessa's gambling.
func open_service() -> void:
	var who := npc
	close()
	_unlock_pending = false              # the menu takes the buttons on now; its own _armed waits for A to be let go
	world.open_keeper(who)

# --- Pages ---------------------------------------------------------------------------------------

func _start_pages(ids: Array, for_quest := "") -> void:
	mode = "pages"
	pages = ids.duplicate()
	page = 0
	quest = for_quest
	_show_page()

func _show_page() -> void:
	var id := line_id(str(pages[page]))
	pages_shown.append(id)
	_play_voice(id)
	_root.queue_redraw()

## A / a click: the next page; past the last one, back to the menu (a quest conversation is then told).
func next_page() -> void:
	if mode != "pages":
		return
	world.ui_sound("ui_select")
	if page + 1 < pages.size():
		page += 1
		_show_page()
		return
	var q := quest
	quest = ""
	if q != "":
		_finish_quest_talk(q)
	if not is_open:
		return
	# The next quest this person has for the hero follows at once (Brannoc's "show me" then his lancet).
	var qt := QuestBook.talk_for(world.player.state, npc)
	if q != "" and not qt.is_empty() and not QuestBook.conversation(str(qt.talk)).is_empty():
		_start_pages(QuestBook.conversation(str(qt.talk)), str(qt.quest))
		return
	_show_menu()

func _finish_quest_talk(q: String) -> void:
	quest = ""
	conversation_finished.emit(npc, q)

## The menu's options for this person: Talk, their service, Pull coals where they offer it, Leave.
func menu_options() -> Array[String]:
	var out: Array[String] = ["talk", "service"]
	if QuestBook.town(npc).has("pull"):
		out.append("pull")
	out.append("leave")
	return out

func _show_menu() -> void:
	mode = "menu"
	pages = []
	options = menu_options()
	cursor = clampi(cursor, 0, options.size() - 1)
	voice.stop()
	var greet := str(QuestBook.town(npc).get("greet", ""))
	if greet != "":
		pages_shown.append(greet)
	_root.queue_redraw()

func choose(i: int) -> void:
	if i < 0 or i >= options.size():
		return
	cursor = i
	if mode == "pull":
		if options[i] == "back":
			back_to_menu()
		else:
			pull_row(i)
		return
	match options[i]:
		"talk":
			world.ui_sound("ui_select")
			var lines := act_lines()
			if lines.is_empty():
				return
			_start_pages(lines)
		"service":
			open_service()
		"pull":
			world.ui_sound("ui_select")
			open_pull()
		"leave":
			close()

# --- Pulling coals (Brannoc) ---------------------------------------------------------------------

const PULL_ROWS := 4                ## rows on screen at once; the list scrolls with the cursor
const PULL_ROW := Vector2(1120, 34)
const PULL_ROW_GAP := 6.0

## Brannoc's list: every carried item with something in a socket, then Back. `line` is what he says over it.
func open_pull(line := "brannoc_pull_1") -> void:
	mode = "pull"
	pages = []
	pull_items = Smith.items_with_coals(world.player.state)
	options = []
	for i in pull_items.size():
		options.append("item")
	options.append("back")
	pull_line = "brannoc_pull_none" if pull_items.is_empty() and line == "brannoc_pull_1" else line
	cursor = clampi(cursor, 0, options.size() - 1) if line != "brannoc_pull_1" else 0
	_top = 0
	_keep_cursor_shown()
	pages_shown.append(pull_line)
	_play_voice(pull_line)
	_root.queue_redraw()

## A on a row: Brannoc empties that item's sockets into the backpack for his fee (or says why not).
func pull_row(i: int) -> void:
	if i < 0 or i >= pull_items.size():
		return
	var why := Smith.pull(world.player.state, pull_items[i])
	match why:
		"":
			world.ui_sound("ui_gold")
			world.after_pull()
			open_pull("brannoc_pull_done")
		"no_gold":
			world.ui_sound("ui_error")
			open_pull("brannoc_pull_gold")
		"no_room":
			world.ui_sound("ui_error")
			open_pull("brannoc_pull_room")

## B / Escape / Back in the list: back to his menu, on Pull coals.
func back_to_menu() -> void:
	world.ui_sound("ui_select")
	_show_menu()
	cursor = maxi(options.find("pull"), 0)
	_root.queue_redraw()

func pull_label(i: int) -> String:
	if i >= pull_items.size():
		return GameData.text("talk_back")
	var it := pull_items[i]
	var coals: Array[String] = []
	for s: Item in it.socketed:
		coals.append(s.display_name())
	var worn := world.player.state.equipment.values().has(it)
	return GameData.text("talk_pull_row_worn" if worn else "talk_pull_row") % [it.display_name(), ", ".join(coals), Smith.fee(it)]

func _keep_cursor_shown() -> void:
	if cursor < _top:
		_top = cursor
	elif cursor >= _top + PULL_ROWS:
		_top = cursor - PULL_ROWS + 1
	_top = clampi(_top, 0, maxi(options.size() - PULL_ROWS, 0))

func _row_shown(i: int) -> bool:
	return mode != "pull" or (i >= _top and i < _top + PULL_ROWS)

## This person's view of what is happening in the hero's act (one entry per act).
func act_lines() -> Array:
	return QuestBook.town_lines(world.player.state, npc)

## A line's id for the hero's class: <id>@<class> when that exists (QUESTS_PLAN §8.1), else <id>.
func line_id(id: String) -> String:
	var v := "%s@%s" % [id, "leechwright"]
	return v if GameData.has_text(v) else id

static func speaker_of(id: String) -> String:
	return id.split("_")[0]

func speaker_name(id: String) -> String:
	var who := speaker_of(id)
	if who == "hero":
		return GameData.text("speaker_hero")
	return GameData.text("npc_" + who)

## The recorded voice for a line, if its file exists; silence otherwise.
func _play_voice(id: String) -> void:
	voice.stop()
	var path := voice_dir + id + ".ogg"
	if ResourceLoader.exists(path):
		voice.stream = load(path)
		voice.play()
		voice_log.append(id + ":voice")
	else:
		voice_log.append(id)

## The line on screen now ("" on the menu: the greeting is drawn separately).
func current_line() -> String:
	return line_id(str(pages[page])) if mode == "pages" and page < pages.size() else ""

# --- Input ---------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if _unlock_pending:
		var held := false
		for a: String in HELD:
			held = held or (InputMap.has_action(a) and Input.is_action_pressed(a))
		if not held:
			_unlock_pending = false
			if world and not (world.menu and world.menu.is_open()) and not (world.waypoint_menu and world.waypoint_menu.is_open):
				world.player.input_locked = false
	if not is_open:
		return
	if not _armed:
		_armed = not (Input.is_action_pressed("inv_select") or Input.is_action_pressed("interact") or Input.is_action_pressed("basic_attack") or Input.is_action_pressed("move_click"))
		return
	if mode == "menu" or mode == "pull":
		if Input.is_action_just_pressed("inv_up"):
			cursor = wrapi(cursor - 1, 0, options.size())
			_keep_cursor_shown()
			world.ui_sound("ui_tab")
			_root.queue_redraw()
		elif Input.is_action_just_pressed("inv_down"):
			cursor = wrapi(cursor + 1, 0, options.size())
			_keep_cursor_shown()
			world.ui_sound("ui_tab")
			_root.queue_redraw()
	if Input.is_action_just_pressed("inv_select"):
		if mode == "pages":
			next_page()
		else:
			choose(cursor)
	elif Input.is_action_just_pressed("ui_cancel"):
		if mode == "pull":
			back_to_menu()
		else:
			close()

func option_rect(i: int) -> Rect2:
	if mode == "pull":
		return Rect2(PANEL.position + Vector2(40, 150 + (i - _top) * (PULL_ROW.y + PULL_ROW_GAP)), PULL_ROW)
	return Rect2(PANEL.position + Vector2(PANEL.size.x - OPTION.x - 36, 92 + i * (OPTION.y + 10)), OPTION)

func _on_gui_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventMouseButton and event.pressed and mode == "pull" and PANEL.has_point(event.position) \
			and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		cursor = clampi(cursor + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, options.size() - 1)
		_keep_cursor_shown()
		_root.queue_redraw()
		return
	if event is InputEventMouseMotion and mode != "pages":
		for i in options.size():
			if _row_shown(i) and option_rect(i).has_point(event.position) and cursor != i:
				cursor = i
				_root.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not PANEL.has_point(event.position):
			close()
		elif mode == "pages":
			next_page()
		else:
			for i in options.size():
				if _row_shown(i) and option_rect(i).has_point(event.position):
					choose(i)
					return

## A click at a screen point (tests; the same as the mouse).
func click(p: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = p
	_on_gui_input(e)

# --- Drawing -------------------------------------------------------------------------------------

func _draw_panel() -> void:
	var ci := _root
	ci.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(0, 0, 0, 0.35))
	UiSkin.draw_panel(ci, PANEL)
	var x := PANEL.position.x + 40
	var y := PANEL.position.y + 50
	var pad := world.player.device == Player.Device.PAD
	var text_w := PANEL.size.x - 80
	var id := ""
	var who := GameData.text("npc_" + npc)
	if mode == "pages":
		id = current_line()
		who = speaker_name(id)
	elif mode == "pull":
		id = pull_line
	else:
		id = str(QuestBook.town(npc).get("greet", ""))
		text_w = PANEL.size.x - OPTION.x - 120
	UiSkin.draw_header(ci, Vector2(x, y), who, 26)
	if id != "" and not QuestBook.is_final(id):
		var tag := GameData.text("talk_draft")
		UiSkin.draw_text(ci, Vector2(PANEL.end.x - 40 - UiSkin.text_width(tag, 14), y - 4), tag, UiSkin.RED, 14)
	if id != "":
		var para := TextParagraph.new()
		para.width = text_w
		para.add_string(GameData.text(id), UiSkin.font(), UiSkin.fs(22))
		para.draw(ci.get_canvas_item(), Vector2(x, y + 24), UiSkin.TEXT)
	var help := ""
	if mode == "pages":
		UiSkin.draw_text(ci, Vector2(PANEL.end.x - 120, PANEL.end.y - 24), GameData.text("talk_page") % [page + 1, pages.size()], UiSkin.DIM, 15)
		help = GameData.text("talk_help_pad" if pad else "talk_help_kbm") % [Bindings.label("inv_select", pad), Bindings.label("ui_cancel", pad)]
	elif mode == "pull":
		var gold := GameData.text("talk_gold") % world.player.state.gold
		UiSkin.draw_text(ci, Vector2(PANEL.end.x - 40 - UiSkin.text_width(gold, 16), y + 22), gold, UiSkin.TEXT, 16)
		for i in range(_top, mini(_top + PULL_ROWS, options.size())):
			var r := option_rect(i)
			UiSkin.draw_chip(ci, r, pull_label(i), i == cursor, 18)
			if i == cursor:
				UiSkin.draw_focus(ci, r)
		if _top > 0 or _top + PULL_ROWS < options.size():
			var more := GameData.text("talk_pull_more") % [cursor + 1, options.size()]
			UiSkin.draw_text(ci, Vector2(PANEL.end.x - 40 - UiSkin.text_width(more, 15), PANEL.end.y - 24), more, UiSkin.DIM, 15)
		help = GameData.text("talk_help_pull_pad" if pad else "talk_help_pull_kbm") % [Bindings.label("inv_select", pad), Bindings.label("ui_cancel", pad)]
	else:
		var service := str(QuestBook.town(npc).get("service", "talk_trade"))
		for i in options.size():
			var r := option_rect(i)
			var label := GameData.text({"talk": "talk_talk", "service": service, "pull": str(QuestBook.town(npc).get("pull", "talk_pull")), "leave": "talk_leave"}[options[i]])
			UiSkin.draw_chip(ci, r, label, i == cursor, 20)
			if i == cursor:
				UiSkin.draw_focus(ci, r)
		help = GameData.text("talk_help_menu_pad" if pad else "talk_help_menu_kbm") % [Bindings.label("inv_select", pad), Bindings.label("ui_cancel", pad)]
	UiSkin.draw_text(ci, Vector2(x, PANEL.end.y - 24), help, UiSkin.DIM, 15)
