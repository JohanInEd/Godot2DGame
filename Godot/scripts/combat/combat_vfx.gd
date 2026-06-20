extends Node

## Autoload singleton "CombatVFX". The "every hit is a burst of light" feedback:
## a neon particle burst plus a short-lived PointLight2D tinted to the attacker's
## signature color (so the whole scene flickers on each blow). Pool these in production.

@export var light_energy := 6.0      ## > 1 so HDR-2D glow blooms it
@export var light_radius := 200.0
@export var light_lifetime := 0.18

func spawn_hit(pos: Vector2, attack: AttackData) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if attack.hit_vfx:
		var fx := attack.hit_vfx.instantiate()
		scene.add_child(fx)
		fx.global_position = pos
		if fx is CPUParticles2D:
			fx.color = attack.signature_color   ## additive material lives on the prefab
		_free_later(fx, 2.0)
	_pulse_light(scene, pos, attack.signature_color)

func _pulse_light(scene: Node, pos: Vector2, color: Color) -> void:
	var light := PointLight2D.new()
	light.color = color
	light.energy = light_energy
	light.texture = _radial_texture(color)
	light.texture_scale = light_radius / 128.0
	light.global_position = pos
	scene.add_child(light)
	var tw := create_tween()
	tw.tween_property(light, "energy", 0.0, light_lifetime)
	tw.tween_callback(light.queue_free)

func _radial_texture(color: Color) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(color.r, color.g, color.b, 1.0))
	grad.set_color(1, Color(color.r, color.g, color.b, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex

func _free_later(node: Node, secs: float) -> void:
	await get_tree().create_timer(secs).timeout
	if is_instance_valid(node):
		node.queue_free()
