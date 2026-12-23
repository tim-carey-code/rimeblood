class_name Overworld
extends Strip
## M4a, "the road out" (GAME_PLAN.md §2 "How the world joins", §11 M4): the first-playable world. Saltwick Hold (the
## town), Drift Road (levels 1-3) and Blackpine Wood (4-7) are hand-built zone scenes (scenes/zones/, from
## tools/build_zones.gd), each with its own navmesh, laid out where they meet. This node keeps the hero, camera,
## crowd, HUD and menus, and loads zones into $Zones:
## - **Edges.** Within PRELOAD_M of an edge the next zone loads on a background thread
##   (ResourceLoader.load_threaded_request), is added, and dresses itself a few milliseconds a frame; when it is in,
##   both zones open their caps and navigation links, so you walk across without a pause. If you reach the edge
##   before it is ready, a short fade covers the wait (`fades` counts them). A zone you leave by more than UNLOAD_M
##   is freed (its pack memory stays, below).
## - **Packs** spawn when you come within SPAWN_M (one pack a frame) and are put away when you are far and they are
##   asleep; the zone memory keeps who is dead until the area resets (resting at the town fire, a reload, §8).
## - **Waypoints** (one per zone) are found by touching them; A at a waypoint opens the travel menu.
## - **Cellars** (2 per outdoor zone) are instances: their door fades you into a room far from the road; its stair
##   fades you back.
## - **Saves:** the character (with the zone of the last waypoint touched) and the shared stash, separate files.
##   Quitting anywhere and loading puts you at that waypoint (or the town) with everything you carry.
## - Events (Keep the Cairn Lit, Free the Frozen) run in ZoneEvents.
## - **The Whiteout** (C1, §8): one reached outdoor zone in the current chapter, 20 minutes on and 10 off in play time (WhiteoutClock, saved with
##   the hero). Packs that spawn in the storm are the hero's level + 2 (clamped), 30% bigger, give 25%
##   more XP, 1.5x Cinders and 8% Frozen; one Whiteout elite comes every 2 minutes spent in the storm. A phase change
##   touches nothing already spawned (engaged enemies stay, cleared packs stay cleared); the night look's Whiteout
##   (fog, outlines within 12 m) follows the hero in and out of the storm. The map shows the state and time left.
##   `-- whiteout=on|off`, `whiteout_left=S` and `whiteout_speed=N` set the clock for QA; `tools/play.sh whiteout` starts a
##   practice hero in the storm.
## Started by `tools/play.sh road` (M4a's own save slot, user://saves/m4a/: a new hero the first time, then he loads;
## `-- fresh` starts it over; the M1-M3 hero is not touched), `tools/play.sh world` (the owner's main save, migrated to
## v3) or `-- new` (a new hero, never saved).

const AI_PROPS := preload("res://scripts/world/ai_props.gd")
const NPC_SHADER := preload("res://systems/look/prop.gdshader")
const PRELOAD_M := 70.0               ## start loading the next zone this far before its edge
const UNLOAD_M := 90.0                ## free a zone once you are this far back from the edge it shares (beyond PRELOAD_M)
const SPAWN_M := 55.0                 ## packs spawn within this distance
const DESPAWN_M := 95.0               ## sleeping packs beyond this are put away (their dead are remembered)
const WAYPOINT_TOUCH := 3.5               ## m; 2.6 until the waypoint's stones became solid (2026-11-30), 3.2 until the owner's larger TRELLIS stones (2026-12-03): the ring's outside is ~2.6, the farthest standing spot ~3.4
const DRESS_BUDGET_US := 4000         ## dressing a loading zone: at most about 4 ms a frame
const FADE_TIME := 0.25
const AUTOSAVE_S := 30.0

signal zone_entered(zone_id: String)
signal zone_loaded(zone_id: String)

var zones := {}                       ## id -> Zone (in the tree)
var current: Zone
var shared := SharedStash.new()
var shared_path := SharedStash.DEFAULT_PATH
var memory := {}                      ## zone id -> {"dead": {pack: [idx]}, "spawned": {pack: true}, "chest": bool, "caches": {id: true}}
var fades := 0                        ## times a fade had to cover an edge that was not ready (tests: 0)
var travels := 0
var zone_log: Array[String] = []      ## zones entered, in order (tests, the bot)
var events: ZoneEvents
var world_map: WorldMap
var waypoint_menu: WaypointMenu
var healer := Healer.new()
var gambler := Gambler.new()
var npcs := {}                        ## kind -> Node3D (Brannoc, Tova, Hessa)
var talk: TalkPanel                   ## M4f: people speak (the talk panel); its service opens their shop
var tracker: QuestTracker             ## M4f: the tracked quest's step, under the corner map
var event_tracker: EventTracker       ## World events: the running event's tracker (in the quest tracker's place) and banners
var card: ActCard                     ## C1: the act card (a quest reward's "card"; the Journal's Cards page replays it)
var _card_waiting := ""               ## C1: an act card earned while another screen was open, shown once it closes
var quest_log: Array[String] = []     ## M4f: quest changes as they happened, "start:id", "step:id:n", "line:id:line", "done:id" (tests, the bot)
var _quest_place_t := 0.0
const QUEST_NEAR_M := 6.0             ## a quest place (Drift Road's wrecked sledges) counts within this
var new_hero := false                 ## `-- new`: a fresh hero, never saved
var fresh := false                    ## `-- fresh` with the M4a slot: delete it first (a new hero, saved)
var load_log: Array = []             ## [zone id, step, microseconds] for every step of a background load (tests, bench)
var _loading := {}                    ## zone id -> path (threaded loads in flight)
var _pending_open := {}               ## zone id -> true: loaded and dressing, edges not yet open
var _fade: ColorRect
var _fade_layer: CanvasLayer
var _busy := false                    ## a travel or cellar move is under way
var _cellar_return := {}              ## {"zone", "pos"} while in a cellar
var _pack_counter := 1000
var _spawn_queue: Array = []
var _autosave_t := AUTOSAVE_S
var _wp_was_near := false
var _by_waystone := false
const WAYSTONE_LINE_M := 12.0           ## m; within this of a found waystone, a step line may point at it (step_line)
var _portal_tip_checked := false      ## the first town check of a session has run (a hero waking outside a town is told too)
var _portal_tip_due := false          ## the town portal tip waits for the message line
var portal_tips := 0                  ## times the town portal tip was shown (tests)
const PORTAL_TIP_S := 6.0
var whiteout_speed := 1.0             ## M4d QA: the Whiteout clock runs this many times faster (`-- whiteout_speed=N`)
var whiteout_practice := false        ## M4d `tools/play.sh whiteout`: a level 6 hero at Blackpine's waypoint in the storm, unsaved
var whiteout_log: Array[String] = []  ## phases begun, in order (tests)
var whiteout_elites: Array[Enemy] = [] ## Whiteout elites alive (tests: no duplicates)
var _wo_look := false                 ## the look's Whiteout as last set by the storm (F10 can still flip it by hand)
var _wo_arg_phase := ""
var _wo_arg_left := -1.0
var _play_wall_us := 0                ## the play clock's last tick (wall clock), for frames slowed by hit-stop

func _init() -> void:
	night_look = true

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "new":
			new_hero = true
		elif a == "save=off":
			save_enabled = false
		elif a.begins_with("save_path="):
			save_path = a.trim_prefix("save_path=")
		elif a == "fresh":
			fresh = true
		elif a == "hound_fight":
			hound_fight = true
		elif a == "skarrow_fight":
			skarrow_fight = true
		elif a == "slush_gorge":
			slush_gorge = true
		elif a == "barrows_start":
			barrows_start = true
		elif a == "ice_mine":
			ice_mine_practice = true
		elif a == "falls_road":
			falls_practice = true
		elif a == "whiteout":
			whiteout_practice = true
		elif a == "ui_check":
			ui_check = true
		elif a == "auto_equip_check":
			auto_equip_check = true
		elif a.begins_with("whiteout="):
			_wo_arg_phase = a.trim_prefix("whiteout=")
		elif a.begins_with("whiteout_left="):
			_wo_arg_left = float(a.trim_prefix("whiteout_left="))
		elif a.begins_with("whiteout_speed="):
			whiteout_speed = maxf(0.0, float(a.trim_prefix("whiteout_speed=")))
	debug_run = DebugFlags.any()                         # `-- god nomobs` (debug builds): the slot loads, nothing is written
	if DebugFlags.unlock_on():
		new_hero = true
	if hound_fight or skarrow_fight or slush_gorge or whiteout_practice or ui_check or auto_equip_check or ice_mine_practice or falls_practice:
		new_hero = true                                  # `tools/play.sh hound_fight` / `skarrow_fight`: a practice hero, never saved
	if fresh and not DebugFlags.any() and (save_path.begins_with("user://saves/m4a/") or save_path.begins_with("user://saves/m4b/") or save_path.begins_with("user://saves/m4c/") or save_path.begins_with("user://saves/m4f/") or save_path.begins_with("user://saves/timed/")):
		CharacterState.delete_save(save_path)          # `tools/play.sh road -- fresh`: start the M4a slot over
		SharedStash.delete_save(SharedStash.path_for(save_path))
	if new_hero:
		load_on_start = false
		save_enabled = false
	shared_path = SharedStash.path_for(save_path)
	# Where the hero wakes: the save's last waypoint, else the town. The zone is in before the world starts.
	var start := CharacterState.TOWN
	if save_enabled and load_on_start and FileAccess.file_exists(save_path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
		if d is Dictionary:
			var m := CharacterState.migrate(d)
			if not m.is_empty() and GameData.zone(str(m.get("location", ""))).get("kind", "") in ["town", "outdoor", "stronghold", "dungeon"]:
				start = str(m.location)
	if hound_fight:
		start = "frostgate_mill"
	if skarrow_fight:
		start = "gnawing_hall"
	if slush_gorge:
		start = "barrows_1"
	if ice_mine_practice:
		start = "ice_mine_1"
	if whiteout_practice:
		start = WhiteoutClock.M4D_ZONE
	if falls_practice:
		start = "frostgate_mill"
	# M4c `tools/play.sh barrows`: the M4c slot's first start is a level 8 hero at the mill with the hound slain.
	var barrows_new := barrows_start and not (save_enabled and load_on_start and FileAccess.file_exists(save_path))
	if barrows_new:
		start = "frostgate_mill"
	warm_layouts()
	_load_now(start)
	_set_current(zones[start])
	auto_spawn = false
	super._ready()
	if save_enabled and load_on_start:
		var err := shared.load_from(shared_path)
		if err != "" and err != "no save":
			push_warning("Overworld: shared stash not loaded (%s)" % err)
	_make_ui()
	portal = TownPortal.new()
	portal.name = "TownPortal"
	portal.world = self
	add_child(portal)
	events = ZoneEvents.new()
	events.name = "ZoneEvents"
	events.world = self
	add_child(events)
	if hound_fight:
		_setup_hound_fight()
	if skarrow_fight:
		_setup_skarrow_fight()
	if slush_gorge:
		_setup_slush_gorge()
	if ice_mine_practice:
		_setup_ice_mine()
	if barrows_new:
		_setup_barrows_start()
	if falls_practice:
		_setup_falls_practice()
	if whiteout_practice:
		_setup_whiteout_practice()
	if ui_check:
		setup_ui_check()
	if auto_equip_check:
		setup_auto_equip_check()
	if DebugFlags.unlock_on():
		setup_unlock()
	_start_quests()
	if falls_practice:
		_open_falls_gate()
	if _wo_arg_phase != "" or _wo_arg_left > 0.0:
		var wc := player.state.whiteout
		wc.set_phase(_wo_arg_phase if _wo_arg_phase != "" else wc.phase, _wo_arg_left)
		if _wo_arg_phase == "on" and wc.zone_id == "":
			# Force the original zone for the M4a benchmark even when it starts in Saltwick.
			wc.zone_id = WhiteoutClock.M4D_ZONE
	player.revive_at(ui_check_point() if ui_check or auto_equip_check else respawn_point())
	rig.snap()
	_open_neighbours_now()
	await navigation_ready()
	if auto_equip_check:
		_place_auto_equip_drops()
	_light_waypoints()
	_sync_whiteout_look()
	_note_town(current)
	player.state.play.note_zone(current.zone_id, player.state.level)   # where the hero wakes (the hero is new or loaded by now)
	portal.sync_all()
	ready_done = true

var hound_fight := false              ## M4b `tools/play.sh hound_fight`: practise the Sledge-Hound (a level 8 hero, unsaved)
var skarrow_fight := false            ## M4c `tools/play.sh skarrow_fight`: practise Skarrow (a level 10 hero in the Gnawing Hall, unsaved)
var slush_gorge := false              ## `tools/play.sh slush_gorge`: try Red Slush and Gorge (a level 9 hero on Barrows floor 1, unsaved)
var barrows_start := false            ## M4c `tools/play.sh barrows`: a new M4c slot starts at the mill, the hound slain
var ice_mine_practice := false        ## C1 `tools/play.sh ice_mine`: a level 12 hero at the top of the Ice Mine (unsaved)
var falls_practice := false           ## C1 `tools/play.sh falls_road`: a level 11 hero after Skarrow by the mill's fire, the Mill Head gate open, unsaved
var portal: TownPortal                ## the town portal (owner 2026-11-30)
var auto_equip_check := false         ## `tools/play.sh autoequip`: a level 2 hero by Brannoc with gear on the ground (unsaved)
var ui_check := false                 ## UI overhaul `tools/play.sh ui`: a level 11 hero by Brannoc and the stash with a kit for
                                      ## every menu check (S1-S7); never saved
var stairs_taken := 0                 ## M4c: stairs and barrow doors taken (tests)
var ready_done := false               ## set once the start zone is in and the hero stands in it (tests wait on it)

func _make_ui() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 20
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade)
	talk = TalkPanel.new()
	talk.name = "TalkPanel"
	talk.world = self
	talk.conversation_finished.connect(_on_talk_finished)
	add_child(talk)
	card = ActCard.new()
	card.name = "ActCard"
	card.world = self
	add_child(card)
	if with_ui:
		tracker = QuestTracker.new()
		tracker.name = "QuestTracker"
		tracker.world = self
		add_child(tracker)
		event_tracker = EventTracker.new()
		event_tracker.name = "EventTracker"
		event_tracker.world = self
		add_child(event_tracker)
		world_map = WorldMap.new()
		world_map.name = "WorldMap"
		world_map.world = self
		add_child(world_map)
		waypoint_menu = WaypointMenu.new()
		waypoint_menu.name = "WaypointMenu"
		waypoint_menu.world = self
		add_child(waypoint_menu)

