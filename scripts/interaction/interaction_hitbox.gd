class_name InteractionHitbox
extends Area2D
## Resolves a component by a configured path, never by an object/node name.

@export var interactable_path: NodePath = ^".."

func get_interactable() -> Interactable:
	return get_node_or_null(interactable_path) as Interactable
