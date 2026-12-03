extends "res://tools/tests/test_base_m4a.gd"
## M4f (QUESTS_PLAN §7, slice Q-3): the talk panel, with the tests' private pad (real joypad events) and the mouse. A next to
## Brannoc opens his quest conversation first: the speaker's name, the words, a page count, a DRAFT tag (Tim has signed no
## line off yet); A turns the page and the hero speaks his own lines; at the end the step moves on and the menu shows his
## greeting over Talk / Trade / Leave. Talk plays what he thinks is happening in Act 1 (the save's act); the mouse turns
## pages and chooses. A voice slot: a missing file is silence, a file that exists plays. The buttons: the panel owns them
## while open (the hero is locked); B closes it without the hero dodging; the A that chooses Trade does not buy anything;
## the play buttons come back only once let go. Pull coals (owner 2026-12-03) on the pad, the mouse and the keyboard: the
## A that opens his list pulls nothing, A pulls the chosen item's coals for the fee, B / Escape go back to his menu, a
## click on a row pulls, and short of gold he pulls nothing. The ember mark over a person with a quest conversation waiting. Writes
## nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_talk.tscn

const DEVICE := 7
const BUTTONS := {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "Start": JOY_BUTTON_START, "down": JOY_BUTTON_DPAD_DOWN, "up": JOY_BUTTON_DPAD_UP}

var w: Overworld

func bind_test_pad() -> void:
	for prop in ProjectSettings.get_property_list():
		var pname: String = prop.name
		if not pname.begins_with("input/"):
			continue
		var action := pname.trim_prefix("input/")
		if not InputMap.has_action(action):
			continue
		for e: InputEvent in ProjectSettings.get_setting(pname).events:
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				var c := e.duplicate() as InputEvent
				c.device = DEVICE
				InputMap.action_add_event(action, c)

func button(name: String, pressed: bool) -> void:
	var b := InputEventJoypadButton.new()
	b.button_index = BUTTONS[name]
	b.pressed = pressed
	b.pressure = 1.0 if pressed else 0.0
	b.device = DEVICE
	Input.parse_input_event(b)
	await frames(2)

func key(keycode: int) -> void:
	for down: bool in [true, false]:
		var k := InputEventKey.new()
		k.keycode = keycode
		k.physical_keycode = keycode
		k.pressed = down
		Input.parse_input_event(k)
		await frames(2)

func pad(name: String) -> void:
	await button(name, true)
	await button(name, false)

