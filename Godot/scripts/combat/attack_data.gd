class_name AttackData
extends Resource

## One attack. Designers author these (in code via CharacterLibrary, or as .tres
## assets) and chain them with next_on_light / next_on_heavy to build a branching
## combo graph. The controller only walks this graph — no attack logic is hardcoded.

@export var attack_name := "New Attack"
@export var animation := "attack"

@export_group("Damage & Feel")
@export var damage := 12.0
## Frames of hit-stop (at 60fps) on a clean hit. Heavier moves freeze longer.
@export var hit_stop_frames := 4
## Base style points; scaled down by the variety system on repeats.
@export var style_points := 120.0

@export_group("Timing — normalized 0..1 over duration")
@export var duration := 0.40
@export_range(0.0, 1.0) var active_start := 0.20  ## hitbox opens
@export_range(0.0, 1.0) var active_end := 0.40    ## hitbox closes
@export_range(0.0, 1.0) var cancel_start := 0.30  ## combo window opens
@export_range(0.0, 1.0) var cancel_end := 0.92    ## combo window closes

@export_group("Motion")
## Horizontal lunge at startup, in facing dir (px/s). Platformer-scaled.
@export var forward_momentum := 140.0
## Aerial move: zeroes gravity while active so the player hangs for juggles.
@export var is_aerial := false

@export_group("Launch / Juggle")
@export var is_launcher := false
## Impulse applied to a hit enemy. NOTE: -Y is UP in Godot. Slams use +Y.
@export var launch_force := Vector2(0, -520)
@export var victim_float_time := 0.35

@export_group("Cancel permissions")
@export var can_dash_cancel := true
@export var can_jump_cancel := false   ## launchers / aerials set this true
@export var can_special_cancel := true
@export var can_switch_cancel := true

@export_group("Combo graph — next move in the string")
@export var next_on_light: AttackData
@export var next_on_heavy: AttackData

@export_group("VFX")
@export var hit_vfx: PackedScene
@export var signature_color := Color(0, 0.9, 1)
@export var trail_intensity := 4.0
