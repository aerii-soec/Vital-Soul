extends Button
## Native Button owns click, keyboard, focus and accessibility. The cursor follows
## the one focus owner, so hovering another item cannot select a second command.
@export_range(-1, 4) var glyph := -1:
	set(value):
		if value == glyph: return
		glyph = value
		if is_node_ready(): _style()
var symbol: Texture2D:
	set(value):
		if symbol == value: return
		symbol = value
		if is_node_ready(): _style()
var _cursor := 0.0
var _motion: Tween

func _ready() -> void:
	focus_entered.connect(_style)
	focus_exited.connect(_style)
	visibility_changed.connect(_style)
	_style()

func _style() -> void:
	var selected := has_focus() and is_visible_in_tree() and not disabled
	if glyph >= 0 or symbol:
		theme_type_variation = &"CommandChosen" if selected else &"Command"
	else:
		theme_type_variation = &"Chosen" if selected else &""
	if _motion != null: _motion.kill()
	_cursor = 0
	if selected:
		_motion = create_tween()
		_motion.tween_method(_slide, -2.0, 0.0, 0.11).set_trans(Tween.TRANS_QUAD)
	queue_redraw()

func _slide(value: float) -> void:
	_cursor = value
	queue_redraw()

func _draw() -> void:
	var image := MidnightUI.icon(glyph) if glyph >= 0 else symbol
	if not image and (disabled or not has_focus()): return
	var label_width := get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x
	var room := (size.x - label_width - (26 if image else 0)) * 0.5
	if image:
		var active := has_focus() or get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
		var tint := MidnightUI.DISABLED if disabled else MidnightUI.DARK if active else MidnightUI.PAPER
		draw_texture(image, Vector2(room, (size.y - image.get_height()) * 0.5).round(), tint)
	if disabled or not has_focus() or room < 10 or text.contains("\n"): return
	var width := 6 if room >= 16 else 4
	var origin := Vector2(width + roundf(_cursor), roundf(size.y * 0.5))
	for x in range(width):
		var r := width - 1 - x
		draw_rect(Rect2(origin + Vector2(x, -r), Vector2(1, r * 2 + 1)), MidnightUI.DARK)
