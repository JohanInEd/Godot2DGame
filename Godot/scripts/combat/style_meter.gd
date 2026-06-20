class_name StyleMeter
extends Node

## DMC-style grade ladder (D..SSS). Style rises from clean, *varied* hits, decays
## when you stop attacking, and collapses when you take damage. The grade is both a
## score/ult multiplier and — wired to the renderer — the intensity of the light show.

enum Rank { D, C, B, A, S, SS, SSS }

@export var thresholds: Array[float] = [0.0, 800.0, 2000.0, 4200.0, 7600.0, 12500.0, 19000.0]
@export var decay_per_second := 950.0
@export var decay_grace := 1.1
@export_range(0.05, 1.0) var repeat_falloff := 0.45
@export var variety_memory := 3
@export_range(0.0, 1.0) var damage_keep_fraction := 0.4

var points := 0.0
var current_rank: int = Rank.D
var _recent: Array[String] = []
var _time_since_hit := 0.0

signal rank_changed(rank: int)
signal points_changed(ratio: float)

func score_multiplier() -> float:
	return 1.0 + current_rank * 0.33   ## 1.0 (D) .. 3.0 (SSS)

func register_hit(attack: AttackData) -> void:
	points += attack.style_points * _repeat_penalty(attack.attack_name)
	_remember(attack.attack_name)
	_time_since_hit = 0.0
	_recompute()

func register_taunt(amount := 400.0) -> void:
	points += amount               ## pure reward-for-risk
	_time_since_hit = 0.0
	_recompute()

func on_damage_taken() -> void:
	points *= damage_keep_fraction ## flair without defense collapses
	_recompute()

func _process(delta: float) -> void:
	_time_since_hit += delta
	if _time_since_hit > decay_grace and points > 0.0:
		points = maxf(0.0, points - decay_per_second * delta)
		_recompute()

func _repeat_penalty(move: String) -> float:
	var repeats := 0
	for m in _recent:
		if m == move:
			repeats += 1
	return pow(repeat_falloff, repeats)   ## 1, 0.45, 0.20, ...

func _remember(move: String) -> void:
	_recent.push_front(move)
	while _recent.size() > variety_memory:
		_recent.pop_back()

func _recompute() -> void:
	var rank := int(Rank.D)
	for i in range(thresholds.size() - 1, -1, -1):
		if points >= thresholds[i]:
			rank = i
			break
	if rank != current_rank:
		current_rank = rank
		rank_changed.emit(rank)
	var idx := current_rank
	var lo: float = thresholds[idx]
	var hi: float = thresholds[idx + 1] if idx + 1 < thresholds.size() else lo + 1.0
	points_changed.emit(clampf(inverse_lerp(lo, hi, points), 0.0, 1.0))

static func label(r: int) -> String:
	match r:
		Rank.D: return "D — Dim"
		Rank.C: return "C — Casual"
		Rank.B: return "B — Bright"
		Rank.A: return "A — Adored"
		Rank.S: return "S — Stylish!"
		Rank.SS: return "SS — Stunning!!"
		Rank.SSS: return "SSS — Supernova!!!"
		_: return "?"
