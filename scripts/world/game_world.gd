class_name GameWorld
extends Node3D
## What every playable scene shares: the hero, camera rig and crowd wired together; projectiles and hit
## feedback; XP, the potion refill and death rules; the HUD and the pause menu (character sheet, skill
## tree, options); see-through occluders between the camera and the hero. The M0 arena (bench) and the M1a
## strip (the game) extend it.

@export var auto_spawn := true
@export var play_preset := "b"      ## M0 result: b; c (the VAT far tier) is kept in reserve (F2 cycles)
@export var atmosphere := true      ## volumetric fog, snow and the shadowed fire light (GPU cost)
@export var with_ui := true         ## HUD and menu (the bench leaves them out)
@export var loot_enabled := false   ## M1b: kills roll the §6 drop table (the strip turns it on; the bench with drops=1)
@export var night_look := false     ## M2: the look test's night (systems/look/night_look.gd); only the square has it

var player: Player
var rig: ArpgCamera
var crowd: Crowd
var projectiles: Projectiles
var feedback: Feedback
var affixes := EliteAffixes.new()     ## C1: Kin-Called and Rime-Trail, ticked once a frame
var barks := Barks.new()               ## C1: the Leeched's last words, ticked once a frame
var hud: GameHud
var menu: GameMenu
var sun: DirectionalLight3D
var env: WorldEnvironment
var xp_gained := 0.0
var debug_run := false              ## a test flag is or was on this run (DebugFlags, F11 / F12): nothing is written to a save
var refills := 0
var deaths := 0
var feel: CombatFeel
var ground: GroundItems
var beam: VeinBeam                  ## Open Vein's ribbon (M2)
var look: NightLook                 ## the night look (M2), or null
var loot_rng := RandomNumberGenerator.new()
var loot_rolls := 0                 ## kills that rolled the drop table (tests, bench)
var _faded: Array[GeometryInstance3D] = []
var _occluder_t := 0.0
## The render layer of the world's floating text (signs over people and places, item labels without the night look,
## damage numbers). The menu takes it off the camera while it is open, so no world text shows through the gaps between
## its panels (owner playtest 2026-12-03, M+KB pass: "Tova t..." under the inventory).
const SIGN_LAYER := 1 << 18
var _hidden_by_menu: Array = []
var cursor_shape := Input.CURSOR_ARROW  ## the world's cursor now (tests)
var _cursor_t := 0.0     ## [node, was visible] the open menu hid

func _ready() -> void:
	player = $Player
	rig = $CameraRig
	crowd = $Crowd
	env = get_node_or_null("WorldEnvironment")
	sun = get_node_or_null("Moon")
	player.rig = rig
	rig.target = player
	rig.snap()
	crowd.player = player
	crowd.camera = rig.camera
	crowd.sun = sun
	projectiles = Projectiles.new()
	projectiles.name = "Projectiles"
	projectiles.crowd = crowd
	add_child(projectiles)
	feedback = Feedback.new()
	feedback.name = "Feedback"
	feedback.night = night_look
	add_child(feedback)
	feel = CombatFeel.new()
	feel.name = "CombatFeel"
	feel.hero = player
	feel.feedback = feedback
	feel.night = night_look
	add_child(feel)
	projectiles.feel = feel
	ground = GroundItems.new()
	ground.name = "GroundItems"
	ground.night = night_look
	add_child(ground)
	beam = VeinBeam.new()
	beam.name = "VeinBeam"
	beam.hero = player
	beam.feedback = feedback
	beam.camera = rig.camera
	add_child(beam)
	crowd.night_look = night_look
	loot_rng.randomize()
	player.crowd = crowd
	player.projectiles = projectiles
	player.feedback = feedback
	player.world = self
	affixes.world = self
	barks.world = self
	crowd.enemy_died.connect(_on_enemy_died)
	crowd.enemy_damaged.connect(_on_enemy_damaged)
	player.died.connect(_on_hero_died)
	if with_ui:
		hud = GameHud.new()
		hud.name = "GameHud"
		add_child(hud)
		hud.bind(self)
		menu = GameMenu.new()
		menu.name = "GameMenu"
		add_child(menu)
		menu.bind(self)
		player.message.connect(hud.show_message)
	_before_look()
	if night_look:
		look = NightLook.new()
		look.name = "NightLook"
		add_child(look)
		look.setup(self)
	set_atmosphere(atmosphere)

