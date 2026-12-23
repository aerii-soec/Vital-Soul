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
	panel.custom_minimum_size.x = minf(180 if message_label.text.length() < 25 else 260, maxf(0, width))
