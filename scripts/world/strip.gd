class_name Strip
extends GameWorld
## M1a's grey-box combat strip (scenes/main/strip.tscn, built by tools/build_strip.gd): a 40 x 120 m road
## with a fire at the start, Leeched and hound packs (levels 1-2), a champion pack (level 3), one unique
## Leeched with its minions (level 3) and a far end. Resting at the fire refills life, Warmth and the
## potions by the fire, saves, and fills the road again (respawns every pack), so levels 1-4 can be farmed
## in a few minutes. Dying costs 10% of your gold and brings you back to the fire; the unique resets.
## M1b, the loot loop: kills drop loot (§6); the start square has a chest that opens once per save (1 Tallow,
## 4 Soot, 3 Rough Amber), Brannoc the smith (buys anything, sells gear, Tinder and always a 2-socket Plain
## Gutting Lancet) and the personal stash. A (or F, or a click) uses the nearest of them, or picks up the
## nearest item; gold and potions are picked up by walking over them.

const FIRE_REACH := 3.2               ## m: rest by standing this close and pressing A / F (or clicking it)
const PICKUP_REACH := 1.1
const NPC_REACH := 2.6                ## the chest, the stash and Brannoc
const ITEM_REACH := 1.8               ## A picks up the nearest item this close

@export var with_loot := true         ## M1b drops (tests of M1a mechanics turn it off)

@export var save_enabled := true
@export var save_path := CharacterState.DEFAULT_PATH
@export var load_on_start := true

var fire: Node3D
var spawns: Node3D
var nav_region: NavigationRegion3D
var unique: Enemy
var rests := 0
var _pickups: Array[Dictionary] = []  ## {pos, kind, node}
var _pack_id := 0
var _area_started := false           ## the initial reset has run after navigation is ready
var vendor := Vendor.new()
var buyback := Buyback.new()          ## owner 2026-11-30: the last 12 items sold to any vendor (session only, never saved)
var _shop_vendor: Vendor              ## the open shop's keeper (M4a: Brannoc, Tova or Hessa)
var shop_title := "panel_shop"        ## the shop panel's name (M4a: whose shop it is)
var chest: Node3D
var stash_box: Node3D
var brannoc: Node3D
var shop_open := false
var _pending := {}                    ## a clicked target to walk to: {"kind", "pos", "entry"}
var _loot_choice := {}                ## the drop D-right chose among several in reach (A takes it), or {}
var _clock := 0.0
var hero_is_new := false             ## M4f: this run started a new hero (not loaded from a save)
var _hollowed: EnemyDef = preload("res://data/enemies/hollowed.tres")   ## C0: `-- swap=hollowed:...` swaps it in _ready
var _hound: EnemyDef = preload("res://data/enemies/frostjaw_hound.tres")

func _ready() -> void:
	if GameData.family_swaps().has("hollowed"):
		_hollowed = load("res://data/enemies/%s.tres" % GameData.family_swaps().hollowed)
	fire = get_node_or_null("Fire")
	spawns = get_node_or_null("Spawns")          # M4a's world has none: its zones hold the packs
	nav_region = get_node_or_null("NavRegion")
	# Command-line switches after "--": save=off (agent and smoke runs never touch the owner's save),
	# save_path=user://other.json.
	for a in OS.get_cmdline_user_args():
		if a == "save=off":
			save_enabled = false
		elif a.begins_with("save_path="):
			save_path = a.trim_prefix("save_path=")
	# `-- god nomobs unlock` (debug builds): the slot's hero still loads (read-only), but nothing is written; `unlock`
	# starts a fresh hero instead of loading.
	debug_run = DebugFlags.any()
	loot_enabled = with_loot
	super._ready()
	player.god = DebugFlags.god_on()
	player.debug_god = player.god
	chest = get_node_or_null("Chest")
	stash_box = get_node_or_null("Stash")
	brannoc = get_node_or_null("Brannoc")
	_dress_start_square()
	var loaded := false
	hero_is_new = true
	if save_enabled and load_on_start and not DebugFlags.unlock_on():
		var err := player.state.load_from(save_path)
		loaded = err == ""
		if not loaded and err != "no save":
			push_warning("Strip: save not loaded (%s); starting a new hero" % err)
	hero_is_new = not loaded
	if not loaded:
		player.state.reset_new(Tuning.start_gold)
	on_state_loaded()
	if DebugFlags.unlock_on() and not self is Overworld:
		setup_unlock()
		player.gear_view.refresh()
		_update_chest_look()
	player.refill()
	player.revive_at(respawn_point())
	crowd.set_preset(play_preset)
	if auto_spawn:
		await navigation_ready()
		reset_area()

