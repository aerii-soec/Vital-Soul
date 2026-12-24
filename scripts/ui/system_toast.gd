extends CanvasLayer
## Local non-interactive notifications; managers retain save/network rules.
@onready var panel: PanelContainer = $Root/SafeArea/Stack/Panel
@onready var message_label: Label = $Root/SafeArea/Stack/Panel/Message
@onready var expiry: Timer = $Expiry
func _ready() -> void:
	add_to_group("system_notifications")
	SaveManager.campaign_saved.connect(show_message.bind("GAME SAVED"))
	SaveManager.campaign_loaded.connect(show_message.bind("GAME LOADED"))
	SaveManager.save_failed.connect(show_message)
	expiry.timeout.connect(_hide_message)
	get_viewport().size_changed.connect(_fit)
	$Root/SafeArea.safe_area_changed.connect(_fit.call_deferred)
	panel.hide()
	$Root.hide()
func show_message(message: String) -> void:
	if message.is_empty(): return
	message_label.text = message
	$Root.show()
	_fit()
	panel.show()
	expiry.start()

func _hide_message() -> void:
	panel.hide()
	$Root.hide()
func _fit() -> void:
	var safe: MarginContainer = $Root/SafeArea
	var width := safe.size.x - safe.get_theme_constant("margin_left") - safe.get_theme_constant("margin_right")
	var world := get_tree().get_first_node_in_group("active_game_world")
	var explore: bool = is_instance_valid(world) and "battle" in world and is_instance_valid(world.battle) and not world.battle.controller.is_active()
	$Root/SafeArea/Stack/TopSpace.visible = not explore
	$Root/SafeArea/Stack.alignment = BoxContainer.ALIGNMENT_END if explore else BoxContainer.ALIGNMENT_BEGIN
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if explore else Control.SIZE_SHRINK_END
	if explore:
		panel.custom_minimum_size.x = minf(278, maxf(0, width - 250))
		panel.add_theme_stylebox_override("panel", MidnightUI.skin().get_stylebox("status", "PanelContainer"))
		message_label.add_theme_font_override("font", MidnightUI.SMALL)
		message_label.add_theme_font_size_override("font_size", MidnightUI.DETAIL)
		message_label.add_theme_color_override("font_color", MidnightUI.PAPER)
		message_label.add_theme_constant_override("line_spacing", 0)
		message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		message_label.custom_minimum_size.y = 34
		message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		return
	panel.remove_theme_stylebox_override("panel")
	message_label.remove_theme_font_override("font")
	message_label.remove_theme_font_size_override("font_size")
	message_label.remove_theme_color_override("font_color")
	message_label.remove_theme_constant_override("line_spacing")
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	message_label.custom_minimum_size.y = 0
	panel.custom_minimum_size.x = minf(180 if message_label.text.length() < 25 else 260, maxf(0, width))