# --- Zones: loading, edges, unloading -------------------------------------------------------------------

func zone_path(id: String) -> String:
	return str(GameData.zone(id).scene)

## Loads a zone at once (a start, a travel or a cellar: a fade covers it) and dresses it completely.
func _load_now(id: String) -> Zone:
	if zones.has(id):
		# Streaming in at an edge, it may be only partly dressed: finish it now (the background loop then only joins it).
		var have: Zone = zones[id]
		if not have.dressed:
			have.finish_dressing()
			_after_dressed(have)
		return have
	var path := zone_path(id)
	var packed: PackedScene
	if _loading.has(id):
		packed = ResourceLoader.load_threaded_get(path)
		_loading.erase(id)
	else:
		packed = load(path)
	var z: Zone = packed.instantiate()
	_add_zone(z)
	z.finish_dressing()
	_after_dressed(z)
	return z

func _add_zone(z: Zone) -> void:
	$Zones.add_child(z)
	zones[z.zone_id] = z
	if not memory.has(z.zone_id):
		memory[z.zone_id] = {"dead": {}, "spawned": {}, "chest": false, "caches": {}}
	memory[z.zone_id].spawned = {}
	var order := ["saltwick", "drift_road", "blackpine", "frostgate_mill"].find(z.zone_id)
	z.begin_dressing(self, -0.03 * maxi(0, order))
	for f: String in z.data.get("families", []):
		z.add_step(warm_family.bind(f))
	if z.is_town():
		_make_npcs(z)
	elif z.is_stronghold() and mill_relit():
		_make_npcs(z)
	if portal:
		portal.sync_zone(z)

func _after_dressed(z: Zone) -> void:
	if look and z.dressing:
		for m: ShaderMaterial in z.dressing.backdrop_materials():
			look.add_backdrop(m)
		look.apply()
	if z.dressing:
		z.dressing.set_waypoint_lit(player != null and player.state.waypoints.has(z.zone_id))
		if z.is_stronghold():
			z.dressing.set_fire_lit(mill_relit())
	# World events: a done event's place as it was left (the freed gone, broken targets down), and its unopened chest.
	if events:
		events.on_zone_dressed(z)
	var ec: Dictionary = memory.get(z.zone_id, {}).get("event_chest", {})
	if not ec.is_empty() and z.place("Cache_event_" + str(ec.id)) == null:
		_event_chest_at(z, ec.pos, str(ec.id), str(ec.tc), int(ec.picks), int(ec.level), bool(ec.bonus))
	zone_loaded.emit(z.zone_id)

func _free_zone(id: String) -> void:
	var z: Zone = zones.get(id)
	if z == null:
		return
	_despawn_zone(id)
	if z.is_stronghold():
		npcs.erase("edda")
	for e in z.edge_markers():
		var other: Zone = zones.get(str(e.get_meta("to")))
		if other:
			other.set_edge_open(e.name, false)
	if look and z.dressing:
		for m: ShaderMaterial in z.dressing.backdrop_materials():
			look.backdrop.erase(m)
	zones.erase(id)
	_pending_open.erase(id)
	z.queue_free()

func _set_current(z: Zone) -> void:
	if current == z:
		return
	current = z
	zone_log.append(z.zone_id)
	if player and player.state:
		player.state.play.note_zone(z.zone_id, player.state.level)
	_note_town(z)
	zone_entered.emit(z.zone_id)
	if hud and is_inside_tree() and player:
		hud.show_message(GameData.text(str(z.data.name)), 2.0)
	if player and player.state and ready_done:
		quest_event("reach", [z.zone_id])
		if z.is_town():
			quest_event("home", ["town"])   # walking home counts too
		if tracker:
			tracker.refresh(true)

## A town (or the relit mill) entered becomes where a town portal goes.
func _note_town(z: Zone) -> void:
	if player and player.state and portal:
		var was := player.in_town
		player.in_town = in_town_at(z, player.global_position)
		if player.in_town:
			player.state.last_town = z.zone_id
		elif was or not _portal_tip_checked:
			_teach_portal()
		_portal_tip_checked = true

## Owner playtest 2026-12-01: the town portal was taught only under the map. Stepping out of a town (or waking out of
## one) says how to open one, until the hero has opened a portal once (CharacterState.tips_seen). It waits for the
## message line to be free (the zone's name shows first).
func _teach_portal() -> void:
	_portal_tip_due = not player.state.tips_seen.has("town_portal")

## A full backpack out in the field: say how to get to town (owner playtest 2026-12-01).
func no_room_text() -> String:
	if player == null or player.in_town:
		return super.no_room_text()
	var pad := player.device == Player.Device.PAD
	return GameData.text("msg_no_room_portal") % Bindings.label("town_portal", pad)

func _tick_portal_tip() -> void:
	if not _portal_tip_due or hud == null or hud._msg_t > 0.0 or _busy:
		return
	_portal_tip_due = false
	if player.in_town or player.state.tips_seen.has("town_portal"):
		return
	var pad := player.device == Player.Device.PAD
	hud.show_message(GameData.text("tip_town_portal") % Bindings.label("town_portal", pad), PORTAL_TIP_S)
	portal_tips += 1

## Relighting the mill makes its yard peaceful, not the monster-filled climb outside it.
## This boundary covers Edda, the stash, fire and Barrow Door but ends before climb packs.
func in_town_at(z: Zone, at: Vector3) -> bool:
	if z == null or in_cellar() or not portal.is_town_zone(z):
		return false
	if z.zone_id == "frostgate_mill":
		var yard := z.place("Boss")
		return yard != null and _xz(at).distance_to(_xz(yard.global_position)) <= 35.0
	return true

## Whether the hero may cross edge `e` now: not a later stage's closed hook, and (C1) a quest-gated edge only once its
## quest is active or done (the Mill Head gate opens with quest 8, the_drag_marks: C1-3).
func edge_passable(e: Marker3D) -> bool:
	if str(e.get_meta("closed", "")) != "":
		return false
	var q := str(e.get_meta("opens", ""))
	return q == "" or (player != null and player.state != null and (QuestBook.is_active(player.state, q) or QuestBook.is_done(player.state, q)))

## The neighbours of the start zone, in at once when the hero starts next to an edge (never in normal play).
func _open_neighbours_now() -> void:
	for e in current.edge_markers():
		if not edge_passable(e):
			continue
		var d := -current.layout.past_edge(current.layout.edge(e.name), _xz(player.global_position))
		if d < PRELOAD_M:
			_request(str(e.get_meta("to")))

func _request(id: String) -> void:
	if zones.has(id) or _loading.has(id):
		return
	var path := zone_path(id)
	if ResourceLoader.load_threaded_request(path, "", true) == OK:
		_loading[id] = path
		# Its monster families load in the background too (their models), and are warmed while it dresses.
		for f: String in GameData.zone(id).get("families", []):
			ResourceLoader.load_threaded_request("res://data/enemies/%s.tres" % f, "", true)
	else:
		_load_now(id)

func _process(delta: float) -> void:
	_tick_quest_places(delta)
	super._process(delta)
	if current == null or not ready_done:
		return
	_tick_loads()
	_tick_whiteout(delta)
	if not get_tree().paused:
		# The play clock: real seconds (hit-stop slows delta, never the clock), never the Whiteout's QA speed. Menu tabs pause
		# the world, so GameMenu ticks it while one is open.
		var now := Time.get_ticks_usec()
		var wall := (now - _play_wall_us) / 1.0e6 if _play_wall_us > 0 else delta
		player.state.play.tick(PlayLog.real_seconds(delta, Engine.time_scale, wall), play_zone())
		_play_wall_us = now
	else:
		_play_wall_us = 0
	portal.tick(delta)
	if not _busy:
		_tick_edges()
		_tick_spawns()
		_tick_waypoint()
	_tick_portal_tip()
	_autosave_t -= delta
	if _autosave_t <= 0.0:
		_autosave_t = AUTOSAVE_S
		save_game()

func _tick_loads() -> void:
	for id: String in _loading.keys():
		var st := ResourceLoader.load_threaded_get_status(_loading[id])
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var t0 := Time.get_ticks_usec()
			var packed: PackedScene = ResourceLoader.load_threaded_get(_loading[id])
			_loading.erase(id)
			var z: Zone = packed.instantiate()
			var t1 := Time.get_ticks_usec()
			_add_zone(z)
			load_log.append([id, "instantiate", t1 - t0])
			load_log.append([id, "add", Time.get_ticks_usec() - t1])
			_pending_open[id] = true
			return                      # one big step a frame
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_error("Overworld: zone %s failed to load" % id)
			_loading.erase(id)
	for id: String in _pending_open.keys():
		var z: Zone = zones[id]
		if not z.dressed:
			var t0 := Time.get_ticks_usec()
			z.step_dressing(DRESS_BUDGET_US)
			load_log.append([id, "dress", Time.get_ticks_usec() - t0])
			if z.dressed:
				_after_dressed(z)
			return
		var t0 := Time.get_ticks_usec()
		_join(z)
		load_log.append([id, "join", Time.get_ticks_usec() - t0])
		_pending_open.erase(id)
		return

## M4e: every outdoor and town zone's layout worked out before the world starts (Zone.layout_for): a zone streaming in at
## an edge then only reads it. About 60-100 ms once, at start.
func warm_layouts() -> void:
	for zid: String in GameData.world().zones:
		if str(GameData.zone(zid).get("kind", "")) in ["town", "outdoor", "stronghold"]:
			Zone.layout_for(zid).warm()
	# The AI props (Meshy and TRELLIS, assets/art/props/ai/) load once here and stay loaded: the rocks and the waypoint's
	# standing stones are in every outdoor zone, and loading them in a dressing step cost 30-40 ms at the bridge.
	AI_PROPS.warm()

## Opens the edges between a zone that is in and every loaded neighbour.
func _join(z: Zone) -> void:
	for e in z.edge_markers():
		var other: Zone = zones.get(str(e.get_meta("to")))
		if other and other.dressed and edge_passable(e):
			z.set_edge_open(e.name, true)
			other.set_edge_open(e.name, true)

func is_zone_ready(id: String) -> bool:
	return zones.has(id) and not _pending_open.has(id) and (zones[id] as Zone).dressed

func _tick_edges() -> void:
	if in_cellar():
		return                          # the road above stays as it is while you are below
	var hero := _xz(player.global_position)
	# Which zone the hero is in.
	if not current.contains(player.global_position):
		for z: Zone in zones.values():
			if z != current and not z.is_cellar() and z.contains(player.global_position):
				_set_current(z)
				break
	# The mill's yard and hostile climb share a zone; crossing the safe-yard boundary
	# must update combat state even when no zone edge was crossed.
	_note_town(current)
	# Load ahead, fade if the hero is at an edge that is not ready, free what is far behind.
	var waiting := false
	for e in current.edge_markers():
		if not edge_passable(e):
			if str(e.get_meta("opens", "")) != "" and str(e.get_meta("closed", "")) == "":
				_note_shut_gate(-current.layout.past_edge(current.layout.edge(e.name), hero))
			continue
		var to := str(e.get_meta("to"))
		var before := -current.layout.past_edge(current.layout.edge(e.name), hero)
		if before < PRELOAD_M:
			_request(to)
		if before < 4.0 and not current.edge_open(e.name):
			waiting = true
	if waiting:
		if _fade.color.a < 0.05:
			fades += 1
		_fade.color.a = minf(1.0, _fade.color.a + get_process_delta_time() / FADE_TIME)
	elif not _busy and _fade.color.a > 0.0:
		_fade.color.a = maxf(0.0, _fade.color.a - get_process_delta_time() / FADE_TIME)
	for id: String in zones.keys():
		var z: Zone = zones[id]
		if z == current or z.is_cellar():
			continue
		# Far behind: past the shared edge by more than UNLOAD_M (or not a neighbour at all).
		var e := current.layout.edge(_edge_between(current.zone_id, id))
		if e.is_empty() or -current.layout.past_edge(e, hero) > UNLOAD_M:
			_free_zone(id)

var _shut_msg_t := 99.0               ## C1: seconds since the shut gate's message was last shown (once every 6 s at most)