func run() -> void:
	bind_test_pad()
	w = await make_world()
	var st := w.player.state
	var tp := w.talk
	# The Relief Sledge done (owner 2026-12-02: the road first), so Brannoc's Quay Pot conversation waits.
	for ev: Array in [["talk", ["tova"]], ["near", ["sledge"]], ["waypoint", ["drift_road"]], ["portal", ["town"]], ["talk", ["tova"]]]:
		w.quest_event(ev[0], ev[1])
	await frames(2)
	var pack0 := st.backpack.count()
	var sign := (w.npcs.brannoc as Node3D).get_node("Sign") as Label3D
	var rune := func(kind: String) -> bool:
		var r := (w.npcs[kind] as Node3D).get_node_or_null("QuestRune") as Sprite3D
		return r != null and r.visible
	check(rune.call("brannoc") and not rune.call("tova"),
		"back from the road: the ember mark over Brannoc (The Quay Pot), none over Tova")
	check(w.tracker.title == "The Quay Pot" and w.tracker.line == GameData.text("quest_the_quay_pot_talk") and w.tracker.visible_now(),
		"the tracker shows The Quay Pot's first step: '%s'" % w.tracker.line)
	# --- Brannoc's quest conversation, on the pad ---
	w.put_hero(w.current.place("Brannoc").global_position + Vector3(0, 0, -1.5))
	await frames(2)
	var u := w.nearest_use(w.player)
	check(u.get("kind", "") == "brannoc", "(setup) next to Brannoc")
	w.use(u)
	await frames(2)
	check(tp.is_open and tp.mode == "pages" and tp.quest == "the_quay_pot" and tp.current_line() == "brannoc_qp_1" and w.player.input_locked,
		"A next to Brannoc opens his quest conversation first, and the panel owns the buttons")
	check(tp.speaker_name(tp.current_line()) == "Brannoc the smith" and not QuestBook.is_final(tp.current_line()), "his name over his words, with a DRAFT tag")
	check(tp.voice_log.back() == "brannoc_qp_1" and not tp.voice.playing, "no recorded voice yet: the page is silent")
	await pad("A")
	check(tp.page == 1 and tp.current_line() == "hero_qp_1" and tp.speaker_name("hero_qp_1") == "The Leechwright", "A: the next page; the hero speaks his own line")
	await pad("A")
	await pad("A")
	check(tp.page == 3 and st.backpack.count() == pack0, "(the amber comes when the conversation ends)")
	await pad("A")
	check(tp.mode == "menu" and tp.is_open and QuestBook.step_index(st, "the_quay_pot") == 1 and st.backpack.count() == pack0 + 3,
		"past the last page: the step moves on, his Rough Amber is in the pack, and his menu shows")
	check(not rune.call("brannoc") and sign.text == GameData.text("npc_brannoc"), "and his mark goes (nothing waits now)")
	check(tp.options == ["talk", "service", "pull", "leave"] and tp.pages_shown.back() == "brannoc_greet", "the menu: his greeting over Talk, Trade, Pull coals, Leave")
	# --- Talk: Act 1's view, with the mouse ---
	tp.click(tp.option_rect(0).get_center())
	check(tp.mode == "pages" and tp.pages == QuestBook.town("brannoc").act_1 and st.act == 1, "Talk: what he thinks is happening in Act 1 (the save's act)")
	tp.click(TalkPanel.PANEL.get_center())
	check(tp.page == 1, "a click turns the page")
	tp.click(TalkPanel.PANEL.get_center())
	check(tp.mode == "menu", "past the last page, back to the menu")
	# --- Trade with A held: the shop opens, the A buys nothing ---
	var gold0 := st.gold
	st.gold = 100000
	pack0 = st.backpack.count()
	await pad("down")
	check(tp.cursor == 1, "d-pad down: Trade")
	await button("A", true)
	await frames(6)
	var bought_nothing := st.backpack.count() == pack0 and st.gold == 100000
	check(not tp.is_open and w.menu.is_open() and w.menu.inventory.side == "shop" and bought_nothing,
		"A on Trade opens his shop, and that A (still held) buys nothing")
	await button("A", false)
	await frames(2)
	check(st.backpack.count() == pack0 and st.gold == 100000, "nor when it is let go")
	st.gold = gold0
	w.menu.close()
	await frames(2)
	# --- B closes without the hero dodging, and the play buttons come back only once let go ---
	w.put_hero(w.current.place("Tova").global_position + Vector3(0, 0, -1.5))
	await frames(2)
	w.use(w.nearest_use(w.player))
	await frames(2)
	check(tp.is_open and tp.mode == "menu" and tp.npc == "tova", "Tova has nothing for this hero yet: her menu")
	var charges := w.player.dodge_charges
	await button("B", true)
	check(not tp.is_open and w.player.input_locked, "B closes the panel; the hero stays locked while B is held")
	await frames(4)
	await button("B", false)
	await frames(3)
	check(not w.player.input_locked and w.player.dodge_charges == charges, "let go, the hero has the buttons back, and he did not dodge")
	# --- Review 2026-12-03: Escape and Start close the panel and open nothing; J, I, C, K and View open nothing over it ---
	for keycode: int in [KEY_J, KEY_I, KEY_C, KEY_K, KEY_TAB]:
		w.use(w.nearest_use(w.player))
		await frames(2)
		await key(keycode)
		check(tp.is_open and not w.menu.is_open() and not w.world_map.full, "a menu key (%s) opens nothing over the talk panel" % OS.get_keycode_string(keycode))
		tp.close()
		await frames(6)
	w.use(w.nearest_use(w.player))
	await frames(2)
	await key(KEY_ESCAPE)
	check(not tp.is_open and not w.menu.is_open(),
		"Escape closes the panel and opens nothing (not the Inventory)")
	await frames(6)
	w.use(w.nearest_use(w.player))
	await frames(2)
	await pad("Start")
	check(tp.is_open and not w.menu.is_open(), "Start opens nothing over the talk panel")
	await pad("B")
	await frames(6)
	# --- Leave with the mouse; a click outside closes ---
	w.use(w.nearest_use(w.player))
	await frames(2)
	tp.click(Vector2(20, 20))
	check(not tp.is_open, "a click outside the panel closes it")
	await frames(3)
	# --- The voice slot: a line whose file exists plays ---
	tp.voice_dir = "res://assets/sounds/kenney_rpg/"
	w.use(w.nearest_use(w.player))
	await frames(2)
	tp._start_pages(["metalPot1"])
	await frames(1)
	check(tp.voice_log.back() == "metalPot1:voice" and tp.voice.stream != null, "a line with a recorded file plays it (the voice slot)")
	tp.voice_dir = "res://assets/voice/"
	tp.close()
	await frames(3)
	check(DirAccess.dir_exists_absolute("res://assets/voice") and FileAccess.file_exists("res://assets/voice/README.md"), "assets/voice/ is where the recorded lines go (its README names them)")
	await _pull_coals()

