@tool
extends Node2D
## Static pixel architecture; cached canvas commands, no process loop or gameplay state.
@export_range(0,5) var kind := 0:
	set(value):
		kind = clampi(value,0,5)
		queue_redraw()
const STONE := preload("res://art/environment/tilesets/chapter4/slate.png")
const COLUMN := preload("res://art/environment/props/v3/ruin_column.png")
const TABLET := preload("res://art/environment/props/v3/tablet.png")
const PEDESTAL := preload("res://art/environment/props/v3/pedestal.png")
const GOLD := Color("aa9070")
const LIGHT := Color("d1bb8c")
const SHADOW := Color("171827")
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
func _draw() -> void:
	# Native 64px stone repeats without enlarging pixels or hundreds of tile commands.
	draw_rect(Rect2(32,48,576,256),Color("222331"))
	draw_texture_rect(STONE,Rect2(32,174,576,130),true,Color("766e82"))
	for y in range(180,305,24):
		draw_line(Vector2(34,y),Vector2(606,y),Color("33313f"),1)
		for x in range(42 + (12 if y % 48 == 12 else 0),608,48):
			draw_line(Vector2(x,y),Vector2(x,mini(304,y + 22)),Color("403b4c"),1)
	# A worn inset runner connects the actual exits at y245, leaving party markers clear.
	draw_rect(Rect2(54,229,532,45),Color("38303f"))
	for y in [231,271]:
		draw_line(Vector2(54,y),Vector2(586,y),GOLD.darkened(0.4),1)
	for x in range(78,570,32):
		draw_line(Vector2(x,251),Vector2(x + 7,251),Color("625369"),1)
	for x in [58,582]: draw_line(Vector2(x,235),Vector2(x,267),GOLD.darkened(0.4),1)
	for x in [104,320,536]:
		draw_polyline(PackedVector2Array([Vector2(x - 10,251),Vector2(x,241),Vector2(x + 10,251),Vector2(x,261),Vector2(x - 10,251)]),Color("766079"),1,false)
		draw_rect(Rect2(x - 1,250,3,3),GOLD.darkened(0.2))
	for x in range(76,576,24):
		draw_line(Vector2(x,236),Vector2(x + 5,236),Color("69546c"),1)
		draw_line(Vector2(x + 2,265),Vector2(x + 7,265),Color("69546c"),1)
	_backdrop()
	for x in [60,228,396,556]:
		draw_rect(Rect2(x - 4,166,44,8),SHADOW)
		draw_texture(COLUMN,Vector2(x - 2,83),Color("a499ae"))
		_lamp(Vector2(x + 16,164))
	# Worn masonry plinth and a thin brass seam, all outside the route's exit line.
	draw_rect(Rect2(34,176,572,5),Color("4a4355"))
	draw_line(Vector2(34,176),Vector2(606,176),GOLD,1)
	for x in range(36,604,24): draw_rect(Rect2(x,179,18,2),Color("69606d"))
	match kind:
		0: _approach()
		1: _archive()
		2: _origin()
		3: _chamber()
		4: _observation()
		5: _moon_chamber()
	for y in [294,300]: draw_line(Vector2(34,y),Vector2(606,y),Color("66566c"),1)
	for x in range(48,600,48):
		draw_rect(Rect2(x,296,4,2),GOLD.darkened(0.25))
func _backdrop() -> void:
	draw_rect(Rect2(34,50,572,124),Color("111725"))
	for i in range(38):
		var point := Vector2(44 + (i * 73 + kind * 19) % 544,57 + (i * 31) % 88)
		draw_rect(Rect2(point,Vector2.ONE),Color("756b86") if i % 4 else LIGHT)
	# Receding stepped skyline in three static depth bands.
	for layer in range(3):
		for i in range(12):
			var x := 35 + i * 48 + layer * 7
			var top := 111 + layer * 14 - (i * 17 + kind * 13) % 26
			var ink: Color = [Color("242c42"),Color("303349"),Color("3b3b50")][layer]
			draw_rect(Rect2(x,top,28,174 - top),ink)
			draw_rect(Rect2(x + 7,top - 7,14,7),ink)
			if layer == 1: draw_rect(Rect2(x + 12,top + 11,2,4),GOLD.darkened(0.45))
	for x in [84,252,420]: _arch(x,116)
	draw_rect(Rect2(34,51,572,6),Color("595061"))
	draw_line(Vector2(34,57),Vector2(606,57),GOLD.darkened(0.2),1)