## C1: at a quest-gated edge that is still shut (the Mill Head gate before quest 8), the hero walks into its bar and is
## told why, now and then.
func _note_shut_gate(before: float) -> void:
	_shut_msg_t += get_process_delta_time()
	if before < 3.0 and _shut_msg_t > 6.0:
		_shut_msg_t = 0.0
		if hud:
			hud.show_message(GameData.text("msg_mill_head_shut"), 3.0)

func _edge_between(a: String, b: String) -> String:
	var z: Zone = zones.get(a)
	if z:
		for e in z.edge_markers():
			if str(e.get_meta("to")) == b:
				return e.name
	return ""

## A family's first spawn builds its merged model and materials: done ahead, as a dressing step, so the first pack
## of a new family never costs a frame.
var _warm := {}
func warm_family(f: String) -> void:
	if _warm.has(f):
		return
	if crowd == null or not crowd.is_node_ready():
		warm_family.call_deferred(f)       # the start zone dresses before the crowd is wired
		return
	_warm[f] = true
	var def := GameData.enemy_def(f)
	for one: bool in [false, true]:
		var model := def.model_scene.instantiate()
		ModelPrep.merge_skinned(model, def.model_scene.resource_path, one)
		model.free()
	for v: String in ["normal", "champion", "unique", "minion"]:
		crowd.materials_for(def, v)
		crowd.materials_for(def, v, true)

# --- Packs ---------------------------------------------------------------------------------------------

const SPAWN_PER_FRAME := 3             ## bodies made a frame (one pack would cost a frame over 16 ms at once)

func _tick_spawns() -> void:
	var hero := player.global_position
	var spawned_one := false
	if not _spawn_queue.is_empty():
		for k in SPAWN_PER_FRAME:
			if _spawn_queue.is_empty():
				break
			var spec: Array = _spawn_queue.pop_front()
			if zones.has(spec[0]) and memory[spec[0]].spawned.has(spec[1]):
				_spawn_member(spec)
		spawned_one = true
	if not DebugFlags.nomobs_on():
		_tick_boss()
	for z: Zone in zones.values():
		if not z.dressed or z.is_cellar() != current.is_cellar():
			continue
		var mem: Dictionary = memory[z.zone_id]
		for m in z.spawn_markers():
			if mem.spawned.has(m.name):
				continue
			if _flat_dist(m.global_position, hero) < SPAWN_M and not spawned_one and not DebugFlags.nomobs_on():
				_spawn_queue.append_array(pack_members(z, m))
				spawned_one = true
	# Put away far, sleeping packs.
	var groups := {}
	for e in crowd.enemies:
		if not is_instance_valid(e):
			continue
		if e.has_meta("pack_name") and e.team == Enemy.Team.HOSTILE:
			var key := "%s/%s" % [e.get_meta("zone"), e.get_meta("pack_name")]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(e)
	for key: String in groups:
		var list: Array = groups[key]
		var far := true
		for e: Enemy in list:
			if e.aggro or _flat_dist(e.global_position, hero) < DESPAWN_M:
				far = false
				break
		if far:
			var zid := key.get_slice("/", 0)
			for e: Enemy in list:
				crowd.enemies.erase(e)
				e.queue_free()
			(memory[zid].spawned as Dictionary).erase(key.get_slice("/", 1))

## Spawns one pack from its marker: its families, variant, affixes and minions, at the zone's monster level for
## its place on the road; members that died before (zone memory) stay dead. All at once (tests, cellars).
func spawn_pack(z: Zone, m: Marker3D) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for spec: Array in pack_members(z, m):
		out.append(_spawn_member(spec))
	return out

## The members a pack would spawn: [zone id, pack name, index, family, position, options]. Marks the pack spawned.
func pack_members(z: Zone, m: Marker3D) -> Array:
	var mem: Dictionary = memory[z.zone_id]
	mem.spawned[m.name] = true
	var dead: Array = mem.dead.get(m.name, [])
	var mix: Dictionary = m.get_meta("mix")
	var variant: String = m.get_meta("variant")
	var affixes: Array = m.get_meta("affixes")
	var minions: int = m.get_meta("minions")
	var minion_affix: String = m.get_meta("minion_affix")
	var radius: float = m.get_meta("radius")
	var title: String = m.get_meta("title")
	var level := z.monster_level(float(m.get_meta("progress")))
	var storm := whiteout_in(z.zone_id)
	if storm:
		level = whiteout_level(level, z.chapter())
	var members := []
	var fams := mix.keys()
	fams.sort()
	if variant == "unique":
		members.append([fams[0], "unique"])
		for i in minions:
			members.append([fams[0], "minion"])
	else:
		for f: String in fams:
			for i in int(mix[f]):
				members.append([f, variant])
	# The Whiteout's +30%: extra members after the pack's own (their indices follow, so the zone memory still knows
	# who died); a pack whose own members are all dead stays cleared.
	var own := members.size()
	if storm:
		var all_dead := true
		for i in own:
			if not dead.has(i):
				all_dead = false
		if not all_dead:
			for j in whiteout_extra(own):
				members.append(members[j % own])
	var pack := _pack_counter
	_pack_counter += 1
	var map := get_world_3d().navigation_map
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(z.zone_id + m.name)
	var out := []
	for i in members.size():
		var a := TAU * i / maxf(1.0, members.size()) + rng.randf_range(-0.3, 0.3)
		var r := 0.0 if (i == 0 and variant == "unique") else radius * rng.randf_range(0.35, 1.0)
		if dead.has(i):
			continue
		var p := m.global_position + Vector3(cos(a) * r, 0.0, sin(a) * r)
		p = crowd.ground(NavigationServer3D.map_get_closest_point(map, p))
		var role: String = members[i][1]
		var opts := {"level": level, "variant": role, "pack": pack, "aggro": false}
		if storm:
			opts["whiteout"] = true
		if role == "unique":
			opts["affixes"] = affixes
			if title != "":
				opts["name"] = GameData.text(title)
				opts["title_id"] = title
		elif role == "minion":
			opts["affixes"] = [minion_affix] if minion_affix != "" else []
		out.append([z.zone_id, m.name, i, members[i][0], p, opts, Vector3(-cos(a), 0, -sin(a))])
	return out

func _spawn_member(spec: Array) -> Enemy:
	var e := crowd.spawn_enemy(GameData.enemy_def(spec[3]), spec[4], spec[5])
	e.facing = spec[6]
	e.set_meta("zone", spec[0])
	e.set_meta("pack_name", spec[1])
	e.set_meta("idx", spec[2])
	if str((spec[5] as Dictionary).get("title_id", "")) != "":
		e.set_meta("title", (spec[5] as Dictionary).title_id)
	if (spec[5] as Dictionary).get("whiteout", false):
		e.set_meta("whiteout", true)
	return e

func _despawn_zone(id: String) -> void:
	if (boss_brain or skarrow_brain) and boss_zone == id:
		_drop_boss()
	_spawn_queue = _spawn_queue.filter(func(spec: Array) -> bool: return spec[0] != id)
	for list: Array in [crowd.enemies, crowd.dying]:
		for e: Enemy in list.duplicate():
			if e.has_meta("zone") and e.get_meta("zone") == id:
				list.erase(e)
				e.queue_free()
	if memory.has(id):
		memory[id].spawned = {}

func _on_enemy_died(e: Enemy, killer: Node) -> void:
	if e.has_meta("pack_name") and e.team == Enemy.Team.HOSTILE:
		var mem: Dictionary = memory.get(str(e.get_meta("zone")), {})
		if not mem.is_empty():
			var key := str(e.get_meta("pack_name"))
			if not mem.dead.has(key):
				mem.dead[key] = []
			(mem.dead[key] as Array).append(int(e.get_meta("idx")))
	if e.team == Enemy.Team.HOSTILE and not e.def.inert:
		player.state.play.kills += 1
	super._on_enemy_died(e, killer)
	if e.team == Enemy.Team.HOSTILE and not e.def.inert:
		var title := str(e.get_meta("title", ""))
		if title != "":
			player.state.quests["slain_" + title] = true   # a named kill is kept, so a quest that reaches it later catches up
		quest_event("kill", [String(e.def.id), e.variant, title])
	if events:
		events.on_enemy_died(e)
	if e == boss:
		_on_boss_died()
	whiteout_elites.erase(e)

## How many members a zone's packs have, alive or dead (tests: density).
func pack_total(z: Zone, variant := "") -> int:
	var n := 0
	for m in z.spawn_markers():
		if variant != "" and m.get_meta("variant") != variant:
			continue
		if m.get_meta("variant") == "unique":
			n += 1 + int(m.get_meta("minions"))
		else:
			for f: String in (m.get_meta("mix") as Dictionary):
				n += int(m.get_meta("mix")[f])
	return n

# --- Waypoints, travel, cellars -------------------------------------------------------------------------

func _tick_waypoint() -> void:
	var wp := current.waypoint_point()
	if wp == Vector3.INF:
		return
	if current.is_stronghold() and not mill_relit():
		return                          # M4b: a stronghold's waypoint wakes only when its fire is relit
	var near := _flat_dist(wp, player.global_position) <= WAYPOINT_TOUCH
	if near and not _wp_was_near:
		touch_waypoint(current.zone_id)
	_wp_was_near = near
	var by := _flat_dist(wp, player.global_position) <= WAYSTONE_LINE_M
	if by != _by_waystone:
		_by_waystone = by
		if tracker:
			tracker.refresh()

## A quest step's tracker line, fitted to where the hero stands (owner playtest 2026-12-03): a step with a
## "quest_<id>_<step>@waystone" line says that instead while the hero stands by a waystone he has found (out of town),
## so "go home" points at the waystone he is standing at, not at a portal.
func step_line(qid: String) -> String:
	var id := QuestBook.step_text_id(player.state, qid)
	if id == "":
		return ""
	if GameData.has_text(id + "@wrong_order") and forge_blocked(qid):
		return GameData.text(id + "@wrong_order")
	if by_found_waystone() and GameData.has_text(id + "@waystone"):
		return GameData.text(id + "@waystone")
	return GameData.text(id)

## True when `qid` waits on a Forging that the hero's coals now block (set in the wrong order): its tracker line then points
## to Brannoc, who pulls coals for a fee (owner 2026-12-03).
func forge_blocked(qid: String) -> bool:
	var s := QuestBook.current_step(player.state, qid)
	return str(s.get("on", "")) == "forge" and Smith.forging_blocked(player.state, str(s.get("target", "")))

## Any running quest a wrongly set coal now blocks ("" for none).
func forge_blocked_quest() -> String:
	for qid in QuestBook.active(player.state):
		if forge_blocked(qid):
			return qid
	return ""

## Brannoc pulled an item's coals: the tracker reads afresh (its "wrong order" line goes) and the hero is saved.
func after_pull() -> void:
	if tracker:
		tracker.refresh()
	save_game()

func refresh_tracker() -> void:
	if tracker:
		tracker.refresh()

func by_found_waystone() -> bool:
	if current == null or current.is_town() or not player.state.waypoints.has(current.zone_id):
		return false
	var wp := current.waypoint_point()
	return wp != Vector3.INF and _flat_dist(wp, player.global_position) <= WAYSTONE_LINE_M

## Touching a waypoint: found (once), and it becomes where you wake after a quit or a death.
func touch_waypoint(id: String) -> void:
	var st := player.state
	var found := st.find_waypoint(id)
	st.location = id
	if current.dressing:
		current.dressing.set_waypoint_lit(true)
	if found and hud:
		hud.show_message(GameData.text("msg_waypoint_found") % GameData.text(str(GameData.zone(id).name)), 3.0)
	quest_event("waypoint", [id])
	save_game()

func _light_waypoints() -> void:
	for z: Zone in zones.values():
		if z.dressing:
			z.dressing.set_waypoint_lit(player.state.waypoints.has(z.zone_id))
		# M4b: the start zone dressed before the save was read: a relit stronghold's fire and people come now.
		if z.is_stronghold():
			if z.dressing:
				z.dressing.set_fire_lit(mill_relit())
			if mill_relit():
				_make_npcs(z)

## Travel to a found waypoint (the menu's choice): a fade, the zone in, the hero beside its fire.
func travel_to(id: String) -> bool:
	if _busy or not player.state.waypoints.has(id):
		return false
	_busy = true
	travels += 1
	await _fade_to(1.0)
	var z := _switch_to(id)
	player.state.location = id
	put_hero(_arrival_point(z))
	_wp_was_near = true
	await navigation_ready()
	_open_neighbours_now()
	if z.is_town():
		quest_event("home", ["town"])   # a waypoint home counts as a way back (The Relief Sledge), like a portal
	if QuestBook.wants(player.state, "waypoint"):
		quest_event("waypoint", [id])   # arriving at the stone a step waits on counts as touching it (review 2026-12-03)
	save_game()
	await _fade_to(0.0)
	_busy = false
	return true

## Frees every zone but `id`, loads it and makes it current, with no hostiles left from before (a travel, a stair).
func _switch_to(id: String) -> Zone:
	_leave_cellar_silently()
	for zid: String in zones.keys():
		if zid != id:
			_free_zone(zid)
	for zid: String in _loading.keys():
		ResourceLoader.load_threaded_get(_loading[zid])
	_loading.clear()
	var z := _load_now(id)
	current = null
	_set_current(z)
	_drop_boss()
	crowd.clear_hostiles()
	_spawn_queue.clear()
	for zz: String in memory:
		memory[zz].spawned = {}
	return z

