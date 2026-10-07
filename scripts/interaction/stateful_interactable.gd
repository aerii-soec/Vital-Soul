class_name StatefulInteractable
extends Interactable
## Linked states change as one host transaction. Links are configured in scenes.

@export var linked_state_paths: Array[NodePath] = []
@export var active: bool = false:
	set(value):
		active = value
		if is_node_ready():
			refresh_presentation()

func _ready() -> void:
	refresh_presentation()

func transaction_members() -> Array[Interactable]:
	var members: Array[Interactable] = [self]
	for path in linked_state_paths:
		var partner := get_node_or_null(path) as StatefulInteractable
		if partner != null and partner not in members:
			members.append(partner)
	return members

func can_set_active(_value: bool, _context: InteractionContext) -> bool:
	return true

func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not is_multiplayer_authority():
		return InteractionResult.rejected()
	var desired := not active
	var members := transaction_members()
	# Validate every participant first; no awaits or partial writes.
	for member in members:
		if not member.can_set_active(desired, context):
			return InteractionResult.rejected("The opening is occupied.")
	for member in members:
		member.active = desired
	return InteractionResult.accepted()

func refresh_presentation() -> void:
	queue_redraw()
