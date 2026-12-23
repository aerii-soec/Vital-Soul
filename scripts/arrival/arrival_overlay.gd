extends CanvasLayer
@onready var root: Control = $Root
@onready var title: Label = $Root/SafeArea/Center/Panel/Margin/Contents/Title
@onready var status: Label = $Root/SafeArea/Center/Panel/Margin/Contents/Status
@onready var new_button: Button = $Root/SafeArea/Center/Panel/Margin/Contents/New
@onready var load_button: Button = $Root/SafeArea/Center/Panel/Margin/Contents/Load
@onready var menu_button: Button = $Root/SafeArea/Center/Panel/Margin/Contents/Menu
@onready var confirmation: HBoxContainer = $Root/SafeArea/Center/Panel/Margin/Contents/Confirmation
@onready var yes_button: Button = $Root/SafeArea/Center/Panel/Margin/Contents/Confirmation/Yes
@onready var no_button: Button = $Root/SafeArea/Center/Panel/Margin/Contents/Confirmation/No
var _mode: String = ""
var _release_gate: bool = true
var _host: bool = false
var _has_save: bool = false
var _confirm_not_before: int = 0

func _ready() -> void:
	new_button.pressed.connect(_choose.bind(false))
	load_button.pressed.connect(_choose.bind(true))
	yes_button.pressed.connect(_confirm_new)
	no_button.pressed.connect(_cancel_new)
	menu_button.pressed.connect(func() -> void:
		if not _release_gate and not SaveManager.is_loading_campaign():
			get_tree().call_group("gameplay_navigation", "return_to_menu"))
	root.hide()
	set_process(false)

func _choose(load_saved: bool) -> void:
	if _release_gate or _mode != "start" or not _host or SaveManager.is_loading_campaign(): return
	if load_saved: get_parent().choose_campaign(true)
	else: request_new_confirmation()

func request_new_confirmation() -> void:
	if not root.visible or not _host or _mode != "start" or SaveManager.is_loading_campaign(): return
	_mode = "confirm_new"
	title.text = "BEGIN A NEW SAVE?"
	status.text = "Are you sure? Your existing campaign progress will be replaced when the new campaign saves." if _has_save else "Are you sure you want to begin a new campaign?"
	new_button.hide()
	load_button.hide()
	menu_button.hide()
	confirmation.show()
	_confirm_not_before = Time.get_ticks_msec() + 250
	_release_gate = true
	set_process(true)
	no_button.grab_focus.call_deferred()

func _confirm_new() -> void:
	if _release_gate or _mode != "confirm_new" or not _host or SaveManager.is_loading_campaign(): return
	# Consume confirmation before invoking any reset/start work; double taps cannot repeat it.
	_mode = "starting"
	yes_button.disabled = true
	no_button.disabled = true
	get_parent().choose_campaign(false,true)

func _cancel_new() -> void:
	if _mode != "confirm_new" or SaveManager.is_loading_campaign(): return
	_mode = ""
	present_start(_host,_has_save)
	if _has_save: load_button.grab_focus.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if root.visible and _mode == "confirm_new" and event.is_action_pressed("cancel") and not event.is_echo():
		_cancel_new()
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if not root.visible or not _release_gate: return
	if _mode == "confirm_new" and Time.get_ticks_msec() < _confirm_not_before: return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): return
	for action in ["interact", "action", "ui_accept", "cancel", "pause"]:
		if Input.is_action_pressed(action): return
	_release_gate = false
	set_process(false)

func present_start(host: bool, has_save: bool) -> void:
	_host = host
	_has_save = has_save
	root.show()
	if _mode == "confirm_new" and host:
		yes_button.disabled = SaveManager.is_loading_campaign()
		no_button.disabled = SaveManager.is_loading_campaign()
		return
	confirmation.hide()
	menu_button.show()
	yes_button.disabled = false
	no_button.disabled = false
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
	confirmation.hide()
	menu_button.show()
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
	confirmation.hide()
	set_process(false)
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and root.is_ancestor_of(focused): focused.release_focus()
	_mode = ""

func set_status(message: String) -> void:
	status.text = message
