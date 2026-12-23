extends DialogueNPC
var _shown := false
var _manifest_tween: Tween
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not multiplayer.is_server(): return InteractionResult.rejected()
	if StoryManager.get_global("game_complete",false):
		return InteractionResult.accepted() if DialogueManager.start_shared("res://data/dialogue/chapter5/vital/completed.json",context.actor.peer_id) else InteractionResult.rejected()
	var world:=get_tree().get_first_node_in_group("active_game_world")
	var arc:=world.get_node_or_null("VitalArc") if world!=null else null
	return InteractionResult.accepted() if arc!=null and arc.request_encounter() else InteractionResult.rejected("Finish the current event first.")

func _ready() -> void:
	StoryManager.state_changed.connect(_presence)
	_presence(0)
func _presence(_revision: int) -> void:
	var faded: bool=StoryManager.get_global("campaign_ending","")=="four_souls" and StoryManager.get_global("vital_ending_presented",false)
	visible=bool(StoryManager.get_global("vital_met",false)) and StoryManager.get_global("vital_boss_outcome","")!="killed" and not faded
	if visible and not _shown:
		if _manifest_tween!=null: _manifest_tween.kill()
		modulate.a=0
		_manifest_tween=create_tween()
		_manifest_tween.tween_property(self,"modulate:a",1.0,0.8)
	_shown=visible
	enabled=visible
	for shape in find_children("*","CollisionShape2D",true,false): shape.set_deferred("disabled",not visible)