## M4c: the Barrow Door in the mill's yard (open once the hound is slain), the Barrows' stairs and the Gnawing Hall's door.
func use_stair(m: Marker3D) -> bool:
	if m == null:
		return false
	if str(m.get_meta("kind", "")) == "barrow_door" and not boss_slain("sledge_hound"):
		if hud:
			hud.show_message(GameData.text("msg_barrow_sealed"), 3.0)
		return false
	if GameData.zone(str(m.get_meta("to"))).is_empty():
		# C1: a way to a zone not built yet (the Ice Mine's stair up before the Falls Road lands) stays shut.
		if hud:
			hud.show_message(GameData.text("msg_way_blocked"), 3.0)
		return false
	return await take_stair(str(m.get_meta("to")), str(m.get_meta("arrive", "Start")))

## Down (or up) a stair: a fade, every other zone freed, `to` in, the hero at its `arrive` place. Corpses stay behind.
func take_stair(to: String, arrive := "Start") -> bool:
	if _busy:
		return false
	_busy = true
	stairs_taken += 1
	await _fade_to(1.0)
	var z := _switch_to(to)
	crowd.corpses.clear()
	projectiles.clear()
	put_hero(_stair_arrival(z, arrive))
	_wp_was_near = true
	await navigation_ready()
	if z.layout.waypoint_on_entry:
		touch_waypoint(z.zone_id)          # the Gnawing Hall (owner 2026-12-01): you wake at its door after a death
	save_game()
	await _fade_to(0.0)
	_busy = false
	return true

## Where a stair puts you: a few metres from its `arrive` place, towards the zone's start (or the start itself).
func _stair_arrival(z: Zone, arrive: String) -> Vector3:
	var m := z.place(arrive)
	if arrive == "Start" or m == null:
		return z.start_point()
	var dir := z.start_point() - m.global_position
	dir.y = 0.0
	return m.global_position + (dir.normalized() * 3.0 if dir.length() > 0.1 else Vector3.ZERO)

## Moves the hero (a travel or a cellar stair) without healing him: only death and the start refill.
func put_hero(pos: Vector3) -> void:
	player.global_position = pos
	player.reset_physics_interpolation()
	player.path = PackedVector3Array()
	player.velocity = Vector3.ZERO
	rig.snap()

func _arrival_point(z: Zone) -> Vector3:
	if z.is_town():
		return z.start_point()
	return z.start_point()

func _fade_to(a: float) -> void:
	var from := _fade.color.a
	var t := 0.0
	while t < FADE_TIME:
		t += get_process_delta_time()
		_fade.color.a = lerpf(from, a, clampf(t / FADE_TIME, 0.0, 1.0))
		await get_tree().process_frame
	_fade.color.a = a

func fade_alpha() -> float:
	return _fade.color.a

func in_cellar() -> bool:
	return current != null and current.is_cellar()

## Down a cellar's door: the room loads as an instance, the road stays where it is.
func enter_cellar(id: String) -> bool:
	if _busy or in_cellar():
		return false
	_busy = true
	var door := current.place("Door_" + id)
	var back := door.global_position if door else player.global_position
	await _fade_to(1.0)
	await load_cellar(id, back, Vector3.INF)
	await _fade_to(0.0)
	_busy = false
	return true

## A cellar in as an instance over the current road zone (whose door is at `door`), the hero at `at` (its stair if INF),
## its packs spawned. No fade: enter_cellar and the town portal fade around it.
func load_cellar(id: String, door: Vector3, at: Vector3) -> void:
	_cellar_return = {"zone": current.zone_id, "pos": door}
	var c := _load_now(id)
	_set_current(c)
	put_hero(c.start_point() if at == Vector3.INF else at)
	await navigation_ready()
	for m in c.spawn_markers():
		if not memory[id].spawned.has(m.name) and not DebugFlags.nomobs_on():
			spawn_pack(c, m)

## Up the cellar's stair: back to its door on the road.
func leave_cellar() -> bool:
	if _busy or not in_cellar():
		return false
	_busy = true
	await _fade_to(1.0)
	var back: Zone = zones.get(str(_cellar_return.zone))
	var pos: Vector3 = _cellar_return.pos
	_leave_cellar_silently()
	if back == null:
		back = _load_now(str(_cellar_return.get("zone", CharacterState.TOWN)))
	_set_current(back)
	put_hero(pos)
	await navigation_ready()
	await _fade_to(0.0)
	_busy = false
	return true

func _leave_cellar_silently() -> void:
	if in_cellar():
		var id := current.zone_id
		_free_zone(id)
		current = zones.get(str(_cellar_return.get("zone", "")))
	_cellar_return = {}

## M4e (D6): a cache at a dead end: once per area reset, the "cache" treasure class (the cellar chest's row at 1 pick) at
## the monster level of its place on the road.
func open_cache(m: Marker3D) -> void:
	if m == null:
		return
	var mem: Dictionary = memory[current.zone_id]
	if not mem.has("caches"):
		mem["caches"] = {}
	var cid := str(m.get_meta("cache", m.name))
	if (mem.caches as Dictionary).has(cid):
		if hud:
			hud.show_message(GameData.text("msg_chest_empty"))
		return
	mem.caches[cid] = true
	ui_sound("ui_chest_open")
	var lvl := current.monster_level(current.layout.progress(Vector2(m.global_position.x, m.global_position.z)))
	lvl = int(m.get_meta("level", lvl))
	var drops := []
	for k in int(m.get_meta("picks", 1)):
		drops.append_array(Loot.roll_source(str(m.get_meta("tc", "cache")), lvl, "normal", player.state.mod("magic_find"), loot_rng, frozen_chance("normal")))
	scatter(drops, m.global_position + Vector3(0, 0, 1.2))
	if m.get_meta("event_chest", false):
		m.queue_free()                       # an event's chest is spent once opened; the event gives a new one
		mem.erase("event_chest")
	if hud:
		hud.show_message(GameData.text("msg_cache"))

## C1: an event's reward chest (its row's `reward_chest`): a chest that appears at the event point once the event is
## done and rolls `picks` drops of `tc` at `level` when opened (open_cache). Spent when opened.
## World events (2026-12-03): `bonus` (done with the event's bonus) gives it ember-gold bands and a warm glow, so its
## tier shows before it is opened; both have a lid.
func place_event_chest(z: Zone, at: Vector3, event_id: String, tc: String, picks: int, level: int, bonus := false) -> Marker3D:
	var p := crowd.ground(NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, at + Vector3(0, 0, 2.0)))
	return _event_chest_at(z, p, event_id, tc, picks, level, bonus)

## The event chest's node at `p`. The zone's memory keeps it until it is opened (or the area resets), so leaving the
## zone before opening it never loses it: _after_dressed puts it back.
func _event_chest_at(z: Zone, p: Vector3, event_id: String, tc: String, picks: int, level: int, bonus: bool) -> Marker3D:
	var cid := "event_" + event_id
	var old := z.place("Cache_" + cid)
	if old:
		old.free()
	if memory.has(z.zone_id) and (memory[z.zone_id] as Dictionary).has("caches"):
		(memory[z.zone_id].caches as Dictionary).erase(cid)
	var m := Marker3D.new()
	m.name = "Cache_" + cid
	for k: String in ["kind", "cache", "tc", "picks", "level", "event_chest"]:
		m.set_meta(k, {"kind": "cache", "cache": cid, "tc": tc, "picks": picks, "level": level, "event_chest": true}[k])
	z.get_node("Places").add_child(m)
	m.global_position = p
	var chest := MeshInstance3D.new()
	chest.name = "Chest"
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 0.7, 0.75)
	chest.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.25, 0.15)
	chest.material_override = mat
	chest.position = Vector3(0, 0.35, 0)
	chest.rotation.y = 0.4
	m.add_child(chest)
	var lid := MeshInstance3D.new()
	lid.name = "Lid"
	var lm := CylinderMesh.new()
	lm.top_radius = 0.38
	lm.bottom_radius = 0.38
	lm.height = 1.1
	lid.mesh = lm
	lid.material_override = mat
	lid.rotation = Vector3(0, 0, PI * 0.5)
	lid.position = Vector3(0, 0.36, 0)
	lid.scale = Vector3(1, 1, 0.98)
	chest.add_child(lid)
	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color(0.95, 0.7, 0.3) if bonus else Color(0.42, 0.44, 0.47)
	band_mat.metallic = 0.7
	if bonus:
		band_mat.emission_enabled = true
		band_mat.emission = Color(1.0, 0.6, 0.2)
		band_mat.emission_energy_multiplier = 0.8
	for x in [-0.35, 0.35]:
		var band := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.08, 0.74, 0.79)
		band.mesh = b
		band.material_override = band_mat
		band.position = Vector3(x, 0.02, 0)
		chest.add_child(band)
	if bonus:
		var glow := OmniLight3D.new()
		glow.name = "Glow"
		glow.light_color = Color(1.0, 0.62, 0.25)
		glow.light_energy = 1.4
		glow.omni_range = 4.0
		glow.position = Vector3(0, 1.2, 0)
		m.add_child(glow)
	m.set_meta("bonus", bonus)
	if memory.has(z.zone_id):
		memory[z.zone_id]["event_chest"] = {"pos": p, "id": event_id, "tc": tc, "picks": picks, "level": level, "bonus": bonus}
	return m

## The cellar's chest: once per area reset, the "cellar" treasure class at the cellar's monster level.
func open_cellar_chest() -> void:
	var mem: Dictionary = memory[current.zone_id]
	if mem.chest:
		if hud:
			hud.show_message(GameData.text("msg_chest_empty"))
		return
	mem.chest = true
	ui_sound("ui_chest_open")
	var lvl := current.monster_level(0.5)
	var drops := Loot.roll_source("cellar", lvl, "normal", player.state.mod("magic_find"), loot_rng, frozen_chance("normal"))
	scatter(drops, current.place("Chest").global_position + Vector3(0, 0, 1.4))
	if hud:
		hud.show_message(GameData.text("msg_cellar_chest"))

# --- The town's people ----------------------------------------------------------------------------------

func _make_npcs(z: Zone) -> void:
	if z.is_town():
		npcs = {}
	var looks := {"brannoc": Color(0.36, 0.27, 0.2), "tova": Color(0.42, 0.18, 0.2), "hessa": Color(0.3, 0.36, 0.44)}
	if z.is_stronghold():
		looks = {"edda": Color(0.4, 0.33, 0.24)}
	for kind: String in looks:
		if npcs.has(kind) and is_instance_valid(npcs[kind]):
			continue
		var m := z.place(kind.capitalize())
		if m == null:
			continue
		var n := Node3D.new()
		n.name = kind.capitalize()
		n.position = m.position
		z.add_child(n)
		var model: Node3D = (load("res://assets/characters/kenney_mini/character-female-a.glb") as PackedScene).instantiate()
		model.scale = Vector3.ONE * Tuning.npc_model_scale
		model.rotation.y = PI * 0.75
		n.add_child(model)
		# The kit's night shader (the wrapped moonlight, blue shadow fill, a little snow on the shoulders) and a cold
		# rim, like the props: under a plain lit material the townsfolk drew as dark shapes (owner playtest 2026-12-03).
		var mat := ShaderMaterial.new()
		mat.shader = NPC_SHADER
		mat.set_shader_parameter("albedo", looks[kind])
		mat.set_shader_parameter("darken", 1.0)
		mat.set_shader_parameter("desaturate", 0.2)
		mat.set_shader_parameter("snow", 0.5)
		mat.set_shader_parameter("snow_from", 0.8)
		mat.set_shader_parameter("rim", Tuning.npc_rim)
		for mi in model.find_children("*", "MeshInstance3D"):
			(mi as MeshInstance3D).material_override = mat
		var ap := model.find_children("*", "AnimationPlayer")
		if ap.size() > 0 and (ap[0] as AnimationPlayer).has_animation("idle"):
			(ap[0] as AnimationPlayer).get_animation("idle").loop_mode = Animation.LOOP_LINEAR
			(ap[0] as AnimationPlayer).play("idle")
		var l := Label3D.new()
		l.name = "Sign"
		l.layers = SIGN_LAYER
		l.text = GameData.text("npc_" + kind)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.fixed_size = true
		l.pixel_size = 0.0008
		l.font_size = 24
		l.outline_size = 6
		l.modulate = Color(0.85, 0.82, 0.75)
		l.position = Vector3(0, 2.6, 0)
		n.add_child(l)
		npcs[kind] = n
	if player and player.state:
		_update_npc_marks()

func open_keeper(kind: String) -> void:
	match kind:
		"brannoc":
			_shop_vendor = vendor
			shop_title = "panel_shop"
		"tova":
			_shop_vendor = healer
			shop_title = "panel_tova"
			player.refill()
			if hud:
				hud.show_message(GameData.text("msg_tova_heal"))
		"hessa":
			_shop_vendor = gambler
			shop_title = "panel_hessa"
		"edda":
			_shop_vendor = healer
			shop_title = "panel_edda"
			player.refill()
			if hud:
				hud.show_message(GameData.text("msg_tova_heal"))
	_shop_vendor.on_open(player.state.level, _clock)
	shop_open = true
	if menu:
		menu.open_inventory("shop")

func open_shop() -> void:
	open_keeper("brannoc")