func _arch(x: int, width: int) -> void:
	var outline := PackedVector2Array([Vector2(x,173),Vector2(x,94),Vector2(x + 8,76),Vector2(x + 28,63),Vector2(x + width - 28,63),Vector2(x + width - 8,76),Vector2(x + width,94),Vector2(x + width,173)])
	draw_polyline(outline,Color("645b70"),6,false)
	draw_polyline(outline,GOLD.darkened(0.25),1,false)
	draw_line(Vector2(x + width / 2,67),Vector2(x + width / 2,170),Color("514b61"),3)
	draw_line(Vector2(x + 5,120),Vector2(x + width - 5,120),Color("514b61"),3)
	draw_rect(Rect2(x - 3,171,width + 6,4),Color("8c7b84"))
func _lamp(base: Vector2) -> void:
	# Small stepped halos, not translucent full-screen lights or particle emitters.
	draw_rect(Rect2(base + Vector2(-8,-14),Vector2(16,16)),Color(0.7,0.5,0.25,0.09))
	draw_rect(Rect2(base + Vector2(-4,-10),Vector2(8,9)),Color("6f5744"))
	draw_rect(Rect2(base + Vector2(-2,-8),Vector2(4,5)),LIGHT)
	draw_rect(Rect2(base + Vector2(-6,0),Vector2(12,3)),Color("625568"))
func _desk(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-3,14),Vector2(58,5)),SHADOW)
	draw_rect(Rect2(at + Vector2(3,4),Vector2(46,13)),Color("39303c"))
	draw_rect(Rect2(at,Vector2(52,7)),Color("7a6265"))
	draw_line(at,at + Vector2(52,0),GOLD,1)
	for x in [5,44]: draw_rect(Rect2(at + Vector2(x,8),Vector2(3,11)),Color("55434f"))
	draw_rect(Rect2(at + Vector2(10,-6),Vector2(25,8)),Color("baaa8d"))
	draw_line(at + Vector2(22,-5),at + Vector2(22,1),Color("776675"),1)
	for y in [-4,-2,0]: draw_line(at + Vector2(12,y),at + Vector2(19,y),Color("8b7b75"),1)
	draw_rect(Rect2(at + Vector2(40,-4),Vector2(5,5)),Color("222435"))
	draw_line(at + Vector2(42,-3),at + Vector2(48,-13),LIGHT,1)
func _shelf(x: int, y: int) -> void:
	draw_rect(Rect2(x,y,106,58),SHADOW)
	for shelf in range(3):
		for book in range(15):
			var height := 8 + (book * 7 + shelf * 3) % 6
			var color: Color = [Color("716079"),Color("82705f"),Color("556a70"),Color("8f7c75")][(book + shelf) % 4]
			draw_rect(Rect2(x + 4 + book * 6,y + 14 + shelf * 18 - height,4,height),color)
			draw_rect(Rect2(x + 4 + book * 6,y + 11 + shelf * 18,4,1),GOLD.darkened(0.2))
		draw_rect(Rect2(x,y + 15 + shelf * 18,106,3),Color("695360"))
	for side in [x,x + 102]: draw_rect(Rect2(side,y,4,58),Color("77616b"))
func _approach() -> void:
	# Exterior balustrade; distant causeways emphasize the arrival at a larger structure.
	for x in range(92,548,24): draw_rect(Rect2(x,153,4,20),Color("62586b"))
	draw_line(Vector2(85,151),Vector2(548,151),Color("ad9391"),3)
	for x in [108,492]:
		draw_rect(Rect2(x,68,16,35),Color("544353"))
		draw_line(Vector2(x + 8,72),Vector2(x + 8,93),GOLD,1)
	draw_texture(TABLET,Vector2(162,171),Color("a99aa9"))
func _archive() -> void:
	_shelf(100,98)
	_shelf(270,98)
	_shelf(438,98)
	_desk(Vector2(424,191))
	_desk(Vector2(144,185))
	for i in range(5):
		var at := Vector2(406 + i * 9,207 + i % 2 * 5)
		draw_rect(Rect2(at,Vector2(5,3)),Color("968878"))
func _origin() -> void:
	_origin_relief()
	draw_texture(TABLET,Vector2(162,171),Color("b4a6b2"))
	_desk(Vector2(424,191))
