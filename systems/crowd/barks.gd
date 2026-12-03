class_name Barks
extends RefCounted
## C1 (C1_BRIEF §4.7; QUESTS_PLAN §7, §8.1; Bible §3): the Leeched say their own last words, ordinary, never threats.
## A family with `EnemyDef.barks` (line ids in strings/talk_en.json, DRAFT until Tim writes them) speaks now and then:
## a living hostile of it within `Tuning.bark_radius` m of the hero says one line, shown `Tuning.bark_show_s` s over its
## head. At most one bark on screen; `Tuning.bark_family_cd` s between barks per family; never in a town, never while a
## boss is fighting. Looks and sound only (no rule reads it): one pooled label, ticked once a frame by the world (no
## per-node `_process`). A line's recorded voice plays when assets/voice/<line id>.ogg exists (the Voice bus); silence
## otherwise, so lines ship before voices.

const HEAD_Y := 2.3                    ## m above the speaker's feet
const SCAN_S := 0.5                    ## s between looks for a speaker

var world: GameWorld
var label: Label3D
var voice: AudioStreamPlayer3D
var voice_dir := "res://assets/voice/"
var speaker: Enemy
var line := ""                         ## the line id on screen ("" for none)
var shown_t := 0.0
var said: Array[String] = []           ## every line said, in order (tests)
var _cd := {}                          ## family id -> s until it may bark again
var _scan_t := 0.0
var _rng := RandomNumberGenerator.new()

func tick(delta: float) -> void:
	for k: StringName in _cd.keys():
		_cd[k] = float(_cd[k]) - delta
	if line != "":
		shown_t -= delta
		if shown_t <= 0.0 or not is_instance_valid(speaker) or not speaker.alive or _quiet():
			_hide()
		else:
			label.global_position = speaker.global_position + Vector3(0, HEAD_Y, 0)
		return
	_scan_t -= delta
	if _scan_t > 0.0:
		return
	_scan_t = SCAN_S
	if _quiet() or _rng.randf() > Tuning.bark_chance:
		return
	var hero := world.player.global_position
	var r2 := Tuning.bark_radius * Tuning.bark_radius
	var pool: Array[Enemy] = []
	for e in world.crowd.enemies:
		if e.alive and not e.def.barks.is_empty() and float(_cd.get(e.def.id, 0.0)) <= 0.0 and e.global_position.distance_squared_to(hero) <= r2:
			pool.append(e)
	if pool.is_empty():
		return
	say(pool[_rng.randi() % pool.size()])

## The speaker says one of its family's lines (not the last one said, when it has more).
func say(e: Enemy, id := "") -> void:
	if id == "":
		var lines := e.def.barks
		id = lines[_rng.randi() % lines.size()]
		if lines.size() > 1 and not said.is_empty() and id == said[-1]:
			id = lines[(lines.find(id) + 1) % lines.size()]
	if label == null:
		_make_label()
	speaker = e
	line = id
	shown_t = Tuning.bark_show_s
	_cd[e.def.id] = Tuning.bark_family_cd
	label.text = GameData.text(id)
	label.global_position = e.global_position + Vector3(0, HEAD_Y, 0)
	label.visible = true
	said.append(id)
	var path := voice_dir + id + ".ogg"
	if ResourceLoader.exists(path):
		voice.stream = load(path)
		voice.global_position = e.global_position
		voice.play()

## No barks in a town, or while a boss fights.
func _quiet() -> bool:
	if world.player == null or world.player.in_town or not world.player.alive:
		return true
	for e in world.crowd.enemies:
		if e.variant == "boss" and e.alive and e.aggro:
			return true
	return false

func _hide() -> void:
	line = ""
	speaker = null
	if label:
		label.visible = false

func _make_label() -> void:
	label = Label3D.new()
	label.name = "Bark"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.pixel_size = 0.006
	label.font_size = 40
	label.outline_size = 10
	label.modulate = Color(0.86, 0.9, 0.95)
	label.outline_modulate = Color(0.04, 0.05, 0.08, 0.9)
	label.visible = false
	world.add_child(label)
	voice = AudioStreamPlayer3D.new()
	voice.name = "BarkVoice"
	voice.bus = "Voice"
	world.add_child(voice)
