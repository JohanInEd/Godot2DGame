class_name CharacterLibrary
extends RefCounted

## Builds the default roster + combo graphs in code so the demo runs with no asset
## wiring. Each girl is a distinct archetype; her moveset reflects her fashion.
## (In production you'd author these as .tres resources and edit them in-engine.)

const HIT_VFX := preload("res://scenes/hit_vfx.tscn")   ## neon burst on every hit

static func build_default_roster() -> Array[CharacterData]:
	return [_vesper(), _nox(), _hotaru(), _ria()]

## Tiny builder: AttackData.new() with named overrides via a dictionary.
static func _atk(props: Dictionary) -> AttackData:
	var a := AttackData.new()
	a.hit_vfx = HIT_VFX            ## default; override per-move via props
	for k in props:
		a.set(k, props[k])
	return a

# ── Vesper — cyberpunk techwear, rushdown, electric cyan ───────────────────────
static func _vesper() -> CharacterData:
	var col := Color(0.0, 0.9, 1.0)
	var c := CharacterData.new()
	c.display_name = "Vesper"; c.fashion = "Cyberpunk techwear"
	c.weapon = "Twin plasma tonfa"; c.archetype = "Rushdown"; c.signature_color = col

	var l1 := _atk({"attack_name":"Volt Jab", "damage":16, "duration":0.20, "hit_stop_frames":3, "forward_momentum":120, "cancel_end":0.95, "signature_color":col})
	var l2 := _atk({"attack_name":"Volt Cross", "damage":18, "duration":0.22, "hit_stop_frames":3, "forward_momentum":140, "signature_color":col})
	var l3 := _atk({"attack_name":"Tonfa Spin", "damage":26, "duration":0.30, "hit_stop_frames":4, "forward_momentum":80, "signature_color":col})
	var lift := _atk({"attack_name":"Volt Lift", "damage":20, "duration":0.32, "hit_stop_frames":7, "is_launcher":true, "can_jump_cancel":true, "launch_force":Vector2(40, -540), "forward_momentum":40, "signature_color":col})
	var heavy := _atk({"attack_name":"Surge Smash", "damage":42, "duration":0.42, "hit_stop_frames":9, "forward_momentum":170, "signature_color":col})
	var a1 := _atk({"attack_name":"Air Slash", "damage":15, "duration":0.20, "is_aerial":true, "hit_stop_frames":3, "signature_color":col})
	var a2 := _atk({"attack_name":"Air Spin", "damage":18, "duration":0.24, "is_aerial":true, "hit_stop_frames":4, "signature_color":col})
	var slam := _atk({"attack_name":"Volt Spike", "damage":34, "duration":0.38, "is_aerial":true, "is_launcher":true, "launch_force":Vector2(0, 720), "hit_stop_frames":8, "signature_color":col})
	var sp := _atk({"attack_name":"Tether Drone", "damage":22, "duration":0.46, "hit_stop_frames":5, "is_launcher":true, "launch_force":Vector2(-80, -300), "signature_color":col})

	l1.next_on_light = l2;  l1.next_on_heavy = lift
	l2.next_on_light = l3;  l2.next_on_heavy = lift
	l3.next_on_light = lift
	a1.next_on_light = a2;  a2.next_on_light = slam

	c.ground_light = l1; c.ground_heavy = heavy; c.air_light = a1
	c.air_heavy = slam;  c.launcher = lift;      c.special = sp
	return c

# ── Nox — gothic lolita, zoner/summoner, violet ────────────────────────────────
static func _nox() -> CharacterData:
	var col := Color(0.75, 0.15, 0.85)
	var c := CharacterData.new()
	c.display_name = "Nox"; c.fashion = "Gothic lolita"
	c.weapon = "Parasol-scythe"; c.archetype = "Zoner"; c.signature_color = col

	var l1 := _atk({"attack_name":"Lace Sweep", "damage":20, "duration":0.26, "hit_stop_frames":4, "forward_momentum":90, "signature_color":col})
	var l2 := _atk({"attack_name":"Ribbon Lash", "damage":24, "duration":0.30, "hit_stop_frames":5, "forward_momentum":70, "signature_color":col})
	var lift := _atk({"attack_name":"Mourning Bloom", "damage":22, "duration":0.36, "hit_stop_frames":8, "is_launcher":true, "can_jump_cancel":true, "launch_force":Vector2(20, -500), "victim_float_time":0.5, "forward_momentum":30, "signature_color":col})
	var heavy := _atk({"attack_name":"Coffin Drop", "damage":48, "duration":0.48, "hit_stop_frames":10, "forward_momentum":120, "signature_color":col})
	var a1 := _atk({"attack_name":"Thorn Veil", "damage":17, "duration":0.24, "is_aerial":true, "hit_stop_frames":4, "signature_color":col})
	var slam := _atk({"attack_name":"Requiem Fall", "damage":36, "duration":0.42, "is_aerial":true, "is_launcher":true, "launch_force":Vector2(0, 680), "hit_stop_frames":9, "signature_color":col})
	var sp := _atk({"attack_name":"Gravity Well", "damage":14, "duration":0.5, "hit_stop_frames":4, "signature_color":col})

	l1.next_on_light = l2; l1.next_on_heavy = lift
	l2.next_on_light = lift
	a1.next_on_light = slam

	c.ground_light = l1; c.ground_heavy = heavy; c.air_light = a1
	c.air_heavy = slam;  c.launcher = lift;      c.special = sp
	return c