## Shared unsaved level-30 test hero.
func setup_unlock() -> void:
	var st := player.state
	var lvl := DebugFlags.UNLOCK_LEVEL
	st.add_xp(Rules.xp_for_level(lvl) - st.xp)
	st.stats["vitality"] = int(Rules.BASE_STATS.vitality) + 3 * (lvl - 1)
	st.stats["spirit"] = int(Rules.BASE_STATS.spirit) + 2 * (lvl - 1)
	st.stat_points = 0
	st.ranks = {"open_vein": 4, "heartburst": 2, "red_mist": 1, "leech_bolt": 1, "raise_thrall": 2, "red_thaw": 1}
	st.skill_points = (lvl - 1) * Rules.SKILL_POINTS_PER_LEVEL
	for rank: int in st.ranks.values():
		st.skill_points -= rank
	st.slots = ["basic_attack", "leech_bolt", "open_vein", "heartburst", "raise_thrall", "red_thaw"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3012
	for pair: Array in [["main_hand", "gutting_lancet"], ["off_hand", "clay_vessel"], ["helm", "wool_hood"],
			["body", "quilted_coat"], ["gloves", "mittens"], ["boots", "fur_boots"], ["belt", "rope_belt"],
			["ring_l", "ring"], ["ring_r", "ring"], ["amulet", "amulet"]]:
		st.equipment[pair[0]] = st.new_item(Loot.make_item(pair[1], "rare", lvl, rng))
	st.gold = 50000
	st.chest_opened = true
	st.belt = ["blood", "blood", "warmth", "warmth", "blood", "blood", "warmth", "warmth"]
	st.gear_changed()
	player.refill()

## After a load (or a new hero): the filter, labels and the gear view follow the saved hero.
func on_state_loaded() -> void:
	ground.preset = player.state.filter
	ground.hero_level = player.state.level
	ground.labels_on = player.state.labels
	ground.refilter()
	player.gear_view.refresh()
	_update_chest_look()

## Brannoc's grey-box body (the hero's model, in a smith's leather and iron) and the chest's lid.
func _dress_start_square() -> void:
	if brannoc and brannoc.get_child_count() == 0:
		var model: Node3D = (load("res://assets/characters/kenney_mini/character-female-a.glb") as PackedScene).instantiate()
		model.scale = Vector3.ONE * 2.4
		model.rotation.y = PI * 0.75
		brannoc.add_child(model)
		var leather := StandardMaterial3D.new()
		leather.albedo_color = Color(0.36, 0.27, 0.2)
		for n in model.find_children("*", "MeshInstance3D"):
			(n as MeshInstance3D).material_override = leather
		var ap := model.find_children("*", "AnimationPlayer")
		if ap.size() > 0 and (ap[0] as AnimationPlayer).has_animation("idle"):
			(ap[0] as AnimationPlayer).get_animation("idle").loop_mode = Animation.LOOP_LINEAR
			(ap[0] as AnimationPlayer).play("idle")
	for pair in [[chest, "place_chest"], [stash_box, "place_stash"], [brannoc, "npc_brannoc"]]:
		var n: Node3D = pair[0]
		if n and n.get_node_or_null("Sign") == null:
			var l := Label3D.new()
			l.name = "Sign"
			l.layers = SIGN_LAYER
			l.text = GameData.text(pair[1])
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.fixed_size = true
			l.pixel_size = 0.0008
			l.font_size = 24
			l.outline_size = 6
			l.modulate = Color(0.85, 0.82, 0.75)
			l.position = Vector3(0, 2.6 if n == brannoc else 1.4, 0)
			n.add_child(l)

func _update_chest_look() -> void:
	if chest:
		var sign := chest.get_node_or_null("Sign") as Label3D
		if sign:
			sign.modulate = Color(0.5, 0.5, 0.5) if player.state.chest_opened else Color(0.95, 0.85, 0.6)

func nav_probe_point() -> Vector3:
	return respawn_point()

func respawn_point() -> Vector3:
	return fire.global_position + Vector3(0.0, 0.0, -3.0)

## Rest at the fire: everything comes back.
func rest() -> void:
	rests += 1
	player.refill()
	reset_area()
	save_game()
	if hud:
		hud.show_message(GameData.text("msg_rest"))

## Clears the road, restores its packs if enabled, and restocks the potions by the fire.
func reset_area() -> void:
	crowd.clear_hostiles()
	crowd.corpses.clear()
	projectiles.clear()
	unique = null
	_spawn_packs()
	for p in _pickups:
		if is_instance_valid(p.node):
			(p.node as Node).queue_free()
	_pickups.clear()
	var kinds := ["blood", "blood", "warmth", "warmth"]
	for i in kinds.size():
		var a := TAU * i / kinds.size() + 0.4
		_add_pickup(fire.global_position + Vector3(cos(a) * 2.2, 0.0, sin(a) * 2.2), kinds[i])
	_area_started = true

func toggle_debug(which: String) -> void:
	super.toggle_debug(which)
	if which != "nomobs" or not _area_started or not DebugFlags.allowed():
		return
	if DebugFlags.nomobs_on():
		unique = null
	else:
		_spawn_packs()

func _spawn_packs() -> void:
	if DebugFlags.nomobs_on():
		return
	_pack_id = 0
	for m: Node in spawns.get_children():
		if m is Marker3D:
			_spawn_pack(m as Marker3D)

## A spawn marker's metadata: family, count, level, variant, affixes, radius, name.
func _spawn_pack(m: Marker3D) -> void:
	var family: String = m.get_meta("family", "hollowed")
	var def := _hound if family == "frostjaw_hound" else _hollowed
	var count: int = m.get_meta("count", 1)
	var level: int = m.get_meta("level", 1)
	var variant: String = m.get_meta("variant", "normal")
	var affixes: Array = m.get_meta("affixes", [])
	var radius: float = m.get_meta("radius", 3.0)
	var shown: String = m.get_meta("name", "")
	var minions: int = m.get_meta("minions", 0)
	var pack := _pack_id
	_pack_id += 1
	var map := get_world_3d().navigation_map
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(m.name)
	for i in count + minions:
		var is_minion := i >= count
		var a := TAU * i / maxf(1.0, count + minions) + rng.randf_range(-0.3, 0.3)
		var r := 0.0 if (i == 0 and variant == "unique") else radius * rng.randf_range(0.4, 1.0)
		var p := m.global_position + Vector3(cos(a) * r, 0.0, sin(a) * r)
		p = crowd.ground(NavigationServer3D.map_get_closest_point(map, p))
		var opts := {"level": level, "variant": "minion" if is_minion else variant, "pack": pack, "aggro": false,
				"affixes": (["swift"] if is_minion and affixes.has("swift") else (affixes if not is_minion else []))}
		if not is_minion and shown != "":
			opts["name"] = GameData.text(shown)
		var e := crowd.spawn_enemy(def, p, opts)
		e.facing = Vector3(-cos(a), 0, -sin(a))
		if not is_minion and variant == "unique":
			unique = e

func _add_pickup(pos: Vector3, kind: String) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.16
	cyl.height = 0.4
	mi.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.08, 0.1) if kind == "blood" else Color(0.95, 0.55, 0.15)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 0.6
	mi.material_override = mat
	add_child(mi)
	mi.global_position = pos + Vector3(0, 0.2, 0)
	_pickups.append({"pos": pos, "kind": kind, "node": mi})

