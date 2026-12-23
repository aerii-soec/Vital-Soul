extends Node2D
## A visual proxy; never simulates damage, input or authoritative positions.
var destination: Vector2:
	set(value):
		destination = value
		if is_node_ready(): set_process(is_visible_in_tree() and not position.is_equal_approx(destination))
var tint: Color = Color.WHITE:
	set(value):
		tint = value
		_update_appearance()
var alive: bool = true:
	set(value):
		alive = value
		_update_appearance()
var hit_invulnerable := false:
	set(value):
		if hit_invulnerable == value: return
		hit_invulnerable = value
		_update_appearance()
var resonance_mode: int = 0
var phased := false
var puppet_grab := false
var charmed := false
var bracing := false
var fractured_guard := false
var fracture_slow := false
var identifier: String = "?"
var gamble_guard := 0
var gamble_fragile := false
var gamble_speed := false

func _ready() -> void:
	_update_appearance()

func _update_appearance() -> void:
	if not is_node_ready(): return
	$Visual.modulate = _soul_color()
	queue_redraw()
func _process(delta: float) -> void:
	position = position.lerp(destination, minf(1, delta * 18.0))
	if position.is_equal_approx(destination):
		position = destination
		set_process(false)
func _draw() -> void:
	var color := _soul_color()

	if not $Visual.has_art():
		draw_rect(Rect2(-7, -7, 14, 14), Color(0.03, 0.04, 0.06))
		draw_rect(Rect2(-6, -6, 12, 12), color)
		draw_rect(Rect2(-3, -3, 6, 6), Color(0.12, 0.15, 0.2))

	if alive and gamble_guard>0: draw_arc(Vector2.ZERO,11,0,TAU,16,Color("8ab7d9"),1)
	if alive and gamble_fragile: draw_line(Vector2(-8,-12),Vector2(8,-12),Color("d58da6"),1)
	if alive and gamble_speed: draw_polyline(PackedVector2Array([Vector2(-9,7),Vector2(-12,10),Vector2(-8,10)]),Color("b4d98d"),1)
	if alive and fractured_guard: draw_polyline(PackedVector2Array([Vector2(-8,-10),Vector2(-2,-7),Vector2(3,-10),Vector2(8,-7)]),Color("e19f70"),2)
	if alive and fracture_slow: draw_line(Vector2(-7,10),Vector2(7,10),Color("bdafa0"),2)
	if alive and bracing:
		draw_rect(Rect2(-9,-9,18,18),Color("d1c49e"),false,2)
		draw_line(Vector2(-11,10),Vector2(11,10),Color("d1c49e"),2)
	if alive and puppet_grab:
		draw_arc(Vector2.ZERO,10,0,TAU,12,Color("a3c6e9"),2)
		draw_line(Vector2(-8,0),Vector2(8,0),Color("a3c6e9"),1)
	if alive and charmed:
		draw_arc(Vector2.ZERO,9,0,PI * 1.5,14,Color("d6a9d8"),1)
	if alive and resonance_mode != 0:
		if resonance_mode == BattleSoulResonance.Mode.RAIL:
			draw_rect(Rect2(-9,-9,18,18),Color.WHITE,false,1)
			draw_line(Vector2(-11,-9),Vector2(11,-9),Color.WHITE,2)
		elif resonance_mode == BattleSoulResonance.Mode.PHASE:
			draw_polyline(PackedVector2Array([Vector2(0,-10),Vector2(10,0),Vector2(0,10),Vector2(-10,0),Vector2(0,-10)]),Color.WHITE,1 if phased else 2)
			if phased: draw_arc(Vector2.ZERO,8,0,TAU,16,Color.WHITE,1)
		else:
			draw_arc(Vector2.ZERO,10,0,TAU,20,Color.WHITE,1)
			draw_circle(Vector2(10,0),2,Color.WHITE)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-3, 4),
		identifier,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		Color.WHITE
	)

func _soul_color() -> Color:
	if not alive: return Color(0.4,0.4,0.4,0.5)
	return tint.darkened(0.55) if hit_invulnerable else tint