# ── Hotaru — neo-traditional samurai, counter/technical, amber-gold ────────────
static func _hotaru() -> CharacterData:
	var col := Color(1.0, 0.76, 0.28)
	var c := CharacterData.new()
	c.display_name = "Hotaru"; c.fashion = "Neo-traditional samurai"
	c.weapon = "Iaido katana"; c.archetype = "Technical"; c.signature_color = col

	var l1 := _atk({"attack_name":"Draw Cut", "damage":22, "duration":0.22, "hit_stop_frames":4, "forward_momentum":150, "signature_color":col})
	var l2 := _atk({"attack_name":"Rising Moon", "damage":24, "duration":0.26, "hit_stop_frames":5, "forward_momentum":110, "signature_color":col})
	var lift := _atk({"attack_name":"Iai: Crescent", "damage":26, "duration":0.34, "hit_stop_frames":8, "is_launcher":true, "can_jump_cancel":true, "launch_force":Vector2(30, -560), "forward_momentum":60, "signature_color":col})
	var heavy := _atk({"attack_name":"Sheath Strike", "damage":52, "duration":0.5, "hit_stop_frames":11, "forward_momentum":140, "signature_color":col})
	var a1 := _atk({"attack_name":"Firefly Slash", "damage":18, "duration":0.20, "is_aerial":true, "hit_stop_frames":4, "signature_color":col})
	var a2 := _atk({"attack_name":"Twin Draw", "damage":20, "duration":0.24, "is_aerial":true, "hit_stop_frames":5, "signature_color":col})
	var slam := _atk({"attack_name":"Falling Blade", "damage":38, "duration":0.40, "is_aerial":true, "is_launcher":true, "launch_force":Vector2(0, 700), "hit_stop_frames":9, "signature_color":col})
	var sp := _atk({"attack_name":"Counter Stance", "damage":60, "duration":0.5, "hit_stop_frames":12, "signature_color":col})

	l1.next_on_light = l2; l1.next_on_heavy = lift
	l2.next_on_light = lift
	a1.next_on_light = a2; a2.next_on_light = slam

	c.ground_light = l1; c.ground_heavy = heavy; c.air_light = a1
	c.air_heavy = slam;  c.launcher = lift;      c.special = sp
	return c

# ── Ria "Bass" — urban streetwear, rhythm/control, sunset orange ───────────────
static func _ria() -> CharacterData:
	var col := Color(1.0, 0.42, 0.21)
	var c := CharacterData.new()
	c.display_name = "Ria"; c.fashion = "Urban streetwear"
	c.weapon = "Chained deck-blade"; c.archetype = "Control"; c.signature_color = col

	var l1 := _atk({"attack_name":"Deck Swing", "damage":15, "duration":0.18, "hit_stop_frames":3, "forward_momentum":130, "cancel_end":0.96, "signature_color":col})
	var l2 := _atk({"attack_name":"Kick Flip", "damage":17, "duration":0.20, "hit_stop_frames":3, "forward_momentum":120, "signature_color":col})
	var l3 := _atk({"attack_name":"Chain Whirl", "damage":22, "duration":0.28, "hit_stop_frames":4, "forward_momentum":90, "signature_color":col})
	var lift := _atk({"attack_name":"Drop the Bass", "damage":19, "duration":0.30, "hit_stop_frames":7, "is_launcher":true, "can_jump_cancel":true, "launch_force":Vector2(50, -500), "forward_momentum":50, "signature_color":col})
	var heavy := _atk({"attack_name":"Boombox Slam", "damage":40, "duration":0.44, "hit_stop_frames":9, "forward_momentum":160, "signature_color":col})
	var a1 := _atk({"attack_name":"Air Grind", "damage":14, "duration":0.18, "is_aerial":true, "hit_stop_frames":3, "signature_color":col})
	var a2 := _atk({"attack_name":"Ollie Smash", "damage":18, "duration":0.24, "is_aerial":true, "hit_stop_frames":4, "signature_color":col})
	var slam := _atk({"attack_name":"Bass Drop", "damage":32, "duration":0.38, "is_aerial":true, "is_launcher":true, "launch_force":Vector2(0, 740), "hit_stop_frames":8, "signature_color":col})
	var sp := _atk({"attack_name":"Block Party", "damage":12, "duration":0.6, "hit_stop_frames":4, "signature_color":col})

	l1.next_on_light = l2; l1.next_on_heavy = lift
	l2.next_on_light = l3; l2.next_on_heavy = lift
	l3.next_on_light = lift
	a1.next_on_light = a2; a2.next_on_light = slam

	c.ground_light = l1; c.ground_heavy = heavy; c.air_light = a1
	c.air_heavy = slam;  c.launcher = lift;      c.special = sp
	return c
