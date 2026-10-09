extends RoomExit
## A condition on the existing exit, not a new transition implementation.
@export var requires_resonance: bool = false
@export var requires_party_decision: bool = false

func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if requires_resonance and not StoryManager.check_condition({"key": "global.arrival_resonance_complete", "op": "==", "value": true}):
		return InteractionResult.rejected("The gate is sealed. Every present Soul must answer the pedestal.")
	if requires_party_decision and String(StoryManager.get_global("arrival_party_decision")).is_empty():
		return InteractionResult.rejected("Speak to Leynard and decide together before entering.")
	return super.execute_authoritative(context)

func _draw() -> void:
	# The Visual child owns art; suppress RoomExit's inherited placeholder drawing.
	pass

