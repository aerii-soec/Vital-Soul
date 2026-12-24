extends Node2D
## A visual proxy; never simulates damage, input or authoritative positions.
var destination: Vector2:
	set(value):
		destination = value
		if is_node_ready(): set_process(is_visible_in_tree() and needs_motion())
var tint: Color = Color.WHITE:
	set(value):
		tint = value
		_update_appearance()
var alive: bool = true:
	set(value):
		alive = value
		if not alive: clear_trail()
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

var _last_hp := -1
var _last_cap := -1
const TRAIL_LIFE := 0.18
const TRAIL_LIMIT := 6
var _points := PackedVector2Array()
var _ages := PackedFloat32Array()

func show_feedback(hp: int, cap: int, guard: int, theme: BattleFXTheme = null) -> void:
	if _last_hp >= 0 and cap == _last_cap:
		if hp < _last_hp:
			_impact.play($Visual.sprite if $Visual.has_art() else self)
			if theme == null:
				_fx.play(&"hit-spark", Vector2.ZERO, 0.5, Color(1, 0.55, 0.65, 0.75))
			else:
				var zoom := minf(0.65, 34.0 / maxf(theme.impact.cell.x, theme.impact.cell.y))
				_fx.play_sheet(theme.impact, Vector2.ZERO, zoom, Color(1, 1, 1, 0.72))
		elif hp > _last_hp:
			_fx.play(&"heal-plus", Vector2(0, -4), 0.75)
		if guard > gamble_guard:
			_fx.play(&"shield-gain", Vector2.ZERO, 0.5, Color(1, 1, 1, 0.7))
	_last_hp = hp
	_last_cap = cap

func reset_feedback() -> void:
	_last_hp = -1
	_impact.reset()

func draw_personal_hit(canvas: CanvasItem, center: Vector2, factor: float) -> void:
	_impact.draw_cut(canvas, center, 0.43 * factor)

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if not is_visible_in_tree():
			clear_trail()
		set_process(is_visible_in_tree() and needs_motion())

@onready var _fx := preload("res://scripts/ui/pixel_fx.gd").new()
@onready var _impact := preload("res://scripts/battle/impact_frames.gd").new()

func _ready() -> void:
	add_child(_fx)
	add_child(_impact)
	_update_appearance()
	set_process(is_visible_in_tree() and needs_motion())

func needs_motion() -> bool:
	return not _points.is_empty() or not position.is_equal_approx(destination)

func clear_trail() -> void:
	if _points.is_empty(): return
	_points.clear()
	_ages.clear()
	queue_redraw()

func _sample_trail(delta: float, gap: Vector2) -> void:
	# History belongs to the displayed proxy. Drop teleports, resizes and long stalls.
	var distance := gap.length_squared()
	if not alive or distance > 576.0 or delta >= TRAIL_LIFE:
		clear_trail()
		return
	if not _points.is_empty(): queue_redraw()
	for i in range(_points.size() - 1, -1, -1):
		_ages[i] += delta
		if _ages[i] >= TRAIL_LIFE:
			_points.remove_at(i)
			_ages.remove_at(i)
	if distance <= 4.0: return
	if not _points.is_empty() and position.distance_squared_to(_points[-1]) < 9.0: return
	if _points.size() == TRAIL_LIMIT:
		_points.remove_at(0)
		_ages.remove_at(0)
	_points.append(position)
	_ages.append(0)
	queue_redraw()

func _update_appearance() -> void:
	if not is_node_ready(): return
	$Visual.modulate = _soul_color()
	queue_redraw()
func _process(delta: float) -> void:
	var gap := destination - position
	_sample_trail(delta, gap)
	position = position.lerp(destination, minf(1, delta * 18.0))
	if position.is_equal_approx(destination):
		position = destination
		if _points.is_empty(): set_process(false)
func _draw() -> void:
	var color := _soul_color()

	for i in range(_points.size()):
		var point := ((_points[i] - position) / scale).round()
		if point.length_squared() < 49: continue
		var strength := 1.0 - _ages[i] / TRAIL_LIFE
		var extent := 2 if strength > 0.46 else 1
		draw_rect(Rect2(point - Vector2.ONE * extent, Vector2.ONE * extent * 2), Color(color, strength * 0.55))
		if strength > 0.35:
			draw_rect(Rect2(point, Vector2.ONE), Color(color.lightened(0.55), strength))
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
