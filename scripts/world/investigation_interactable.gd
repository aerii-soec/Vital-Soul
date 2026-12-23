extends Interactable
@export var definition: InvestigationDefinition
var _pending_epoch := -1
var _pending_step := -1
@onready var room: RoomController = _find_room()
func _find_room() -> RoomController:
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor is RoomController: return ancestor
		ancestor = ancestor.get_parent()
	return null
func _ready() -> void:
	ChoiceManager.choice_resolved.connect(_resolved)
func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	if definition == null or not is_instance_valid(room): return InteractionResult.rejected("No investigation room is assigned.")
	if StoryManager.get_global(definition.completion_key,false): return InteractionResult.accepted("The evidence is already reconstructed.")
	for key in definition.required_evidence:
		if not StoryManager.get_global(key,false): return InteractionResult.rejected("Compare both layers and inspect the physical evidence first.")
	var index := clampi(int(StoryManager.get_global(definition.progress_key,0)),0,definition.steps.size() - 1)
	var step: Dictionary = definition.steps[index]
	if not ChoiceManager.start_majority(definition.puzzle_id,String(step.prompt),step.options,definition.answer_key): return InteractionResult.rejected("Finish the current conversation or vote first.")
	_pending_epoch = room.generation
	_pending_step = index
	return InteractionResult.accepted()
func _resolved(id: String,_mode: String,result: String,_player_id: String) -> void:
	if not is_inside_tree() or multiplayer == null or not multiplayer.is_server() or definition == null or id != definition.puzzle_id or _pending_step < 0: return
	if not is_instance_valid(room) or room.generation != _pending_epoch: return
	var index := _pending_step
	_pending_step = -1
	for key in definition.required_evidence:
		if not StoryManager.get_global(key,false): return
	if result != String(definition.steps[index].answer):
		DialogueManager.start_shared(definition.wrong_dialogue,1)
		return
	var next := index + 1
	var changes := {definition.progress_key:next}
	var interference: bool = definition.puzzle_id == "masks_night" and next == 4 and not StoryManager.get_global("masks_false_fragment_inserted",false)
	if interference: changes["masks_false_fragment_inserted"] = true
	if next >= definition.steps.size(): changes[definition.completion_key] = true
	if StoryManager.update_variables(changes):
		SaveManager.request_autosave()
		if interference: DialogueManager.start_shared("res://data/dialogue/chapter3/memory_interference.json",1)
		elif next >= definition.steps.size(): DialogueManager.start_shared(definition.success_dialogue,1)
		else: get_tree().call_group("interaction_feedback","show_notice","Evidence placed. Inspect the table for the next deduction.")
