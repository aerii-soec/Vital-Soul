@tool
extends Node2D
## Cached static canvas art. Native texture detail; no process loop, lights or particles.
@export var approach := false:
	set(value):
		approach=value
		queue_redraw()
const STONE := preload("res://art/environment/tilesets/chapter4/slate.png")
const COLORS := [Color("f2b34f"),Color("65d6eb"),Color("b98be9"),Color("86db80")]
const INK := Color("10121e")
const BRASS := Color("8c7d70")
var _pulse_state := ""
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	if not Engine.is_editor_hint():
		StoryManager.state_changed.connect(_story_changed)
		_story_changed(0)
func _story_changed(_revision: int) -> void:
	var value:=String(StoryManager.get_global("great_pulse_final_state",""))
	if value==_pulse_state: return
	_pulse_state=value
	queue_redraw()
func _tint(slot: int) -> Color:
	return Color("48414c") if _pulse_state=="dying" else COLORS[slot%4]
func _draw() -> void:
	draw_rect(Rect2(32,48,576,256),INK)
	_back_wall()
	if approach: _vestibule()
	else: _heart()
	_walkway()
	if not approach:
		for step in range(3):
			draw_rect(Rect2(260-step*8,213+step*3,120+step*16,3),Color("635766"))
func _back_wall() -> void:
	# Recessed stone piers recede toward the living structure, behind collision walls.
	for layer in range(3):
		var inset:=layer*12
		draw_rect(Rect2(37+inset,51+inset,566-inset*2,166-inset),Color("232735"),false,3)
	for side in [-1,1]:
		for index in range(4):
			var x: int=320+side*(112+index*52)
			var top:=64+index*13
			draw_rect(Rect2(x-9,top,19,214-top),Color("090e18"))
			draw_texture_rect(STONE,Rect2(x-7,top+3,13,208-top),true,Color("54515f"))
			draw_rect(Rect2(x-9,top,19,5),Color("655c66"))
			draw_line(Vector2(x-7,top+6),Vector2(x-7,206),Color("82717a"),1)
			for y in range(top+16,204,24): draw_line(Vector2(x-6,y),Vector2(x+5,y),Color("242533"),1)
			draw_rect(Rect2(x-11,207,23,7),Color("625662"))
			if index%2==0: _lamp(Vector2(x,199),_tint(index))
	# Small masonry seams, not stars or noisy full-screen particles.
	for i in range(18):
		var x:=44+(i*43)%550
		var y:=76+(i*31)%117
		draw_line(Vector2(x,y),Vector2(x+11,y),Color("30303e"),1)
func _lamp(at: Vector2, tint: Color) -> void:
	draw_rect(Rect2(at-Vector2(7,13),Vector2(14,15)),Color(tint,0.08))
	draw_rect(Rect2(at-Vector2(4,9),Vector2(8,10)),Color("615360"))
	draw_rect(Rect2(at-Vector2(2,7),Vector2(4,6)),tint.lightened(0.25))
	draw_rect(Rect2(at+Vector2(-6,1),Vector2(12,3)),BRASS.darkened(0.3))
func _heart() -> void:
	var center:=Vector2(320,128)
	# Nested faceted masonry rings give the Pulse a built, ancient weight.
	for band in range(3):
		var radius:=90.0-band*9
		var outline:=PackedVector2Array()
		for index in range(17): outline.append((center+Vector2.from_angle(index*TAU/16)*radius).round())
		draw_polyline(outline,Color("373344") if band!=1 else Color("796975"),5 if band==0 else 2,false)
	for index in range(16):
		var direction:=Vector2.from_angle(index*TAU/16)
		draw_line((center+direction*76).round(),(center+direction*94).round(),Color("1c1e2d"),2)
		var point: Vector2=(center+direction*84).round()
		draw_rect(Rect2(point-Vector2.ONE,Vector2(3,3)),BRASS)
	# Segmented resonance ring sits inside its stone housing.
	for slot in range(12):
		var tint:=_tint(slot / 3)
		draw_arc(center,64,slot*TAU/12+0.06,(slot+1)*TAU/12-0.06,9,Color(tint,0.2),7,false)
		draw_arc(center,64,slot*TAU/12+0.06,(slot+1)*TAU/12-0.06,9,tint.darkened(0.1),2,false)
	for slot in range(4):
		var tint:=_tint(slot)
		var edge:=Vector2(70+slot*166,210)
		var bend:=Vector2(270+slot*33,177)
		draw_polyline(PackedVector2Array([edge,bend,center]),Color("090e19"),8,false)
		draw_polyline(PackedVector2Array([edge,bend,center]),Color(tint,0.4),3,false)
		for step in range(4):
			var point:=edge.lerp(bend,step/4.0).round()
			draw_rect(Rect2(point,Vector2(3,2)),tint)
	# Living core: five independent incisions, not a new character sprite.
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-30),center+Vector2(24,0),center+Vector2(0,30),center+Vector2(-24,0)]),Color("343346"))
	for slot in range(4):
		var point: Vector2=(center+Vector2.from_angle(slot*TAU/4-PI/2)*16).round()
		draw_rect(Rect2(point-Vector2(3,3),Vector2(6,6)),_tint(slot))
	draw_rect(Rect2(center-Vector2(2,2),Vector2(4,4)),Color("ddd3df") if _pulse_state!="dying" else Color("514958"))

