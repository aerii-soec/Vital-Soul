extends Control
## Placeholder drawing only. Enemy rules are in BattleModel/definition data.
@onready var visual: Node2D = $Visual

func _ready() -> void:
	resized.connect(_layout_visual)
	_layout_visual()

func present(definition: BattleEnemyDefinition, friendly: bool) -> void:
	var frames: SpriteFrames = definition.battle_sprite_frames if definition != null else null
	var animation: StringName = definition.battle_animation if definition != null else &"idle"
	if definition != null and friendly and definition.battle_friendly_frames != null:
		var candidate := definition.battle_friendly_frames
		if candidate.has_animation(animation) and candidate.get_frame_count(animation) > 0:
			frames = candidate
	if visual.sprite_frames == frames and visual.animation == animation: return
	visual.animation = animation
	visual.sprite_frames = frames
	queue_redraw()

func _layout_visual() -> void:
	visual.position = size * 0.5
	queue_redraw()

func _draw() -> void:
	if is_node_ready() and visual.has_art(): return
	var center := size * 0.5
	draw_rect(Rect2(center + Vector2(-15, -15), Vector2(30, 30)), Color(0.65, 0.7, 0.75))
	draw_rect(Rect2(center + Vector2(-5, -5), Vector2(10, 10)), Color(0.2, 0.3, 0.4), false, 2)
