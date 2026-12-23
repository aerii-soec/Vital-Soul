extends RoomController
## Reconstruct settled actors from campaign flags, including load and late join.
func _ready() -> void:
	super._ready()
	StoryManager.state_changed.connect(func(_revision: int) -> void: _settled_presentation())
	_settled_presentation()
func _settled_presentation() -> void:
	if not is_inside_tree() or not StoryManager.get_global("leynard_post_battle_seen"): return
	if room_id != &"HearthbeatRegulator": return
	for pair in [["Leynard","Rest"],["Mara","MaraSafe"],["Pella","PellaSafe"],["Rook","RookSafe"]]:
		if pair[0] == "Leynard" and StoryManager.get_global("leynard_boss_outcome") == "killed": continue
		var actor := get_node_or_null("Objects/" + String(pair[0])) as Node2D
		var marker := get_node_or_null("CinematicMarkers/" + String(pair[1])) as Marker2D
		if actor != null and marker != null: actor.global_position = marker.global_position
