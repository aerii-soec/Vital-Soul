class_name RoomEntry
extends Marker2D
@export var facing: Vector2 = Vector2.DOWN
@export var party_spacing: float = 40.0

func position_for_slot(slot: int) -> Vector2:
	return global_position + Vector2((float(clampi(slot, 0, 3)) - 1.5) * party_spacing, 0)
