@tool
class_name InvestigationDefinition
extends Resource
@export var puzzle_id: String
@export var progress_key: String
@export var answer_key: String
@export var completion_key: String
@export var required_evidence: PackedStringArray = []
## Each step has a prompt, options [{id,text}], and an evidence-backed answer.
@export var steps: Array[Dictionary] = []
@export_file("*.json") var success_dialogue: String
@export_file("*.json") var wrong_dialogue: String
