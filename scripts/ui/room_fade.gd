extends CanvasLayer
## Networking keeps running during the fade.
@export var duration: float = 0.18
var _tween: Tween

func fade_out() -> void:
	$Cover.show()
	await _fade_to(1.0)

func fade_in() -> void:
	await _fade_to(0.0)
	if is_inside_tree(): $Cover.hide()

func _fade_to(alpha: float) -> void:
	if _tween != null: _tween.kill()
	_tween = create_tween()
	_tween.tween_property($Cover, "color:a", alpha, duration)
	await _tween.finished

func release() -> void:
	$Cover.hide()
	$Cover.color.a = 0.0

func _exit_tree() -> void:
	if _tween != null: _tween.kill()
