extends Control

signal quit_requested
signal touch_debug_changed(enabled: bool)

@export var preferences_path: String = "user://settings.cfg"
@onready var menu: VBoxContainer = $SafeArea/Center/Pages/Menu
@onready var play: VBoxContainer = $SafeArea/Center/Pages/Play
@onready var settings: VBoxContainer = $SafeArea/Center/Pages/Settings
@onready var name_field: LineEdit = $SafeArea/Center/Pages/Play/Name
@onready var ip_field: LineEdit = $SafeArea/Center/Pages/Play/Address/IP
@onready var port_field: SpinBox = $SafeArea/Center/Pages/Play/Address/Port
@onready var debug_touch: CheckButton = $SafeArea/Center/Pages/Settings/DebugTouch
@onready var status_label: Label = $SafeArea/Center/Pages/Status
var preferences := ConfigFile.new()

func _ready() -> void:
	preferences.load(preferences_path)
	name_field.text = String(preferences.get_value("player", "name", "Player"))
	ip_field.text = String(preferences.get_value("network", "ip", "127.0.0.1"))
	port_field.value = int(preferences.get_value("network", "port", 7000))
	debug_touch.set_pressed_no_signal(bool(preferences.get_value("controls", "debug_touch", false)))
	touch_debug_changed.emit(debug_touch.button_pressed)
	$SafeArea/Center/Pages/Menu/Play.pressed.connect(show_page.bind(play))
	$SafeArea/Center/Pages/Menu/Settings.pressed.connect(show_page.bind(settings))
	var quit_button: Button = $SafeArea/Center/Pages/Menu/Quit
	quit_button.visible = not OS.has_feature("mobile") and not OS.has_feature("web")
	quit_button.pressed.connect(func() -> void: quit_requested.emit())
	$SafeArea/Center/Pages/Play/Buttons/Host.pressed.connect(_host)
	$SafeArea/Center/Pages/Play/Buttons/Join.pressed.connect(_join)
	$SafeArea/Center/Pages/Play/Back.pressed.connect(show_page.bind(menu))
	$SafeArea/Center/Pages/Settings/Back.pressed.connect(show_page.bind(menu))
	debug_touch.toggled.connect(_debug_changed)
	NetworkManager.status_changed.connect(_status_changed)
	_status_changed(NetworkManager.status)
	show_page(menu)

func show_page(page: Control) -> void:
	for candidate in [menu, play, settings]:
		candidate.visible = candidate == page
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	_focus_page.call_deferred(page)

func _host() -> void:
	_save_preferences()
	NetworkManager.host_session(int(port_field.value), name_field.text)

func _join() -> void:
	_save_preferences()
	NetworkManager.join_session(ip_field.text, int(port_field.value), name_field.text)

func _debug_changed(enabled: bool) -> void:
	_save_preferences()
	touch_debug_changed.emit(enabled)

func _save_preferences() -> void:
	preferences.set_value("player", "name", LobbyPlayer.clean_name(name_field.text))
	preferences.set_value("network", "ip", ip_field.text.strip_edges())
	preferences.set_value("network", "port", int(port_field.value))
	preferences.set_value("controls", "debug_touch", debug_touch.button_pressed)
	preferences.save(preferences_path)

func _status_changed(message: String) -> void:
	status_label.text = "" if message == "Offline" else message

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel") and not menu.visible:
		show_page(menu)
		get_viewport().set_input_as_handled()
func _focus_page(page: Control) -> void:
	if is_inside_tree() and is_instance_valid(page) and page.is_visible_in_tree():
		page.get_child(1).grab_focus()
