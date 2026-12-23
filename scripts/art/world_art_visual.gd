@tool
extends Node2D
## Optional art and placeholder rendering only. Never writes gameplay or collision.
@export_enum("Guide", "ArrivalObject", "Dummy", "ArrivalDummy", "None", "Echo", "Pedestal", "Gate") var placeholder: int = 0
@export var sprite_frames: SpriteFrames:
	set(value):
		if sprite_frames != null and sprite_frames.changed.is_connected(_refresh):
			sprite_frames.changed.disconnect(_refresh)
		sprite_frames = value
		if sprite_frames != null and not sprite_frames.changed.is_connected(_refresh): sprite_frames.changed.connect(_refresh)
		if is_node_ready(): _refresh()
@export var animation: StringName = &"idle_down"
@export var align_feet: bool = true
@export var sprite_offset: Vector2 = Vector2.ZERO
@export var obscured_frames: SpriteFrames
@export var completed_frames: SpriteFrames
var _has_art: bool = false
var _frame_source: SpriteFrames
var _painted: SpriteFrames
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	if not Engine.is_editor_hint():
		StoryManager.state_changed.connect(func(_revision: int) -> void: _refresh())
	_refresh()

func _on_visibility_changed() -> void:
	if sprite == null or not _has_art: return
	if is_visible_in_tree(): sprite.play()
	else: sprite.pause()

func _story_flag(key: String) -> bool:
	return false if Engine.is_editor_hint() else bool(StoryManager.get_global(key))

func has_art() -> bool:
	return _has_art

func _refresh() -> void:
	if sprite == null: return
	_has_art = false
	var frames := sprite_frames
	if placeholder == 1 and int(get_parent().get("appearance")) == 2 and not _story_flag("arrival_dummy_done") and obscured_frames != null:
		frames = obscured_frames
	if placeholder == 3 and _story_flag("arrival_dummy_done") and completed_frames != null:
		frames = completed_frames
	if placeholder == 6 and _story_flag("arrival_resonance_complete") and completed_frames != null:
		frames = completed_frames
	if placeholder == 7 and get_parent().get("requires_resonance") and _story_flag("arrival_resonance_complete") and completed_frames != null:
		frames = completed_frames
	if frames != _frame_source or Engine.is_editor_hint():
		_frame_source = frames
		_painted = preload("res://scripts/art/prop_art.gd").frames(frames)
	frames = _painted
	if frames != null:
		var candidates: Array[StringName] = [animation, &"idle_down", &"idle"]
		for name in frames.get_animation_names(): candidates.append(StringName(name))
		for candidate in candidates:
			if not frames.has_animation(candidate): continue
			var complete := frames.get_frame_count(candidate) > 0
			for index in range(frames.get_frame_count(candidate)):
				if frames.get_frame_texture(candidate, index) == null: complete = false
			if not complete: continue
			sprite.sprite_frames = frames
			sprite.offset = sprite_offset
			if align_feet:
				sprite.offset.y += 2.0 - frames.get_frame_texture(candidate, 0).get_height() * 0.5
			sprite.play(candidate)
			_has_art = true
			break
	sprite.visible = _has_art
	_on_visibility_changed()
	queue_redraw()
	if get_parent() is CanvasItem: get_parent().queue_redraw()

func _draw() -> void:
	if placeholder == 6:
		var complete := bool(_story_flag("arrival_resonance_complete"))
		var status := "Gate answered" if complete else "%d/%d Souls answered" % [int(get_parent().get("answered")), int(get_parent().get("required"))]
		draw_string(ThemeDB.fallback_font, Vector2(-70, -48), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	if _has_art: return
	match placeholder:
		0:
			draw_rect(Rect2(-7, -22, 14, 18), Color(0.55, 0.75, 0.7))
			draw_rect(Rect2(-5, -30, 10, 8), Color(0.9, 0.8, 0.65))
		1: _draw_arrival()
		2, 3:
			if placeholder == 3 and _story_flag("arrival_dummy_done"):
				draw_rect(Rect2(-13, -6, 26, 6), Color(0.45, 0.5, 0.55))
			else:
				draw_rect(Rect2(-10, -24, 20, 24), Color(0.65, 0.7, 0.75))
				draw_rect(Rect2(-4, -17, 8, 8), Color(0.2, 0.3, 0.4), false, 2)
		5:
			draw_colored_polygon(PackedVector2Array([Vector2(0,-28), Vector2(10,-14), Vector2(0,0), Vector2(-10,-14)]), Color(0.55, 0.88, 0.95))
		6:
			draw_rect(Rect2(-19, -22, 38, 22), Color(0.4, 0.44, 0.5))
			draw_circle(Vector2(0, -24), 12, Color(0.5, 0.88, 0.72) if _story_flag("arrival_resonance_complete") else Color(0.6, 0.66, 0.78))
		7:
			var open := not bool(get_parent().get("requires_resonance")) or bool(_story_flag("arrival_resonance_complete"))
			draw_rect(Rect2(-24, -28, 48, 30), Color(0.42, 0.65, 0.57) if open else Color(0.48, 0.39, 0.5), false, 3)
			if not open: draw_line(Vector2(-21,-12), Vector2(21,-12), Color(0.8,0.6,0.7), 3)

func _draw_arrival() -> void:
	# Preserve the existing room appearance overrides as placeholder metadata.
	match int(get_parent().get("appearance")):
		1:
			draw_rect(Rect2(-22, -37, 44, 37), Color(0.42, 0.65, 0.48))
			draw_rect(Rect2(-16, -51, 32, 18), Color(0.55, 0.75, 0.55))
			draw_circle(Vector2(-8, -43), 2, Color(0.08, 0.13, 0.12))
			draw_circle(Vector2(8, -43), 2, Color(0.08, 0.13, 0.12))
			draw_rect(Rect2(17, -16, 12, 7), Color(0.85, 0.7, 0.35))
		2:
			draw_rect(Rect2(-65, -50, 130, 50), Color(0.25, 0.28, 0.34))
			if not _story_flag("arrival_dummy_done"):
				draw_rect(Rect2(-50, -44, 100, 40), Color(0.32, 0.29, 0.35))
				return
			draw_colored_polygon(PackedVector2Array([Vector2(0,-44), Vector2(13,-31), Vector2(0,-18), Vector2(-13,-31)]), Color(0.6, 0.75, 0.75))
			for x in [-24, 0, 24]: draw_rect(Rect2(x - 3, -15, 6, 12), Color(0.7, 0.68, 0.56))
		3: draw_rect(Rect2(-14, -30, 28, 30), Color(0.4, 0.43, 0.47))
		4:
			draw_rect(Rect2(-22, -12, 44, 12), Color(0.37, 0.42, 0.49))
			draw_rect(Rect2(-17, -10, 34, 6), Color(0.25, 0.52, 0.65))
		_: draw_rect(Rect2(-16, -20, 32, 20), Color(0.4, 0.43, 0.47))
