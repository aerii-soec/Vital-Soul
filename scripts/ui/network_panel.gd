extends CanvasLayer

signal return_to_menu


@onready var save_button: Button = $SaveGame
@onready var load_button: Button = $LoadGame
@onready var status_label: Label = $SaveStatus
var _controls_timer: Timer


func _ready() -> void:
	_controls_timer = Timer.new()
	_controls_timer.wait_time = 0.25
	_controls_timer.timeout.connect(_refresh_controls)
	add_child(_controls_timer)
	visibility_changed.connect(_sync_visibility)
	_sync_visibility()
	$ReturnToMenu.pressed.connect(
		func() -> void:
			if OS.has_feature("mobile"): get_tree().call_group("local_input_gate", "open_menu")
			else: return_to_menu.emit()
	)
	if OS.has_feature("mobile"):
		$ReturnToMenu.text = "Menu"
		$ReturnToMenu.size = Vector2(64, 44)
		get_viewport().size_changed.connect(_layout_mobile)
		_controls_timer.timeout.connect(_layout_mobile)
		_layout_mobile()

	save_button.pressed.connect(
		_save_pressed
	)

	load_button.pressed.connect(
		_load_pressed
	)

	SaveManager.campaign_saved.connect(
		_on_campaign_saved
	)

	SaveManager.campaign_loaded.connect(
		_on_campaign_loaded
	)

	SaveManager.save_failed.connect(
		_on_save_failed
	)


func _sync_visibility() -> void:
	if visible:
		_refresh_controls()
		_controls_timer.start()
	else: _controls_timer.stop()

func _refresh_controls() -> void:
	load_button.disabled = SaveManager.is_loading_campaign() or DialogueManager.shared_view.get("active", false) or ChoiceManager.is_choice_active()
	var can_control_save := (
		not NetworkManager.is_session_active()
		or multiplayer.is_server()
	)
	can_control_save = can_control_save and not OS.has_feature("mobile") # Available inside local menu.

	save_button.visible = can_control_save
	load_button.visible = can_control_save
	status_label.visible = can_control_save

	save_button.disabled = (
		not SaveManager.can_save_campaign()
	)

func _layout_mobile() -> void:
	$ReturnToMenu.position = MobileSafeArea.viewport_safe_rect(get_viewport()).position + Vector2(16, 16)


func _save_pressed() -> void:
	status_label.text = "Saving..."

	if not SaveManager.save_campaign():
		return


func _load_pressed() -> void:
	status_label.text = "Loading..."

	load_button.disabled = true

	var success := await SaveManager.load_campaign()

	load_button.disabled = false

	if not success:
		return


func _on_campaign_saved() -> void:
	status_label.text = "Game saved."
	_refresh_controls()


func _on_campaign_loaded() -> void:
	status_label.text = "Game loaded."
	_refresh_controls()


func _on_save_failed(
	message: String
) -> void:
	status_label.text = message
