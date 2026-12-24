@tool
extends "res://scripts/art/ambient_canvas.gd"
## The archive and its night sky. Artwork stays behind the original wall.
@export_range(0, 5) var kind := 0:
	set(value):
		kind = clampi(value, 0, 5)
		queue_redraw()

const Art := preload("res://scripts/art/room_art.gd")
const TABLET := preload("res://art/environment/props/midnight/v3/tablet.png")
const PEDESTAL := preload("res://art/environment/props/midnight/v3/pedestal.png")


func _draw() -> void:
	for x in [83, 557]:
		var glow := 0.3 + sin(phase * TAU / 18.0 + x) * 0.06
		var tint := Art.HONEY if kind < 4 else Art.FROST
		Art.light(self, Vector2(x, 162), 104, 94, Color(tint, glow))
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
	var flame := sin(phase * TAU / 13.0 + at.x)
	Art.light(self, at + Vector2(48, -19), 53, 48, Color(Art.HONEY, 0.36 + 0.08 * flame))
	Art.place(self, Art.INKWELL, at.x + 9, at.y - 1, 20, 19)


func _approach() -> void:
	for x in [135, 505]:
		Art.flame(self, x, 159)
		Art.light(self, Vector2(x, 137), 27, 35, Color(Art.HONEY, 0.48 + 0.15 * sin(phase * 0.61 + x)))
	draw_texture(TABLET, Vector2(162, 171), Color("a99aa9"))


func _archive() -> void:
	for x in [126, 511]:
		Art.place(self, Art.JOURNALS, x, 171, 53, 41, Color("b7adc7"))
	_desk(Vector2(424, 191))
	_desk(Vector2(144, 185))
	Art.place(self, Art.PAGES, 414, 218, 30, 14, Color("998595"))
	Art.place(self, Art.STAR_CHART, 218, 197, 21, 23, Color("a696b3"))


func _origin() -> void:
	# Will, Heart, Mind, Spark. The same four reliefs recur at the threshold.
	Art.shadow(self, 320, 165, 133)
	Art.place(self, Art.CODEX, 317, 166, 101, 123, Color("cbad98"))
	for i in 4:
		var at := Vector2(307 + i % 2 * 29, 88 + i / 2 * 31)
		Art.strand(self, Art.Strand.PIPE, at, Vector2(322, 104), 6, Color("ac8e89"))
		Art.place(self, Art.WILL_CREST + i, at.x, at.y + 10, 21, 21)
		var focus := maxf(0, sin(phase * TAU / 60.0 - i * PI / 2))
		Art.light(self, at, 33, 32, Color(Art.HONEY, 0.4 * focus * focus))
	Art.place(self, Art.CRYSTAL, 322, 109, 11, 12)
	draw_texture(TABLET, Vector2(162, 171), Color("b4a6b2"))
	_desk(Vector2(424, 191))


func _chamber() -> void:
	# The seal is an inlay. Keep the full approach to Jherome clear.
	Art.place(self, Art.MANUSCRIPT_SEAL, 320, 239, 95, 56, Color("988abd93"))
	Art.place(self, Art.DAIS, 320, 178, 159, 47, Color("97849a"))
	_desk(Vector2(294, 140))
	draw_texture(PEDESTAL, Vector2(426, 175), Color("aaa0b4"))
	Art.place(self, Art.JOURNAL, 450, 182, 25, 16, Color("c1a9ab"))
	for side in [-1, 1]:
		var t := (phase + (21 if side < 0 else 0)) % 57 / 57.0
		var drift := sin(t * TAU)
		var p := Vector2(320 + (67 + drift * 10) * side, 166 - t * 81)
		Art.turn(self, Art.PAGES, p, drift * 0.32, 22, 20, Color(0.72, 0.66, 0.96, 0.75 * sin(t * PI)))


func _observation() -> void:
	for x in [144, 320, 496]:
		Art.light(self, Vector2(x, 125), 96, 89, Color(Art.FROST, 0.22))
		Art.shadow(self, x, 171, 78)
		Art.place(self, Art.ORRERY, x, 172, 61, 72, Color("c1b5d7"))
		var angle: float = phase * TAU / 68.0 + x
		var star := Vector2(x, 134) + Vector2.from_angle(angle) * Vector2(21, 11)
		Art.light(self, star, 23, 22, Color(Art.FROST, 0.39))
		Art.place(self, Art.SPARK_STAR, star.x, star.y + 4, 8, 8)
	_desk(Vector2(422, 185))
	draw_texture(TABLET, Vector2(162, 171), Color("b4a6b2"))


func _moon_chamber() -> void:
	Art.place(self, Art.MOON_CARPET, 320, 241, 126, 61, Color("b7aac6c4"))
	for x in [120, 496]:
		draw_texture(PEDESTAL, Vector2(x, 139), Color("83738f"))
		Art.place(self, Art.CRESCENT_LAMP, x + 23, 143, 33 if x < 320 else -33, 41)
		var glow := 0.28 + 0.12 * sin(phase * TAU / 33.0)
		Art.light(self, Vector2(x + 23, 125), 62, 62, Color(0.58, 0.65, 1.0, glow))