func _vestibule() -> void:
	# Sealed observation recesses: distinct from the central Heart, no fake props
	# in the walkable band. The actual entrances remain visually open.
	for slot in range(4):
		var x:=112+slot*138
		var tint:=_tint(slot)
		draw_rect(Rect2(x-35,77,70,119),Color("0b101c"))
		var arch:=PackedVector2Array([Vector2(x-35,197),Vector2(x-35,104),Vector2(x-25,83),Vector2(x,73),Vector2(x+25,83),Vector2(x+35,104),Vector2(x+35,197)])
		draw_polyline(arch,Color("665b6e"),5,false)
		draw_polyline(arch,BRASS,1,false)
		draw_texture_rect(STONE,Rect2(x-28,113,56,77),true,Color("494452"))
		draw_rect(Rect2(x-19,123,38,45),Color("232636"))
		var center:=Vector2(x,145)
		draw_polyline(PackedVector2Array([center+Vector2(0,-13),center+Vector2(10,0),center+Vector2(0,13),center+Vector2(-10,0),center+Vector2(0,-13)]),tint.darkened(0.1),2,false)
		draw_line(Vector2(x,170),Vector2(x,207),Color(tint,0.5),2)
		_lamp(Vector2(x,199),tint)
	draw_rect(Rect2(214,58,212,18),Color("181c29"))
	draw_line(Vector2(216,59),Vector2(424,59),BRASS,1)
	for x in range(228,418,12): draw_rect(Rect2(x,65,4,2),Color("897b87"))
func _walkway() -> void:
	# Floors start exactly at each room's existing architectural collision edge.
	var top:=179 if approach else 212
	draw_texture_rect(STONE,Rect2(34,top,572,304-top),true,Color("746d80"))
	for y in range(top+6,304,18):
		draw_line(Vector2(35,y),Vector2(605,y),Color("292935"),1)
		for x in range(42+((y/18)%2)*18,604,36): draw_line(Vector2(x,y),Vector2(x,mini(y+16,303)),Color("393544"),1)
	# Inset path keeps bright details away from feet, exits and cinematic markers.
	var path_y:=229 if approach else 251
	draw_rect(Rect2(52,path_y,536,43),Color("322d3c"))
	for y in [path_y+2,path_y+40]:
		draw_line(Vector2(52,y),Vector2(588,y),Color("7c6c79"),1)
		draw_line(Vector2(52,y+2),Vector2(588,y+2),Color("1d2130"),1)
	for x in range(94,566,52):
		var y:=path_y+21
		draw_polyline(PackedVector2Array([Vector2(x-5,y),Vector2(x,y-5),Vector2(x+5,y),Vector2(x,y+5),Vector2(x-5,y)]),Color("5b5068"),1,false)
	# Four quiet inlaid channels lead forward without masquerading as pickups.
	for slot in range(4):
		var y:=path_y+10+slot*7
		draw_line(Vector2(80,y),Vector2(561,y),Color(_tint(slot),0.12),1)
	for side in [0,1]:
		var x: int=54+side*516
		draw_rect(Rect2(x-10,path_y-3,20,49),Color("49414f"))
		draw_line(Vector2(x-7,path_y),Vector2(x-7,path_y+42),BRASS,1)
		for offset in [10,20,30]: draw_line(Vector2(x-3,path_y+offset-3),Vector2(x+3,path_y+offset),Color("b1a08e"),1)
	draw_rect(Rect2(34,top-2,572,4),Color("706471"))
	draw_line(Vector2(34,top-2),Vector2(606,top-2),BRASS,1)
	for y in [296,302]: draw_line(Vector2(35,y),Vector2(605,y),Color("5d5264"),1)
