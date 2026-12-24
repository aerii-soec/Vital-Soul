extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run_checks() -> void:
	root.size = Vector2i(640, 360)
	var save := root.get_node("SaveManager")
	var original: Dictionary = save.get_profile()["settings"].duplicate()
	save.set_setting("debug_touch", false)
	save.set_setting("mobile_control_type", "joystick")
	save.set_setting("mobile_control_side", "left")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.open_offline_test_room()
	var overlay: CanvasLayer = main.get_node("TouchControls")
	var runtime: CanvasLayer = main.get_node("MobileRuntime")
	var player: CharacterBody2D = main.get_node("World/TestRoom/Player")
	await process_frame
	await physics_frame
	check(not overlay.controls.visible, "Controls should be hidden on desktop by default")
	overlay.debug_show_controls = true
	await process_frame
	check(overlay.controls.visible, "Debug option did not show controls")
	var center: Vector2 = overlay.joystick.global_position + overlay.joystick.size * 0.5
	var origin := player.position
	touch(0, center, true)
	drag(0, center + Vector2(44, 0))
	await process_frame
	await physics_frame
	await physics_frame
	check(player.position.x > origin.x, "Touch joystick did not move the real Player")
	check(player.velocity.x > 0.0, "Touch joystick has no horizontal velocity")
	check(player.animated_sprite.animation == &"walk_right", "Touch movement animation incorrect")
	# A second thumb can press buttons while the first thumb keeps moving.
	touch(1, overlay.interact_button.position, true)
	await process_frame
	check(Input.is_action_pressed("interact"), "Interact touch did not press shared action")
	check(overlay.get_movement_vector().x > 0.0, "Second finger stole the joystick")
	touch(1, overlay.interact_button.position, false)
	await process_frame
	check(not Input.is_action_pressed("interact"), "Interact action stuck after release")
	touch(2, overlay.action_button.position, true)
	await process_frame
	check(Input.is_action_pressed("action"), "Button did not trigger action")
	touch(2, overlay.action_button.position, false)
	await process_frame
	check(not Input.is_action_pressed("action"), "Button did not release action")
	# Opening the local pause menu releases all held actions and fingers.
	var menu: Button = main.get_node("NetworkPanel/Root/SafeArea/Layout/Top/Menu")
	check(menu.is_visible_in_tree() and not overlay.pause_button.visible, "The HUD owns the menu action")
	menu.pressed.emit()
	await process_frame
	check(paused and runtime.root.visible, "Menu opens the solo pause screen")
	check(not Input.is_action_pressed("pause"), "Menu clears held Pause")
	check(overlay.get_movement_vector().is_zero_approx(), "Pause releases movement")
	touch(0, center, false)
	runtime.resume_button.pressed.emit()
	await process_frame
	check(not paused and overlay.controls.visible, "Resume restores exploration controls")
	touch(0, center, true)
	drag(0, center + Vector2(100, -100))
	await process_frame
	check(is_equal_approx(overlay.get_movement_vector().length(), 1.0), "Diagonal joystick not clamped")
	# Holding a desktop action survives lifting the joystick thumb.
	Input.action_press("move_left")
	touch(0, center, false)
	await process_frame
	await physics_frame
	await physics_frame
	check(Input.is_action_pressed("move_left"), "Joystick release cleared keyboard action")
	check(player.velocity.x < 0.0, "Desktop movement stopped working after touch release")
	Input.action_release("move_left")
	await physics_frame
	await physics_frame
	check(player.velocity.is_zero_approx(), "Player kept moving after release")
	# Hide and focus loss must release captured touches and buttons.
	touch(0, center + Vector2(30, 0), true)
	touch(1, overlay.interact_button.position, true)
	await process_frame
	overlay.debug_show_controls = false
	await process_frame
	check(overlay.get_movement_vector().is_zero_approx(), "Hiding left joystick active")
	check(not Input.is_action_pressed("interact"), "Hiding left button action active")
	touch(0, center, false)
	touch(1, overlay.interact_button.position, false)
	overlay.debug_show_controls = true
	await process_frame
	touch(0, center + Vector2(30, 0), true)
	await process_frame
	root.focus_exited.emit()
	check(overlay.get_movement_vector().is_zero_approx(), "Focus loss left joystick active")
	touch(0, center, false)
	root.focus_entered.emit()
	check(runtime.root.visible, "Interrupted game waits for resume")
	runtime.resume_button.pressed.emit()
	await process_frame
	# Cancellation must also release the joystick.
	touch(4, center + Vector2(30, 0), true)
	var canceled := InputEventScreenTouch.new()
	canceled.index = 4
	canceled.position = center
	canceled.canceled = true
	canceled.pressed = false
	Input.parse_input_event(canceled)
	Input.flush_buffered_events()
	check(overlay.get_movement_vector().is_zero_approx(), "Canceled finger left movement active")
	# Mouse debug works without changing project-wide touch emulation settings.
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = center + Vector2(40, 0)
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()
	check(overlay.get_movement_vector().x > 0.0, "Mouse debug joystick did not move")
	mouse = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = false
	mouse.position = center
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()
	check(overlay.get_movement_vector().is_zero_approx(), "Mouse debug joystick did not release")
	# Use the actual pause preference and drive the shared touch surface.
	var selector: OptionButton = runtime.preferences._widgets.mobile_control_type
	selector.item_selected.emit(1)
	check(overlay.joystick.pad_mode and selector.selected == 1, "Pad selection was not applied")
	for side in ["left", "right"]:
		save.set_setting("mobile_control_side", side)
		await process_frame
		var box: Rect2 = overlay.joystick.get_global_rect()
		var middle := box.get_center()
		check((middle.x < overlay.controls.size.x * 0.5) == (side == "left"), "Pad on incorrect side")
		touch(7, middle, true)
		check(overlay.get_movement_vector() == Vector2.ZERO, "Pad center should rest")
		for axis: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			drag(7, middle + axis * box.size.x * 0.34 + axis.orthogonal() * 4)
			await physics_frame
			await physics_frame
			check(overlay.get_movement_vector() == axis and player.velocity.normalized() == axis, "Pad axis " + str(axis))
		touch(8, overlay.interact_button.position, true)
		check(Input.is_action_pressed("interact") and overlay.get_movement_vector() == Vector2.LEFT, "Pad plus interact")
		touch(8, overlay.interact_button.position, false)
		drag(7, middle)
		check(overlay.get_movement_vector() == Vector2.ZERO, "Pad center drag stuck")
		touch(7, middle, false)
		touch(9, middle + Vector2(0, -39), true)
		check(overlay.get_movement_vector() == Vector2.UP, "Pad press from rest")
		touch(9, middle, false)
		check(overlay.get_movement_vector() == Vector2.ZERO, "Pad release stuck")
	touch(7, overlay.joystick.get_global_rect().get_center() + Vector2.RIGHT * 35, true)
	selector.item_selected.emit(0)
	check(not overlay.joystick.pad_mode and overlay.joystick.touch_index == -1 and overlay.get_movement_vector().is_zero_approx(), "Type switch retained touch")
	touch(7, center, false)
	save.set_setting("mobile_control_side", "left")
	# Resize the viewport to representative landscape aspect ratios.
	for resolution in [Vector2i(640, 360), Vector2i(800, 360), Vector2i(640, 480)]:
		root.size = resolution
		await process_frame
		await process_frame
		var bounds := Rect2(Vector2.ZERO, overlay.controls.size)
		check(bounds.encloses(Rect2(overlay.joystick.position, overlay.joystick.size)), "Joystick outside viewport")
		for button in [overlay.interact_button, overlay.action_button, overlay.pause_button]:
			var radius: float = button.shape.radius
			check(bounds.encloses(Rect2(button.position - Vector2.ONE * radius, Vector2.ONE * radius * 2)), "Button outside viewport")
		check(overlay.interact_button.position.x > overlay.action_button.position.x, "Action is not beside Interact")
	for key in ["debug_touch", "mobile_control_type", "mobile_control_side"]:
		save.set_setting(key, original.get(key, save.SETTING_DEFAULTS[key]))
	main.queue_free()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if failures == 0:
		print("PASS: touch Player movement, multitouch actions, diagonals, desktop coexistence, visibility, focus cleanup, and landscape layouts.")
	quit(0 if failures == 0 else 1)
