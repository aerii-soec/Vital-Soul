@tool
extends "res://scripts/art/world_art_visual.gd"
## Lightweight presentation only; real/fake identity comes from the host schedule.
@export var is_projection: bool = false
var focused := false
var _intro := false
var _intro_elapsed := 0.0
func _ready() -> void:
	placeholder = 4
	super._ready()
	set_process(false)
func has_presentation() -> bool: return true
func present_truth(is_real: bool, focus: bool) -> void:
	if is_projection == not is_real and focused == focus: return
	is_projection = not is_real
	focused = focus
	modulate.a = 0.5 if focused and is_projection else 1.0
	queue_redraw()
func pulse(level: int) -> void:
	visible = level > 0
func present_intro(enabled: bool) -> void:
	if enabled == _intro: return
	_intro = enabled
	_intro_elapsed = 0
	set_process(enabled)
	queue_redraw()
func _process(delta: float) -> void:
	_intro_elapsed += delta
	queue_redraw()
func _draw() -> void:
	if _intro and _intro_elapsed > 0.4:
		# Two dozen cheap afterimages reuse the exact same current user texture.
		for index in range(24):
			var shift := Vector2.from_angle(index * TAU / 24) * Vector2(28,9)
			if _has_art:
				var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
				draw_texture(texture,sprite.offset - texture.get_size() * 0.5 + shift,Color(1,1,1,0.18))
			else: draw_rect(Rect2(Vector2(-9,-27) + shift,Vector2(18,25)),Color(0.5,0.44,0.43,0.18))
	if not _has_art:
		draw_rect(Rect2(-9,-27,18,25),Color("81716d"))
		draw_string(ThemeDB.fallback_font,Vector2(-14,-31),"JAMES",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("eadab6"))
	if focused:
		var bounds := Rect2(-12,-30,24,32)
		if _has_art:
			var frame: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
			bounds = Rect2(sprite.offset - frame.get_size() * 0.5,frame.get_size()).grow(2)
		if is_projection:
			for fraction in [0.2,0.5,0.8]:
				var point := bounds.position + Vector2(0,bounds.size.y * fraction)
				draw_line(point,point + Vector2(5,3),Color("eadab6"),1)
			var mark := Vector2(bounds.end.x - 3,bounds.position.y + 1)
			draw_line(mark,mark + Vector2(6,6),Color.WHITE,2)
			draw_line(mark + Vector2(6,0),mark + Vector2(0,6),Color.WHITE,2)
		else: draw_rect(bounds,Color("eadab6"),false,1)
