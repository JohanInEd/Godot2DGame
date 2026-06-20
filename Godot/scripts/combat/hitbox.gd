class_name Hitbox
extends Area2D

## A swing-scoped hitbox. The controller calls begin() when a move's active frames
## open and finish() when they close. While live it reports the first contact per
## target so a single swing can't multi-hit the same enemy. Flip side via the owner.

@export var base_offset := 34.0   ## px to the side; mirrored by facing

var _attack: AttackData
var _owner_ctrl
var _struck := {}

func init(ctrl) -> void:
	_owner_ctrl = ctrl
	monitoring = false

func set_facing(f: int) -> void:
	position.x = base_offset * f

func begin(attack: AttackData) -> void:
	_attack = attack
	_struck.clear()
	monitoring = true

func finish() -> void:
	monitoring = false
	_attack = null

func _physics_process(_delta: float) -> void:
	if not monitoring or _attack == null:
		return
	for body in get_overlapping_bodies():
		if _struck.has(body):
			continue
		if body.has_method("take_damage"):
			_struck[body] = true
			_owner_ctrl.notify_hit(body, _attack, body.global_position)