## Tova's respec (§4.1), from the healer's panel or the menu.
func respec() -> String:
	var why := Healer.respec(player.state)
	if hud:
		hud.show_message(GameData.text("msg_respec") if why == "" else GameData.text("msg_respec_level") % Healer.RESPEC_FREE_UNTIL)
	return why

# --- Things to use --------------------------------------------------------------------------------------

## C1 (Grandmother's Mitten): a resting fire (the town's, a relit stronghold's) within Tuning.fire_regen_m of `p`.
## Asked each frame while the hero wears it, so the answer is kept for 15 frames.
var _fire_frame := -100
var _fire_near := false
var _fire_at := Vector3.INF
func near_fire(p: Vector3) -> bool:
	var now := Engine.get_process_frames()
	if now - _fire_frame < 15 and _fire_at.distance_to(p) < 1.0:
		return _fire_near
	_fire_frame = now
	_fire_at = p
	_fire_near = false
	if current:
		for pl: Dictionary in _places():
			if str(pl.kind) == "fire" and _flat_dist(pl.pos, p) <= Tuning.fire_regen_m:
				_fire_near = true
				break
	return _fire_near

func _places() -> Array:
	var out := []
	if current == null:
		return out
	for m in current.places():
		var kind := str(m.get_meta("kind", ""))
		var reach := NPC_REACH
		if m.name == "Waypoint":
			kind = "waypoint"
			reach = 3.6                       # from outside its (solid) stone ring
			if current.is_stronghold() and not mill_relit():
				continue
		elif kind == "mill_fire":
			# M4b: cold until relit (after the hound); then it is a resting fire like the town's.
			if mill_relit():
				kind = "fire"
				reach = FIRE_REACH
			elif boss_slain():
				kind = "relight"
				reach = FIRE_REACH
			else:
				continue
		elif kind == "boss":
			continue
		elif kind in ["barrow_door", "stair_up", "stair_down", "hall_door", "mine_door"]:
			reach = 3.2                   # M4c: the Barrows' doors and stairs; C1: the Ice Mine's adit
		elif (kind == "stash" or kind == "edda") and current.is_stronghold() and not mill_relit():
			continue
		elif m.name.begins_with("Door_"):
			kind = "cellar_door"
			reach = 3.2
		elif m.name == "Exit":
			kind = "cellar_exit"
			reach = 3.0
		elif m.name == "Event" or kind == "windlass":
			continue                      # World events: the start stone comes from ZoneEvents.usables() below; the
			                              # Lowering's windlass is only a spot (quest 8), not a thing to use
		elif kind == "fire":
			reach = FIRE_REACH
		elif kind == "chest" and player.state.chest_opened:
			continue                      # M4f: The Quay Pot gives a new hero the start chest's kit; an opened chest is gone
		elif kind == "portal" or kind == "portal_town":
			reach = 2.6
		if kind == "" or kind == "start":
			continue
		var p := {"kind": kind, "pos": m.global_position, "reach": reach, "marker": m}
		if m.has_meta("to") and GameData.zone(str(m.get_meta("to"))).is_empty():
			p["hint"] = GameData.text("msg_way_blocked")   # C1: a way to a zone not built yet says so before it is used
		out.append(p)
	if events:
		out.append_array(events.usables(current.zone_id))
	return out

func use(what: Dictionary) -> bool:
	if what.is_empty():
		return false
	match str(what.kind):
		"fire": rest()
		"stash": open_stash()
		"chest": open_chest()
		"cellar_chest": open_cellar_chest()
		"cache": open_cache(what.marker as Marker3D)
		"brannoc", "tova", "hessa", "edda": talk_to(str(what.kind))
		"relight": relight_mill()
		"barrow_door", "stair_up", "stair_down", "hall_door", "mine_door": use_stair(what.marker as Marker3D)
		"waypoint":
			touch_waypoint(current.zone_id)
			if waypoint_menu:
				waypoint_menu.open()
		"cellar_door": enter_cellar(str((what.marker as Marker3D).get_meta("cellar")))
		"cellar_exit": leave_cellar()
		"event": events.start(current.zone_id)
		"event_use": events.use_target(what)
		"portal": portal.go_to_town()
		"portal_town": portal.go_back()
		"item": return pick_up(what.entry)
	return true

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

func click_target(screen_pos: Vector2, ground_point: Vector3) -> Dictionary:
	if current == null:
		return {}
	var picked := pick_on_screen(screen_pos)
	if not picked.is_empty():
		return picked
	var e := ground.at_screen(rig.camera, screen_pos, ground_point)
	if not e.is_empty():
		return {"kind": "item", "pos": e.pos, "entry": e, "reach": ITEM_REACH}
	for pl: Dictionary in _places():
		if _flat_dist(ground_point, pl.pos) <= 1.6:
			return pl
	return {}

## World events (2026-12-03, Tim's playtest: "clicking the ice was buggy"): a thing to use that stands up off the ground
## (a sealed cutter, a downed ally, the start stone; places with `pick_h`) is picked by where it shows on screen, not by
## the ground under the cursor: the ray from the camera over a tall block of ice lands on the ground behind it. The one
## whose middle (pick_h up) is nearest the cursor, within Tuning.event_pick_px (scaled with the window), wins.

func pick_on_screen(screen_pos: Vector2) -> Dictionary:
	if rig == null or rig.camera == null:
		return {}
	var cam := rig.camera
	var scale_f := get_viewport().get_visible_rect().size.y / 1080.0
	var best := {}
	var best_d := Tuning.event_pick_px * maxf(0.5, scale_f)
	for pl: Dictionary in _places():
		if not pl.has("pick_h"):
			continue
		var mid: Vector3 = pl.pos + Vector3(0, float(pl.pick_h), 0)
		if cam.is_position_behind(mid):
			continue
		for h in [0.0, float(pl.pick_h), float(pl.pick_h) * 2.0]:
			var d := cam.unproject_position(pl.pos + Vector3(0, h, 0)).distance_to(screen_pos)
			if d < best_d:
				best_d = d
				best = pl
	return best

func interact_point(_p: Vector3) -> bool:
	return false

func _menu_overlays() -> Array:
	var out := super._menu_overlays()
	if world_map:
		out.append(world_map)
	return out

const HINTS := {"fire": "msg_rest_hint", "chest": "hint_chest", "stash": "hint_stash", "brannoc": "hint_brannoc",
	"item": "hint_pickup", "tova": "hint_tova", "hessa": "hint_hessa", "waypoint": "hint_waypoint",
	"cellar_door": "hint_cellar", "cellar_exit": "hint_cellar_exit", "cellar_chest": "hint_chest", "cache": "hint_chest", "event": "hint_event",
	"relight": "hint_relight", "edda": "hint_edda", "barrow_door": "hint_barrow_door", "stair_up": "hint_stair_up",
	"stair_down": "hint_stair_down", "hall_door": "hint_hall_door", "mine_door": "hint_mine_door", "portal": "hint_portal", "portal_town": "hint_portal_town"}

func _hint_for(kind: String) -> String:
	return Prompt.use_hint(GameData.text(HINTS.get(kind, "hint_pickup")), player.device == Player.Device.PAD)

func _chest_point() -> Vector3:
	var m := current.place("Chest") if current else null
	return m.global_position if m else player.global_position

# --- Rest, death, saving --------------------------------------------------------------------------------

## Rest at the town fire: everything comes back and the areas reset (§8).
func rest() -> void:
	rests += 1
	player.refill()
	reset_area()
	save_game()
	if hud:
		hud.show_message(GameData.text("msg_rest_town"))

## The area reset (§8): every zone's dead come back, cellar chests fill, events can be run again.
func reset_area() -> void:
	_drop_boss()
	boss_memory.clear()                  # resting at a town fire resets the area's bosses (§10)
	crowd.clear_hostiles()
	whiteout_elites.clear()
	affixes.clear()
	crowd.corpses.clear()
	projectiles.clear()
	_spawn_queue.clear()
	for zid: String in memory:
		memory[zid] = {"dead": {}, "spawned": {}, "chest": false, "caches": {}}
	if events:
		events.reset()

func respawn_point() -> Vector3:
	if current == null:
		return Vector3.ZERO
	if current.is_stronghold() and not mill_relit() and not current.layout.edges.is_empty():
		# M4b: a stronghold not yet relit has no fire to wake by: the foot of its climb (only `hound_fight` wakes here).
		var a: Vector2 = current.layout.arrival(current.layout.edges[0].id)
		return Vector3(a.x, 0.0, a.y)
	return current.start_point()

func nav_probe_point() -> Vector3:
	return respawn_point()

func death_chapter() -> int:
	return current.chapter() if current else 1

func is_navigation_ready() -> bool:
	if current == null:
		return false
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	return NavigationServer3D.map_get_closest_point_owner(map, current.start_point()) == current.region.get_rid()

## Death: back at the last waypoint's fire (or the town's), with your gear (§4.1).
func respawn_hero() -> void:
	var id := player.state.location
	if current and current.zone_id == id and not in_cellar():
		player.revive_at(respawn_point())
	else:
		player.state.find_waypoint(id)
		await travel_to(id)
		player.revive_at(current.start_point())
	save_game()

func save_game() -> void:
	if save_enabled and not debug_run:
		super.save_game()
		write_play_log()
		var err := shared.save_to(shared_path)
		if err != OK:
			push_warning("Overworld: shared stash save failed (%s)" % error_string(err))

func ticks_play_clock() -> bool:
	return true

func play_zone() -> String:
	return current.zone_id if current else ""

## The play log as text next to the save (`<save>_play_log.txt`, e.g. user://saves/m4a/character_play_log.txt), written
## with every save, for the owner to paste back after a timed playtest. Never written when saving is off.
func play_log_path() -> String:
	return save_path.get_basename() + "_play_log.txt"

