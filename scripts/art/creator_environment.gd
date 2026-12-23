@tool
extends Node2D
## Static pixel architecture; cached canvas commands, no process loop or gameplay state.
@export_range(0,5) var kind := 0:
	set(value):
		kind = clampi(value,0,5)
		queue_redraw()
const Art := preload("res://scripts/art/room_art.gd")
const TABLET := preload("res://art/environment/props/midnight/v3/tablet.png")
const PEDESTAL := preload("res://art/environment/props/midnight/v3/pedestal.png")
const GOLD := Color("aa9070")
const LIGHT := Color("d1bb8c")
const SHADOW := Color("171827")
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
func _draw() -> void:
	# The full-depth painted room supplies its arches, clerestory and paving.
	# Desk sockets and exit positions stay on the near side of the old plinth.
	for x in [83, 557]:
		Art.light(self, Vector2(x, 162), 104, 94, Art.HONEY if kind < 4 else Art.FROST)
	match kind:
		0: _approach()
		1: _archive()
		2: _origin()
		3: _chamber()
		4: _observation()
		5: _moon_chamber()

func _desk(at: Vector2) -> void:
	Art.shadow(self, at.x + 26, at.y + 16, 79)
	Art.place(self, Art.DESK, at.x + 26, at.y + 17, 62, 44, Color("e1cbcc"))
	Art.light(self, at + Vector2(48, -19), 53, 48, Art.HONEY)

func _approach() -> void:
	for x in [135, 505]:
		Art.flame(self, x, 159)
	draw_texture(TABLET,Vector2(162,171),Color("a99aa9"))
func _archive() -> void:
	for x in [126, 511]:
		Art.place(self, Art.JOURNALS, x, 171, 53, 41, Color("b7adc7"))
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
	for x in [144, 320, 496]:
		Art.light(self, Vector2(x, 125), 96, 89, Color(Art.FROST, 0.22))
		Art.shadow(self, x, 171, 78)
		Art.place(self, Art.ORRERY, x, 172, 61, 72, Color("c1b5d7"))
	_desk(Vector2(422,185))
	draw_texture(TABLET,Vector2(162,171),Color("b4a6b2"))

func _moon_chamber() -> void:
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