## The menu opened or closed: while it is open the HUD (its skill bar peeked under the hint bar), the corner map and
## every piece of floating world text are hidden; closing puts back exactly what was showing.
func set_menu_open(open: bool) -> void:
	if rig and rig.camera:
		if open:
			rig.camera.cull_mask &= ~SIGN_LAYER
		else:
			rig.camera.cull_mask |= SIGN_LAYER
	if open:
		if not _hidden_by_menu.is_empty():
			return
		for n: Node in _menu_overlays():
			_hidden_by_menu.append([n, n.visible])
			n.visible = false
	else:
		for pair: Array in _hidden_by_menu:
			if is_instance_valid(pair[0]):
				pair[0].visible = pair[1]
		_hidden_by_menu.clear()

## What the open menu hides (CanvasLayers and Controls drawn over the world). The Overworld adds its corner map.
func _menu_overlays() -> Array:
	var out: Array = []
	if hud:
		out.append(hud)
	if look and look.labels and look.labels.get_parent() is CanvasLayer:
		out.append(look.labels.get_parent())
	return out

## A scene's chance to build what the look reads (the square's dressing). Overridden.
func _before_look() -> void:
	pass

## Resolves once the navigation map has synced with the scene's region (paths and closest points are
## empty or zero before that; the map's first iteration can come before the region joins it).
func navigation_ready() -> void:
	while not is_navigation_ready():
		await get_tree().physics_frame

func is_navigation_ready() -> bool:
	var region: NavigationRegion3D = get_node_or_null("NavRegion")
	if region == null:
		return false
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	return NavigationServer3D.map_get_closest_point_owner(map, nav_probe_point()) == region.get_rid()

## A point on this scene's navmesh, used to see that the region joined the map.
func nav_probe_point() -> Vector3:
	return Vector3(3, 0, 3)

func set_atmosphere(on: bool) -> void:
	atmosphere = on
	if env:
		env.environment.volumetric_fog_enabled = on
	for n in [get_node_or_null("CameraRig/Snow"), get_node_or_null("NavRegion/Brazier/FireLight")]:
		if n:
			(n as Node3D).visible = on

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_crowd_mode"):
		crowd.next_preset()
		if hud:
			hud.show_message("Crowd: " + crowd.describe())
	elif event.is_action_pressed("debug_overlay") and hud:
		hud.toggle_overlay()
	elif event.is_action_pressed("debug_thrall_spike"):
		Tuning.thrall_debug_full = not Tuning.thrall_debug_full
		if hud:
			hud.show_message(GameData.text("msg_thrall_spike") % (Tuning.thrall_cap if Tuning.thrall_debug_full else 0))
	elif event.is_action_pressed("toggle_damage_numbers"):
		Settings.set_value("interface", "damage_numbers", not Tuning.damage_numbers)
	elif event.is_action_pressed("toggle_labels") and menu:
		menu.toggle_labels()
	elif event.is_action_pressed("cycle_filter") and menu:
		menu.cycle_filter()
	elif event.is_action_pressed("toggle_feel"):
		set_combat_feel(not Tuning.combat_feel)
	elif event.is_action_pressed("debug_whiteout") and look:
		look.set_whiteout(not Tuning.whiteout)
		if hud:
			hud.show_message("Whiteout: %s" % ("on" if Tuning.whiteout else "off"))
	elif event.is_action_pressed("debug_god") and DebugFlags.allowed() and debug_key_free(event):
		toggle_debug("god")
	elif event.is_action_pressed("debug_nomobs") and DebugFlags.allowed() and debug_key_free(event):
		toggle_debug("nomobs")
	elif event.is_action_pressed("debug_drop_unique"):
		debug_drop("unique")
	elif event.is_action_pressed("debug_drop_cinders"):
		debug_drop("cinders")
	elif event.is_action_pressed("zoom_toggle") and not player.input_locked:
		rig.toggle_close()
	elif event.is_action_pressed("zoom_in") or event.is_action_pressed("zoom_out"):
		if rig.close:
			if event.is_action_pressed("zoom_out"):
				rig.set_close(false)   # the wheel works on the normal view: wheel out first eases back out to it
			return
		if event.is_action_pressed("zoom_in") and Tuning.camera_distance <= Tuning.camera_zoom_min + 0.01:
			rig.set_close(true)    # one more notch in from the nearest wheel zoom is the close view (as V / L3)
			return
		var step := -Tuning.camera_zoom_step if event.is_action_pressed("zoom_in") else Tuning.camera_zoom_step
		Tuning.camera_distance = clampf(Tuning.camera_distance + step, Tuning.camera_zoom_min, Tuning.camera_zoom_max)
		rig.apply_tuning()

