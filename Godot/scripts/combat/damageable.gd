class_name Damageable
extends CharacterBody2D

## Minimal combo dummy. Enough to make hits land, get launched, and hang in the air
## for juggles. Respawns at 0 HP so you can practice endlessly. Real enemies would
## layer AI + hitstun states on top.

@export var max_health := 400.0
@export var gravity := 1500.0
@export var max_fall := 900.0
@export var base_color := Color(0.85, 0.2, 0.4)

var health := 0.0
var is_launched := false
var _float_until := 0.0

func _ready() -> void:
	health = max_health
	modulate = base_color

func take_damage(amount: float, _hit_point: Vector2) -> void:
	health = maxf(0.0, health - amount)
	_flash()
	if health <= 0.0:
		health = max_health          ## endless practice dummy
		velocity = Vector2.ZERO

func launch(force: Vector2, float_time: float) -> void:
	velocity = force
	is_launched = true
	_float_until = _now() + float_time

func _physics_process(delta: float) -> void:
	if is_launched and _now() >= _float_until:
		is_launched = false          ## gravity resumes — juggle decays
	if not is_launched:
		velocity.y = minf(velocity.y + gravity * delta, max_fall)
	move_and_slide()

func _flash() -> void:
	modulate = Color(2, 2, 2)        ## HDR white so glow catches the hit
	var tw := create_tween()
	tw.tween_property(self, "modulate", base_color, 0.12)

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
