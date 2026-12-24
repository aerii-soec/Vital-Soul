class_name PlayerInteractor
extends Node
## Local target selection/input; the same reach check is reused by the host.

@export var area_path: NodePath = ^"../InteractionArea"
@export var indicator_path: NodePath = ^"../InteractionIndicator"
@onready var player: PlayerController = get_parent()
@onready var area: Area2D = get_node(area_path)
@onready var indicator: Label = get_node(indicator_path)
var current_target: Interactable

func _ready() -> void:
	# Host reach validation is a direct call and does not require this callback.
	set_physics_process(is_local_player())

func is_local_player() -> bool:
	return not player.external_movement_driver or (NetworkManager.is_session_active() and player.peer_id == multiplayer.get_unique_id())

func _physics_process(_delta: float) -> void:
	if not is_local_player() or (player.input_source != null and player.input_source.is_input_blocked()):
		current_target = null
		indicator.hide()
		return
	refresh_target()
	if player.input_source != null and player.input_source.wants_interaction():
		try_interact()

func refresh_target() -> void:
	var best: Interactable
	var best_score := -INF
	for hitbox in area.get_overlapping_areas():
		if not hitbox is InteractionHitbox:
			continue
		var candidate: Interactable = hitbox.get_interactable()
		if candidate == null or not can_reach(candidate):
			continue
		var score := score_target(candidate)
		if best == null or score > best_score + 0.001 or (is_equal_approx(score, best_score) and String(candidate.interaction_id) < String(best.interaction_id)):
			best = candidate
			best_score = score
	# Small hysteresis prevents flicker between equally suitable nearby targets.
	if is_instance_valid(current_target) and can_reach(current_target) and score_target(current_target) >= best_score - 2.0:
		best = current_target
	current_target = best
	if best != null:
		indicator.show_prompt("Interact: " + best.get_prompt(player))
	indicator.visible = best != null

func score_target(target: Interactable) -> float:
	var offset := target.global_position - player.global_position
	var facing_score := player.last_facing_direction.dot(offset.normalized())
	return float(target.target_priority) * 1000.0 + facing_score * 8.0 - offset.length()

func can_reach(target: Interactable) -> bool:
	if not is_instance_valid(target) or not target.can_interact(player):
		return false
	var overlapping := false
	for hitbox in area.get_overlapping_areas():
		if hitbox is InteractionHitbox and hitbox.get_interactable() == target:
			overlapping = true
			break
	if not overlapping:
		return false
	if target.requires_line_of_sight:
		var query := PhysicsRayQueryParameters2D.create(player.global_position, target.global_position, 1, [player.get_rid()])
		var hit := player.get_world_2d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and not target.owns_collider(hit.collider):
			return false
	return true

func try_interact() -> void:
	if player.input_source != null and player.input_source.is_input_blocked():
		return
	refresh_target()
	if current_target == null:
		return
	AudioManager.play_event(&"interaction") # Local press feedback, not success/authority.
	if not current_target.affects_world_state():
		var result := current_target.execute_local(player)
		if not result.message.is_empty():
			get_tree().call_group("interaction_feedback", "show_message", result.message)
		return
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world != null:
		world.request_interaction(current_target.interaction_id, current_target.revision)
	else:
		var ancestor: Node = current_target.get_parent()
		while ancestor != null and not ancestor is RoomController:
			ancestor = ancestor.get_parent()
		if ancestor is RoomController and ancestor.is_multiplayer_authority():
			var context := InteractionContext.new()
			context.actor = player
			for node in ancestor.find_children("*", "", true, false):
				if node is PlayerController:
					context.players.append(node)
			var result: InteractionResult = ancestor.apply_interaction(current_target, current_target.revision, context)
			if not result.message.is_empty():
				get_tree().call_group("interaction_feedback", "show_notice", result.message)