func pickups_left() -> int:
	return _pickups.size()

# --- Things to use: the fire, the chest, Brannoc, the stash, items on the ground ------------------

## [{"kind", "pos", "reach"}] for the start square's fixed things.
func _places() -> Array:
	var out := [{"kind": "fire", "pos": fire.global_position, "reach": FIRE_REACH}]
	if chest:
		out.append({"kind": "chest", "pos": chest.global_position, "reach": NPC_REACH})
	if brannoc:
		out.append({"kind": "brannoc", "pos": brannoc.global_position, "reach": NPC_REACH})
	if stash_box:
		out.append({"kind": "stash", "pos": stash_box.global_position, "reach": NPC_REACH})
	return out

## What A (or F) would use now: the nearest thing in reach, items included. {} if nothing.
func nearest_use(hero: Player) -> Dictionary:
	if not hero.alive:
		return {}
	var best := {}
	var best_d := INF
	for pl: Dictionary in _places():
		var d := _flat_dist(hero.global_position, pl.pos)
		if d <= float(pl.reach) and d < best_d:
			best_d = d
			best = pl
	# A drop chosen with D-right wins while it is still there and in reach (owner playtest 2026-12-01).
	if not _loot_choice.is_empty():
		if loot_in_reach(hero).has(_loot_choice):
			return {"kind": "item", "pos": _loot_choice.pos, "entry": _loot_choice}
		_loot_choice = {}
	var e := ground.nearest(hero.global_position, ITEM_REACH)
	if not e.is_empty():
		var d := _flat_dist(hero.global_position, e.pos)
		if d < best_d:
			best = {"kind": "item", "pos": e.pos, "entry": e}
	return best

