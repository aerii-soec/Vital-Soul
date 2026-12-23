class_name BattleDifficultyProfile
extends Resource
## Shared chapter baseline. Explicit per-attack Parameters always take precedence.
@export var display_name: String = "Hard"
@export var attack_defaults: Dictionary = {}
func resolve(authored: Dictionary) -> Dictionary:
	var result := attack_defaults.duplicate(true)
	result.merge(authored,true)
	return result