## Brannoc pulls coals (owner 2026-12-03), with the pad, then the mouse and the keyboard.
func _pull_coals() -> void:
	var st := w.player.state
	var tp := w.talk
	var r := RandomNumberGenerator.new()
	var lancet := st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 2))
	Forging.insert(lancet, st.new_item(Item.make("cinder", "soot")), r)
	Forging.insert(lancet, st.new_item(Item.make("cinder", "tallow")), r)
	check(st.backpack.add(lancet), "(setup) a lancet with Soot then Tallow in the pack")
	var gold0 := st.gold
	st.gold = 500
	w.put_hero(w.current.place("Brannoc").global_position + Vector3(0, 0, -1.5))
	await frames(2)
	w.use(w.nearest_use(w.player))
	await frames(2)
	check(tp.is_open and tp.mode == "menu" and tp.npc == "brannoc", "(setup) Brannoc's menu")
	await pad("down")
	await pad("down")
	check(tp.cursor == tp.options.find("pull"), "d-pad down twice: Pull coals")
	await button("A", true)
	await frames(4)
	check(tp.mode == "pull" and tp.pull_items == [lancet] and tp.options == ["item", "back"] and tp.pull_line == "brannoc_pull_1"
		and not QuestBook.is_final("brannoc_pull_1"), "A: his list (the lancet, Back) under his DRAFT line")
	check(lancet.socketed.size() == 2 and st.gold == 500, "that A, still held, pulls nothing")
	await button("A", false)
	await pad("A")
	var fee := Smith.fee(lancet)
	check(lancet.socketed.is_empty() and st.gold == 500 - fee and tp.pull_line == "brannoc_pull_done" and tp.pull_items.is_empty(),
		"A on the lancet: both coals out for %d gold; the list is empty now" % fee)
	check(st.backpack.items().filter(func(it: Item) -> bool: return it.kind == "cinder").size() >= 2, "the coals are in the pack")
	await pad("B")
	check(tp.is_open and tp.mode == "menu" and tp.cursor == tp.options.find("pull"), "B: back to his menu, on Pull coals")
	await pad("B")
	await frames(6)
	check(not tp.is_open, "B again closes the panel")
	# --- The mouse, short of gold, then paid; Escape goes back ---
	Forging.insert(lancet, st.new_item(Item.make("cinder", "soot")), r)
	st.gold = fee - 1
	w.use(w.nearest_use(w.player))
	await frames(2)
	tp.click(tp.option_rect(tp.options.find("pull")).get_center())
	check(tp.mode == "pull" and tp.pull_items == [lancet], "a click on Pull coals opens his list")
	tp.click(tp.option_rect(0).get_center())
	check(tp.pull_line == "brannoc_pull_gold" and lancet.socketed.size() == 1 and st.gold == fee - 1, "short of the fee: he pulls nothing and says so")
	st.gold = fee
	tp.click(tp.option_rect(0).get_center())
	check(tp.pull_line == "brannoc_pull_done" and lancet.socketed.is_empty() and st.gold == 0, "a click on the row pulls it")
	await key(KEY_ESCAPE)
	check(tp.is_open and tp.mode == "menu", "Escape in his list goes back to his menu")
	tp.click(tp.option_rect(tp.options.find("pull")).get_center())
	check(tp.pull_line == "brannoc_pull_none" and tp.options == ["back"], "nothing socketed: he says so, and offers only Back")
	tp.click(tp.option_rect(0).get_center())
	check(tp.mode == "menu", "a click on Back: his menu")
	tp.close()
	await frames(6)
	st.backpack.remove(lancet)
	st.gold = gold0
