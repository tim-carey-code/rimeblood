extends Node
## Placeholder numbers for M0. One place to tune; tests and the bench may override them at start.

# --- Camera: fixed high angle, follows the player. ---
var camera_pitch_deg := 55.0       ## degrees below the horizon
var camera_yaw_deg := 45.0         ## fixed world yaw of the view (0 = looking north)
var camera_distance := 22.0        ## metres from the player along the view ray
var camera_fov := 40.0
var camera_follow_speed := 10.0    ## higher = tighter follow; 0 = locked to the player

# --- Player ---
var player_speed := 6.5            ## m/s
var player_turn_speed := 14.0      ## rad/s
var stick_deadzone := 0.2
var click_arrive_distance := 0.35  ## m: click-move stops this close to the clicked point
var mouse_aim_hold := 1.5          ## s: after the mouse moves, it owns facing for this long

# --- The M0 test skill: an area burst around the player. ---
var skill_radius := 6.0
var skill_damage := 40.0
var skill_cooldown := 0.6

# --- Enemies ---
var enemy_speed := 3.2
var enemy_health := 70.0           ## two bursts
var enemy_attack_range := 1.6
var enemy_radius := 0.45           ## avoidance and collision radius
var enemy_repath_interval := 0.35  ## s between path queries at full rate
var enemy_avoidance := true

# --- Crowd LOD (trick b). Every N frames, by distance band and visibility. ---
var lod_near := 14.0               ## m: inside this, update every frame
var lod_mid := 26.0                ## m: inside this, every 2nd frame; beyond, every 4th
var lod_offscreen_every := 8       ## off-screen enemies: every 8th frame
var lod_ai_scale := true           ## AI (repath, avoidance) slows down with the animation rate

# --- Two-tier crowd (trick c). Beyond this, enemies are drawn by the vertex-animation MultiMesh. ---
var vat_distance := 12.0
var vat_hysteresis := 1.5          ## m: swap back to a skeleton this much closer, so edges do not flicker
var vat_fps := 30.0                ## baked frames per second
