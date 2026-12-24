extends Label
## A single local interaction cue in the safe space between the touch controls.
## Follow the camera instead of drawing a prompt over the player's face.
const Plate := preload("res://scripts/ui/puzzle_plate.gd")
var _words := ""
var _view := Rect2()
var _timer := 0.0


func _ready() -> void:
	visibility_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	set_process(is_visible_in_tree())
	_timer = 0.0
	if is_visible_in_tree():
		_place()


func _process(delta: float) -> void:
	_timer -= delta
	_place()


func show_prompt(message: String) -> void:
	if _words == message:
		return
	_words = message
	var width := clampi(ceili(MidnightUI.SMALL.get_string_size(message,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 22, 114, 274)
	Plate.badge(self, message, Vector2.ZERO, width, MidnightUI.GOLD)
	z_index = 100
	_place()


func _place() -> void:
	if _timer <= 0:
		_view = MobileSafeArea.viewport_safe_rect(get_viewport())
		_timer = 0.25
	var toast := get_tree().get_first_node_in_group("system_notifications")
	modulate.a = 0.0 if toast and toast.panel.is_visible_in_tree() else 1.0
	var center := Vector2(_view.get_center().x, _view.end.y - 15.0 - size.y * 0.5)
	global_position = (get_canvas_transform().affine_inverse() * (center - size * 0.5)).round()
