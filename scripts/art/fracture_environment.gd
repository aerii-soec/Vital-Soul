@tool
extends "res://scripts/art/ambient_canvas.gd"
const Art := preload("res://scripts/art/room_art.gd")
@export_enum("Road","Bridge","Hub","Main","Service","Walkway","Stabilizer","Court","Analysis","Yael") var kind: int = 0
const DECK := preload("res://art/environment/props/midnight/chapter4/bridge_deck.png")
const BRACE := preload("res://art/environment/props/midnight/chapter4/iron_brace.png")
const CONDUIT := preload("res://art/environment/props/midnight/chapter4/conduit.png")
var _effect := 0
func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(_changed)
func _changed(_revision: int) -> void: queue_redraw()
func pulse(level: int) -> void:
	_effect = level
	queue_redraw()
func _value(key: String, fallback: Variant) -> Variant:
	return fallback if Engine.is_editor_hint() else StoryManager.get_global(key,fallback)
func _draw() -> void:
	var state := clampi(int(_value("lance_fracture_state", 0)), 0, 2)
	var clock := int(_value("lance_fracture_clock", 0))
	var color: Color = [Color("aee9df"), Color("ffcb6e"), Color("ff8965")][state]
	var heat := Color("e48a55") if state > 0 or _effect > 0 else Color("8ca8af")
	for x in [148, 508]:
		Art.light(self, Vector2(x, 231), 109, 86, Color(heat, 0.21 + 0.05 * sin(phase * 0.4)))
	if kind in [0, 2, 3, 6, 7]:
		for x in [240, 336]:
			draw_texture(BRACE, Vector2(x, 57))
	if kind in [2, 4, 6, 8]:
		for x in range(192, 448, 64):
			draw_texture(CONDUIT, Vector2(x, 257))
			Art.light(self, Vector2(x + 42, 282), 18, 16, Color(Art.FROST, 0.45 + sin(phase * 0.42 - x) * 0.21))
	if state > 0 or _effect > 0:
		for x in [174, 444]:
			var end := Vector2(x + 9, 148)
			Art.strand(self, Art.Strand.ARC, Vector2(x, 119), end, 13, Color(heat, 0.84), phase % 3 == 0)
			Art.light(self, end, 49, 47, Color(heat, 0.38))
	var status: String = ["Stable", "Warning", "Critical"][state]
	if kind == 1:
		_bridge(state)
		if state == 2:
			status += " / Deck returns in %ds" % (24 - clock % 30)
		else:
			if state == 0 and _value("lance_bridge_cycle_held", false) and not _value("lance_bridge_complete", false):
				status = "Cross east"
			status += " / Fracture in %ds" % posmod(18 - clock, 30)
	elif kind == 2:
		_route()
	elif kind == 6:
		var progress := int(_value("lance_hold_progress", 0))
		status += " / Hold the line  %d / 150" % progress
		if _value("lance_hold_complete", false):
			status = "Stabilizers secured"
		for x in [190, 320, 450]:
			Art.strand(self, Art.Strand.PIPE, Vector2(x, 113), Vector2(x, 161), 12)
	elif kind == 7:
		draw_texture(BRACE, Vector2(280, 115))
		var secured := bool(_value("lance_met", false))
		Art.strand(self, Art.Strand.PIPE, Vector2(300, 124), Vector2(324 if secured else 346, 192), 19)
	elif kind == 9:
		Art.plaque(self, "Remote signal weak", Vector2(320, 132), color)
	Art.plaque(self, status, Vector2(325, 32), color, state != 0)


func _bridge(state: int) -> void:
	var mask := int(_value("lance_bridge_anchors", 0))
	for i in 4:
		# The host samples x=190+60*i through x=250+60*i. Only a held deck
		# remains during the critical interval. The switch hangs on its cable.
		var x := 190 + i * 60
		var held := bool(mask & (1 << i))
		Art.strand(self, Art.Strand.SILK, Vector2(x + 30, 149), Vector2(x + 30, 176), 7)
		if state == 2 and not held:
			Art.pit(self, Rect2(x, 174, 60, 52))
			Art.strand(self, Art.Strand.SILK, Vector2(x + 20, 167), Vector2(x + 20, 207), 6)
			continue
		draw_texture_rect(DECK, Rect2(x, 174, 60, 52), false, Color.WHITE if held else Color("c1acbf"))
		var tint := Color("92ffdd") if held else Color("ffbd78") if state == 1 else Color("b6adc2")
		for y in [176, 224]:
			Art.strand(self, Art.Strand.CURRENT if held else Art.Strand.PIPE, Vector2(x, y), Vector2(x + 60, y), 9, tint)
			if held:
				Art.light(self, Vector2(x + (phase * 3) % 60, y), 19, 10, Color(tint, 0.8))


func _route() -> void:
	var link := String(_value("lance_power_route", "main"))
	var socket := Vector2(364, 157)
	Art.strand(self, Art.Strand.PIPE, Vector2(320, 157), socket, 12)
	for i in 3:
		var active: bool = link == ["main", "service", "walkway"][i]
		var y: int = [139, 204, 270][i]
		var turn := Vector2(406 + 20 * i, y)
		var end := Vector2(561, y)
		var material := Art.Strand.CURRENT if active else Art.Strand.PIPE
		Art.strand(self, material, socket, turn, 13)
		Art.strand(self, material, turn, end, 13)
		Art.place(self, Art.GEAR, turn.x, turn.y + 6, 13, 13)
		if active:
			Art.light(self, turn.lerp(end, (phase % 21) / 21.0), 28, 21, Art.FROST)
		var caption: String = ["Main road", "Service", "Walkway"][i]
		var center: Vector2 = [Vector2(420, 121), Vector2(448, 187), Vector2(451, 251)][i]
		Art.plaque(self, "> " + caption if active else caption, center, MidnightUI.MINT if active else MidnightUI.PAPER, active)
