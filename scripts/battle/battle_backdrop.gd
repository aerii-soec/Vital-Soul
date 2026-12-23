extends Control
## Backgrounds follow the encounter location, including when several routes
## share a room. Only the current room's texture is held by the scene.
const DIRECTORY := "res://art/environment/battle/"
@export var room_overrides: Dictionary[StringName, Texture2D] = {}
var room_id: StringName
var _art: Texture2D
var _stage_y := 0.0

func _ready() -> void:
	resized.connect(queue_redraw)

func align_stage(y: float) -> void:
	if y == _stage_y: return
	_stage_y = y
	queue_redraw()

func present(room: Node) -> void:
	var location: StringName = room.room_id if is_instance_valid(room) else &""
	if room_id == location: return
	room_id = location
	_art = room_overrides.get(location)
	if _art == null and not location.is_empty():
		var path := DIRECTORY + String(location).to_snake_case() + ".png"
		if ResourceLoader.exists(path): _art = load(path)
	queue_redraw()

func _draw() -> void:
	if _art == null: return
	# Crop around the stage instead of stretching a wide room in portrait.
	var aspect := _art.get_size().aspect()
	var depth := roundf(maxf(size.x / aspect, minf(size.y * 0.66, size.x * 0.8)))
	var width := roundf(depth * aspect)
	var top := roundf(maxf(-depth * 0.055, _stage_y - depth * 0.44))
	draw_texture_rect(_art, Rect2(roundf((size.x - width) * 0.5), top, width, depth), false)
	if top > 0: _fade(top, top + depth * 0.25, true)
	_fade(top + depth * 0.6, top + depth, false)

func _fade(start: float, end: float, reverse: bool) -> void:
	var shade := Color(MidnightUI.INK, 0)
	var a := MidnightUI.INK if reverse else shade
	var b := shade if reverse else MidnightUI.INK
	draw_polygon(PackedVector2Array([Vector2(0, start), Vector2(size.x, start),
		Vector2(size.x, end), Vector2(0, end)]), PackedColorArray([a, a, b, b]))
