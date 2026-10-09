@tool
extends AnimatedSprite2D
## Resource replacement and foot alignment only; the controller still selects states.
const FALLBACK: SpriteFrames = preload("res://art/characters/playable/placeholder_sprite_frames.tres")
const REQUIRED: Array[StringName] = [&"idle_down", &"idle_up", &"idle_left", &"idle_right", &"walk_down", &"walk_up", &"walk_left", &"walk_right"]
@export var character_frames: SpriteFrames:
	set(value):
		if character_frames != null and character_frames.changed.is_connected(_refresh):
			character_frames.changed.disconnect(_refresh)
		character_frames = value
		if character_frames != null: character_frames.changed.connect(_refresh)
		if is_node_ready(): _refresh()

func _ready() -> void:
	_refresh()

func _refresh() -> void:
	var candidate := character_frames if character_frames != null else sprite_frames
	var valid := candidate != null
	if valid:
		for name in REQUIRED:
			if not candidate.has_animation(name) or candidate.get_frame_count(name) == 0:
				valid = false
				break
			for index in range(candidate.get_frame_count(name)):
				if candidate.get_frame_texture(name, index) == null: valid = false
	sprite_frames = candidate if valid else FALLBACK
	var texture := sprite_frames.get_frame_texture(&"idle_down", 0)
	# Existing 16x24 fallback stays at -10; production 32x48 art uses -22.
	offset = Vector2(0, 2.0 - texture.get_height() * 0.5)
	if not sprite_frames.has_animation(animation): animation = &"idle_down"