func _origin_relief() -> void:
	# Original carved insignia, kept abstract until later story revelations.
	draw_rect(Rect2(277,78,90,83),SHADOW)
	draw_rect(Rect2(273,75,94,84),Color("544652"))
	draw_rect(Rect2(276,77,88,80),Color("a48b69"))
	draw_rect(Rect2(278,79,84,76),Color("685667"))
	draw_rect(Rect2(281,82,78,70),Color("2c283d"))
	draw_rect(Rect2(283,84,74,66),Color("40374e"))
	draw_line(Vector2(277,78),Vector2(362,78),LIGHT,1)
	draw_line(Vector2(277,79),Vector2(277,155),Color("c4a57b"),1)
	draw_line(Vector2(279,155),Vector2(362,155),Color("574451"),1)
	for x in [278,357]:
		for y in [79,150]:
			draw_rect(Rect2(x,y,5,5),Color("342c3b"))
			draw_rect(Rect2(x + 1,y + 1,2,2),LIGHT)
	# Recessed channels join four independently carved medallions.
	for i in range(4):
		var at := Vector2(302 + i % 2 * 36,103 + floori(i / 2.0) * 28)
		draw_line(at + Vector2(1,1),Vector2(321,118),Color("252331"),3)
		draw_line(at,Vector2(320,117),Color("85705e"),1)
		_soul_medallion(at,i)
	var socket := PackedVector2Array([Vector2(320,110),Vector2(327,117),Vector2(320,124),Vector2(313,117)])
	draw_colored_polygon(socket,Color("b09a78"))
	draw_colored_polygon(PackedVector2Array([Vector2(320,112),Vector2(325,117),Vector2(320,122),Vector2(315,117)]),Color("191b2c"))
	draw_line(Vector2(320,112),Vector2(324,116),Color("676079"),1)
	# Tiny incisions and irregular wear stop it reading as four UI buttons.
	for x in range(293,351,7):
		draw_rect(Rect2(x,87,3,1),Color("8d776a"))
		draw_rect(Rect2(x + 1,146,2,1),Color("76647b"))
	draw_line(Vector2(285,94),Vector2(288,98),Color("68556b"),1)
	draw_line(Vector2(351,137),Vector2(356,142),Color("68556b"),1)
	draw_rect(Rect2(337,78,3,1),Color("5c4959"))
	draw_rect(Rect2(278,127,1,4),Color("5c4959"))
func _soul_medallion(at: Vector2, index: int) -> void:
	var ink: Color = [Color("c4a16a"),Color("83aeb6"),Color("ad90bd"),Color("a8b37f")][index]
	var points := PackedVector2Array()
	for offset in [Vector2(-6,-10),Vector2(6,-10),Vector2(10,-6),Vector2(10,6),Vector2(6,10),Vector2(-6,10),Vector2(-10,6),Vector2(-10,-6)]: points.append(at + offset)
	draw_colored_polygon(points,ink.darkened(0.5))
	points.append(points[0])
	draw_polyline(points,ink.darkened(0.05),1,false)
	draw_line(at + Vector2(-6,-8),at + Vector2(5,-8),ink.lightened(0.15),1)
	draw_line(at + Vector2(-8,-6),at + Vector2(-8,5),ink,1)
	match index:
		0: # Will: an ascending, open-ended crest.
			draw_polyline(PackedVector2Array([at + Vector2(-5,4),at + Vector2(0,-5),at + Vector2(5,4)]),ink,2,false)
			draw_line(at + Vector2(0,-1),at + Vector2(0,5),ink.lightened(0.2),1)
		1: # Heart: a paired, interlocking knot rather than a flat color swatch.
			draw_rect(Rect2(at + Vector2(-5,-3),Vector2(5,6)),ink,false,1)
			draw_rect(Rect2(at + Vector2(0,-3),Vector2(5,6)),ink,false,1)
			draw_line(at + Vector2(-2,0),at + Vector2(2,0),ink.lightened(0.2),1)
		2: # Mind: an inset lens.
			draw_polyline(PackedVector2Array([at + Vector2(-6,0),at + Vector2(0,-4),at + Vector2(6,0),at + Vector2(0,4),at + Vector2(-6,0)]),ink,1,false)
			draw_rect(Rect2(at + Vector2(-1,-2),Vector2(3,5)),ink.lightened(0.2))
		3: # Spark: a branched star cut into the stone.
			draw_line(at + Vector2(-5,0),at + Vector2(5,0),ink,1)
			draw_line(at + Vector2(0,-6),at + Vector2(0,6),ink,1)
			draw_line(at + Vector2(-3,-3),at + Vector2(3,3),ink,1)
			draw_line(at + Vector2(-3,3),at + Vector2(3,-3),ink,1)
			draw_rect(Rect2(at + Vector2(-1,-1),Vector2(3,3)),ink.lightened(0.2))