func write_play_log() -> void:
	var f := FileAccess.open(play_log_path(), FileAccess.WRITE)
	if f == null:
		push_warning("Overworld: play log not written (%s)" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(player.state.play.report(player.state.level, player.state.xp, save_path))
	f.close()

static func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

# --- M4b: the Sledge-Hound and the mill's fire ------------------------------------------------------------------

var boss: Enemy                       ## the Sledge-Hound while spawned
var boss_brain: SledgeHound           ## the Sledge-Hound's fight while it is spawned
var skarrow_brain: Skarrow            ## M4c: Skarrow's fight while he is spawned
var boss_zone := ""
const BOSS_SPAWN_M := 60.0            ## the hound is put in its yard when the hero comes this near

func boss_slain(id := "sledge_hound") -> bool:
	return bool(player.state.quests.get(id + "_slain", false))

func mill_relit() -> bool:
	return player != null and bool(player.state.quests.get("frostgate_relit", false))

## The hound waits in the yard (once it is slain it stays dead: the yard becomes the second town when its fire is relit).
func _tick_boss() -> void:
	if boss and not is_instance_valid(boss):
		boss = null                     # dead and gone; its brain stays until the zone goes (it owns the sledge prop)
	if boss:
		return
	for z: Zone in zones.values():
		var bid := str(z.data.get("boss", ""))
		if bid == "" or boss_slain(bid) or not z.dressed or z.is_cellar() != current.is_cellar():
			continue
		var m := z.place("Boss")
		if m and _flat_dist(m.global_position, player.global_position) < BOSS_SPAWN_M:
			spawn_boss(z)

func spawn_boss(z: Zone) -> Enemy:
	var m := z.place("Boss")
	var map := get_world_3d().navigation_map
	var at := crowd.ground(NavigationServer3D.map_get_closest_point(map, m.global_position))
	var def := GameData.enemy_def(str(z.data.boss))
	var lvl := z.monster_level(1.0)
	boss = crowd.spawn_enemy(def, at, {"level": lvl, "variant": "boss", "aggro": false, "name": GameData.text(def.name_id)})
	boss.set_meta("zone", z.zone_id)
	boss_zone = z.zone_id
	if boss_brain:
		boss_brain.cleanup()
		boss_brain = null
	if skarrow_brain:
		skarrow_brain.cleanup()
		skarrow_brain = null
	boss.facing = Vector3(0, 0, 1)
	if str(z.data.boss) == "skarrow":
		skarrow_brain = Skarrow.new(boss, self, at, z.layout)
	else:
		boss_brain = SledgeHound.new(boss, self, at)
	var mem: Dictionary = boss_memory.get(String(def.id), {})
	if not mem.is_empty():
		boss_memory.erase(String(def.id))
		if _clock - float(mem.at) < BossLeash.REGEN_S and player.alive:
			boss.health = minf(boss.max_health, float(mem.health))   # he remembers the fight: no heal (owner 2026-11-30)
			var lb: BossLeash = skarrow_brain.leash if skarrow_brain else boss_brain.leash
			lb.begin()                     # home, waiting: he wakes when the hero comes near or hits him
	return boss

## Owner 2026-11-30 (BossLeash): a boss left behind (the zone unloaded, a town portal) keeps his health for
## BossLeash.REGEN_S of play: boss id -> {health, at}. Not saved (a reload resets him, §10); the hero's death, his own
## death and resting at a town fire clear it.
var boss_memory := {}

func _drop_boss() -> void:
	if boss and is_instance_valid(boss) and boss.alive and boss.health < boss.max_health:
		if player and player.alive:
			boss_memory[String(boss.def.id)] = {"health": boss.health, "at": _clock}
		else:
			boss_memory.erase(String(boss.def.id))
	if skarrow_brain:
		if boss and is_instance_valid(boss):
			skarrow_brain.reset()
		skarrow_brain.cleanup()
		skarrow_brain = null
	if boss_brain:
		if boss and is_instance_valid(boss):
			boss_brain.reset()
		boss_brain.cleanup()
	if boss and is_instance_valid(boss):
		crowd.enemies.erase(boss)
		crowd.dying.erase(boss)
		boss.queue_free()
	boss = null
	boss_brain = null

func _on_boss_died() -> void:
	var id := String(boss.def.id)
	boss_memory.erase(id)
	player.state.quests[id + "_slain"] = true
	player.state.play.note("boss", id, player.state.level)
	if boss_brain:
		boss_brain._clear_decals()
	if skarrow_brain:
		skarrow_brain._clear_decals()
		skarrow_brain._release_hero()
	if hud:
		hud.show_message(GameData.text("msg_skarrow_slain" if id == "skarrow" else "msg_boss_slain"), 4.0)
	quest_event("flag", [id + "_slain"])
	save_game()

## Relighting the mill's fire (§2: a stronghold relit becomes a waypoint or a town): the waypoint wakes (found, and where
## you wake), Edda and the stash come, and the hero gets the first quest skill point (§4.1). Once only.
func relight_mill() -> bool:
	var st := player.state
	if not boss_slain():
		if hud:
			hud.show_message(GameData.text("msg_relight_first"))
		return false
	if mill_relit():
		return false
	var rl: Dictionary = current.data.get("relight", {})
	st.quests["frostgate_relit"] = true
	st.skill_points += int(rl.get("skill_points", 1))
	st.changed.emit()
	if current.dressing:
		current.dressing.set_fire_lit(true)
	_make_npcs(current)
	ui_sound("fire_relit")
	touch_waypoint(current.zone_id)
	player.refill()
	if hud:
		hud.show_message(GameData.text("msg_relit"), 7.0)     # longer: it names the mill's services (owner playtest 2026-12-01)
	_note_town(current)                  # the relit mill is a town now: no attacks or skills here (owner 2026-11-30)
	quest_event("flag", ["frostgate_relit"])
	save_game()
	return true

## `tools/play.sh hound_fight` (M4b owner check: "beat the Hound at level 8 and see every move"): a new level 8 hero
## with his stat points placed the reference way (3 Vitality, 2 Spirit a level) and his 7 skill points to place
## (pick a path: C / K opens the skill screen), every waypoint to Blackpine Wood found, a full belt, at the foot of the
## mill's climb with its packs left out, so only the hound is there. He wakes here after a death; nothing is saved.
func _setup_hound_fight() -> void:
	var st := player.state
	st.add_xp(Rules.xp_for_level(8) - st.xp)
	st.stats["vitality"] = int(Rules.BASE_STATS.vitality) + 3 * 7
	st.stats["spirit"] = int(Rules.BASE_STATS.spirit) + 2 * 7
	st.stat_points = 0
	for id: String in ["saltwick", "drift_road", "blackpine"]:
		st.find_waypoint(id)
	st.location = "frostgate_mill"
	st.belt = ["blood", "blood", "warmth", "warmth"]
	st.gear_changed()
	for m in current.spawn_markers():
		memory[current.zone_id].spawned[m.name] = true
	player.refill()

# --- M4c: the Barrows' play steps -----------------------------------------------------------------------------------

## Skarrow practice: a geared level 10 Drain hero at the hall door. Nothing is saved.
func _setup_skarrow_fight() -> void:
	var st := player.state
	st.add_xp(Rules.xp_for_level(10) - st.xp)
	st.stats["vitality"] = int(Rules.BASE_STATS.vitality) + 3 * 9
	st.stats["spirit"] = int(Rules.BASE_STATS.spirit) + 2 * 9
	st.stat_points = 0
	st.quests["sledge_hound_slain"] = true
	st.quests["frostgate_relit"] = true
	st.ranks = {"open_vein": 4, "heartburst": 2, "red_mist": 1, "leech_bolt": 1, "raise_thrall": 1, "red_thaw": 1}
	st.skill_points = 0
	st.slots = ["basic_attack", "leech_bolt", "open_vein", "heartburst", "raise_thrall", "red_thaw"]
	for id: String in ["saltwick", "drift_road", "blackpine", "frostgate_mill", "barrows_1", "barrows_3"]:
		st.find_waypoint(id)
	st.location = "gnawing_hall"
	# Use real equipment so the damage bonuses are visible and survive a gear refresh.
	var lancet := Item.make_equip("gutting_lancet", "magic", 10, 2)
	lancet.affixes = [{"id": "steaming", "rank": 0, "value": 5}]
	lancet.socketed.append(st.new_item(Item.make("cinder", "flint")))
	lancet.socketed.append(st.new_item(Item.make("cinder", "char")))
	st.equipment["main_hand"] = st.new_item(lancet)
	st.equipment["belt"] = st.new_item(Item.make_equip("rope_belt", "plain", 10))
	# Plain armour, as a level 10 hero wears at the least (55 Defence with his Agility; 2026-12-04 Skarrow pass: until
	# then he wore none, so Defence did nothing against the swipes and slams and the cold hits' change could not be felt).
	for slot_base: Array in [["helm", "wool_hood"], ["body", "quilted_coat"], ["gloves", "mittens"], ["boots", "fur_boots"]]:
		st.equipment[slot_base[0]] = st.new_item(Item.make_equip(slot_base[1], "plain", 10))
	st.belt = ["blood", "blood", "warmth", "warmth", "blood", "blood", "warmth", "warmth"]
	st.gear_changed()
	player.refill()

## `tools/play.sh slush_gorge`: try Act 1's last two skills on a full floor. A new level 9 hero (stat points placed the
## reference way) at the top of Barrows floor 1 (level 8 packs, plenty of corpses), with Red Slush 3, Gorge 1, Raise
## Thrall 2, Clot Shell and Red Thaw 1 placed and slotted: X Leech Bolt, Y Raise Thrall, RB Red Slush, LT Gorge,
## RT Red Thaw (1-4 on the keyboard). Every waypoint to the Barrows found. Nothing is saved.
func _setup_slush_gorge() -> void:
	var st := player.state
	st.add_xp(Rules.xp_for_level(9) - st.xp)
	st.stats["vitality"] = int(Rules.BASE_STATS.vitality) + 3 * 8
	st.stats["spirit"] = int(Rules.BASE_STATS.spirit) + 2 * 8
	st.stat_points = 0
	st.quests["sledge_hound_slain"] = true
	st.quests["frostgate_relit"] = true
	st.ranks = {"clot_shell": 1, "red_slush": 3, "raise_thrall": 2, "gorge": 1, "red_thaw": 1}
	st.skill_points = 0
	st.slots = ["basic_attack", "leech_bolt", "raise_thrall", "red_slush", "gorge", "red_thaw"]
	for id: String in ["saltwick", "drift_road", "blackpine", "frostgate_mill", "barrows_1"]:
		st.find_waypoint(id)
	st.location = "barrows_1"
	st.belt = ["blood", "blood", "warmth", "warmth", "blood", "blood", "warmth", "warmth"]
	st.gear_changed()
	player.refill()

## C1 `tools/play.sh ice_mine`: walk the Ice Mine (C1_LAYOUTS.md §4). A new level 12 hero (stat points placed the
## reference way, Skarrow slain) at the top of floor 1 by the adit's stair, geared as the Skarrow practice hero, with every
## Act 1 waypoint found, the mine's floor 2 included (the waypoint menu takes you to the Red Seam's floor). Nothing is
## saved.
func _setup_ice_mine() -> void:
	var st := player.state
	st.add_xp(Rules.xp_for_level(12) - st.xp)
	st.stats["vitality"] = int(Rules.BASE_STATS.vitality) + 3 * 11
	st.stats["spirit"] = int(Rules.BASE_STATS.spirit) + 2 * 11
	st.stat_points = 0
	for q: String in ["sledge_hound_slain", "frostgate_relit", "skarrow_slain"]:
		st.quests[q] = true
	st.ranks = {"open_vein": 4, "heartburst": 3, "red_mist": 1, "leech_bolt": 1, "raise_thrall": 2, "red_thaw": 1}
	st.skill_points = 0
	st.slots = ["basic_attack", "leech_bolt", "open_vein", "heartburst", "raise_thrall", "red_thaw"]
	for id: String in WaypointMenu.ORDER:
		if GameData.zone(id).has("waypoint"):
			st.find_waypoint(id)
	st.location = "ice_mine_1"
	var lancet := Item.make_equip("gutting_lancet", "magic", 12, 2)
	lancet.affixes = [{"id": "steaming", "rank": 0, "value": 5}]
	lancet.socketed.append(st.new_item(Item.make("cinder", "flint")))
	lancet.socketed.append(st.new_item(Item.make("cinder", "char")))
	st.equipment["main_hand"] = st.new_item(lancet)
	st.equipment["belt"] = st.new_item(Item.make_equip("rope_belt", "plain", 12))
	st.belt = ["blood", "blood", "warmth", "warmth", "blood", "blood", "warmth", "warmth"]
	st.gear_changed()
	player.refill()

## `tools/play.sh barrows` the first time (or with `-- fresh`): a level 8 hero just after the hound (slain, the mill
## relit, its quest point), stat points placed the reference way, skill points to place, every waypoint to the mill
## found, standing by the mill's fire with the Barrow Door behind it. Saved in the M4c slot from then on.
func _setup_barrows_start() -> void:
	var st := player.state
	st.add_xp(Rules.xp_for_level(8) - st.xp)
	st.stats["vitality"] = int(Rules.BASE_STATS.vitality) + 3 * 7
	st.stats["spirit"] = int(Rules.BASE_STATS.spirit) + 2 * 7
	st.stat_points = 0
	st.quests["sledge_hound_slain"] = true
	st.quests["frostgate_relit"] = true
	st.skill_points += 1
	for id: String in ["saltwick", "drift_road", "blackpine", "frostgate_mill"]:
		st.find_waypoint(id)
	st.location = "frostgate_mill"
	st.belt = ["blood", "blood", "warmth", "warmth"]
	st.gear_changed()
	player.refill()

# --- C1: the Falls Road ---------------------------------------------------------------------------------------------

const FALLS_QUEST := "the_drag_marks"  ## quest 8 (C1-3: the Mill Head gate opens with it)

## `tools/play.sh falls_road`: a new level 11 hero just after Skarrow (Act 1's other quests done, the hound slain, the mill
## relit, Skarrow slain), stat points placed the reference way and skills slotted, every Act 1 waypoint found, by the
## mill's fire with the Mill Head gate behind it. Nothing is saved.
func _setup_falls_practice() -> void:
	var st := player.state
	st.add_xp(Rules.xp_for_level(11) - st.xp)
	st.stats["vitality"] = int(Rules.BASE_STATS.vitality) + 3 * 10
	st.stats["spirit"] = int(Rules.BASE_STATS.spirit) + 2 * 10
	st.stat_points = 0
	for flag: String in ["sledge_hound_slain", "frostgate_relit", "skarrow_slain"]:
		st.quests[flag] = true
	for qid in QuestBook.ids():
		if qid != FALLS_QUEST:
			st.quests[qid] = true
	st.ranks = {"open_vein": 4, "heartburst": 2, "red_mist": 1, "leech_bolt": 1, "raise_thrall": 2, "red_thaw": 1}
	st.skill_points = 0
	st.slots = ["basic_attack", "leech_bolt", "open_vein", "heartburst", "raise_thrall", "red_thaw"]
	for id: String in ["saltwick", "drift_road", "blackpine", "frostgate_mill", "barrows_1", "barrows_3", "gnawing_hall"]:
		st.find_waypoint(id)
	st.location = "frostgate_mill"
	var lancet := Item.make_equip("gutting_lancet", "magic", 11, 2)
	lancet.affixes = [{"id": "steaming", "rank": 0, "value": 5}]
	st.equipment["main_hand"] = st.new_item(lancet)
	st.equipment["belt"] = st.new_item(Item.make_equip("rope_belt", "plain", 11))
	st.belt = ["blood", "blood", "warmth", "warmth", "blood", "blood", "warmth", "warmth"]
	st.gear_changed()
	player.refill()

## The gate open: quest 8 active (it starts by itself once Skarrow's quest is done). Before quest 8's data is in the act
## file, QuestBook would drop a hand-set step at its next event and the gate would shut behind the hero (review of PR
## #59), so the practice start marks it done instead.
func _open_falls_gate() -> void:
	var st := player.state
	if QuestBook.is_done(st, FALLS_QUEST) or QuestBook.is_active(st, FALLS_QUEST):
		return
	if QuestBook.quest(FALLS_QUEST).is_empty():
		st.quests[FALLS_QUEST] = true
	else:
		st.quest_steps[FALLS_QUEST] = {"step": 1}

# --- Test flags (DebugFlags, debug builds only) -------------------------------------------------------------------

## `-- unlock`: a new level 30 hero for exploring, never saved. Stat points placed the reference way, the practice skill
## set slotted (spare skill points left to place), Rare level 30 gear in every slot, gold, a full belt; every Act 1
## quest and boss flag done (the mill relit, the Barrow Door and the Mill Head gate open) and every waypoint found.
func setup_unlock() -> void:
	super.setup_unlock()
	var st := player.state
	for flag: String in ["sledge_hound_slain", "frostgate_relit", "skarrow_slain"]:
		st.quests[flag] = true
	for qid in QuestBook.ids():
		st.quests[qid] = true
		st.quest_steps.erase(qid)
		# What a done quest moves on (the act, the chapter, recipes, flags), but not its points, gold or XP: the preset
		# keeps its own budget.
		var r: Dictionary = QuestBook.quest(qid).get("reward", {})
		for rec: String in r.get("recipes", []):
			st.learn_recipe(rec)
		for f: String in r.get("flags", []):
			st.quests[f] = true
		if r.has("act"):
			st.act = maxi(st.act, int(r.act))
		if r.has("chapter"):
			st.chapter = maxi(st.chapter, int(r.chapter))
	st.quests[FALLS_QUEST] = true
	st.quest_steps.erase(FALLS_QUEST)
	for id: String in WaypointMenu.ORDER:
		st.find_waypoint(id)
	st.find_waypoint("gnawing_hall")

## F11 / F12 (GameWorld.toggle_debug): turning nomobs on also puts the boss away and forgets which packs are out, so
## none comes back while it is on.
func toggle_debug(which: String) -> void:
	super.toggle_debug(which)
	if which == "nomobs" and DebugFlags.nomobs_on():
		if events:
			events.cancel_for_nomobs()
		_drop_boss()
		_spawn_queue.clear()
		for zz: String in memory:
			memory[zz].spawned = {}

# --- M4d: the Whiteout ---------------------------------------------------------------------------------------------

func _whiteout_eligible() -> Array[String]:
	var st := player.state
	var eligible: Array[String] = []
	for zid: String in WhiteoutClock.rotation():
		var row := GameData.zone(zid)
		if row.get("kind") == "outdoor" and int(row.get("chapter", 1)) == st.chapter \
			and (st.has_reached_zone(zid) or (current and current.zone_id == zid)):
			eligible.append(zid)
	return eligible

## Whether the storm is over zone `zid` now (packs spawning there take its rules).
func whiteout_in(zid: String) -> bool:
	if player == null or zid == "":
		return false
	var st := player.state
	return st.whiteout.is_on() and st.whiteout.zone_id == zid and int(GameData.zone(zid).get("chapter", 1)) == st.chapter

## The storm's rules hold while the hero stands in the active zone.
func whiteout_active() -> bool:
	return current != null and whiteout_in(current.zone_id)

## §8: the hero's level + 2, at least `area_level`, at most the spawn zone's chapter cap + 2.
func whiteout_level(area_level: int, chapter: int) -> int:
	var d := WhiteoutClock.data()
	var caps: Array = d.get("chapter_caps", [40, 52, 62])
	var cap := int(caps[clampi(chapter - 1, 0, caps.size() - 1)])
	return Rules.whiteout_level(player.state.level, area_level, cap, int(d.get("level_over_hero", 2)), int(d.get("cap_over", 2)))

## The extra members the storm adds to a pack of `n` (+30%, rounded; at least one for a pack of 2 or more).
static func whiteout_extra(n: int) -> int:
	var dens := float(WhiteoutClock.data().get("density", 1.3))
	return maxi(1 if n >= 2 else 0, int(round(n * (dens - 1.0))))

func _tick_whiteout(delta: float) -> void:
	if get_tree().paused:
		return                           # play time only (the world may be set to process while paused)
	var wc := player.state.whiteout
	var dt := delta * whiteout_speed
	var eligible: Array[String] = []
	if dt >= wc.left:
		eligible = _whiteout_eligible()
	var phases := wc.tick(dt, eligible)
	whiteout_log.append_array(phases)
	if hud and not phases.is_empty() and wc.zone_id != "":
		var row := GameData.zone(wc.zone_id)
		if int(row.get("chapter", 1)) == player.state.chapter:
			var key := "whiteout_begins" if wc.is_on() else "whiteout_ends"
			hud.show_message(GameData.text(key) % GameData.text(str(row.name)), 4.0)
	_sync_whiteout_look()
	# A freed element would throw at the lambda's checks before it could be rejected (validity first: even `is`
	# throws on a freed instance).
	whiteout_elites = whiteout_elites.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x is Enemy and not x.is_queued_for_deletion())
	if whiteout_active() and not _busy and player.alive and not DebugFlags.nomobs_on() and wc.tick_elite(dt):
		if spawn_whiteout_elite() == null:
			wc.elites -= 1
			wc.elite_left = 5.0          # no spot on the ground near the hero: try again shortly

