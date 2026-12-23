extends Node
## Local input adapter. A future network adapter can retain this same interface.

func get_movement_vector() -> Vector2:
	if is_input_blocked():
		return Vector2.ZERO
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# Keep touch analog state separate so touch release cannot clear held keys.
	for controls in get_tree().get_nodes_in_group("local_touch_controls"):
		movement += controls.get_movement_vector()
	return movement.limit_length(1.0)

func wants_interaction() -> bool:
	return not is_input_blocked() and Input.is_action_just_pressed("interact")

func is_input_blocked() -> bool:
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.blocks_input(): return true
	for flow in get_tree().get_nodes_in_group("arrival_flow") + get_tree().get_nodes_in_group("world_sequence_input"):
		if flow.blocks_input(): return true
	for battle in get_tree().get_nodes_in_group("battle_input"):
		if battle.blocks_world_input(): return true
	for transition in get_tree().get_nodes_in_group("room_transition_input"):
		if transition.blocks_input(): return true
	if DialogueManager.blocks_player_input():
		return true
	if ChoiceManager.blocks_player_input():
		return true
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return true
	for feedback in get_tree().get_nodes_in_group("interaction_feedback"):
		if feedback.blocks_player_input():
			return true
	return false
