extends Control
## Startup only. Load the existing game composition off the main thread.
const DESTINATION := "res://scenes/main.tscn"
const INK := Color("100d20")
const PURPLE := Color("9255ce")
const LIGHT := Color("e5c5ff")
@export_range(0.0, 5.0) var minimum_display_seconds: float = 0.35
var _elapsed: float = 0.0
var _progress: float = 0.0
var _failed: bool = false
var _leaving: bool = false
var _stars := PackedVector2Array()

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 85321
	for i in range(145):
		_stars.append(Vector2(rng.randi_range(8, 632), rng.randi_range(10, 310)))
	AudioManager.show_menu()
	_start_loading()

func _start_loading() -> void:
	_elapsed = 0.0
	_progress = 0.0
	_failed = ResourceLoader.load_threaded_request(DESTINATION, "PackedScene") != OK

func _input(event: InputEvent) -> void:
	if not _failed or _leaving: return
	if event.is_action_pressed("ui_accept") or (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		_start_loading()

func _process(delta: float) -> void:
	_elapsed += delta
	if not _failed and not _leaving:
		var values: Array = []
		var status := ResourceLoader.load_threaded_get_status(DESTINATION, values)
		if not values.is_empty(): _progress = float(values[0])
		if status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			if status == ResourceLoader.THREAD_LOAD_FAILED:
				ResourceLoader.load_threaded_get(DESTINATION)
			_failed = true
		elif status == ResourceLoader.THREAD_LOAD_LOADED and _elapsed >= minimum_display_seconds:
			_progress = 1.0
			_leaving = true
			_enter_menu.call_deferred()
	queue_redraw()

func _enter_menu() -> void:
	var scene := ResourceLoader.load_threaded_get(DESTINATION) as PackedScene
	if scene == null or get_tree().change_scene_to_packed(scene) != OK:
		_failed = true
		_leaving = false

func _text(text: String, y: float, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(roundf((640.0 - width) / 2.0), y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _diamond(at: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0,-radius), at + Vector2(radius,0), at + Vector2(0,radius), at + Vector2(-radius,0)]), color)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("090813"))
	var scale_factor := minf(size.x / 640.0, size.y / 360.0)
	draw_set_transform(((size - Vector2(640,360) * scale_factor) / 2.0).floor(), 0, Vector2.ONE * scale_factor)
	for i in range(_stars.size()):
		var shade := Color("694d91") if i % 3 else LIGHT
		draw_rect(Rect2(_stars[i], Vector2.ONE if i % 4 else Vector2(2,2)), shade)
	# Quiet pillars and concentric broken-halo silhouettes.
	for x in [36, 82, 124, 504, 546, 592]:
		var top := 140.0 + float(posmod(x, 3)) * 43.0
		draw_rect(Rect2(x, top, 24, 184.0 - (top - 140.0)), INK)
		draw_rect(Rect2(x, top, 24, 184.0 - (top - 140.0)), Color("342441"), false, 1)
		draw_rect(Rect2(x-5, top-8, 34, 6), Color("21182f"))
	for radius in [83.0, 99.0, 113.0, 126.0]:
		draw_arc(Vector2(320,193), radius, 0, TAU, 64, PURPLE.darkened(0.28), 1, false)
	var wing := PackedVector2Array([Vector2(282,195),Vector2(239,137),Vector2(208,151),Vector2(159,99),Vector2(146,144),Vector2(97,129),Vector2(123,179),Vector2(77,202),Vector2(148,209),Vector2(123,243),Vector2(207,220),Vector2(245,251)])
	for side in [1, -1]:
		var points := PackedVector2Array()
		for point in wing: points.append(Vector2(320 + (point.x-320)*side, point.y))
		draw_colored_polygon(points, Color("0e0a20"))
		points.append(points[0])
		draw_polyline(points, PURPLE.darkened(0.2), 1, false)
	# Stepped pixel heart, kept crisp at the project's internal resolution.
	var pulse := 1.0 + sin(_elapsed * 3.0) * 0.025
	draw_set_transform(((size - Vector2(640,360)*scale_factor)/2.0).floor() + Vector2(320,191)*scale_factor, 0, Vector2.ONE*scale_factor*pulse)
	var heart := PackedVector2Array([Vector2(-38,-14),Vector2(-38,-29),Vector2(-30,-38),Vector2(-16,-38),Vector2(-8,-34),Vector2(0,-25),Vector2(8,-34),Vector2(16,-38),Vector2(30,-38),Vector2(38,-29),Vector2(38,-14),Vector2(32,-3),Vector2(0,38),Vector2(-32,-3)])
	draw_colored_polygon(heart, Color("e4198a"))
	heart.append(heart[0])
	draw_polyline(heart, Color("ff9bde"), 2, false)
	draw_set_transform(((size - Vector2(640,360)*scale_factor)/2.0).floor(), 0, Vector2.ONE*scale_factor)
	draw_line(Vector2(88,62),Vector2(552,62),PURPLE,1)
	_diamond(Vector2(88,62),4,LIGHT)
	_diamond(Vector2(552,62),4,LIGHT)
	_text("VITAL SOUL", 51, 34, LIGHT)
	_text("Vital Soul by Aerii", 83, 13, LIGHT)
	_text("Load failed. Tap or press Enter to retry." if _failed else "LOADING...", 313, 12, LIGHT)
	draw_rect(Rect2(200,325,240,7), PURPLE, false, 1)
	draw_rect(Rect2(202,327,236 * _progress,3), Color("ba6dea"))
	_diamond(Vector2(194,328),4,LIGHT)
	_diamond(Vector2(446,328),4,LIGHT)
