class_name CharacterData
extends Resource

## A playable girl: identity, signature light color, and her moveset (the entry
## points into her combo graph). Switching characters mid-combo is a "switch-cancel".

@export var display_name := "Vesper"
@export var fashion := "Cyberpunk techwear"
@export var weapon := "Plasma tonfa"
@export var archetype := "Rushdown"
@export var signature_color := Color(0, 0.9, 1)

@export_group("Moveset — string starters")
@export var ground_light: AttackData
@export var ground_heavy: AttackData
@export var air_light: AttackData
@export var air_heavy: AttackData
@export var launcher: AttackData
@export var special: AttackData
