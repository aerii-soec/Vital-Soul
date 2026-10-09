class_name BattleEnemyDefinition
extends Resource

@export var enemy_id: StringName = &"dummy"
@export var display_name: String = "Dummy"
@export_range(1, 9999) var health: int = 6

@export_group("Presentation")
@export var battle_sprite_frames: SpriteFrames
@export var battle_friendly_frames: SpriteFrames
@export var battle_animation: StringName = &"idle"
@export var battle_music: AudioStream
@export_group("ACT")

@export var initial_state: Dictionary = {}

@export var act_options: Array[BattleActDefinition] = []
@export var act_combinations: Array[BattleActCombinationDefinition] = []


func find_act(act_id: StringName) -> BattleActDefinition:
	for act in act_options:
		if act != null and act.act_id == act_id:
			return act

	return null
