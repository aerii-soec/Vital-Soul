extends Node2D
## A short local exposure on the struck artwork. No clock changes, viewport
## copies, hit pause or overlay covering another player's escape path.
const FLASH := preload("res://scripts/battle/impact_tint.gdshader")
const WHITE := Color("fff5d9eb")
const INK := Color("1b0e22ed")
const RECOVERY := Color("ff865254")
var _target: CanvasItem
var _original: Material
var _tint := ShaderMaterial.new()
var _cut := PixelSheet.new(&"crit-hit")
var _elapsed := 0.0
var _large := false
var frame := -1


func _ready() -> void:
	_tint.shader = FLASH
	texture_filter = TEXTURE_FILTER_NEAREST
	z_index = 3
	set_process(false)
	visibility_changed.connect(_visibility)
	get_tree().root.focus_exited.connect(reset)


func play(target: CanvasItem, large := false) -> void:
	if not is_inside_tree() or not is_instance_valid(target): return
	reset()
	_target = target
	_original = target.material
	_large = large
	_elapsed = 0.0
	_target.material = _tint
	_set_frame(0)
	set_process(true)


func _visibility() -> void:
	if not is_visible_in_tree(): reset()


func _exit_tree() -> void:
	reset()


func reset() -> void:
	if is_instance_valid(_target) and _target.material == _tint:
		_target.material = _original
	_original = null
	_target = null
	frame = -1
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 0.135 or not is_instance_valid(_target):
		reset()
		return
	_set_frame(0 if _elapsed < 0.034 else 1 if _elapsed < 0.068 else 2)


func _set_frame(next: int) -> void:
	if next == frame: return
	frame = next
	_tint.set_shader_parameter("ink", WHITE if frame == 0 else INK if frame == 1 else RECOVERY)
	queue_redraw()


func _draw() -> void:
	draw_cut(self, Vector2.ZERO, 0.95 if _large else 0.43)


func draw_cut(canvas: CanvasItem, center: Vector2, zoom: float) -> void:
	if frame < 0: return
	if frame == 0:
		# Split arenas draw their own proxy in place of the tinted Sprite2D.
		_cut.draw(canvas, 1, center, zoom, Color("1b0e22") if canvas == self else WHITE)
	elif frame == 1:
		_cut.draw(canvas, 1, center, zoom, Color.WHITE if canvas == self else Color("ff8855"))
	else:
		_cut.draw(canvas, 3, center, zoom, Color(1, 0.88, 0.8, 0.8))