## The shown drops A could pick up from where the hero stands, in the order they fell (a stable order to cycle in).
func loot_in_reach(hero: Player) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in ground.entries():
		if e.decision.show and _flat_dist(hero.global_position, e.pos) <= ITEM_REACH:
			out.append(e)
	return out

## D-right: A's pick moves to the next drop in reach (owner playtest 2026-12-01: overlapping loot on the pad). False
## when fewer than two are in reach.
func cycle_loot(hero: Player) -> bool:
	var list := loot_in_reach(hero)
	if list.size() < 2:
		return false
	var now := nearest_use(hero)
	var i := list.find(now.get("entry", {})) if now.get("kind", "") == "item" else -1
	_loot_choice = list[(i + 1) % list.size()]
	ui_sound("ui_select")
	return true

func can_interact(hero: Player) -> bool:
	return not nearest_use(hero).is_empty()

func try_interact(hero: Player) -> bool:
	return use(nearest_use(hero))

func use(what: Dictionary) -> bool:
	if what.is_empty():
		return false
	match str(what.kind):
		"fire": rest()
		"chest": open_chest()
		"brannoc": open_shop()
		"stash": open_stash()
		"item": return pick_up(what.entry)
	return true

func interact_point(p: Vector3) -> bool:
	return _flat_dist(p, fire.global_position) <= 1.5 and _flat_dist(player.global_position, fire.global_position) <= FIRE_REACH

## A left click on an item (or its label), the chest, the stash or Brannoc: walk there and use it.
func click_interact(screen_pos: Vector2, ground_point: Vector3) -> bool:
	var what := click_target(screen_pos, ground_point)
	if what.is_empty():
		return false
	if _flat_dist(player.global_position, what.pos) <= float(what.get("reach", NPC_REACH)):
		use(what)
	else:
		_pending = what
		player.move_to(NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, what.pos))
	return true

## What a left click there would walk to and use (an item or its label, the chest, the stash, Brannoc), or {}.
func click_target(screen_pos: Vector2, ground_point: Vector3) -> Dictionary:
	var e := ground.at_screen(rig.camera, screen_pos, ground_point)
	if not e.is_empty():
		return {"kind": "item", "pos": e.pos, "entry": e, "reach": ITEM_REACH}
	for pl: Dictionary in _places():
		if pl.kind != "fire" and _flat_dist(ground_point, pl.pos) <= 1.3:
			return pl
	return {}

