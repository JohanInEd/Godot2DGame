extends Node

## Autoload singleton "Boot". Registers the default InputMap actions at startup so the
## demo runs with zero Project Settings work. Rebind in Project Settings > Input Map,
## or replace this with your own scheme. Keys mirror the Unity prototype.

const MAP := {
	"move_left":  [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up":    [KEY_W, KEY_UP],
	"move_down":  [KEY_S, KEY_DOWN],
	"light":      [KEY_J],
	"heavy":      [KEY_K],
	"launch":     [KEY_I],
	"dash":       [KEY_L],
	"jump":       [KEY_SPACE],
	"special":    [KEY_U],
	"switch":     [KEY_TAB],
	"ultimate":   [KEY_O],
}

func _ready() -> void:
	for action in MAP:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in MAP[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
