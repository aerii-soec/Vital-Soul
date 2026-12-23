@tool
extends Node2D
## Grouped preserved silhouettes, not living NPCs. Three gaze indicators at most.
@export var seats: int = 12
@export var seat_spacing: float = 20.0
@export var gaze_target: Vector2 = Vector2(80,-80)
@export var investigating: bool = false
@export var private_box: bool = false
@export var fade_after_flag: String = ""
var _applause := false
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(_changed)
	_changed()
func pulse(level: int) -> void:
	_applause = level > 0
	queue_redraw()
func _changed(_revision: int = 0) -> void: queue_redraw()
func _draw() -> void:
	if not Engine.is_editor_hint() and not fade_after_flag.is_empty() and StoryManager.get_global(fade_after_flag,false): return
	var count := mini(seats,24)
	for index in range(count):
		var p := Vector2(index % 6 * seat_spacing,floori(index / 6.0) * 23)
		draw_rect(Rect2(p + Vector2(-5,-6),Vector2(10,8)),Color("523549"))
		draw_rect(Rect2(p + Vector2(-3,-19),Vector2(6,13)),Color(0.39,0.44,0.59,0.75))
		draw_rect(Rect2(p + Vector2(-3,-23),Vector2(6,5)),Color("b4a5b9"))
		var direction := (gaze_target - p).normalized()
		draw_line(p + Vector2(0,-21),p + Vector2(0,-21) + direction * 5,Color("d5c59e"),1)
		if _applause or index % 3 == 0:
			draw_line(p + Vector2(-6,-10),p + Vector2(-2,-14),Color("a5a0b1"),1)
			draw_line(p + Vector2(6,-10),p + Vector2(2,-14),Color("a5a0b1"),1)
	if investigating:
		var from := Vector2(50,-30)
		draw_line(from,from + (gaze_target - from).normalized() * 30,Color(0.8,0.75,0.55,0.7),1)
		draw_rect(Rect2(gaze_target - Vector2(3,3),Vector2(6,6)),Color("c9b78a"),false,1)
	if private_box:
		var third_x := seat_spacing * 2
		draw_rect(Rect2(third_x - 7,-25,14,21),Color("b6a678"),false,1)
		draw_string(ThemeDB.fallback_font,Vector2(third_x - 3,-28),"?",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("e5d5b2"))
		draw_polyline(PackedVector2Array([Vector2(third_x - 4,-16),Vector2(third_x,-9),Vector2(third_x + 4,-16)]),Color("b6a678"),1)
		if not Engine.is_editor_hint() and StoryManager.get_global("masks_private_box_memory_seen",false):
			draw_string(ThemeDB.fallback_font,Vector2(-20,-30),"JHEROME",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("e5d5b2"))
			draw_string(ThemeDB.fallback_font,Vector2(seat_spacing - 10,-30),"NIM",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("e5d5b2"))