## The game cursor's "use" look: what click_target finds, or the fire.
func hover_target(screen_pos: Vector2, ground_point: Vector3) -> Dictionary:
	if interact_point(ground_point):
		return {"kind": "fire"}
	return click_target(screen_pos, ground_point)

## What a full backpack says when an item will not go in (the Overworld adds the town portal).
func no_room_text() -> String:
	return GameData.text("msg_no_room")

## Picks up a drop: gold to the purse, a potion to the belt (else the backpack), gear the hero can wear into its empty
## slot when auto-equip is on (`CharacterState.auto_equip_slot`), anything else to the backpack.
func pick_up(e: Dictionary) -> bool:
	if e.is_empty():
		return false
	var st := player.state
	if e.item == null:
		st.gold += int(e.gold)
		st.changed.emit()
		ground.remove_entry(e)
		ui_sound("ui_gold")
		return true
	var it: Item = e.item
	if it.kind == "potion" and st.add_potion(CharacterState.potion_kind(it.id)):
		ground.remove_entry(e)
		ui_sound("ui_pickup")
		return true
	st.new_item(it)
	var slot := st.auto_equip_slot(it) if Tuning.auto_equip else ""
	if slot != "":
		st.equip(it, slot)
		place_belt_spill()
		ground.remove_entry(e)
		ui_sound("ui_equip")
		if hud:
			hud.show_message(GameData.text("msg_auto_equipped") % it.display_name())
		quest_event("pickup", QuestBook.item_tags(it))
		return true
	if not st.backpack.add(it):
		if hud:
			hud.show_message(no_room_text())
		ui_sound("ui_error")
		return false
	st.changed.emit()
	ground.remove_entry(e)
	ui_sound("ui_pickup")
	quest_event("pickup", QuestBook.item_tags(it))
	return true

## The start chest (M1b seeding): opens once per save, 1 Tallow, 4 Soot and 3 Rough Amber on the ground.
func open_chest() -> void:
	if player.state.chest_opened:
		if hud:
			hud.show_message(GameData.text("msg_chest_empty"))
		return
	player.state.chest_opened = true
	ui_sound("ui_chest_open")
	var drops := []
	for row: Array in GameData.items().start_chest:
		for i in int(row[2]):
			drops.append({"kind": "item", "item": Item.make(str(row[0]), str(row[1]))})
	scatter(drops, _chest_point() + Vector3(0, 0, -1.4))
	_update_chest_look()
	save_game()
	if hud:
		hud.show_message(GameData.text("msg_chest"))

func open_shop() -> void:
	vendor.on_open(player.state.level, _clock)
	_shop_vendor = vendor
	shop_open = true
	if menu:
		menu.open_inventory("shop")

func close_shop() -> void:
	if shop_open:
		shop_open = false
		(_shop_vendor if _shop_vendor else vendor).on_close(_clock)

func open_stash() -> void:
	ui_sound("ui_chest_open")
	if menu:
		menu.open_inventory("stash")

## Puts potions knocked out of the belt (a belt taken off) in the backpack, else on the ground.
func place_belt_spill() -> void:
	for k in player.state.take_belt_spill():
		var it := Item.make("potion", CharacterState.potion_item_id(k))
		player.state.new_item(it)
		if not player.state.backpack.add(it):
			ground.drop(it, 0, player.global_position, false)

## Drops an item from the cursor onto the ground at the hero's feet.
## The inventory's drop (the mouse outside the panel, X with an item held, R3): at the hero's feet, on the navmesh so A
## can reach it, kept past the ground's cap and shown whatever the loot filter says (a drop by hand is never lost).
func drop_from_hand(it: Item) -> Dictionary:
	ground.hero_level = player.state.level
	var p := player.global_position + player.facing * 0.5
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) > 0:
		var q := NavigationServer3D.map_get_closest_point(map, p)
		if Vector2(q.x - p.x, q.z - p.z).length() < 3.0:
			p = q
		else:
			p = player.global_position
	return ground.drop(it, 0, p, false, true)

static func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func respawn_hero() -> void:
	player.revive_at(respawn_point())
	# A boss resets (plan §4.1): the unique heals and goes home with its pack.
	if unique and is_instance_valid(unique) and unique.alive:
		unique.health = unique.max_health
	save_game()