func _chamber() -> void:
	# Framed writing dais behind Jherome; no decorative geometry covers his encounter point.
	for step in range(3):
		draw_rect(Rect2(254 - step * 6,156 + step * 5,132 + step * 12,5),Color("6b5d73"))
		draw_line(Vector2(254 - step * 6,156 + step * 5),Vector2(386 + step * 6,156 + step * 5),GOLD.darkened(0.15),1)
	_desk(Vector2(294,140))
	# Inlaid manuscript seal, subtle enough to keep Souls/interaction markers readable.
	draw_arc(Vector2(320,212),34,0,TAU,24,Color("817087"),1,false)
	draw_arc(Vector2(320,212),28,0,TAU,24,GOLD.darkened(0.3),1,false)
	for i in range(8):
		var at := (Vector2(320,212) + Vector2.from_angle(i * TAU / 8) * 33).round()
		draw_rect(Rect2(at,Vector2(2,2)),LIGHT.darkened(0.2))
	draw_texture(PEDESTAL,Vector2(426,175),Color("aaa0b4"))
	draw_rect(Rect2(441,174,19,7),Color("c7b492"))
	draw_line(Vector2(450,175),Vector2(450,180),Color("736376"),1)

func _observation() -> void:
	# An observation gallery, not a second copy of the Creator's library.
	for x in [138,308,478]:
		draw_rect(Rect2(x-29,80,58,84),Color("141927"))
		draw_rect(Rect2(x-31,78,62,88),Color("716076"),false,2)
		draw_arc(Vector2(x,116),23,0,TAU,24,Color("b39bb8"),1,false)
		for slot in range(4):
			var point: Vector2=(Vector2(x,116)+Vector2.from_angle(slot*PI/2-PI/2)*16).round()
			draw_rect(Rect2(point-Vector2.ONE,Vector2(3,3)),Color("9eb3ba") if slot%2 else GOLD)
		draw_line(Vector2(x,140),Vector2(x,157),Color("66566f"),1)
		draw_rect(Rect2(x-14,150,28,3),Color("76647a"))
	_desk(Vector2(422,185))
	# Low, fixed wall recesses sit behind the architectural collision strip.
	for x in [96,254,412]:
		draw_rect(Rect2(x,156,92,13),Color("292534"))
		draw_line(Vector2(x,156),Vector2(x+92,156),Color("8c7487"),1)
	draw_texture(TABLET,Vector2(162,171),Color("b4a6b2"))
func _moon_chamber() -> void:
	# A lunar memorial backing Nim, replacing Jherome's desk and writing seal.
	draw_rect(Rect2(260,66,120,107),Color("151826"))
	for radius in [42,34]: draw_arc(Vector2(320,113),radius,0,TAU,40,Color("96829f"),1,false)
	draw_arc(Vector2(320,113),27,0.5,TAU-0.5,32,Color("c7b1d3"),3,false)
	draw_arc(Vector2(327,109),23,0.65,TAU-0.65,30,Color("151826"),5,false)
	for side in [-1,1]:
		var x: int=320+side*101
		draw_rect(Rect2(x-15,80,30,84),Color("41354e"))
		draw_line(Vector2(x-15,80),Vector2(x+15,80),Color("9b7d9b"),2)
		for i in range(4): draw_line(Vector2(x-11+i*7,85),Vector2(x-11+i*7,151-(i%2)*8),Color("67516f"),1)
		_lamp(Vector2(x,164))
	# Flat inlaid mosaic reads as floor, leaving all movement lanes unchanged.
	var center:=Vector2(320,211)
	for radius in [37,30]: draw_arc(center,radius,0,TAU,32,Color("756280"),1,false)
	for slot in range(4):
		var point: Vector2=(center+Vector2.from_angle(slot*TAU/4-PI/2)*30).round()
		draw_line(center,point,Color("51445f"),1)
		draw_rect(Rect2(point-Vector2.ONE,Vector2(3,3)),Color("b1a1bb"))
	for x in [120,496]:
		draw_texture(PEDESTAL,Vector2(x,139),Color("83738f"))
		draw_rect(Rect2(x+15,139,12,3),Color("c4b3d1"))
