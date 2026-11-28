extends Node
## Placeholder numbers. One place to tune; tests and the bench may override them at start.
## Game rules that the plan defines as formulas (life, Warmth, XP, damage) live in systems/rules.gd; skill
## numbers in data/skills/leechwright.json; enemy families in data/enemies/*.tres.

# --- Camera: fixed high angle, follows the player (plan §3: 55° pitch, 45° diagonal, about 16 m, FOV 45). ---
var camera_pitch_deg := 55.0       ## degrees below the horizon
var camera_yaw_deg := 45.0         ## fixed world yaw of the view (0 = looking north)
var camera_distance := 16.0        ## metres from the player along the view ray
var camera_fov := 45.0
var camera_follow_speed := 10.0    ## higher = tighter follow; 0 = locked to the player
var camera_zoom_min := 11.0        ## mouse wheel zoom range (m); the plan's 16 m is the default
var camera_zoom_max := 22.0
var camera_zoom_step := 1.5
var occluder_fade := true          ## level blocks between the camera and the hero turn see-through

# --- Player movement ---
var player_speed := 6.5            ## m/s
var player_turn_speed := 14.0      ## rad/s
var stick_deadzone := 0.2
var click_arrive_distance := 0.35  ## m: click-move stops this close to the clicked point
var crowd_wade_slow := 0.7         ## speed factor while pushing through 3+ enemies (the crowd never fully blocks)

# --- Player combat feel (placeholders; the plan gives rates, not root times) ---
var cast_root_time := 0.22         ## s the hero stands still after starting a cast
var attack_root_time := 0.3        ## s for the basic attack
var input_buffer := 0.2            ## s a skill press is remembered while the hero is busy
var basic_attack_range := 2.4      ## m (the stub Gutting Lancet is a melee weapon)
var basic_attack_arc_deg := 100.0
var soft_aim_angle_deg := 30.0     ## plan §3 rule 4
var soft_aim_range := 15.0
var projectile_speed := 26.0       ## m/s, Leech Bolt
var shard_speed := 30.0            ## m/s, Clot Shards
var shard_range := 14.0            ## m (the plan gives no range for Clot Shards; placeholder)
var red_mist_slow_time := 2.0      ## s (the plan gives the 20% slow, not its length; placeholder)
var raise_radius := 10.0           ## m: Raise Thrall finds corpses this close to the aim point or the hero
var damage_numbers := true
var hit_stop := true

# --- Dodge (plan §5, decided 2026-11-28; test values) ---
var dodge_distance := 4.0
var dodge_time := 0.35
var dodge_invuln := 0.2
var dodge_charges := 2
var dodge_recharge := 2.5

# --- Target lock (plan §3) ---
var lock_range := 20.0
var lock_cone_deg := 60.0
var lock_break_range := 25.0
var lock_jump_on_kill := true
var lock_jump_range := 8.0
var lock_flick_threshold := 0.85   ## right-stick deflection that counts as a flick

# --- Hit feedback (plan §9) ---
var hit_stop_ms := 50.0
var hit_stop_max_per_s := 4
var hit_stop_life_share := 0.25    ## only hits of 25%+ of the target's life, or elite kills
var blood_decal_life := 30.0

# --- Potions and the belt (plan §4.1) ---
var potion_time := 2.0             ## s a draught takes to work
var small_blood := 40.0
var small_warmth := 30.0
var refill_every_kills := 25

# --- Death (plan §4.1; Tier I has no XP loss) ---
var death_gold_loss := 0.10
var death_xp_loss_by_tier := [0.0, 0.04, 0.08]
var world_tier := 0
var respawn_delay := 2.0
var start_gold := 0                ## M1b: gold drops now (M1a gave a new hero 200, having no drops); saves keep theirs

# --- The Leech Bolt feel pass (2026-11-28). Visual and sound only: no rule reads these. F9 / Options. ---
var combat_feel := true            ## the whole pass: sounds, trail, light, hand start, flash, recoil, flinch, splash, wisp
var bolt_speed_feel := 33.0        ## m/s Leech Bolt flies at with the feel on (off: projectile_speed, M1a's 26)
var bolt_stretch := 2.2            ## the bolt's length / width
var bolt_trail_length := 2.4       ## m
var bolt_light_energy := 1.6       ## the small red light on each bolt (range 3.5 m)
var recoil_distance := 0.12        ## m the hero's model kicks back on a cast (the body does not move)
var recoil_time := 0.12
var flinch_distance := 0.18        ## m an enemy's model kicks along the bolt (the body does not move)
var flinch_time := 0.16
var kill_slide := 0.6              ## m a body slides along the killing bolt while it falls
var wisp_time := 0.3               ## s the red wisp takes from the enemy to the hero
var footstep_every := 1.6          ## m walked between footstep sounds

# --- Loot (plan §6; the tables are data/items/items.json) ---
var frozen_chance := 0.0           ## §6 says 4% from normal monsters; 0 in M1b because thawing (the Thaw recipe) is M4

# --- The M0 test skill (bench only): an area burst around the player. ---
var skill_radius := 6.0
var skill_damage := 40.0
var skill_cooldown := 0.6

# --- Enemies (defaults when a family leaves a number at 0) ---
var enemy_speed := 3.2
var enemy_health := 70.0           ## M0 bench enemies: two bursts
var enemy_attack_range := 1.6
var enemy_radius := 0.45           ## avoidance and collision radius
var enemy_repath_interval := 0.35  ## s between path queries at full rate
var enemy_avoidance := true
var enemy_collide := true          ## enemies collide with each other (M0 carry-over), not only avoid
var aggro_radius := 13.0
var pack_call_radius := 10.0       ## a pack wakes together
var thrall_cap := 16               ## hard cap (plan §5); Raise Thrall's count by rank is lower
var thrall_debug_full := false     ## F4: Raise Thrall fills the hard cap (the minion spike)
var thrall_follow := 6.0
var thrall_leash := 20.0
var thrall_teleport := 30.0
var thrall_engage := 15.0
var corpse_cap := 40               ## plan §7: oldest fades first

# --- Crowd LOD (trick b). Every N frames, by distance band and visibility. ---
var lod_near := 14.0               ## m: inside this, update every frame
var lod_mid := 26.0                ## m: inside this, every 2nd frame; beyond, every 4th
var lod_offscreen_every := 8       ## off-screen enemies: every 8th frame
var lod_ai_scale := true           ## AI (repath, avoidance) slows down with the animation rate

# --- Two-tier crowd (trick c). Beyond this, enemies are drawn by the vertex-animation MultiMesh. ---
var vat_distance := 12.0
var vat_hysteresis := 1.5          ## m: swap back to a skeleton this much closer, so edges do not flicker
var vat_fps := 30.0                ## baked frames per second
