@tool
extends Node2D
## Static crisp theatre architecture layered with existing detailed prop textures.
@export_enum("District","Foyer","Dressing","Rehearsal","Mirrors","Stage","PrivateBox","Approach") var kind: int = 0
@export var memory: bool = false
var _curtain := 0
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(_changed)
	_changed()
func _changed(_revision: int = 0) -> void:
	if not Engine.is_editor_hint() and kind == 5 and StoryManager.get_global("stanly_met",false): _curtain = 1
	queue_redraw()
func pulse(level: int) -> void:
	_curtain = level
	queue_redraw()
func _draw() -> void:
	var gold := Color("bba46b") if memory else Color("766748")
	var marble := Color("55505a") if memory else Color("37323e")
	# Fine marble seams and deliberately worn stone, no blur or extra viewport.
	for y in range(64,307,16):
		for x in range(40,604,16):
			var tint := marble.lightened(0.04 if ((x + y) / 16) % 2 == 0 else 0.0)
			draw_rect(Rect2(x,y,15,15),tint)
			if (x * 3 + y) % 7 == 0: draw_line(Vector2(x + 2,y + 4),Vector2(x + 9,y + 11),tint.darkened(0.16),1)
	draw_rect(Rect2(42,65,556,4),gold)
	draw_rect(Rect2(42,303,556,3),gold)
	if kind == 0:
		for x in [96,220,420,544]:
			draw_rect(Rect2(x - 18,65,36,46),Color("3b303b"))
			draw_rect(Rect2(x - 20,64,40,2),gold)
			for pane in range(3): draw_line(Vector2(x - 10 + pane * 10,70),Vector2(x - 10 + pane * 10,105),gold,1)
		for x in [268,364]:
			draw_rect(Rect2(x,70,12,44),Color("6a3344") if memory else Color("442c36"))
			draw_line(Vector2(x + 6,76),Vector2(x + 6,104),gold,1)
	else:
		draw_rect(Rect2(160,76,320,48),Color("3f2938"))
		draw_rect(Rect2(159,124,322,4),gold)
		for side in [0,1]:
			var start := 160 if side == 0 else 444
			var width := 36 if _curtain > 0 or kind != 5 else 160
			if side == 1 and width == 160: start = 320
			draw_rect(Rect2(start,76,width,48),Color("793a50") if memory else Color("492b3b"))
			for x in range(start,start + width,6): draw_line(Vector2(x,78),Vector2(x,122),Color("372735"),2)
		for x in [56,584]:
			draw_rect(Rect2(x,68,8,58),marble.lightened(0.15))
			draw_rect(Rect2(x - 3,66,14,3),gold)
			draw_rect(Rect2(x - 3,126,14,3),gold)
		for x in [204,320,436]:
			draw_line(Vector2(x,65),Vector2(x,76),gold,1)
			draw_rect(Rect2(x - 7,75,14,3),gold)
			for candle in [-4,0,4]: draw_rect(Rect2(x + candle,71,2,4),Color("f5d7a0") if memory else gold)
	if kind == 4:
		for x in [112,224,416,528]:
			draw_rect(Rect2(x - 14,138,28,35),gold)
			draw_rect(Rect2(x - 11,141,22,29),Color("8095a2") if memory else Color("4a4f5b"))
	# Carved feather trim and masks repeat around the proscenium, not DJ gear.
	for x in range(80,590,42):
		draw_line(Vector2(x,58),Vector2(x + 8,64),gold,1)
		for offset in range(2,7,2): draw_line(Vector2(x + offset,59 + offset * 0.6),Vector2(x + offset + 2,57 + offset * 0.6),gold,1)
