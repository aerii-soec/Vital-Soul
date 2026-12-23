class_name MidnightUI
extends RefCounted
## Shared battle and dialogue skin. Small nine-slices are built once per style.
const INK := Color("080912")
const PANEL := Color("10111d")
const DIALOGUE := Color("090b15")
const RAISED := Color("151625")
const ARENA := Color("070711")
const PAPER := Color("f5eedb")
const MUTED := Color("b4b3c3")
const SILVER := Color("9798af")
const RULE := Color("85869d")
const SHADOW := Color("55576d")
const CREAM := Color("f4ebd3")
const GOLD := Color("ffc857")
const SELECTED := Color("f9c45b")
const PRESSED := Color("df9e3f")
const DARK := Color("16121a")
const CORAL := Color("d87866")
const MINT := Color("79df98")
const ORANGE := Color("ffa05a")
const RED := Color("ff8078")
const DISABLED := Color("777583")
const FAINT := Color("555565")
const FONT: Font = preload("res://ui/fonts/midnight.fnt")
const SMALL: Font = preload("res://ui/fonts/DepartureMono-Regular.otf")
const ICONS := preload("res://ui/themes/icons/midnight.png")
const TYPE := 14
const DETAIL := 11

static var _theme: Theme
static var _icons: Array[AtlasTexture] = []

static func icon(index: int) -> AtlasTexture:
	if _icons.is_empty():
		for i in range(6):
			var part := AtlasTexture.new()
			part.atlas = ICONS
			part.region = Rect2(i * 18, 0, 18, 18)
			_icons.append(part)
	return _icons[index]

static func _frame(fill: Color, edge: Color, accents := false, inset := false) -> StyleBoxTexture:
	var pixels := Image.create(15, 15, false, Image.FORMAT_RGBA8)
	for y in range(15):
		for x in range(15):
			var u := mini(x, 14 - x)
			var v := mini(y, 14 - y)
			var near := mini(u, v)
			var far := maxi(u, v)
			if far < 3 and not (accents and near == 1): continue
			var color := fill
			if near == 0 or (far == 3 and near <= 3): color = edge
			if accents and ((near == 1 and far <= 3) or (near == 3 and far <= 5)): color = GOLD
			if inset and (near == 2 or (far == 4 and near <= 4)): color = DARK
			pixels.set_pixel(x, y, color)
	var box := StyleBoxTexture.new()
	box.texture = ImageTexture.create_from_image(pixels)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_texture_margin(side, 7)
		box.set_content_margin(side, 0)
	return box

static func skin() -> Theme:
	if _theme != null: return _theme
	FONT.set_fallbacks([SMALL])
	_theme = Theme.new()
	_theme.default_font = FONT
	_theme.default_font_size = TYPE
	_theme.set_color("font_color", "Label", PAPER)
	_theme.set_constant("line_spacing", "Label", 3)
	_theme.set_type_variation("Detail", "Label")
	_theme.set_font("font", "Detail", SMALL)
	_theme.set_font_size("font_size", "Detail", DETAIL)
	_theme.set_color("font_color", "Detail", MUTED)
	_theme.set_stylebox("panel", "PanelContainer", _frame(PANEL, SILVER))
	_theme.set_stylebox("dialogue", "PanelContainer", _frame(DIALOGUE, SILVER, true))
	_theme.set_stylebox("status", "PanelContainer", _frame(DIALOGUE, RULE))
	_theme.set_stylebox("keycap", "PanelContainer", _frame(DIALOGUE, GOLD))
	_theme.set_stylebox("reel", "PanelContainer", _frame(ARENA, RULE))
	_theme.set_stylebox("match", "PanelContainer", _frame(RAISED, GOLD, true))
	var modal := _frame(DIALOGUE, SILVER, true)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		modal.set_content_margin(side, 14)
	_theme.set_stylebox("modal", "PanelContainer", modal)
	_theme.set_type_variation("MenuPanelScroll", "ScrollContainer")
	_theme.set_stylebox("panel", "MenuPanelScroll", modal)
	var empty := StyleBoxEmpty.new()
	var normal := _frame(PANEL, SILVER)
	var hover := _frame(RAISED, CREAM)
	var selected := _frame(SELECTED, GOLD, false, true)
	var pressed := _frame(PRESSED, GOLD, false, true)
	var disabled := _frame(PANEL, FAINT)
	for style in ["Button", "Chosen", "Prompt", "Command", "CommandChosen"]:
		var is_selected: bool = style.ends_with("Chosen")
		if style != "Button": _theme.set_type_variation(style, "Button")
		_theme.set_stylebox("focus", style, empty)
		_theme.set_constant("h_separation", style, 6)
		for mode in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var frame: StyleBox = normal
			var color := PAPER
			if mode == "disabled":
				frame = disabled
				color = DISABLED
			elif mode.ends_with("pressed"):
				frame = pressed
				color = DARK
			elif is_selected:
				frame = selected
				color = DARK
			elif mode == "hover":
				frame = hover
			if style == "Prompt":
				frame = empty
				color = Color.TRANSPARENT
			elif style.begins_with("Command"):
				# Leave the same 26 px for the glyph and gap in every state.
				frame = frame.duplicate()
				frame.set_content_margin(SIDE_LEFT, 31)
				frame.set_content_margin(SIDE_RIGHT, 5)
			else:
				frame.set_content_margin(SIDE_LEFT, 5)
				frame.set_content_margin(SIDE_RIGHT, 5)
			var suffix: String = "_color" if mode == "normal" else "_" + mode + "_color"
			_theme.set_stylebox(mode, style, frame)
			_theme.set_color("font" + suffix, style, color)
			_theme.set_color("icon" + suffix, style, color)
		_theme.set_color("font_focus_color", style, DARK if is_selected else PAPER)
		_theme.set_color("icon_focus_color", style, DARK if is_selected else PAPER)
	for style in ["PrimaryButton", "QuietButton"]:
		_theme.set_type_variation(style, "Button")
		_theme.set_stylebox("focus", style, selected)
		_theme.set_color("font_focus_color", style, DARK)
	return _theme

