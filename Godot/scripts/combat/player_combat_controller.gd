class_name PlayerCombatController
extends CharacterBody2D

## The heart of the character-action layer, shaped for a 2D PLATFORMER (gravity, floor,
## jump + double-jump). It walks the AttackData combo graph and layers the action-game
## grammar on top: input buffering, cancel windows, dash-cancels, launchers, jump-cancel
## into aerial juggles, and mid-combo character switching. Combat data lives in
## CharacterLibrary; this script is pure behavior.

@export var roster: Array[CharacterData] = []
var active_index := 0

@export_group("Movement")
@export var move_speed := 240.0
@export var jump_velocity := 560.0
@export var gravity := 1500.0
@export var max_fall := 900.0
@export var max_air_jumps := 1          ## double-jump (also handy for air mobility)

@export_group("Dash")
@export var dash_speed := 620.0
@export var dash_time := 0.16
@export var dash_cooldown := 0.25

@export_group("Combo")
@export var input_buffer := 0.18        ## press-early window (sec)
@export var combo_drop_time := 1.4      ## counter resets if no hit lands in this long
@export var attack_friction := 1200.0   ## how fast the startup lunge bleeds off

enum State { LOCO, ATTACK, DASH }
var _state: int = State.LOCO

var _current: AttackData
var _attack_t := 0.0
var _hitbox_open := false

var _dash_t := 0.0
var _dash_ready_at := 0.0

var facing := 1
var _air_jumps := 0

var combo_count := 0
var _combo_drop_at := 0.0

var _buffer := {}

signal combo_changed(count: int)
signal character_switched(index: int)
signal style_rank_changed(rank: int)

const ACTIONS := ["light", "heavy", "launch", "dash", "jump", "special", "switch", "ultimate"]

@onready var hitbox: Hitbox = $Hitbox
@onready var style: StyleMeter = $StyleMeter
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	if roster.is_empty():
		roster = CharacterLibrary.build_default_roster()
	hitbox.init(self)
	hitbox.set_facing(facing)
	style.rank_changed.connect(func(r: int): style_rank_changed.emit(r))
	_apply_character_visual()

func current() -> CharacterData:
	return roster[active_index]

func _physics_process(delta: float) -> void:
	_poll_inputs()
	var on_floor := is_on_floor()
	if on_floor and _state != State.DASH:
		_air_jumps = max_air_jumps
	match _state:
		State.LOCO:   _tick_loco(delta, on_floor)
		State.ATTACK: _tick_attack(delta, on_floor)
		State.DASH:   _tick_dash(delta)
	move_and_slide()
	if combo_count > 0 and _now() >= _combo_drop_at:
		_set_combo(0)

# ── input buffer ──────────────────────────────────────────────────────────────
func _poll_inputs() -> void:
	for a in ACTIONS:
		if Input.is_action_just_pressed(a):
			_buffer[a] = _now()

func _consume(a: String) -> bool:
	if _buffer.has(a) and _now() - _buffer[a] <= input_buffer:
		_buffer[a] = -999.0
		return true
	return false

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

# ── locomotion ────────────────────────────────────────────────────────────────
func _tick_loco(delta: float, on_floor: bool) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	velocity.x = dir * move_speed
	if absf(dir) > 0.01:
		_set_facing(int(signf(dir)))
	_apply_gravity(delta)

	if _consume("jump") and (on_floor or _air_jumps > 0):
		velocity.y = -jump_velocity
		if not on_floor:
			_air_jumps -= 1

	# action priority: launch > heavy > light > dash > switch
	if on_floor and _consume("launch"):
		_start_attack(current().launcher)
	elif _consume("heavy"):
		_start_attack(current().ground_heavy if on_floor else current().air_heavy)
	elif _consume("light"):
		_start_attack(current().ground_light if on_floor else current().air_light)
	elif _consume("dash") and _now() >= _dash_ready_at:
		_start_dash()
	elif _consume("switch"):
		_switch_character()

# ── attacking ─────────────────────────────────────────────────────────────────
func _start_attack(a: AttackData) -> void:
	if a == null:
		return
	_current = a
	_attack_t = 0.0
	_hitbox_open = false
	_state = State.ATTACK
	velocity.x = facing * a.forward_momentum   ## startup lunge
	if a.is_aerial:
		velocity.y = 0.0                        ## aerials hang for the juggle
	_play_anim(a.animation)

