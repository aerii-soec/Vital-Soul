extends Control

signal quit_requested
signal touch_debug_changed(enabled: bool)

@export var preferences_path: String = "user://settings.cfg"
@onready var menu: VBoxContainer = $SafeArea/Center/Pages/Menu
@onready var play: VBoxContainer = $SafeArea/Center/Pages/Play
@onready var internet: VBoxContainer = $SafeArea/Center/Pages/Internet
@onready var internet_name: LineEdit = $SafeArea/Center/Pages/Internet/Name
@onready var room_code_field: LineEdit = $SafeArea/Center/Pages/Internet/RoomCode
@onready var settings: VBoxContainer = $SafeArea/Center/Pages/Settings
@onready var name_field: LineEdit = $SafeArea/Center/Pages/Play/Name
@onready var ip_field: LineEdit = $SafeArea/Center/Pages/Play/Address/IP
@onready var port_field: SpinBox = $SafeArea/Center/Pages/Play/Address/Port
@onready var debug_touch: CheckButton = $SafeArea/Center/Pages/Settings/DebugTouch
@onready var debug_performance: CheckButton = $SafeArea/Center/Pages/Settings/DebugPerformance
@onready var status_label: Label = $SafeArea/Center/Pages/Status
var preferences := ConfigFile.new()

func _ready() -> void:
	preferences.load(preferences_path)
	name_field.text = SaveManager.get_profile_name()
	internet_name.text = name_field.text
	debug_performance.visible = OS.is_debug_build()
	debug_touch.visible = OS.is_debug_build()
	debug_performance.set_pressed_no_signal(bool(SaveManager.get_setting("debug_performance", false)))
	debug_performance.toggled.connect(func(enabled: bool) -> void: SaveManager.set_setting("debug_performance", enabled))
	ip_field.text = String(preferences.get_value("network", "ip", "127.0.0.1"))
	port_field.value = int(preferences.get_value("network", "port", 7000))
	debug_touch.set_pressed_no_signal(
		bool(
			SaveManager.get_setting(
				"debug_touch",
				false
			)
		)
	)
	touch_debug_changed.emit(debug_touch.button_pressed)
	$SafeArea/Center/Pages/Menu/Play.pressed.connect(show_page.bind(internet))
	$SafeArea/Center/Pages/Menu/Settings.pressed.connect(show_page.bind(settings))
	var quit_button: Button = $SafeArea/Center/Pages/Menu/Quit
	quit_button.visible = not OS.has_feature("mobile") and not OS.has_feature("web")
	quit_button.pressed.connect(func() -> void: quit_requested.emit())
	$SafeArea/Center/Pages/Play/Buttons/Host.pressed.connect(_host)
	$SafeArea/Center/Pages/Play/Buttons/Join.pressed.connect(_join)
	$SafeArea/Center/Pages/Play/Back.pressed.connect(show_page.bind(menu))
	$SafeArea/Center/Pages/Internet/Buttons/Host.pressed.connect(_host_internet)
	$SafeArea/Center/Pages/Internet/Buttons/Join.pressed.connect(_join_internet)
	$SafeArea/Center/Pages/Internet/Local.pressed.connect(show_page.bind(play))
	$SafeArea/Center/Pages/Internet/Back.pressed.connect(_cancel_room_request)
	$SafeArea/Center/Pages/Settings/Back.pressed.connect(show_page.bind(menu))
	debug_touch.toggled.connect(_debug_changed)
	NetworkManager.status_changed.connect(_status_changed)
	SaveManager.setting_changed.connect(_setting_changed)
	room_code_field.text_changed.connect(_normalize_room_code)
	room_code_field.text_submitted.connect(func(_text: String) -> void: _join_internet())
	_status_changed(NetworkManager.status)
	show_page(menu)

func show_page(page: Control) -> void:
	if internet.visible and page != internet: name_field.text = internet_name.text
	if play.visible and page == internet: internet_name.text = name_field.text
	for candidate in [menu, play, internet, settings]:
		candidate.visible = candidate == page
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	_focus_page.call_deferred(page)

func _refresh_connection_buttons() -> void:
	var pending := NetworkManager.internet_request_pending()
	for button in [$SafeArea/Center/Pages/Internet/Buttons/Host, $SafeArea/Center/Pages/Internet/Buttons/Join, $SafeArea/Center/Pages/Internet/Local]:
		button.disabled = pending
	$SafeArea/Center/Pages/Internet/Back.text = "Cancel connection" if pending else "Back"

func _host_internet() -> void:
	_release_keyboard()
	name_field.text = internet_name.text
	_save_preferences()
	NetworkManager.host_internet_room(internet_name.text)

func _join_internet() -> void:
	_release_keyboard()
	name_field.text = internet_name.text
	_save_preferences()
	NetworkManager.join_internet_room(room_code_field.text, internet_name.text)

func _cancel_room_request() -> void:
	NetworkManager.cancel_internet_request()
	show_page(menu)

func _host() -> void:
	_release_keyboard()
	_save_preferences()
	NetworkManager.host_session(int(port_field.value), name_field.text)

func _join() -> void:
	_release_keyboard()
	_save_preferences()
	NetworkManager.join_session(ip_field.text, int(port_field.value), name_field.text)

func _debug_changed(enabled: bool) -> void:
	_save_preferences()
	touch_debug_changed.emit(enabled)

func _setting_changed(key: String, value: Variant) -> void:
	if key == "debug_touch":
		debug_touch.set_pressed_no_signal(bool(value))
		touch_debug_changed.emit(bool(value))
	elif key == "debug_performance": debug_performance.set_pressed_no_signal(bool(value))

func _save_preferences() -> void:
	var clean_name := LobbyPlayer.clean_name(
		name_field.text
	)

	SaveManager.set_profile_name(
		clean_name
	)

	SaveManager.set_setting(
		"debug_touch",
		debug_touch.button_pressed
	)

	preferences.set_value(
		"network",
		"ip",
		ip_field.text.strip_edges()
	)

	preferences.set_value(
		"network",
		"port",
		int(port_field.value)
	)

	preferences.set_value(
		"controls",
		"debug_touch",
		debug_touch.button_pressed
	)

	preferences.save(
		preferences_path
	)

func _status_changed(message: String) -> void:
	status_label.text = "" if message == "Offline" else message
	_refresh_connection_buttons()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel") and not menu.visible:
		handle_back()
		get_viewport().set_input_as_handled()

func handle_back() -> void:
	if not menu.visible:
		NetworkManager.cancel_internet_request()
		show_page(menu)
	else: quit_requested.emit()

func _release_keyboard() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null: focused.release_focus()
	DisplayServer.virtual_keyboard_hide()

func _normalize_room_code(text: String) -> void:
	var clean := text.replace(" ", "").replace("\t", "").replace("\n", "").replace("\r", "").to_upper().left(5)
	if clean == text: return
	room_code_field.text = clean
	room_code_field.caret_column = clean.length()
func _focus_page(page: Control) -> void:
	if is_inside_tree() and is_instance_valid(page) and page.is_visible_in_tree():
		if page == settings:
			settings.get_node("Preferences").focus_first()
		elif OS.has_feature("mobile"):
			# Opening a page should not summon the software keyboard before a tap.
			for button in page.find_children("*", "Button", true, false):
				if button.is_visible_in_tree():
					button.grab_focus()
					break
		else: page.get_child(1).grab_focus()
