class_name BattleEnemyDefinition
extends Resource

@export var enemy_id: StringName = &"dummy"
@export var display_name: String = "Dummy"
@export_range(1, 9999) var health: int = 6
@export_range(0, 100) var health_per_extra_player: int = 0
@export_multiline var encounter_text: String = ""
@export_range(0.4, 2.0) var hit_grace: float = 0.4
@export_range(-1,4) var defend_hits: int = -1
@export var story_state_bindings: Dictionary = {}
@export var attacks: Array[BattleAttackDefinition] = []
@export var randomize_attacks: bool = false
@export var opening_attack_ids: Array[StringName] = []
@export_range(0, 5) var opening_turns: int = 0
@export_group("Outcome")
@export var lethal_fight: bool = false
@export var outcome_story_key: String = ""
@export var completion_story_key: String = ""
@export_multiline var death_text: String = ""
@export_group("HP Phases")
@export_range(0.0, 1.0) var aggressive_threshold: float = 0.0
@export var aggressive_attacks: Array[BattleAttackDefinition] = []
@export_range(0.0, 1.0) var final_attack_threshold: float = 0.0
@export var opening_attack: BattleAttackDefinition
@export_file("*.json") var battle_intro_dialogue: String
@export var final_attack: BattleAttackDefinition
@export var major_boss: bool = false
@export var final_sequence: BossFinalSequence
@export_multiline var final_attack_text: String = ""
@export var final_test_state: Dictionary = {}
@export var after_final_state: Dictionary = {}
@export var require_final_before_spare: bool = false
@export_group("Attack Tuning")
@export_range(1,5) var campaign_chapter: int = 1
@export var difficulty_profile: BattleDifficultyProfile
@export_range(0.5, 3.0, 0.05) var attack_size_multiplier: float = 1.35
@export_range(0.0, 0.15, 0.005) var attack_speed_growth_per_turn: float = 0.03
@export_range(1.0, 3.0, 0.05) var attack_speed_multiplier_cap: float = 1.35

@export_group("Presentation")
@export var presentation_scene: PackedScene
@export var battle_sprite_frames: SpriteFrames
@export var battle_friendly_frames: SpriteFrames
@export var battle_animation: StringName = &"idle"
@export var battle_music: AudioStream
@export_range(1, 4) var battle_visual_scale: int = 1
@export var battle_sprite_offset: Vector2 = Vector2.ZERO
@export_group("ACT")

@export var initial_state: Dictionary = {}

@export var act_options: Array[BattleActDefinition] = []
@export var act_combinations: Array[BattleActCombinationDefinition] = []


func find_act(act_id: StringName) -> BattleActDefinition:
	for act in act_options:
		if act != null and act.act_id == act_id:
			return act

	return null

func attack_parameters_for_turn(_pattern: String, base: Dictionary, turn: int) -> Dictionary:
	# Called once after pattern/session preparation. Never change authoring resources.
	var profile := difficulty_profile
	if profile == null and campaign_chapter >= 4:
		profile = load("res://data/battle/difficulty/chapter%d_hard.tres" % mini(campaign_chapter,5)) as BattleDifficultyProfile
	var source := profile.resolve(base) if profile != null else base.duplicate(true)
	var result := source.duplicate(true)
	var growth := minf(attack_speed_multiplier_cap, 1.0 + attack_speed_growth_per_turn * maxi(0, turn - 1))
	result["geometry_scale"] = float(source.get("geometry_scale",1.0)) * attack_size_multiplier
	result["motion_scale"] = growth
	if source.has("speed"): result.speed = float(source.speed) * growth
	for key in ["sweep_time","interval","echo_delay","echo_return_time","command_seconds","pursuit_interval","support_interval"]:
		if source.has(key): result[key] = float(source[key]) / growth
	return result
