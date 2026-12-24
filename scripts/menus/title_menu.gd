extends ScrollContainer
## Menu-only layout. Leave the lobby and in-game pause controls independent.
const UI := preload("res://scripts/ui/midnight_ui.gd")
const Stage := preload("res://scripts/ui/title_stage.gd")
const Art := preload("res://scripts/ui/title_art.gd")
@onready var _stage: Control = $"../../Background"
@onready var _safe: MarginContainer = get_parent()
@onready var _home: HBoxContainer = $Pages/Menu
@onready var _heading: Control = $Pages/Heading
var endings := 0
var _preferred := 0


func _ready() -> void:
	_stage.menu_panel = self
	_stage.texture_filter = TEXTURE_FILTER_NEAREST
	texture_filter = TEXTURE_FILTER_NEAREST
	theme = _menu_theme()
	$Pages/Settings/Preferences.theme = null
	_heading.draw.connect(_draw_heading)
	_safe.resized.connect(_fit)
	_safe.safe_area_changed.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	$Pages.minimum_size_changed.connect(_fit)
	for page in [$Pages/Play, $Pages/Internet, $Pages/Settings, $Pages/Credits]:
		var title: Label = page.get_node("Title")
		title.custom_minimum_size.y = 22
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.draw.connect(_title_rule.bind(title))
	for button: Button in _home.get_children():
		button.mouse_entered.connect(_hover.bind(button))


func _hover(button: Button) -> void:
	if not OS.has_feature("mobile") and not button.disabled: button.grab_focus()


func present(page: Control) -> void:
	var home := page == _home
	_heading.visible = home
	_stage.show_title = home
	_preferred = Stage.PANEL_WIDTH if home else 480
	if home:
		var commands := _home.get_children().filter(func(b: Button) -> bool: return b.visible)
		for i in commands.size():
			var button: Button = commands[i]
			button.focus_neighbor_left = button.get_path_to(commands[i - 1])
			button.focus_neighbor_top = button.focus_neighbor_left
			button.focus_neighbor_right = button.get_path_to(commands[(i + 1) % commands.size()])
			button.focus_neighbor_bottom = button.focus_neighbor_right
	size_flags_vertical = Control.SIZE_SHRINK_END if home else Control.SIZE_SHRINK_CENTER
	_fit()
	scroll_vertical = 0


func _fit() -> void:
	if not is_node_ready() or _preferred == 0: return
	var available := _safe.size.min(get_viewport_rect().size)
	available.x -= _safe.get_theme_constant("margin_left") + _safe.get_theme_constant("margin_right")
	available.y -= _safe.get_theme_constant("margin_top") + _safe.get_theme_constant("margin_bottom")
	var width := maxf(0, minf(_preferred, floorf(available.x)))
	if _home.visible:
		var compact := width < (542 if $Pages/Menu/Quit.visible else 440)
		for button: Button in _home.get_children():
			button.add_theme_font_override("font", UI.SMALL if compact else UI.FONT)
			button.add_theme_font_size_override("font_size", UI.DETAIL if compact else UI.TYPE)
			button.symbol = Art.sprite(button.name) if width >= 448 else null
	var height: float = $Pages.get_combined_minimum_size().y + get_theme_stylebox("panel").get_minimum_size().y
	if $Pages/Settings.visible: height = available.y
	custom_minimum_size = Vector2(width, maxf(0, minf(available.y, height)))
	_stage.queue_redraw()


func _draw_heading() -> void:
	var detail := "ENDINGS %d/4" % endings if endings else "BY AERII"
	Stage.heading(_heading, Rect2(Vector2.ZERO, _heading.size), "MAIN MENU", detail)


func _title_rule(title: Label) -> void:
	var x := floorf((title.size.x - UI.text_width(title.text)) * 0.5) - 12
	if x < 16: return
	for side in [0, 1]:
		var at := Vector2(title.size.x - x if side else x, 11)
		title.draw_rect(Rect2(at.x + 4 if side else 1, 11, x - 5, 1), UI.RULE)
		UI.diamond(title, at, 4, UI.GOLD)


func _menu_theme() -> Theme:
	# Keep existing widget resources for slider, toggle and scroll input.
	var skin: Theme = preload("res://ui/themes/vital_retro_theme.tres").duplicate()
	skin.merge_with(UI.skin())
	skin.default_font = UI.FONT
	skin.default_font_size = UI.TYPE
	for type in ["ScreenTitle", "SectionHeader", "SecondaryLabel", "ErrorLabel", "WarningLabel"]:
		var small: bool = type in ["SectionHeader", "SecondaryLabel"]
		skin.set_font("font", type, UI.SMALL if small else UI.FONT)
		skin.set_font_size("font_size", type, UI.DETAIL if small else UI.TYPE)
		skin.set_color("font_color", type, UI.MUTED if type == "SecondaryLabel" else UI.RED if type == "ErrorLabel" else UI.GOLD)
	var panel := skin.get_stylebox("dialogue", "PanelContainer").duplicate() as StyleBox
	panel.set_content_margin_all(11)
	skin.set_stylebox("panel", "MenuPanelScroll", panel)
	for control in ["LineEdit", "CheckButton", "OptionButton"]:
		var field := skin.get_stylebox("reel", "PanelContainer").duplicate() as StyleBox
		field.set_content_margin(SIDE_LEFT, 12)
		field.set_content_margin(SIDE_RIGHT, 12)
		skin.set_stylebox("normal", control, field)
		skin.set_stylebox("focus", control, skin.get_stylebox("keycap", "PanelContainer"))
		skin.set_color("font_color", control, UI.PAPER)
		skin.set_color("font_focus_color", control, UI.PAPER)
	skin.set_color("caret_color", "LineEdit", UI.GOLD)
	skin.set_color("font_placeholder_color", "LineEdit", UI.MUTED)
	return skin
