@tool
extends RefCounted
## Pixel scenery is shared. Only the current room owns its full-size floor.

enum {
	SPEAKER, PHONOGRAPH, DRAPE, MIRROR,
	CHAMPION, PORTCULLIS, SCONCE, CHANDELIER,
	ISLAND, WATERFALL, MOON, PUPPET,
	ROOTS, BRIDGE, DESK, CLOCK,
	CLOSED, OPEN, HOLLOW, RAISED,
	HOUSE, MUSIC_BOX, JESTER, ORRERY,
	CONSOLE, COIL, MEMORIAL, JOURNALS,
	FLOWERS, LOG, RUIN, LANTERN,
	SIGN, LOCK, ANCHOR, FEATHER,
	STREAM, BEND, REEDS, BLOOMS,
	ECHO, GUEST, TRAGEDY, COMEDY,
	WRECK, TARGET, CHASM, TABLET,
}

const PROPS := preload("res://art/environment/world/props.png")
const DETAILS := preload("res://art/environment/world/details.png")
const RELICS := preload("res://art/environment/world/relics.png")
const SHEETS := [PROPS, DETAILS, RELICS]
const WIDE := preload("res://art/environment/world/proscenium.png")
const FALLOFF := preload("res://art/environment/world/falloff.tres")
const EDGE := preload("res://art/environment/world/perimeter.tres")
const SHADE := Color(0.014, 0.009, 0.046, 0.86)
const HONEY := Color(1.0, 0.54, 0.16, 0.39)
const FROST := Color(0.22, 0.72, 1.0, 0.35)


## The logical point is the object's base. Stamps take no space in collision,
## navigation or y-sorting. A negative width mirrors without changing sockets.
static func place(on: CanvasItem, id: int, x: float, y: float, w: int, h: int,
		tint := Color.WHITE) -> void:
	var cell := id % 16
	var source := Rect2((cell % 4) * 96, (cell / 4) * 96, 96, 96)
	var bounds := Rect2(roundf(x - absi(w) * 0.5), roundf(y - h), w, h)
	on.draw_texture_rect_region(SHEETS[id / 16], bounds, source, tint)


static func stage(on: CanvasItem, id: int, x: int, base: int, tint: Color) -> void:
	var cell := id - CLOSED
	var source := Rect2((cell % 2) * 288, (cell / 2) * 144, 288, 144)
	on.draw_texture_rect_region(WIDE, Rect2(x - 144, base - 144, 288, 144), source, tint)


static func pit(on: CanvasItem, area: Rect2) -> void:
	on.draw_texture_rect_region(WIDE, area, Rect2(289, 145, 286, 142))


static func light(on: CanvasItem, center: Vector2, width: float, height: float,
		tint: Color) -> void:
	var size := Vector2(width, height)
	on.draw_texture_rect(FALLOFF, Rect2((center - size * 0.5).round(), size), false, tint)


static func shadow(on: CanvasItem, x: float, y: float, width: float, height := 15.0) -> void:
	light(on, Vector2(x, y), width, height, SHADE)


static func flame(on: CanvasItem, x: int, y: int, cold := false) -> void:
	var tint := FROST if cold else HONEY
	light(on, Vector2(x, y - 19), 106, 84, tint)
	light(on, Vector2(x, y + 3), 74, 22, Color(tint, 0.19))
	place(on, LANTERN if cold else SCONCE, x, y, 19, 34)
