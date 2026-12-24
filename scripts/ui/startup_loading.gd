extends "res://scripts/ui/title_stage.gd"
## Load the game composition asynchronously and retain the existing retry flow.
const DESTINATION := "res://scenes/main.tscn"
const Status := preload("res://scripts/battle/battle_status.gd")

@export_range(0.0, 5.0) var minimum_display_seconds: float = 0.35
var _elapsed: float = 0.0
var _progress: float = 0.0
var _failed: bool = false
var _leaving: bool = false

func _ready() -> void:
	super()
	AudioManager.show_menu()
	_start_loading()

func _start_loading() -> void:
	_elapsed = 0.0
	_progress = 0.0
	_failed = ResourceLoader.load_threaded_request(DESTINATION, "PackedScene") != OK

func _input(event: InputEvent) -> void:
	if not _failed or _leaving: return
	if event.is_action_pressed("ui_accept") or (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		_start_loading()

func _process(delta: float) -> void:
	super(delta)
	_elapsed += delta
	if not _failed and not _leaving:
		var values: Array = []
		var status := ResourceLoader.load_threaded_get_status(DESTINATION, values)
		if not values.is_empty():
			_progress = clampf(float(values[0]), _progress, 1.0)
		if status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			if status == ResourceLoader.THREAD_LOAD_FAILED:
				ResourceLoader.load_threaded_get(DESTINATION)
			_failed = true
		elif status == ResourceLoader.THREAD_LOAD_LOADED and _elapsed >= minimum_display_seconds:
			_progress = 1.0
			_leaving = true
			_enter_menu.call_deferred()

func _enter_menu() -> void:
	var scene := ResourceLoader.load_threaded_get(DESTINATION) as PackedScene
	if scene == null or get_tree().change_scene_to_packed(scene) != OK:
		_failed = true
		_leaving = false

func _draw() -> void:
	super()
	var panel := panel_rect()
	UI.draw_frame(self, panel, "dialogue")
	heading(self, Rect2(panel.position + Vector2(13, 9), Vector2(panel.size.x - 26, 22)),
			"LOAD FAILED" if _failed else "LOADING", "BY AERII", true)
	var start := panel.position + Vector2(20, 62)
	var width := panel.size.x - 40
	if _failed:
		var prompt := "Tap or press Enter to retry"
		UI.caption(self, prompt, start + Vector2(roundf((width - UI.text_width(prompt)) / 2), 0), UI.PAPER)
	else:
		var bar := width - 59
		Status.gauge(self, start - Vector2(0, 3), bar, _progress, UI.GOLD)
		var label := "%d%%" % floori(_progress * 100)
		UI.caption(self, label, start + Vector2(width - UI.text_width(label), 0), UI.PAPER)
