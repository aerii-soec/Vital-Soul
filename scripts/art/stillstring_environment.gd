@tool
extends Node2D
## Native pixel materials, static props and ribbons; no background particle simulation.
@export_range(0,7) var kind := 0
const STONE := preload("res://art/environment/tilesets/chapter4/slate.png")
const BENCH := preload("res://art/environment/props/v3/bench.png")
const LAMP := preload("res://art/environment/props/v3/lamp.png")
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(func(_revision: int) -> void: queue_redraw())
func _draw() -> void:
	var state := 0 if Engine.is_editor_hint() else int(StoryManager.get_global("yhuan_fracture_state",0))
	var bypassed := false if Engine.is_editor_hint() else bool(StoryManager.get_global("yhuan_dropout_bypassed",false))
	for y in range(48,304,16):
		for x in range(32,608,16):
			draw_texture_rect_region(STONE,Rect2(x,y,16,16),Rect2((x / 16 % 2) * 16,(y / 16 % 2) * 16,16,16),Color("626b7d") if y > 192 else Color("414b60"))
	# Empty chairs face a stage, rather than another shattered industrial district.
	for x in [96,176,448,528]:
		draw_texture(BENCH,Vector2(x,112),Color("6d7483"))
		draw_texture(LAMP,Vector2(x + 4,70),Color("565e6f"))
	for x in range(80,590,63):
		draw_line(Vector2(x,52),Vector2(x + 12,138 + (x % 3) * 8),Color("7989a0"),1)
		draw_rect(Rect2(x + 9,138 + (x % 3) * 8,6,13),Color("566b86"))
	if kind in [1,2]:
		draw_string(ThemeDB.fallback_font,Vector2(202,76),"MANUAL BYPASS" if bypassed else ["STABLE / RECOVERY READY","UNSTABLE / RETRY 1","CRITICAL / RETRY 2","DROPOUT / STOP"][clampi(state,0,3)],HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("b4c7d9"))
		for x in [230,288,346]:
			draw_arc(Vector2(x,121),18,0,TAU,12,Color("8993a2"),3)
			draw_line(Vector2(x,104),Vector2(x,138),Color("a5afba"),1)
		# The middle output linkage is visibly absent.
		draw_line(Vector2(230,143),Vector2(270,143),Color("b5a077"),2)
		draw_line(Vector2(310,143),Vector2(365,143),Color("b5a077"),2)
	if kind == 3:
		draw_rect(Rect2(260,95,108,55),Color("2b3343"))
		draw_rect(Rect2(272,108,42,25),Color("776d61"))
		draw_rect(Rect2(340,119,14,28),Color("737b8d"))
	if kind == 4:
		draw_rect(Rect2(260,99,120,52),Color("273a52"))
		for i in range(4):
			draw_arc(Vector2(280 + i * 25,120),6,0,TAU,4,Color("9ab7c8"),2)
			draw_string(ThemeDB.fallback_font,Vector2(276 + i * 25,142),["I","II","-","IV"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("c5d3dd"))
	if kind >= 5:
		draw_rect(Rect2(180,70,290,95),Color("263143"))
		draw_line(Vector2(180,165),Vector2(470,165),Color("8fa2bd"),2)
	if kind == 7:
		draw_arc(Vector2(320,115),26,0,TAU,32,Color("a8d2df"),2)
		draw_string(ThemeDB.fallback_font,Vector2(257,160),"PULSE STATE: WAITING",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("b7cddd"))
