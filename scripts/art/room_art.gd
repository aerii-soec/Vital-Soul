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
	SUPPER, SCROLL, SCORE, JOURNAL,
	DEDUCTION, RECORDER, GEARS, CYLINDER,
	LUGGAGE, MEAL, LETTER, TROPHY,
	COSTUME, POSTER, HINGES, LOCKET,
	SPOTLIGHT, STAGE_MIRROR, PRISM, CURTAIN,
	WEIGHT, RAMP, PIN, LEVER,
	DEFLECTOR, RAM, GONG, PRINTS,
	HOURGLASS, TOOLBOX, KEY, ORCHARD,
	SOURCE, BEND_PIPE, DIAL, BULB,
	RESET, REPLAY, METER, SOCKET,
	RECORD, MIXER, FORK, CRYSTAL,
	LILY, OAK, BELL, PETAL,
	HOUSING, NEEDLE, FRAGMENT, RUNES,
	COMPASS, DOCK, CRACKED_METER, ANCHOR_LOCK,
	GEAR, WING_KEY, LOOM, BIRD,
	SEWING, FIRESIDE, SLEEP, STAR_LAMP,
}

const PROPS := preload("res://art/environment/world/props.png")
const DETAILS := preload("res://art/environment/world/details.png")
const RELICS := preload("res://art/environment/world/relics.png")
const CLUES := preload("res://art/environment/world/clues.png")
const TRIALS := preload("res://art/environment/world/trials.png")
const DEVICES := preload("res://art/environment/world/devices.png")
const SOCKETS := preload("res://art/environment/world/sockets.png")
const SHEETS := [PROPS, DETAILS, RELICS, CLUES, TRIALS, DEVICES, SOCKETS]
const WIDE := preload("res://art/environment/world/proscenium.png")
const FALLOFF := preload("res://art/environment/world/falloff.tres")
const EDGE := preload("res://art/environment/world/perimeter.tres")
const RIBBONS := preload("res://art/environment/world/ribbons.png")
enum Strand { PIPE, CURRENT, ROOT, BLOOM, ARC, LIGHT, WATER, SILK }
const SHADE := Color(0.014, 0.009, 0.046, 0.86)
const HONEY := Color(1.0, 0.54, 0.16, 0.39)
const FROST := Color(0.22, 0.72, 1.0, 0.35)


## The logical point is the object's base. Stamps take no space in collision,
## navigation or y-sorting. A negative width mirrors without changing sockets.
static func place(on: CanvasItem, id: int, x: float, y: float, w: int, h: int,
		tint := Color.WHITE) -> void:
	var cell := id % 16
	var sheet: Texture2D = SHEETS[id / 16]
	var side := sheet.get_width() / 4
	var source := Rect2((cell % 4) * side, (cell / 4) * side, side, side)
	var bounds := Rect2(roundf(x - absi(w) * 0.5), roundf(y - h), w, h)
	on.draw_texture_rect_region(sheet, bounds, source, tint)


static func stage(on: CanvasItem, id: int, x: int, base: int, tint: Color) -> void:
	var cell := id - CLOSED
	var source := Rect2((cell % 2) * 288, (cell / 2) * 144, 288, 144)
	on.draw_texture_rect_region(WIDE, Rect2(x - 144, base - 144, 288, 144), source, tint)


static func pit(on: CanvasItem, area: Rect2) -> void:
	on.draw_texture_rect_region(WIDE, area, Rect2(289, 145, 286, 142))


## The caller supplies world-space sockets in its own canvas. Only the strip
## turns. Its endpoints remain fixed even as the current changes direction.
static func strand(on: CanvasItem, row: Strand, a: Vector2, b: Vector2,
		width: float, tint := Color.WHITE, flip := false) -> void:
	var span := b - a
	if span.is_zero_approx():
		return
	on.draw_set_transform(a, span.angle(), Vector2(1, -1 if flip else 1))
	on.draw_texture_rect_region(RIBBONS, Rect2(0, -width * 0.5, span.length(), width),
			Rect2(1, row * 32, 286, 32), tint)
	on.draw_set_transform(Vector2.ZERO)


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


static func turn(on: CanvasItem, id: int, center: Vector2, angle: float, w: int, h: int,
		tint := Color.WHITE) -> void:
	on.draw_set_transform(center.round(), angle)
	place(on, id, 0, h * 0.5, w, h, tint)
	on.draw_set_transform(Vector2.ZERO)


static func hand(on: CanvasItem, center: Vector2, angle: float, length: int) -> void:
	on.draw_set_transform(center.round(), angle)
	place(on, NEEDLE, 0, 2, maxi(5, length / 3), length + 2)
	on.draw_set_transform(Vector2.ZERO)
