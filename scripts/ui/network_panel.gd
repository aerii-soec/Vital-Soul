extends CanvasLayer
## Exploration presentation only. Save/Load/Return use the existing local menu.
signal return_to_menu # Retained composition API; HUD now opens the local menu.
@onready var location_panel: PanelContainer = $Root/SafeArea/Layout/Top/Location
@onready var location_label: Label = $Root/SafeArea/Layout/Top/Location/Label
@onready var location_expiry: Timer = $LocationExpiry
var _controls_timer: Timer
var _room_instance: int = 0
func _ready() -> void:
	$Root.theme = MidnightUI.skin()
	$Root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	location_panel.custom_minimum_size.y = 30
	location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	location_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	location_label.add_theme_color_override("font_color", MidnightUI.GOLD)
	_controls_timer = Timer.new()
	_controls_timer.wait_time = 0.25
	_controls_timer.timeout.connect(_refresh_controls)
	add_child(_controls_timer)
	visibility_changed.connect(_sync_visibility)
	$Root/SafeArea/Layout/Top/Menu.pressed.connect(func() -> void: get_tree().call_group("local_input_gate", "open_menu"))
	location_expiry.timeout.connect(location_panel.hide)
	SaveManager.campaign_loaded.connect(_loaded)
	get_viewport().size_changed.connect(_fit_location)
	$Root/SafeArea.safe_area_changed.connect(_fit_location.call_deferred)
	_sync_visibility()
func _sync_visibility() -> void:
	if visible:
		_refresh_controls()
		_controls_timer.start()
	else:
		_controls_timer.stop()
		location_expiry.stop()
		location_panel.hide()
		_room_instance = 0
func _loaded() -> void:
	_room_instance = 0
	if visible: _refresh_controls()
func _refresh_controls() -> void:
	var room: RoomController
	var world := get_tree().get_first_node_in_group("active_game_world")
	if is_instance_valid(world): room = world.get("current_room")
	else:
		var navigation := get_tree().get_first_node_in_group("gameplay_navigation")
		if navigation != null:
			var container := navigation.get_node("World")
			if container.get_child_count() > 0 and container.get_child(0) is RoomController: room = container.get_child(0)
	if not is_instance_valid(room) or room.get_instance_id() == _room_instance: return
	_room_instance = room.get_instance_id()
	var source := room.get_node_or_null("RoomTitle") as Label
	location_label.text = source.text if source != null else String(room.room_id).capitalize()
	# Pulse rooms include the same location in their persistent puzzle plaque.
	if room.has_node("Objects/Puzzle/PuzzlePlaque"):
		location_expiry.stop()
		location_panel.hide()
		return
	_fit_location()
	location_panel.show()
	location_expiry.start()

func _fit_location() -> void:
	var safe: MarginContainer = $Root/SafeArea
	var available := safe.size.x - safe.get_theme_constant("margin_left") - safe.get_theme_constant("margin_right") - 100
	var font := location_label.get_theme_font("font")
	var text_width := font.get_string_size(location_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, location_label.get_theme_font_size("font_size")).x
	location_panel.custom_minimum_size.x = maxf(0, minf(ceilf(text_width) + 24, available))
