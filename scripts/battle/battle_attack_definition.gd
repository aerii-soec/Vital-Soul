class_name BattleAttackDefinition
extends Resource
## Data for the existing deterministic Timeline; never owns projectile nodes or HP.
@export var pattern_id: StringName = &"falling"
@export var display_name: String = ""
@export_range(1.0, 120.0) var duration: float = 5.0
@export var parameters: Dictionary = {}
