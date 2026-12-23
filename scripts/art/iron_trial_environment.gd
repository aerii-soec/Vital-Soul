@tool
extends Node2D
## Static iron-reinforced monumental stone, not archive/theatre/factory geometry.
@export_enum("Road","Leverage","Impact","Memorial","Court","Archive","Fractures") var kind: int = 0
@export var memory: bool = false
@export var gate_flag: String = ""
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(_changed)
func _changed(_revision: int) -> void: queue_redraw()
func _draw() -> void:
	var stone := Color("625b52") if memory else Color("423d39")
	var metal := Color("b0a18c") if memory else Color("6d6256")
	for y in range(64,307,20):
		for x in range(40,604,28):
			draw_rect(Rect2(x,y,27,19),stone.lightened(0.04 if (x + y) % 3 == 0 else 0))
			if not memory and (x * 3 + y) % 11 == 0: draw_line(Vector2(x + 4,y + 4),Vector2(x + 15,y + 14),stone.darkened(0.18),1)
	for x in [64,576]:
		draw_rect(Rect2(x - 15,67,30,68),stone.lightened(0.13))
		for y in [72,118]: draw_rect(Rect2(x - 17,y,34,4),metal)
		for rivet in [-9,9]: draw_rect(Rect2(x + rivet,78,2,2),metal.lightened(0.15))
	# Broad ceremonial entrance and reinforced training bands.
	for y in [69,294]:
		draw_rect(Rect2(90,y,460,3),metal)
		for x in range(100,545,18): draw_rect(Rect2(x,y,2,2),metal.lightened(0.18))
	draw_rect(Rect2(235,71,170,48),Color("24222a"))
	draw_rect(Rect2(226,66,188,8),stone.lightened(0.2))
	for x in [226,402]: draw_rect(Rect2(x,72,12,52),stone.lightened(0.1))
	var open: bool = not Engine.is_editor_hint() and not gate_flag.is_empty() and bool(StoryManager.get_global(gate_flag,false))
	if not open:
		for x in range(241,405,14): draw_rect(Rect2(x,76,6,42),metal.darkened(0.18))
	else: draw_rect(Rect2(239,115,160,4),metal)
	if kind in [1,2,4]:
		for y in [168,248]: draw_line(Vector2(110,y),Vector2(530,y),metal.darkened(0.15),2)
		for x in [176,464]:
			for slash in range(3): draw_line(Vector2(x + slash * 5,154),Vector2(x + 12 + slash * 5,165),stone.darkened(0.3),2)
	if kind == 3:
		# A broad anonymous champion statue, with ceremonial horns and a broken trophy.
		draw_rect(Rect2(288,122,64,12),stone.lightened(0.12))
		draw_rect(Rect2(304,82,32,40),stone.lightened(0.2))
		draw_rect(Rect2(310,68,20,16),stone.lightened(0.22))
		for side in [-1,1]: draw_polyline(PackedVector2Array([Vector2(320 + side * 10,76),Vector2(320 + side * 20,67),Vector2(320 + side * 16,60)]),metal,4)
	if kind == 6:
		draw_polyline(PackedVector2Array([Vector2(260,122),Vector2(300,144),Vector2(286,186),Vector2(324,226),Vector2(312,264)]),Color("a29b99"),2)
