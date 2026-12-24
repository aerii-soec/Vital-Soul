extends "res://scripts/ui/pixel_fx.gd"
## Cosmetic feedback follows replicated state. The first observation seeds
## the local view, including after a load or a late join.
var _last: Variant
var _known := false


func observe(owner_node: Node2D, state: Variant, effect: StringName,
		at: Vector2, scale_factor := 0.75, tint := Color.WHITE) -> bool:
	if not _known:
		_known = true
		_last = state
		name = "Response"
		z_index = 2
		owner_node.add_child(self)
		return false
	if state == _last:
		return false
	_last = state
	# A reversed switch must not keep showing its previous confirmation.
	_cues.clear()
	queue_redraw()
	if not effect.is_empty():
		AudioManager.puzzle(owner_node, effect, at)
		play(effect, at, scale_factor, tint)
	return true
