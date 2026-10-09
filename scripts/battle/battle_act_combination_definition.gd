class_name BattleActCombinationDefinition
extends Resource

@export var combination_id: StringName = &""
@export var required_acts: Array[StringName] = []

@export_multiline var response: String = ""

@export var required_state: Dictionary = {}

@export var set_state: Dictionary = {}
@export var add_state: Dictionary = {}

@export var makes_spareable: bool = false
@export var makes_friendly: bool = false