static func draw_frame(canvas: CanvasItem, rect: Rect2, kind := "panel") -> void:
	skin().get_stylebox(kind, "PanelContainer").draw(canvas.get_canvas_item(), rect)

static func diamond(canvas: CanvasItem, center: Vector2, radius: int, color: Color) -> void:
	for i in range(-radius, radius + 1):
		var y := radius - absi(i)
		canvas.draw_rect(Rect2(center + Vector2(i, y), Vector2.ONE), color)
		if y: canvas.draw_rect(Rect2(center + Vector2(i, -y), Vector2.ONE), color)

static func text_width(text: String, small := false) -> float:
	var font := SMALL if small else FONT
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, DETAIL if small else TYPE).x

static func _row_width(text: String, small: bool) -> float:
	# Reserve enough room for the best whole-word break across two lines.
	var needed := text_width(text, small)
	for i in text.length():
		if text[i] == " ":
			# A soft break includes the trailing space on the first line only.
			needed = minf(needed, maxf(text_width(text.left(i + 1), small), text_width(text.substr(i + 1), small)))
	# Two 5 px button margins plus one pixel of rounding room.
	return maxf(44, ceilf(needed) + 11)

static func fit_choices(row: HBoxContainer, width: float) -> float:
	var count := row.get_child_count()
	if count == 0: return 0
	var available := floorf(width - row.get_theme_constant("separation") * (count - 1))
	var height := 44.0
	var compact := false
	var total := 0.0
	for button: Button in row.get_children():
		total += _row_width(button.text, false)
	if total > available:
		compact = true
		total = 0
		for button: Button in row.get_children():
			total += _row_width(button.text, true)
	var font := SMALL if compact else FONT
	var pixels := DETAIL if compact else TYPE
	for button: Button in row.get_children():
		var minimum := _row_width(button.text, compact)
		if total > available: minimum = maxf(44, floorf(minimum * available / total))
		button.custom_minimum_size.x = minimum
		button.add_theme_font_override("font", font)
		button.add_theme_font_size_override("font_size", pixels)
		var measured := font.get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, minimum - 10, pixels)
		height = maxf(height, ceilf(measured.y) + 6)
	return height

static func caption(canvas: CanvasItem, text: String, at: Vector2, color: Color, small := false) -> void:
	var font := SMALL if small else FONT
	var pixels := DETAIL if small else TYPE
	var baseline := Vector2(0, (font.get_ascent(pixels) - font.get_descent(pixels)) * 0.5)
	canvas.draw_string(font, (at + baseline).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)
