extends Node2D
## Small, independent accents in the prop's local space. No transform changes to
## the sprite, its body, the character, or to any authoritative timer.
const Art := preload("res://scripts/art/room_art.gd")
const CELLS := preload("res://art/environment/world/sways.png")
const ANIMATED := [
	"lamp", "lamp_warm", "lamp_active", "tree", "bush", "house", "workshop",
	"stall", "basin", "coupling", "analysis_terminal", "conduit", "shard",
	"gate", "gate_closed", "pedestal",
]

var kind: String
var tick := 0
var _elapsed := 0.0


func bind(object: Node2D, origin: Vector2, key: String) -> void:
	kind = key
	name = "LocalLight"
	position = origin
	texture_filter = TEXTURE_FILTER_NEAREST
	object.add_child(self)
	tick = posmod(roundi(global_position.x * 7 + global_position.y), 96)
	visibility_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 0.1:
		return
	var elapsed_ticks := floori(_elapsed * 10.0)
	_elapsed -= elapsed_ticks * 0.1
	tick = (tick + elapsed_ticks) % 960
	queue_redraw()


static func frame(on: CanvasItem, row: int, step: int, point: Vector2, size: Vector2,
		tint := Color.WHITE) -> void:
	var dest := Rect2((point - Vector2(size.x * 0.5, size.y)).round(), size)
	on.draw_texture_rect_region(CELLS, dest, Rect2((step % 4) * 40, row * 40, 40, 40), tint)


static func ripple(on: CanvasItem, point: Vector2, time: int, alpha: float) -> void:
	var step := time % 15
	if step > 6:
		return
	var extent := Vector2(5, 6)
	if step > 0:
		extent = Vector2(8 + step * 3, 8 if step <= 2 else 4)
	frame(on, 1, mini(3, (step + 1) / 2), point, extent, Color(Color.WHITE, alpha))


static func leaves(on: CanvasItem, point: Vector2, time: int, length: int) -> void:
	var age := time % 48
	if age >= 28:
		return
	var sway := sin(age * 0.34) * 7
	point += Vector2(age * 0.45 + sway, age * length / 28.0)
	var size := Vector2(8, 4 if (age / 3) % 4 == 2 else 7)
	frame(on, 0, age / 3, point, size, Color(1, 1, 1, minf(0.94, (28 - age) * 0.13)))


func _draw() -> void:
	var value := sin(tick * 0.41) * 0.05 + sin(tick * 0.97) * 0.032
	match kind:
		"lamp", "lamp_warm", "lamp_active":
			var tint := Art.FROST if kind == "lamp_active" else Art.HONEY
			Art.light(self, Vector2(0, -54), 75, 69, Color(tint, 0.26 + value))
			Art.light(self, Vector2(0, -54), 23, 23, Color(tint, 0.43 + value))
			if kind != "lamp_active":
				frame(self, 3, tick, Vector2(0, -50), Vector2(6, 9), Color(1, 1, 0.85, 0.75))
		"tree", "bush":
			leaves(self, Vector2(-8, -45 if kind == "tree" else -16), tick, 47 if kind == "tree" else 17)
		"basin":
			ripple(self, Vector2((tick / 15) % 3 * 7 - 7, -15), tick, 0.93)
		"house", "workshop":
			var home := kind == "house"
			var age := tick % 28
			var chimney := Vector2(23, -105) if home else Vector2(-28, -106)
			Art.light(self, Vector2(-39, -29) if home else Vector2(23, -51), 51, 58, Color(Art.HONEY, 0.16 + value))
			if age < 24:
				frame(self, 2, age / 6, chimney + Vector2(age * 0.47, -age * 0.79),
						Vector2(6 + age, 8 + age), Color(0.84, 0.81, 1, (24 - age) * 0.022))
		"stall":
			for x in [-23, 21]:
				Art.light(self, Vector2(x, -34), 36, 39, Color(Art.HONEY, 0.29 + value))
		"analysis_terminal":
			Art.light(self, Vector2(0, -33), 44, 32, Color(Art.FROST, 0.29 + value))
			Art.light(self, Vector2(0, -40 + tick % 12), 24, 3, Color(0.7, 1.0, 1.0, 0.77))
		"gate", "gate_closed":
			Art.light(self, Vector2(0, -75), 41, 46, Color(Art.FROST, 0.33 + value))
		"conduit":
			Art.light(self, Vector2((tick % 24) * 2 - 23, -9), 14, 16, Color(Art.FROST, 0.43))
		_:
			Art.light(self, Vector2(0, -14), 38, 38, Color(Art.FROST, 0.30 + value))
