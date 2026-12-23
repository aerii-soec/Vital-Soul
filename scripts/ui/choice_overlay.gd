extends CanvasLayer

@onready var root: Control = $Root

@onready var mode_label: Label = (
	$Root/SafeArea/Center/Panel/Margin/Scroll/Contents/Mode
)

@onready var prompt_label: Label = (
	$Root/SafeArea/Center/Panel/Margin/Scroll/Contents/Prompt
)

@onready var status_label: Label = (
	$Root/SafeArea/Center/Panel/Margin/Scroll/Contents/Status
)

@onready var options_box: VBoxContainer = (
	$Root/SafeArea/Center/Panel/Margin/Scroll/Contents/Options
)

@onready var vote_status_box: VBoxContainer = (
	$Root/SafeArea/Center/Panel/Margin/Scroll/Contents/VoteStatus
)

var _view: Dictionary = {
	"active": false
}
var _release_gate: bool = true

func _process(_delta: float) -> void:
	if not _release_gate: return
	for action in ["interact", "action", "ui_accept", "cancel", "pause"]:
		if Input.is_action_pressed(action): return
	_release_gate = false
	set_process(false)

func _resize() -> void:
	var safe: MarginContainer = $Root/SafeArea
	var width := safe.size.x - safe.get_theme_constant("margin_left") - safe.get_theme_constant("margin_right")
	var height := safe.size.y - safe.get_theme_constant("margin_top") - safe.get_theme_constant("margin_bottom")
	$Root/SafeArea/Center/Panel.custom_minimum_size.x = minf(540, maxf(200, width))
	$Root/SafeArea/Center/Panel/Margin/Scroll.custom_minimum_size.y = minf(270, maxf(100, height - 32))

func _unhandled_input(event: InputEvent) -> void:
	if not root.visible or _release_gate: return
	if event.is_action_pressed("interact") or event.is_action_pressed("action"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button and focused.get_parent() == options_box and not focused.disabled:
			focused.pressed.emit()
		get_viewport().set_input_as_handled()


func _ready() -> void:
	$Root/SafeArea.safe_area_changed.connect(_resize.call_deferred)
	set_process(false)
	set_process_unhandled_input(false)
	get_viewport().size_changed.connect(_resize)
	_resize.call_deferred()
	ChoiceManager.presentation_changed.connect(
		_present
	)

	_present(
		ChoiceManager.current_view()
	)


func _present(view: Dictionary) -> void:
	if view == _view: return
	_view = view
	set_process(bool(view.get("active", false)) and bool(view.get("can_vote", false)))
	set_process_unhandled_input(bool(view.get("active", false)))
	_release_gate = true

	root.visible = view.get(
		"active",
		false
	)

	_clear_box(options_box)
	_clear_box(vote_status_box)

	if not root.visible:
		var focused := (
			get_viewport().gui_get_focus_owner()
		)

		if (
			focused != null
			and root.is_ancestor_of(focused)
		):
			focused.release_focus()

		return

	var mode := String(
		view.get("mode", "")
	)

	match mode:
		"individual":
			mode_label.text = "PRIVATE CHOICE"

		"majority":
			mode_label.text = "PARTY VOTE"

		"unanimous":
			mode_label.text = "UNANIMOUS DECISION"

		_:
			mode_label.text = "CHOICE"

	prompt_label.text = String(
		view.get("prompt", "")
	)

	status_label.text = String(
		view.get("status", "")
	)

	var can_vote := bool(
		view.get("can_vote", false)
	)

	for option in view.get("options", []):
		var button := Button.new()
		button.add_to_group("semantic_audio")

		button.text = String(
			option.get("text", "Choice")
		)

		button.custom_minimum_size.y = 52
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

		button.add_theme_font_size_override(
			"font_size",
			18
		)

		button.disabled = not can_vote

		var option_id := String(
			option.get("id", "")
		)

		button.pressed.connect(
			_choose.bind(option_id)
		)

		options_box.add_child(button)

	# Private choice does not need to show
	# everybody else's status.
	if mode != "individual":
		for participant in view.get(
			"vote_status",
			[]
		):
			var label := Label.new()
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

			var voted := bool(
				participant.get(
					"voted",
					false
				)
			)

			label.text = "%s  %s" % [
				String(
					participant.get(
						"name",
						"Player"
					)
				),
				"✓ Voted"
				if voted
				else "… Waiting"
			]

			if participant.has("answer"): label.text = "%s  %s" % [participant.name, participant.answer]
			vote_status_box.add_child(
				label
			)

	if not can_vote:
		if status_label.text.is_empty():
			status_label.text = (
				"Waiting for the other players..."
			)

	if (
		can_vote
		and options_box.get_child_count() > 0
	):
		options_box.get_child(0).grab_focus.call_deferred()


func _choose(option_id: String) -> void:
	if _release_gate: return
	if not _view.get(
		"active",
		false
	):
		return

	if not _view.get(
		"can_vote",
		false
	):
		return

	AudioManager.play_event(&"choice_select")
	ChoiceManager.submit(option_id)


func _clear_box(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
