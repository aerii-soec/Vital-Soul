extends Control
## Cosmetic strip only. The overlay supplies the exact host symbol at each stop.
const UI := preload("res://scripts/ui/midnight_ui.gd")
const RULES := preload("res://scripts/battle/gamble_resolver.gd")
const STRIP := preload("res://ui/themes/icons/midnight_reels.png")
const HUES := {
	"HEART": Color("ff9396"), "SHIELD": Color("8adaff"),
	"BLADE": Color("cbe7ff"), "SPARK": Color("8fefef"),
	"STAR": Color("ffdb84"), "SKULL": Color("e9c7e3"),
}
const PITCH := 46
var _id := "?"
var _next := ""
var _offset := 0
var _locked := false
var _match := false

func _ready() -> void:
	resized.connect(queue_redraw)

func show_symbol(id: String, locked := false, matched := false) -> void:
	if _id == id and _locked == locked and _match == matched and _next.is_empty(): return
	_id = id
	_next = ""
	_offset = 0
	_locked = locked
	_match = matched
	accessibility_name = id
	queue_redraw()

func spin(t: float) -> void:
	var current := posmod(floori(t), RULES.IDS.size())
	var offset := roundi(fposmod(t, 1.0) * PITCH)
	if _next.is_empty() or _id != RULES.IDS[current] or _offset != offset:
		_id = RULES.IDS[current]
		_next = RULES.IDS[(current + 1) % RULES.IDS.size()]
		_offset = offset
		_locked = false
		_match = false
		queue_redraw()

func _draw() -> void:
	UI.draw_frame(self, Rect2(Vector2.ZERO, size), "match" if _match else "reel")
	var center := floorf(size.x * 0.5)
	var window := Rect2(center - 20, 6, 40, PITCH)
	_icon(_id, window, _offset)
	if not _next.is_empty(): _icon(_next, window, _offset - PITCH)
	var tint: Color = HUES.get(_id, UI.GOLD)
	var edge := UI.GOLD if _locked else UI.RULE
	for left in [true, false]:
		var x := 11.0 if left else size.x - 12
		UI.diamond(self, Vector2(x, window.get_center().y), 3, edge)
	if _locked:
		UI.caption(self, _id, Vector2(center - UI.text_width(_id) * 0.5, size.y - 15), tint)
	else:
		var y := size.y - 15
		for i in [-1, 0, 1]:
			UI.diamond(self, Vector2(center + i * 12, y), 2, UI.GOLD if i == 0 else UI.SHADOW)

func _icon(id: String, window: Rect2, offset: int) -> void:
	var texture: Texture2D = RULES.CONFIG.icons.get(id)
	var source: Rect2
	if texture == null:
		texture = STRIP
		var index := RULES.IDS.size() if id == "?" else RULES.IDS.find(id)
		source = Rect2(20 * index, 0, 20, 20)
	else:
		source = Rect2(Vector2.ZERO, texture.get_size())
	var fit := source.size * (40.0 / maxf(source.size.x, source.size.y))
	var target := Rect2((window.get_center() - fit * 0.5 + Vector2(0, offset)).round(), fit)
	var visible_part := target.intersection(window)
	if not visible_part.has_area(): return
	var scale_factor := source.size / target.size
	source.position += (visible_part.position - target.position) * scale_factor
	source.size = visible_part.size * scale_factor
	draw_texture_rect_region(texture, visible_part, source)
