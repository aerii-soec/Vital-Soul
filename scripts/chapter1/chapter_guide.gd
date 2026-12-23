extends DialogueNPC
## A friendly guide uses shared JSON or an optional host-owned private question.
const MEMORY_PATH := "res://data/dialogue/chapter1/first_impression.json"
@export var ask_memory: bool = false
@export var appearance: int = 1 # Existing world-art placeholder's Leynard silhouette.
var _memory: Dictionary = {}

func _ready() -> void:
	if ask_memory:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(MEMORY_PATH))
		if data is Dictionary: _memory = data

func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not ask_memory: return super.execute_authoritative(context)
	var identity := StoryManager.player_id_for_peer(context.actor.peer_id)
	if identity.is_empty(): return InteractionResult.rejected()
	if not String(StoryManager.get_player(identity, "first_beat_first_impression", "")).is_empty():
		return super.execute_authoritative(context)
	# ChoiceOverlay delivers prompt/answer options only to this actor, not the party.
	if _memory.is_empty(): return InteractionResult.rejected()
	if ChoiceManager.start_individual("first_beat_memory", context.actor.peer_id, _memory.prompt, _memory.options, "first_beat_first_impression"):
		return InteractionResult.accepted()
	return InteractionResult.rejected("Leynard is listening to someone else. Try again in a moment.")