func save_game() -> void:
	if save_enabled and not debug_run:
		var err := player.state.save_to(save_path)
		if err != OK:
			push_warning("Strip: save failed (%s)" % error_string(err))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and player:
		save_game()

func _process(delta: float) -> void:
	super._process(delta)
	_clock += delta
	if loot_enabled or ground.count() > 0:
		_tick_loot()
	# Auto-pickup by walking over potions (plan §4.1, PROPOSED: gold and potions only).
	for i in range(_pickups.size() - 1, -1, -1):
		var p: Dictionary = _pickups[i]
		if player.alive and _flat_dist(player.global_position, p.pos) <= PICKUP_REACH:
			if player.state.add_potion(p.kind):
				(p.node as Node).queue_free()
				_pickups.remove_at(i)
	if player.alive and not player.input_locked and Input.is_action_just_pressed("loot_next"):
		cycle_loot(player)
	if hud and hud._msg_t <= 0.0:
		var u := nearest_use(player)
		if not u.is_empty():
			# World events (2026-12-03): the button shown is the one for the device in hand ({use} -> "A" or "LMB / F").
			var pad := player.device == Player.Device.PAD
			hud.show_message(Prompt.fill(str(u.hint), pad) if u.has("hint") else _hint_for(str(u.kind)) + _loot_count_hint(u), 0.6)

## "   ·   D-right: next item (2 of 3)" under the pick-up hint when several drops are in reach (the pad's way to choose).
func _loot_count_hint(u: Dictionary) -> String:
	if u.get("kind", "") != "item" or player.device != Player.Device.PAD:
		return ""
	var list := loot_in_reach(player)
	if list.size() < 2:
		return ""
	return "   ·   " + GameData.text("hint_loot_next") % [Bindings.label("loot_next", true), list.find(u.entry) + 1, list.size()]

## The hint shown next to something A would use, with the use button for the device in hand ("A Open the chest").
func _hint_for(kind: String) -> String:
	var what := GameData.text({"fire": "msg_rest_hint", "chest": "hint_chest", "stash": "hint_stash", "brannoc": "hint_brannoc", "item": "hint_pickup"}.get(kind, "hint_pickup"))
	return Prompt.use_hint(what, player.device == Player.Device.PAD)

## Where the start chest's drops land (M4a's town has its chest at a marker).
func _chest_point() -> Vector3:
	return chest.global_position

## Walk-over pickup of gold and potions, the clicked target, the highlighted item and the labels.
func _tick_loot() -> void:
	var st := player.state
	ground.hero_level = st.level
	# Labels draw over everything, so they hide while the menu is up.
	ground.set_labels(st.labels != Input.is_action_pressed("show_labels") and not (menu and menu.is_open()))
	if not player.alive:
		return
	for e in ground.entries().duplicate():
		if GroundItems.is_auto(e) and e.decision.show and _flat_dist(player.global_position, e.pos) <= PICKUP_REACH:
			if e.item == null or st.add_potion(CharacterState.potion_kind((e.item as Item).id)):
				if e.item == null:
					st.gold += int(e.gold)
					st.changed.emit()
				ground.remove_entry(e)
				ui_sound("ui_gold" if e.item == null else "ui_pickup")
	if not _pending.is_empty():
		if player.path.is_empty() and _flat_dist(player.global_position, _pending.pos) > float(_pending.get("reach", NPC_REACH)) + 0.5:
			_pending = {}          # walked off somewhere else
		elif _flat_dist(player.global_position, _pending.pos) <= float(_pending.get("reach", NPC_REACH)):
			player.path = PackedVector3Array()
			var w := _pending
			_pending = {}
			if w.kind != "item" or ground.entries().has(w.entry):
				use(w)
	var u := nearest_use(player)
	ground.set_highlight(u.entry if u.get("kind", "") == "item" else {})

## The shop open now (Brannoc on the strip; M4a's town has three keepers).
func shop_vendor() -> Vendor:
	return _shop_vendor if _shop_vendor else vendor
