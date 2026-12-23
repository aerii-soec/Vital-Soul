extends Node2D
## Brief local visual from a host-issued event; no damage/state/input logic.
var _beat: Tween

func flash() -> void:
	if _beat != null: _beat.kill()
	$Glow.show()
	$Glow.modulate.a = 0.0
	_beat = create_tween()
	_beat.tween_property($Glow, "modulate:a", 1.0, 0.15)
	_beat.tween_property($Glow, "modulate:a", 0.2, 0.15)
	_beat.tween_property($Glow, "modulate:a", 1.0, 0.15)
	_beat.tween_property($Glow, "modulate:a", 0.0, 0.55)
	_beat.tween_callback($Glow.hide)