## The night look's Whiteout follows the storm where the hero is (only when that changes, so F10 still flips it).
func _sync_whiteout_look() -> void:
	var on := whiteout_active()
	if on != _wo_look:
		_wo_look = on
		if look:
			look.set_whiteout(on)
		else:
			Tuning.whiteout = on

## A Whiteout elite (§8): a unique-strength monster with two affixes from the storm's table, at the storm's level,
## 18-28 m from the hero on the storm zone's navmesh, already coming for him. It is no pack's member, so nothing respawns it:
## it is gone with the zone, a rest or a reload (the timer, saved, decides when the next comes). Null if no spot.
func spawn_whiteout_elite() -> Enemy:
	var z := current
	if z == null or not whiteout_active():
		return null
	var d := WhiteoutClock.data()
	var wc := player.state.whiteout
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("whiteout_elite_%d_%d" % [wc.cycles, wc.elites])
	var map := get_world_3d().navigation_map
	var hero := player.global_position
	var ring: Array = d.get("elite_ring", [18, 28])
	var at := Vector3.INF
	for attempt in 32:
		var a := rng.randf() * TAU
		var r := rng.randf_range(float(ring[0]), float(ring[1]))
		var p := hero + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var q := NavigationServer3D.map_get_closest_point(map, p)
		if z.contains(q) and _flat_dist(q, p) < 3.0 and _flat_dist(q, hero) > float(ring[0]) * 0.7:
			at = crowd.ground(q)
			break
	if at == Vector3.INF:
		return null
	var fams: Array = z.data.families
	var fam := str(fams[rng.randi() % fams.size()])
	var affs: Array = d.get("elite_affixes", [[]])
	var aff: Array = affs[rng.randi() % affs.size()]
	var lvl := whiteout_level(z.monster_level(z.layout.progress(Vector2(at.x, at.z))), z.chapter())
	var opts := {"level": lvl, "variant": "unique", "pack": _pack_counter, "aggro": true, "affixes": aff.duplicate(),
		"name": GameData.text("whiteout_elite") % GameData.text("enemy_" + fam)}
	_pack_counter += 1
	warm_family(fam)
	var e := crowd.spawn_enemy(GameData.enemy_def(fam), at, opts)
	e.facing = (hero - at).normalized()
	e.set_meta("zone", z.zone_id)
	e.set_meta("whiteout", true)
	e.set_meta("whiteout_elite", true)
	whiteout_elites.append(e)
	return e

## `tools/play.sh ui`: where the UI check hero stands, in Saltwick's square between the stash and Brannoc (a few steps
## from each).
func ui_check_point() -> Vector3:
	var a := current.place("Stash")
	var b := current.place("Brannoc")
	if a == null or b == null:
		return respawn_point()
	var p := a.global_position.lerp(b.global_position, 0.5) + Vector3(0, 0, 1.5)
	p.y = respawn_point().y
	return p

## `tools/play.sh ui` (UI overhaul, docs/planning/UI_OVERHAUL_SPEC.md §13): a new level 11 hero, never saved, with stat
## and skill points unspent, gold, and gear and a backpack that cover every owner pad check for S1-S7: worn a Steaming
## Gutting Lancet with Smoor, a clay vessel off-hand, a Magic ring (left), hood, coat, gloves, boots, belt; carried a
## Socketed Gutting Lancet with Balefire in one of two sockets, a Rare ring, a two-handed Driftwood Staff, a Banked Fire
## lancet, a Worn knife, The Last Wick (unique), 3 Smoor, Tinder, a Frozen block and a draught.
func setup_ui_check() -> void:
	var st := player.state
	var rng := RandomNumberGenerator.new()
	rng.seed = 1130
	st.add_xp(Rules.xp_for_level(11) - st.xp)
	st.gold = 5000
	st.location = CharacterState.TOWN
	st.find_waypoint("saltwick")
	var steaming := st.new_item(Item.make_equip("gutting_lancet", "magic", 11, 1))
	steaming.affixes = [{"id": "steaming", "rank": 0, "value": 7}]
	steaming.socketed.append(st.new_item(Item.make("cinder", "smoor")))
	st.equipment["main_hand"] = steaming
	st.equipment["off_hand"] = st.new_item(Item.make_equip("clay_vessel", "plain", 8))
	var ring := st.new_item(Item.make_equip("ring", "magic", 8))
	ring.affixes = [{"id": "of_marrow", "rank": 0, "value": 3}]
	st.equipment["ring_l"] = ring
	for pair: Array in [["helm", "wool_hood"], ["body", "quilted_coat"], ["gloves", "mittens"], ["boots", "fur_boots"]]:
		st.equipment[pair[0]] = st.new_item(Loot.make_item(pair[1], "magic", 8, rng))
	st.equipment["belt"] = st.new_item(Item.make_equip("rope_belt", "plain", 8))
	st.backpack.clear()
	var socketed := st.new_item(Item.make_equip("gutting_lancet", "plain", 11, 2))
	socketed.socketed.append(st.new_item(Item.make("cinder", "bale")))
	st.backpack.place(socketed, Vector2i(0, 0))
	var bf := st.new_item(Item.make_equip("gutting_lancet", "plain", 11, 2))
	Forging.insert(bf, st.new_item(Item.make("cinder", "tallow")), rng)
	Forging.insert(bf, st.new_item(Item.make("cinder", "soot")), rng)
	if not st.forgings_known.has("banked_fire"):
		st.forgings_known.append("banked_fire")
	st.backpack.place(bf, Vector2i(1, 0))
	var staff := st.new_item(Item.make_equip("driftwood_staff", "plain", 11, 2))
	st.backpack.place(staff, Vector2i(2, 0))
	var rare := st.new_item(Item.make_equip("ring", "rare", 11))
	rare.affixes = [{"id": "of_marrow", "rank": 0, "value": 6}]
	rare.rare_name = [rng.randi_range(0, 30), rng.randi_range(0, 30)]
	st.backpack.place(rare, Vector2i(3, 0))
	st.backpack.place(st.new_item(Item.make_equip("skinning_knife", "worn", 6)), Vector2i(4, 0))
	st.backpack.place(st.new_item(Loot.make_unique("the_last_wick")), Vector2i(5, 0))
	for i in 3:
		st.backpack.place(st.new_item(Item.make("cinder", "smoor")), Vector2i(7 + i, 0))
	st.backpack.place(st.new_item(Item.make("tinder", "tinder", 5)), Vector2i(7, 1))
	st.backpack.place(st.new_item(Loot.make_frozen("ring", 10, 0.0, "normal")), Vector2i(8, 1))
	st.backpack.place(st.new_item(Item.make("potion", CharacterState.potion_item_id("blood"))), Vector2i(9, 1))
	st.gear_changed()
	player.refill()

## `tools/play.sh autoequip` (auto-equip on pickup, owner 2026-12-03): a new level 2 hero, never saved, wearing only the
## starting lancet, between the stash and Brannoc with gear on the ground around him. Picked up with auto-equip on
## (Options > Gameplay): the hood, coat, mittens, boots, clay vessel, amulet and both rings go straight on; the rope belt
## (level 3), the two-handed staff and the second lancet (the main hand is full) go to the backpack.
func setup_auto_equip_check() -> void:
	var st := player.state
	var rng := RandomNumberGenerator.new()
	rng.seed = 1203
	st.add_xp(Rules.xp_for_level(2) - st.xp)
	st.location = CharacterState.TOWN
	st.find_waypoint("saltwick")
	var drops := []
	for row: Array in [["wool_hood", "magic"], ["quilted_coat", "plain"], ["mittens", "magic"], ["fur_boots", "plain"],
			["clay_vessel", "plain"], ["amulet", "magic"], ["ring", "magic"], ["ring", "plain"], ["rope_belt", "plain"],
			["driftwood_staff", "plain"], ["gutting_lancet", "magic"]]:
		var it: Item = Loot.make_item(str(row[0]), str(row[1]), 2, rng) if row[1] == "magic" else Item.make_equip(str(row[0]), "plain", 2)
		drops.append(it)
	_auto_equip_drops = drops
	st.gear_changed()
	player.refill()

var _auto_equip_drops: Array = []

## The autoequip start's gear, once the navmesh is in: a fixed ring round the hero, each piece snapped onto the navmesh.
func _place_auto_equip_drops() -> void:
	ground.hero_level = player.state.level
	var map := get_world_3d().navigation_map
	var centre := player.global_position
	for i in _auto_equip_drops.size():
		var a := TAU * i / _auto_equip_drops.size()
		var p := NavigationServer3D.map_get_closest_point(map, centre + Vector3(cos(a), 0.0, sin(a)) * 2.2)
		ground.drop(_auto_equip_drops[i], 0, crowd.ground(p))
	_auto_equip_drops.clear()

## The map's line for the current or upcoming storm.
func whiteout_status() -> String:
	var wc := player.state.whiteout
	var zid := wc.zone_id if wc.is_on() else wc.next_zone(_whiteout_eligible())
	if zid == "" or (wc.is_on() and not whiteout_in(zid)):
		return GameData.text("whiteout_map_no_zone") % WhiteoutClock.clock_text(wc.left)
	var zname := GameData.text(str(GameData.zone(zid).name))
	return GameData.text("whiteout_map_on" if wc.is_on() else "whiteout_map_off") % [zname, WhiteoutClock.clock_text(wc.left)]

