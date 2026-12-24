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
	CODEX, DAIS, MOON_CARPET, MANUSCRIPT_SEAL,
	WILL_CREST, HEART_KNOT, MIND_LENS, SPARK_STAR,
	INKWELL, PAGES, STAR_CHART, CRESCENT_LAMP,
	BOX_SEAT, HANDS_OPEN, HANDS_CLOSED, SWORD,
	BOOT, HELD_BOOK, WAKE_SEAL, SANCTUM_SEAL,
	CLAMP, VALVE, BANNER, BRAZIER,
	MOTH, MOTH_B, MOTH_C, MOTH_D,
	KOI, KOI_B, KOI_C, KOI_D,
}

const PROPS := preload("res://art/environment/world/props.png")
const DETAILS := preload("res://art/environment/world/details.png")
const RELICS := preload("res://art/environment/world/relics.png")
const CLUES := preload("res://art/environment/world/clues.png")
const TRIALS := preload("res://art/environment/world/trials.png")
const DEVICES := preload("res://art/environment/world/devices.png")
const SOCKETS := preload("res://art/environment/world/sockets.png")
const KEEPSAKES := preload("res://art/environment/world/keepsakes.png")
const TRACKS := preload("res://art/environment/world/tracks.png")
const SHEETS := [PROPS, DETAILS, RELICS, CLUES, TRIALS, DEVICES, SOCKETS, KEEPSAKES, TRACKS]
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


static func applause(on: CanvasItem, seat: Vector2, phase: int, excited := false) -> void:
	var clap := (phase / (1 if excited else 2)) % 4
	var closed := clap == 1 or clap == 2
	var w := 10 if closed else 14
	place(on, HANDS_CLOSED if closed else HANDS_OPEN, seat.x, seat.y - (7 if closed else 5),
			w, 9, Color("ddcdefde"))


static func hand(on: CanvasItem, center: Vector2, angle: float, length: int) -> void:
	on.draw_set_transform(center.round(), angle)
	place(on, NEEDLE, 0, 2, maxi(5, length / 3), length + 2)
	on.draw_set_transform(Vector2.ZERO)


## Compact single-line readouts live in the same canvas as their sockets.
static func plaque(on: CanvasItem, message: String, center: Vector2,
		color := MidnightUI.PAPER, selected := false) -> void:
	var font := MidnightUI.SMALL
	var width := ceili(font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 16
	var bounds := Rect2((center - Vector2(width * 0.5, 10)).round(), Vector2(width, 20))
	var frame := "keycap" if selected else "status"
	on.draw_style_box(MidnightUI.skin().get_stylebox(frame, "PanelContainer"), bounds)
	on.draw_string(font, bounds.position + Vector2(0, 14), message, HORIZONTAL_ALIGNMENT_CENTER, width, 11, color)
