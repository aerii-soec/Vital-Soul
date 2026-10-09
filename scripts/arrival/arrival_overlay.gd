extends CanvasLayer
@onready var root: Control = $Root
@onready var title: Label = $Root/SafeArea/Center/Panel/Margin/Contents/Title
@onready var status: Label = $Root/SafeArea/Center/Panel/Margin/Contents/Status
@onready var new_button: Button = $Root/SafeArea/Center/Panel/Margin/Contents/New
@onready var load_button: Button = $Root/SafeArea/Center/Panel/Margin/Contents/Load
@onready var menu_button: Button = $Root/SafeArea/Center/Panel/Margin/Contents/Menu
var _mode: String = ""
var _release_gate: bool = true

func _ready() -> void:
	new_button.pressed.connect(_choose.bind(false))
	load_button.pressed.connect(_choose.bind(true))
	menu_button.pressed.connect(func() -> void:
		if not _release_gate and not SaveManager.is_loading_campaign():
			get_tree().call_group("gameplay_navigation", "return_to_menu"))
	root.hide()
	set_process(false)

func _choose(load_saved: bool) -> void:
	if not _release_gate: get_parent().choose_campaign(load_saved)

func _process(_delta: float) -> void:
	if not root.visible or not _release_gate: return
	for action in ["interact", "action", "ui_accept", "cancel", "pause"]:
		if Input.is_action_pressed(action): return
	_release_gate = false
	set_process(false)

func present_start(host: bool, has_save: bool) -> void:
	root.show()
	title.text = "VITAL SOUL\nTHE ARRIVAL"
	if _mode != "start":
		_release_gate = true
		status.text = "Begin a new arrival or continue your saved campaign." if host else "Waiting for the host to begin or load the campaign."
		_mode = "start"
		if host: new_button.grab_focus.call_deferred()
	new_button.visible = host
	load_button.visible = host
	new_button.disabled = SaveManager.is_loading_campaign()
	load_button.disabled = not has_save or SaveManager.is_loading_campaign()
	set_process(_release_gate)

func present_end(show_end: bool) -> void:
	if not show_end:
		dismiss()
		return
	root.show()
	title.text = "VITAL SOUL\nTHE ARRIVAL"
	status.text = "END OF VERTICAL SLICE"
	new_button.hide()
	load_button.hide()
	if _mode != "end":
		_release_gate = true
		_mode = "end"
		menu_button.grab_focus.call_deferred()
	set_process(_release_gate)

func dismiss() -> void:
	root.hide()
	set_process(false)
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and root.is_ancestor_of(focused): focused.release_focus()
	_mode = ""

func set_status(message: String) -> void:
	status.text = message
