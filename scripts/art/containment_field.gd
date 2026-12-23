extends Node2D
## The cutscene still controls Glow.modulate. The field has no collision.
const Art := preload("res://scripts/art/room_art.gd")
const SOCKETS := [Vector2(230, 215), Vector2(400, 215), Vector2(400, 294), Vector2(230, 294)]

var _age := 0.0


func _process(delta: float) -> void:
	if modulate.a <= 0:
		return
	_age += delta
	if _age > 0.064:
		_age = fmod(_age, 0.064)
		queue_redraw()


func _draw() -> void:
	var frame := Time.get_ticks_msec() / 64
	for i in 4:
		var a: Vector2 = SOCKETS[i]
		var b: Vector2 = SOCKETS[(i + 1) % 4]
		var mid := a.lerp(b, 0.44 + sin(frame + i) * 0.09)
		Art.strand(self, Art.Strand.ARC, a, mid, 11, Color.WHITE, (frame + i) % 2 == 0)
		Art.strand(self, Art.Strand.ARC, mid, b, 12, Color.WHITE, (frame - i) % 3 == 0)
		Art.light(self, a, 40, 49, Color(Art.FROST, 0.9))
		Art.place(self, Art.COIL, a.x, a.y + 6, 15, 22)