## F11 / F12 are the test flags' keys only while no game action uses the same key: a player may rebind any rebindable
## action to them (Settings swaps only among rebindable actions), and then the key is that action's alone. Checked on the
## live InputMap, so saved rebinds count too.
func debug_key_free(event: InputEvent) -> bool:
	for r: Dictionary in Settings.REBINDABLE:
		var action := str(r.action)
		if InputMap.has_action(action) and event.is_action(action, true):
			return false
	return true

## Test flags in play (DebugFlags; F11 god, F12 nomobs; debug builds only). Either one turns saving off for the rest of
## the run, so a test hero never reaches a real save. Turning nomobs on clears the hostiles about.
func toggle_debug(which: String) -> void:
	if not DebugFlags.allowed():
		return
	DebugFlags.ensure_parsed()
	var on := false
	if which == "god":
		DebugFlags.god = not DebugFlags.god
		on = DebugFlags.god
		player.god = on
		player.debug_god = on
		if on:
			player.refill()
	elif which == "nomobs":
		DebugFlags.nomobs = not DebugFlags.nomobs
		on = DebugFlags.nomobs
		if on:
			crowd.clear_hostiles()
	else:
		return
	debug_run = true
	if hud:
		hud.show_message("%s: %s (this run is not saved)" % [which, "on" if on else "off"], 2.5)

# --- Rules the world applies --------------------------------------------------------------------

func _on_enemy_damaged(e: Enemy, amount: float, source: Node) -> void:
	if feedback == null:
		return
	var color := Color(1, 1, 1)
	if e.team == Enemy.Team.ALLY:
		color = Color(1.0, 0.6, 0.3)
	elif source is Enemy:
		color = Color(0.85, 0.55, 0.55)   # a Thrall's blow
	elif e.is_elite():
		color = Color(1.0, 0.9, 0.5)
	feedback.number(e.global_position, amount, color)

func _on_enemy_died(e: Enemy, killer: Node) -> void:
	if e.def.inert:
		return                            # C1: an event's object (EnemyDef.inert): no blood, XP, loot or kill
	if feedback:
		feedback.blood(e.global_position, 2.0 if e.is_elite() else 1.4)
	if e.team != Enemy.Team.HOSTILE:
		if e.def.id == &"thrall" and player.state.mod("thrall_burst") > 0.0 and player.skills:
			player.skills.thrall_burst.call_deferred(e.global_position, e.level)  # C1: Throat-Torc (after the Crowd's loop)
		return
	if killer == player and player.state.mod("kill_heal") > 0.0:
		# C1: Skarrow's Tooth. The hero's own kills leave no corpse, and he heals instead.
		e.set_meta("no_corpse", true)
		player.life = minf(player.max_life(), player.life + player.max_life() * player.state.mod("kill_heal") / 100.0)
	feel.play("enemy_death", 0.08)
	if loot_enabled and not e.summoned:
		drop_loot(e)
	if killer == player:
		var wpk := player.state.mod("warmth_per_kill")
		if wpk > 0.0:
			player.gain_warmth(wpk)
	# XP for the hero's kills and his Thralls' kills.
	if killer == player or killer is Enemy:
		var xp := Rules.monster_xp(maxi(e.level, 1), e.def.xp_mult, e.def.boss_xp if e.variant == "boss" and e.def.boss_xp > 0.0 else float(Rules.VARIANTS[e.variant].xp), player.state.level)
		if whiteout_enemy(e):
			xp *= whiteout_xp()
		xp_gained += xp
		player.gain_xp(xp)
		if not e.summoned:
			var added := player.state.count_kill(Tuning.refill_every_kills)
			if added != "":
				refills += 1
				if hud:
					hud.show_message(GameData.text("msg_refill") % GameData.text("potion_" + added))
	if e.affixes.has("shattering"):
		_shatter(e.global_position, e.hit_damage)

## M4f: a quest event (QuestBook's kinds and tags). The M1 strip and the arena have no quests; the Overworld does.
func quest_event(_kind: String, _tags: Array = []) -> void:
	pass

## A running quest that a wrongly set coal now blocks ("" for none; owner 2026-12-03). Only the Overworld has quests.
func forge_blocked_quest() -> String:
	return ""

## Re-reads the quest tracker (the Overworld's; the strip and the arena have none).
func refresh_tracker() -> void:
	pass

