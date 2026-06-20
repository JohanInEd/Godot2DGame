extends Node

## Autoload singleton "HitStop". Global frame-freeze for impact — the single biggest
## contributor to "juice". On a clean hit, both attacker and victim snap to a halt for
## a few frames. Uses real (wall) time so the freeze is immune to the time_scale it sets.

@export var frozen_scale := 0.0   ## 0 = full stop; 0.02 = a hair of motion can feel juicier

var _restore_at := -1.0
var _active := false

## Freeze for N frames (assumes a 60fps reference). Overlapping calls take the longer freeze.
func freeze_frames(frames: int) -> void:
	var seconds := frames / 60.0
	var endt := _now() + seconds
	if endt <= _restore_at:
		return
	_restore_at = endt
	if _active:
		return
	_active = true
	_run()

func _run() -> void:
	Engine.time_scale = frozen_scale
	while _now() < _restore_at:
		await get_tree().process_frame   ## frames still render at time_scale 0
	Engine.time_scale = 1.0
	_active = false
	_restore_at = -1.0

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
