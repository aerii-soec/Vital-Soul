class_name BattleActDefinition
extends Resource

@export var act_id: StringName = &""
@export var display_name: String = ""

@export_multiline var response: String = ""

# Requirements.
@export_range(1, 4) var min_party_size: int = 1
@export var required_state: Dictionary = {}
@export var forbidden_state: Dictionary = {}

# Changes made when this ACT succeeds.
@export var set_state: Dictionary = {}
@export var add_state: Dictionary = {}

# Peaceful-resolution state.
@export var makes_spareable: bool = false
@export var makes_friendly: bool = false