## The §6 drop roll for a kill: the variant's treasure class at the monster's level (ilvl), the hero's magic
## find and the source bonus; drops scatter round the body.
func drop_loot(e: Enemy) -> void:
	loot_rolls += 1
	var wo := whiteout_enemy(e)
	var drops := Loot.roll_source(e.def.boss_tc if e.variant == "boss" and e.def.boss_tc != "" else Loot.tc_for_variant(e.variant), maxi(e.level, 1), e.variant,
			player.state.mod("magic_find"), loot_rng, frozen_chance(e.variant, wo), whiteout_cinders() if wo else 1.0)
	if e.variant == "unique" or e.variant == "boss":
		var sig := Loot.roll_signature(str(e.get_meta("title", "")) if e.variant == "unique" else String(e.def.id), e.variant, maxi(e.level, 1), loot_rng)
		if sig:
			drops.append({"kind": "item", "item": sig})
	scatter(drops, e.global_position)

## Whether the Whiteout's rules (§8: levels, density, drops, XP) hold where the hero is now. Only the Overworld's
## Blackpine Wood has them (M4d); the M2 look toggle (F10) changes the picture only.
func whiteout_active() -> bool:
	return false

## Whether this enemy came under the Whiteout's rules (spawned in the storm): its kill gives the storm's XP and drops.
func whiteout_enemy(e: Enemy) -> bool:
	return e != null and e.has_meta("whiteout")

## The Whiteout's Cinder and XP multipliers (§8: x1.5, +25%).
func whiteout_cinders() -> float:
	return float(WhiteoutClock.data().get("cinders", 1.5))

func whiteout_xp() -> float:
	return float(WhiteoutClock.data().get("xp", 1.25))

## The §6 Frozen chance of one equipment roll from this source (0 with Tuning.frozen_drops off); `whiteout`: the
## roll is under the storm's rules (8%; bosses keep 10%).
func frozen_chance(variant: String, whiteout := false) -> float:
	return Loot.frozen_rate(variant, whiteout) if Tuning.frozen_drops else 0.0

## C1 (Grandmother's Mitten): is `p` near a fire (a town's or a relit stronghold's)? The Overworld knows its fires.
func near_fire(_p: Vector3) -> bool:
	return false

## Puts drops on the ground round `at` (a small ring, so labels do not stack).
func scatter(drops: Array, at: Vector3) -> void:
	ground.hero_level = player.state.level
	for i in drops.size():
		var d: Dictionary = drops[i]
		var a := loot_rng.randf() * TAU
		var r := 0.5 + 0.35 * i + loot_rng.randf() * 0.4
		var p := at + Vector3(cos(a) * r, 0.0, sin(a) * r)
		p = crowd.ground(NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, p)) if is_navigation_ready() else Vector3(p.x, 0.0, p.z)
		if d.kind == "gold":
			ground.drop(null, int(round(float(d.amount) * (1.0 + player.state.mod("gold_find") / 100.0))), p)   # C1: gold find
		else:
			ground.drop(d.item, 0, p)

## An inventory or menu sound (a SoundBank slot; not behind the feel switch).
func ui_sound(slot: String) -> void:
	if feel:
		feel.play_ui(slot)

## The feel pass on or off (F9, Options): shots in flight drop their trail and light at once.
func set_combat_feel(enabled: bool) -> void:
	if not enabled:
		projectiles.strip_feel()
	feel.set_enabled(enabled)
	if menu:
		menu.sync_switches()
	if hud:
		hud.show_message("Combat feel: %s" % ("on" if enabled else "off (M1a)"))

## Debug drops (F7, F8): The Last Wick (the M1b unique: §6 makes it about one per 13 hours, so its check uses
## a debug drop), or a Tallow and a Soot (for trying a Forging in the wrong order).
func debug_drop(what: String) -> void:
	var drops := []
	if what == "unique":
		drops.append({"kind": "item", "item": Loot.make_unique("the_last_wick")})
	else:
		drops.append({"kind": "item", "item": Item.make("cinder", "tallow")})
		drops.append({"kind": "item", "item": Item.make("cinder", "soot")})
	scatter(drops, player.global_position + player.facing * 1.5)
	if hud:
		hud.show_message(GameData.text("msg_debug_drop") % ", ".join(drops.map(func(d: Dictionary) -> String: return (d.item as Item).display_name())))

## The Shattering affix (plan §7): death shards after a 0.8 s tell (a yellow-white "dodge now" ring).
func _shatter(at: Vector3, damage: float) -> void:
	if feedback:
		feedback.ring(at, 3.0, 0.8, Color(1.0, 0.95, 0.7))
	await get_tree().create_timer(0.8, false).timeout
	if not is_instance_valid(player) or not player.alive:
		return
	if feedback:
		feedback.burst(at)
	if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() <= 3.0:
		if player.is_invulnerable():
			player.hits_dodged += 1
			return
		var dmg := Rules.damage_taken(damage, true, player.state.defence(), 3)
		feedback.number(player.global_position, dmg, Color(1.0, 0.35, 0.3))
		feel.play("hero_hit", 0.05)
		if not player.god:
			player.life -= dmg
			if player.life <= 0.0:
				player.life = 0.0
				player.die()

