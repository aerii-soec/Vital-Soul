class_name Interactable
extends Node2D
## Interface-style base for NPCs, signs, doors, switches, objects and pickups.

@export var interaction_id: StringName
@export var display_name: String = "Object"
@export var interaction_prompt: String = "Interact"
@export_range(16.0, 64.0, 1.0) var interaction_radius: float = 32.0
@export var target_priority: int = 0
@export var enabled: bool = true
@export var requires_line_of_sight: bool = true
@export var collision_owner_path: NodePath
@export var revision: int = 0

func can_interact(actor: PlayerController) -> bool:
	return enabled and is_visible_in_tree() and actor.global_position.distance_squared_to(global_position) <= interaction_radius * interaction_radius

func get_prompt(_actor: PlayerController) -> String:
	return interaction_prompt

func affects_world_state() -> bool:
	return true

func transaction_members() -> Array[Interactable]:
	return [self]

func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	return InteractionResult.rejected("No interaction is configured for this object.")

func execute_local(_actor: PlayerController) -> InteractionResult:
	return InteractionResult.rejected()

func owns_collider(collider: Node) -> bool:
	return collider == self or is_ancestor_of(collider) or (not collision_owner_path.is_empty() and get_node_or_null(collision_owner_path) == collider)
