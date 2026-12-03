class_name EnemyDef
extends Resource
## Data for one enemy family (data/enemies/*.tres), numbers from GAME_PLAN.md §7. Life and hits scale with
## the monster level: life = life_mult × T(L) × variant; a hit = hit_share × R(L) × variant.
## Numbers set to 0 fall back to Tuning defaults (the M0 bench enemies use those).

@export var id := &""
@export var name_id := ""                 ## strings/en.json key of the shown name
@export var model_scene: PackedScene
@export var model_scale := 1.0
@export var tint := Color(1, 1, 1)        ## multiplies the model's albedo (grey-box family colour)
@export var walk_anim := &""
@export var walk_anim_speed := 1.0        ## playback speed so the feet roughly match the move speed
@export var attack_anim := &""
@export var attack_impact := 0.5          ## s into attack_anim where the blow lands (synced to the tell)
@export var idle_anim := &""
@export var death_anim := &""
@export var full_death_anim := false     ## finish long authored falls before baking the corpse
@export var rise_anim := &""              ## used when this family is raised as a Thrall
@export var health := 0.0                 ## fixed life (M0 bench enemies); 0 = use life_mult × T(L)
@export var life_mult := 1.0
@export_enum("physical", "fire", "cold", "blood", "rot") var hit_element: String = "physical"
@export var hit_share := 0.05             ## share of R(L) per hit
@export var attack_interval := 1.8        ## s between hits
@export var tell := 0.5                   ## s of wind-up before a hit lands (readable tell)
@export var attack_range := 0.0
@export var speed := 0.0
@export var lunge_speed := 0.0            ## > 0: lunges at targets standing still (the Leeched)
## How a family notices and turns (owner 2026-12-02: the Leeched shamble like Diablo II's zombies: slow, short-sighted
## and late to react). 0 = the Tuning default / no delay.
@export var sight := 0.0                  ## m: wakes when the hero comes this close (0 = Tuning.aggro_radius)
@export var wake_delay := Vector2.ZERO    ## s: once woken (seen, called by its pack or hit) it stands this long (random in the range) before it moves
@export var turn_rate := 10.0             ## how fast the body turns to where it walks (higher = snappier)
@export var radius := 0.0
## The night look's eyes for a body whose eyes are painted into its texture (tools/bake_eye_mask.gd writes it from
## tools/art/creatures.json "eyes"); null = the KayKit minion's eye cell (enemy_night.gdshader).
@export var eye_mask: Texture2D
@export var xp_mult := 1.0
## M4a casters (the Rime-Callers): a shard thrown from range after the tell, and ice shields for allies.
@export var ranged := false
@export var cast_range := 0.0             ## m: throws from this far
@export var keep_away := 0.0              ## m: backs off from a foe closer than this
@export var shard_speed := 16.0
@export var shield_every := 0.0           ## s between shields (0 = none)
@export var shield_share := 0.0           ## a shield soaks this share of the ally's life
@export var shield_time := 0.0
## M4c: the Barrow-Kin's shields (§7): blocks this share of a projectile's damage when it comes from the front (within
## front_arc_deg of where the body faces); flank them or use ground skills. A shield prop hangs on the left hand.
@export var front_block := 0.0
@export var front_arc_deg := 120.0
@export var shield_bone := &"handslot.l"
## M4c: an act boss (Skarrow) on the "boss" variant: its own life (x T(L)), XP multiplier and treasure class instead of
## the mini-boss's (§7: act boss 90 x T(L), XP x65, the act_boss treasure class). 0 / "" = the variant's.
@export var boss_life := 0.0
@export var boss_xp := 0.0
@export var boss_tc := ""
## The far tier's vertex animation: a descriptor (assets/vat/*.vat, written by tools/bake_vat.gd) that the vat_import
## plugin bakes at import (C0); load(vat_path) returns the VatData.
@export_file("*.vat") var vat_path := ""

## C1: an event's object (the break template's targets, ZoneEvents): a body the hero and his Thralls can hit like any
## hostile, which never moves, wakes or attacks; its death gives no XP, loot or kill count and leaves no corpse.
@export var inert := false

## C1: line ids (strings/talk_en.json `bark_*`) this family says now and then (systems/crowd/barks.gd); empty = silent.
@export var barks := PackedStringArray()

func get_health() -> float:
	return health if health > 0.0 else Tuning.enemy_health

func get_speed() -> float:
	return speed if speed > 0.0 else Tuning.enemy_speed

func get_sight() -> float:
	return sight if sight > 0.0 else Tuning.aggro_radius

func get_radius() -> float:
	return radius if radius > 0.0 else Tuning.enemy_radius

func get_attack_range() -> float:
	return attack_range if attack_range > 0.0 else Tuning.enemy_attack_range

## Life at a monster level for a variant (normal, champion, unique, minion). Level 0 = the bench's fixed
## life (`health`, or Tuning.enemy_health).
func life_at(level: int, variant: String) -> float:
	if level <= 0:
		return get_health()
	if variant == "boss" and boss_life > 0.0:
		return boss_life * Rules.trash_life(level)
	return life_mult * Rules.trash_life(level) * float(Rules.VARIANTS[variant].life)

func hit_at(level: int, variant: String) -> float:
	return hit_share * Rules.ref_life(maxi(1, level)) * float(Rules.VARIANTS[variant].damage)

func shown_name() -> String:
	return GameData.text(name_id if name_id != "" else "enemy_" + String(id))