## `tools/play.sh whiteout`: a level 6 hero (stats placed the reference way, skill points to place) at Blackpine Wood's
## waypoint with the storm just begun. Never saved.
func _setup_whiteout_practice() -> void:
	var st := player.state
	st.add_xp(Rules.xp_for_level(6) - st.xp)
	st.stats["vitality"] = int(Rules.BASE_STATS.vitality) + 3 * 5
	st.stats["spirit"] = int(Rules.BASE_STATS.spirit) + 2 * 5
	st.stat_points = 0
	for id: String in ["saltwick", "drift_road", WhiteoutClock.M4D_ZONE]:
		st.find_waypoint(id)
	st.location = WhiteoutClock.M4D_ZONE
	st.whiteout.set_phase("on")
	st.whiteout.zone_id = WhiteoutClock.M4D_ZONE
	st.gear_changed()
	player.refill()

# --- M4f: quests and talk -------------------------------------------------------------------------------

var _quest_msgs: Array[String] = []   ## quest messages waiting for the message line (one at a time)

## At start: a new hero gets Brannoc's kit through The Quay Pot instead of the start chest (QUESTS_PLAN §4.1), quests that
## should be running start, flags already set are caught up, and the zone the hero wakes in counts as reached.
func _start_quests() -> void:
	var st := player.state
	if hero_is_new:
		st.chest_opened = true
	_apply_quest_changes(QuestBook.refresh(st))
	# A card earned but never shown (the game quit before it could, the hero dead on that tick) plays on the next start.
	for qid in QuestBook.done_ids(st):
		var cid := str(QuestBook.quest(qid).get("reward", {}).get("card", ""))
		if cid != "" and not st.cards_seen.has(cid):
			_card_waiting = cid
	if current:
		quest_event("reach", [current.zone_id])
	_update_npc_marks()
	if tracker:
		tracker.refresh(true)

## One quest event (QuestBook's kinds): the hero's quests move on, what they give is shown and paid, and the hero is saved
## when anything changed.
func quest_event(kind: String, tags: Array = []) -> void:
	if player == null or player.state == null:
		return
	if kind == "event_done" and tags.size() > 0 and not player.state.events_done.has(str(tags[0])):
		player.state.events_done.append(str(tags[0]))
	var changes := QuestBook.handle(player.state, kind, tags)
	if not changes.is_empty():
		_apply_quest_changes(changes)
		save_game()

func _apply_quest_changes(changes: Array) -> void:
	for c: Dictionary in changes:
		var qid := str(c.quest)
		var title := GameData.text("quest_" + qid)
		match str(c.type):
			"start":
				quest_log.append("start:" + qid)
				_say_quest(GameData.text("msg_quest_new") % title)
				var sl := str(QuestBook.quest(qid).get("start_line", ""))
				if sl != "":
					_say_quest(GameData.text("msg_quest_line") % [talk.speaker_name(sl) if talk else sl, GameData.text(sl)])
			"step":
				quest_log.append("step:%s:%d" % [qid, int(c.step)])
				# The next step, as news (owner playtest 2026-12-02: no feedback after Stoke): only the step the quest is on
				# now, so an event that completes several steps says one line.
				if QuestBook.step_index(player.state, qid) == int(c.step):
					_say_quest(GameData.text("msg_quest_step") % [title, step_line(qid)])
			"line":
				var ln := str(c.line)
				quest_log.append("line:%s:%s" % [qid, ln])
				_say_quest(GameData.text("msg_quest_line") % [talk.speaker_name(ln) if talk else ln, GameData.text(ln)])
			"give":
				var names: Array[String] = []
				for it: Item in c.items:
					names.append(it.display_name())
				var from := str(c.get("from", ""))
				if from != "":
					_say_quest(GameData.text("msg_quest_gives") % [GameData.text("npc_" + from), ", ".join(names)])
				else:
					_say_quest(GameData.text("msg_quest_finds") % ", ".join(names))
				_spill(c.spill)
			"done":
				quest_log.append("done:" + qid)
				var r := _reward_text(c.reward)
				_say_quest(GameData.text("msg_quest_done") % title + (". " + r if r != "" else ""))
				_spill(c.spill)
				if int(c.get("levels", 0)) > 0:
					player.refill()
					player.leveled.emit(player.state.level)
				ui_sound("fire_relit")
				if str((c.reward as Dictionary).get("card", "")) != "":
					_card_waiting = str(c.reward.card)
	if not changes.is_empty():
		_update_npc_marks()
		if tracker:
			tracker.refresh()

## Items a quest gave that did not fit the backpack: at the hero's feet (shown whatever the filter says).
func _spill(items: Array) -> void:
	if items.is_empty():
		return
	for it: Item in items:
		drop_from_hand(it)
	_say_quest(GameData.text("msg_quest_gives_ground"))

func _reward_text(r: Dictionary) -> String:
	return QuestBook.reward_text(r)

func _say_quest(t: String) -> void:
	if menu and menu.is_open():
		menu.queue_message(t)        # on top of the menu (a stoke in the pot), not on the HUD's line behind it
	else:
		_quest_msgs.append(t)

## Quest messages one after another on the message line; and the quest places (Drift Road's wrecked sledges), checked a
## few times a second while a step waits on one.
func _tick_quest_places(delta: float) -> void:
	if hud and not _quest_msgs.is_empty() and hud._msg_t <= 0.0:
		hud.show_message(_quest_msgs.pop_front(), 3.5)
	if current == null or player == null or not ready_done or not player.alive:
		return
	if _card_waiting != "" and not screen_open():
		show_card(_card_waiting)
	_quest_place_t -= delta
	if _quest_place_t > 0.0:
		return
	_quest_place_t = 0.25
	if not QuestBook.wants(player.state, "near"):
		return
	var at := Vector2(player.global_position.x, player.global_position.z)
	for tag in near_targets():
		for p in _near_points(tag):
			if at.distance_to(Vector2(p.x, p.z)) <= QUEST_NEAR_M:
				quest_event("near", [tag])
				return

## The things the running quests' current "near" steps wait on ("sledge", C1's "windlass" and "mirewold_edge").
func near_targets() -> Array[String]:
	var out: Array[String] = []
	for qid in QuestBook.active(player.state):
		var s := QuestBook.current_step(player.state, qid)
		if QuestBook._kinds(s).has("near") and not out.has(str(s.get("target", ""))):
			out.append(str(s.get("target", "")))
	return out

## Where a near target is in this zone: every obstacle of that model (Drift Road's sledges), the Places markers with that
## name or kind (the Windlass Head), and the edge marker with that id (the Mirewold edge).
func _near_points(tag: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for o: Dictionary in current.layout.obstacles:
		if str(o.get("model", "")) == tag:
			out.append(current.to_global(Vector3((o.at as Vector2).x, 0.0, (o.at as Vector2).y)))
	for m in current.places():
		if m.name == tag or str(m.get_meta("kind", "")) == tag:
			out.append(m.global_position)
	for e in current.edge_markers():
		if e.name == tag:
			out.append(e.global_position)
	return out

## True while a screen holds the buttons (the menu, the talk panel, the waystones, an act card, the full map).
func screen_open() -> bool:
	return (menu != null and menu.is_open()) or (talk != null and talk.is_open) \
		or (waypoint_menu != null and waypoint_menu.is_open) or (card != null and card.is_open) \
		or (world_map != null and world_map.full)

## C1: shows an act card (a quest's reward, or the Journal's replay) and marks it seen (the Cards page lists it).
func show_card(id: String) -> bool:
	_card_waiting = ""
	if card == null or not card.show_card(id):
		return false
	if not player.state.cards_seen.has(id):
		player.state.cards_seen.append(id)
		save_game()
	return true

## A or a click on a town person: the talk panel (their quest conversation first, then talk, their service, leave).
func talk_to(kind: String) -> void:
	if talk == null:
		open_keeper(kind)
		return
	talk.open(kind)

func _on_talk_finished(npc: String, _quest: String) -> void:
	quest_event("talk", [npc])

## The ember rune over a town person with a quest conversation waiting (QUESTS_PLAN §7: not "!" or "?"). The rune is
## UiSkin's "ember_rune" slot (a code-drawn placeholder until the Art Director's PNG lands in assets/ui/), on a billboard
## over the name, breathing slowly; the name warms to ember too.
const RUNE_HEIGHT := 3.5
const RUNE_PIXEL := 0.0085

func _update_npc_marks() -> void:
	var waiting := QuestBook.npcs_waiting(player.state)
	for kind: String in npcs:
		if not is_instance_valid(npcs[kind]):
			continue
		var n: Node3D = npcs[kind]
		var l := n.get_node_or_null("Sign") as Label3D
		if l == null:
			continue
		var mark := waiting.has(kind)
		l.text = GameData.text("npc_" + kind)
		l.modulate = Color(1.0, 0.62, 0.28) if mark else Color(0.85, 0.82, 0.75)
		var rune := n.get_node_or_null("QuestRune") as Sprite3D
		if mark and rune == null:
			rune = _make_rune()
			n.add_child(rune)
		if rune:
			rune.visible = mark

## A person's ember rune: a billboard sprite with a slow breath (scale and glow) and a small bob.
func _make_rune() -> Sprite3D:
	var r := Sprite3D.new()
	r.name = "QuestRune"
	r.texture = UiSkin.texture("ember_rune")
	r.pixel_size = RUNE_PIXEL
	r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r.shaded = false
	r.double_sided = true
	r.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	r.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.render_priority = 2
	r.position = Vector3(0, RUNE_HEIGHT, 0)
	var tw := r.create_tween().set_loops()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(r, "modulate", Color(1.15, 1.05, 0.95), 0.9)
	tw.parallel().tween_property(r, "position:y", RUNE_HEIGHT + 0.08, 0.9)
	tw.tween_property(r, "modulate", Color(0.8, 0.72, 0.65), 0.9)
	tw.parallel().tween_property(r, "position:y", RUNE_HEIGHT, 0.9)
	return r

# --- Map markers (QUESTS_PLAN §7) ----------------------------------------------------------------------

static var _links := {}               ## zone id -> [zone ids one step away] (edges and stairs; cellars left out)

## Zones joined by an edge or a stair, from every zone's layout (built once).
static func zone_links() -> Dictionary:
	if _links.is_empty():
		for id: String in GameData.zone_ids():
			if str(GameData.zone(id).get("kind", "")) == "cellar":
				continue
			var lay := Zone.layout_for(id)
			var out: Array = []
			for e: Dictionary in lay.edges:
				out.append(str(e.to))
			for p: Dictionary in lay.places:
				if p.has("to") and not out.has(str(p.to)):
					out.append(str(p.to))
			_links[id] = out
	return _links

## The next zone on the walk from `from` to `to` (breadth first over edges and stairs); "" if there is none.
static func next_zone(from: String, to: String) -> String:
	var links := zone_links()
	if from == to or not links.has(from):
		return ""
	var came := {from: ""}
	var queue: Array[String] = [from]
	while not queue.is_empty():
		var z: String = queue.pop_front()
		for n: String in links.get(z, []):
			if came.has(n):
				continue
			came[n] = z
			if n == to:
				var step := n
				while came[step] != from:
					step = came[step]
				return step
			queue.append(n)
	return ""

## The tracked quest's marker in the zone the hero is in: {pos, here (true: the step's own place; false: the way out
## towards it), quest}. {} when the step has no place (done in a screen) or its zone is here with nothing to point at.
func quest_marker() -> Dictionary:
	if current == null or player == null or player.state == null:
		return {}
	var qid := QuestBook.tracked(player.state)
	var w := QuestBook.where(player.state, qid) if qid != "" else {}
	if w.is_empty():
		return {}
	var zone := str(w.get("zone", ""))
	if zone == current.zone_id:
		var p := _marker_point(w)
		return {} if p == Vector3.INF else {"pos": p, "here": true, "quest": qid}
	var hop := next_zone(current.zone_id, zone)
	if hop == "":
		return {}
	for e in current.edge_markers():
		if str(e.get_meta("to", "")) == hop:
			return {"pos": e.global_position, "here": false, "quest": qid}
	for m in current.places():
		if str(m.get_meta("to", "")) == hop:
			return {"pos": m.global_position, "here": false, "quest": qid}
	return {}

func _marker_point(w: Dictionary) -> Vector3:
	if w.has("place"):
		for m in current.places():
			if m.name == str(w.place) or str(m.get_meta("kind", "")) == str(w.place):
				return m.global_position
		for e in current.edge_markers():
			if e.name == str(w.place):
				return e.global_position       # C1: a gate the step goes through (the Mill Head gate), or an edge it reaches
	elif w.has("obstacle"):
		var best := Vector3.INF
		for o: Dictionary in current.layout.obstacles:
			if str(o.get("model", "")) == str(w.obstacle):
				var p := current.to_global(Vector3((o.at as Vector2).x, 0.0, (o.at as Vector2).y))
				if best == Vector3.INF or p.distance_squared_to(player.global_position) < best.distance_squared_to(player.global_position):
					best = p
		return best
	elif w.has("unique"):
		for e: Enemy in crowd.enemies:
			if is_instance_valid(e) and str(e.get_meta("title", "")) == str(w.unique):
				return e.global_position
		for m in current.spawn_markers():
			if str(m.get_meta("title", "")) == str(w.unique):
				return m.global_position
	return Vector3.INF