func _on_hero_died() -> void:
	deaths += 1
	affixes.trail.clear()
	player.state.play.note("death", play_zone(), player.state.level)
	crowd.calm_all()
	var lost := player.state.apply_death_penalty(Tuning.death_gold_loss, death_xp_loss())
	if hud:
		hud.show_message(GameData.text("msg_died") % int(lost.gold), Tuning.respawn_delay + 1.0)
	await get_tree().create_timer(Tuning.respawn_delay, false).timeout
	respawn_hero()

## Whether this world runs the hero's play clock (the Overworld); the HUD shows it only then.
func ticks_play_clock() -> bool:
	return false

## The zone the play log files time and deaths under (the Overworld's current zone; none on the strip).
func play_zone() -> String:
	return ""

## Back at the last fire with your gear; a boss (here the unique) resets. Overridden by the strip.
func respawn_hero() -> void:
	player.revive_at(respawn_point())

func respawn_point() -> Vector3:
	return Vector3.ZERO

## The share of the next level's XP a death costs: by the chapter of the zone you die in (§4.1; none in Chapter I).
func death_xp_loss() -> float:
	var by: Array = Tuning.death_xp_loss_by_chapter
	return float(by[clampi(death_chapter() - 1, 0, by.size() - 1)])

## The chapter the hero is in for the death penalty: the strip is Chapter I; the Overworld uses the current zone's.
func death_chapter() -> int:
	return 1

## The world's interactable near the hero (the strip's fire). Overridden.
func can_interact(_hero: Player) -> bool:
	return false

func try_interact(_hero: Player) -> bool:
	return false

func interact_point(_p: Vector3) -> bool:
	return false

func save_game() -> void:
	pass

# --- Per frame ----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	affixes.tick(delta)
	barks.tick(delta)
	_occluder_t -= delta
	if Tuning.occluder_fade and _occluder_t <= 0.0:
		_occluder_t = 0.1
		_update_occluders()
	_cursor_t -= delta
	if with_ui and _cursor_t <= 0.0:
		_cursor_t = 0.05
		update_cursor()

## M+KB pass (owner 2026-12-03): the game cursor (GameCursor) says what a left click will do in the world: attack (an
## enemy under it), use (an item, a person, a place: hover_target), or walk. Only on keyboard and mouse, in play.
func update_cursor() -> void:
	if GameCursor.size_applied == 0 or GameCursor.size_applied != GameCursor.size_for(get_window().size.y):
		GameCursor.apply(get_window().size.y)
	var shape := Input.CURSOR_ARROW
	if player and rig and player.alive and not player.input_locked and player.device == Player.Device.KBM:
		var sp := get_viewport().get_mouse_position()
		var p := player.screen_to_ground(sp)
		if p != Vector3.INF:
			# The click's own order (Player._on_left_click): a thing to use first, then an enemy, then walking.
			if not hover_target(sp, p).is_empty():
				shape = Input.CURSOR_POINTING_HAND
			elif player.enemy_near_point(p, 1.2):
				shape = Input.CURSOR_CROSS
	if shape != cursor_shape:
		cursor_shape = shape
		Input.set_default_cursor_shape(shape)

## What a left click at this screen point (and its ground point) would use, or {} (Strip and Overworld fill it in).
func hover_target(_screen_pos: Vector2, _ground_point: Vector3) -> Dictionary:
	return {}

## Level blocks between the camera and the hero turn see-through, so the camera never hides the hero.
func _update_occluders() -> void:
	var cam := rig.camera
	var from := cam.global_position
	var to := player.global_position + Vector3(0, 1.0, 0)
	var space := get_world_3d().direct_space_state
	var now: Array[GeometryInstance3D] = []
	var exclude: Array[RID] = []
	for i in 4:
		var q := PhysicsRayQueryParameters3D.create(from, to, Player.WORLD_MASK, exclude)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var body := hit.collider as Node
		exclude.append(hit.rid)
		if body and body.name != "Floor":
			var m := body.get_node_or_null("Mesh") as GeometryInstance3D
			if m:
				now.append(m)
	for g in _faded:
		if is_instance_valid(g) and not now.has(g):
			g.transparency = 0.0
	for g in now:
		g.transparency = 0.7
	_faded = now

func faded_occluders() -> Array[GeometryInstance3D]:
	return _faded