func _tick_attack(delta: float, on_floor: bool) -> void:
	_attack_t += delta
	var norm := _attack_t / _current.duration

	# open / close the hitbox over the active frames
	var open := norm >= _current.active_start and norm <= _current.active_end
	if open and not _hitbox_open:
		hitbox.begin(_current); _hitbox_open = true
	elif not open and _hitbox_open:
		hitbox.finish(); _hitbox_open = false

	if not _current.is_aerial:
		_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, attack_friction * delta)

	# CANCEL WINDOW — where "amazing combos" happen
	if norm >= _current.cancel_start and norm <= _current.cancel_end and _try_cancel(on_floor):
		return
	if norm >= 1.0:
		_end_attack()

## First legal cancel in skill-priority order wins (mirrors the Unity version).
func _try_cancel(on_floor: bool) -> bool:
	if _current.can_special_cancel and current().special and _consume("special"):
		_start_attack(current().special); return true                 # 1 special-cancel
	if on_floor and current().launcher and _consume("launch"):
		_start_attack(current().launcher); return true                # 2 launcher-cancel
	if _current.can_jump_cancel and _consume("jump"):
		velocity.y = -jump_velocity; _end_hitbox()
		_state = State.LOCO; return true                              # 3 jump-cancel → juggle
	if _current.can_dash_cancel and _now() >= _dash_ready_at and _consume("dash"):
		_start_dash(); return true                                    # 4 dash-cancel
	if _current.can_switch_cancel and _consume("switch"):
		_switch_character(); _end_hitbox()
		_state = State.LOCO; return true                              # 5 switch-cancel
	if _current.next_on_heavy and _consume("heavy"):
		_start_attack(_current.next_on_heavy); return true            # 6 normal chain (graph)
	if _current.next_on_light and _consume("light"):
		_start_attack(_current.next_on_light); return true
	return false

func _end_attack() -> void:
	_end_hitbox()
	_current = null
	_state = State.LOCO

func _end_hitbox() -> void:
	if _hitbox_open:
		hitbox.finish(); _hitbox_open = false

# ── dash ──────────────────────────────────────────────────────────────────────
func _start_dash() -> void:
	_end_hitbox()
	var d := Input.get_axis("move_left", "move_right")
	var dir := signf(d) if absf(d) > 0.01 else float(facing)
	_set_facing(int(dir))
	velocity = Vector2(dir * dash_speed, 0.0)   ## flat, i-frame dash
	_dash_t = 0.0
	_state = State.DASH
	_play_anim("dash")

func _tick_dash(delta: float) -> void:
	_dash_t += delta
	# dash → attack: the other half of the dash-cancel loop
	if _consume("light"):
		_state = State.LOCO
		_start_attack(current().ground_light if is_on_floor() else current().air_light); return
	if _consume("heavy"):
		_state = State.LOCO
		_start_attack(current().ground_heavy if is_on_floor() else current().air_heavy); return
	if _dash_t >= dash_time:
		_dash_ready_at = _now() + dash_cooldown
		_state = State.LOCO

# ── helpers ───────────────────────────────────────────────────────────────────
func _apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall)

func _set_facing(f: int) -> void:
	facing = f
	if sprite:
		sprite.flip_h = f < 0
	hitbox.set_facing(f)

func _switch_character() -> void:
	if roster.size() < 2:
		return
	active_index = (active_index + 1) % roster.size()
	_apply_character_visual()
	character_switched.emit(active_index)

func _apply_character_visual() -> void:
	if sprite:
		sprite.modulate = current().signature_color

func _play_anim(_name: String) -> void:
	pass   ## hook: drive an AnimationPlayer / AnimatedSprite2D here

# ── hit reaction — fires the impact trinity at once ──────────────────────────────
func notify_hit(target, attack: AttackData, point: Vector2) -> void:
	if target.has_method("take_damage"):
		target.take_damage(attack.damage * style.score_multiplier(), point)
	HitStop.freeze_frames(attack.hit_stop_frames)     # the impact
	CombatVFX.spawn_hit(point, attack)                # the light
	style.register_hit(attack)                        # the grade
	if attack.is_launcher and target.has_method("launch"):
		target.launch(Vector2(attack.launch_force.x * facing, attack.launch_force.y), attack.victim_float_time)
	_set_combo(combo_count + 1)

func _set_combo(v: int) -> void:
	combo_count = v
	_combo_drop_at = _now() + combo_drop_time
	combo_changed.emit(v)
