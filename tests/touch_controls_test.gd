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
	main.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: touch Player movement, multitouch actions, diagonals, desktop coexistence, visibility, focus cleanup, and landscape layouts.")
	quit(0 if failures == 0 else 1)
