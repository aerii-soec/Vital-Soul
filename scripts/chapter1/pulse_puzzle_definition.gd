class_name PulsePuzzleDefinition
extends Resource
## Small authored puzzle data; shared progress lives in StoryManager.
enum Kind { ROUTING, SIGNAL, CALIBRATION, BEAT_ALIGNMENT, LAYER_MIX, LINKED_NODES, ECHO_BRIDGE, SHARED_RESONANCE, ROOT_CONNECTIONS, MEMORY_PAIRS, ONE_MANY }
@export var kind: Kind
@export var state_keys: PackedStringArray
@export var completion_key: String
@export var signal_light_key: String
@export var target: Vector3i = Vector3i(2, 1, 2)
@export var sequences: Array[PackedInt32Array] = []
@export_multiline var instructions: String


@export var control_labels: PackedStringArray
@export var value_labels: PackedStringArray
@export var cycle_size: int = 0
@export_multiline var completed_text: String = ""
@export_multiline var incomplete_text: String = ""

@export var auxiliary_keys: PackedStringArray
