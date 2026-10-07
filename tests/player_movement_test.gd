extends SceneTree
## Exercises the real player and room through physics frames.

var failures: int = 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func run_checks() -> void:
	var room: Node2D = load("res://scenes/world/test_room.tscn").instantiate()
	root.add_child(room)
	var player: CharacterBody2D = room.get_node("Player")
	player.set_physics_process(false)
	await physics_frame
	await physics_frame
	var origin: Vector2 = player.position
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT,
		Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		player.position = origin
		await physics_frame
		player.apply_movement(direction)
		check(is_equal_approx(player.velocity.length(), player.movement_speed), "Unequal speed: " + str(direction))
		check(player.position.distance_to(origin) > 0.0, "Player did not move: " + str(direction))
		check(player.animated_sprite.animation.begins_with("walk_"), "Missing walk state")
		var facing: Vector2 = player.last_facing_direction
		var animation: StringName = player.facing_animation
		await physics_frame
		player.apply_movement(Vector2.ZERO)
		check(player.velocity == Vector2.ZERO, "Idle velocity did not stop")
		check(player.last_facing_direction == facing, "Idle lost facing")
		check(player.animated_sprite.animation == StringName("idle_" + String(animation)), "Incorrect idle animation")
	player.position = origin
	await physics_frame
	player.apply_movement(Vector2(0.5, 0.0))
	check(is_equal_approx(player.velocity.length(), player.movement_speed * 0.5), "Analog magnitude lost")
	for direction in ["up", "down", "left", "right"]:
		for state in ["idle", "walk"]:
			check(player.animated_sprite.sprite_frames.has_animation(state + "_" + direction), "Missing directional animation")
	Input.action_press("move_right")
	Input.action_press("move_down")
	check(is_equal_approx(player.input_source.get_movement_vector().length(), 1.0), "Local input diagonal not normalized")
	Input.action_release("move_right")
	Input.action_release("move_down")
	for action in ["move_up", "move_down", "move_left", "move_right"]:
		var keyboard := false
		var gamepad := false
		for event in InputMap.action_get_events(action):
			keyboard = keyboard or event is InputEventKey
			gamepad = gamepad or event is InputEventJoypadButton or event is InputEventJoypadMotion
		check(keyboard and gamepad, "Missing keyboard/gamepad binding: " + action)
	player.position = Vector2(320, 65)
	await physics_frame
	for frame in range(30):
		await physics_frame
		player.apply_movement(Vector2.UP)
	check(player.position.y >= 59.9, "Player crossed the top wall")
	check(player.get_slide_collision_count() > 0, "Wall collision was not detected")
	check(player.interaction_area.position.y < 0, "Interaction area did not face up")
	room.queue_free()
	if failures == 0:
		print("PASS: eight directions, equal diagonal speed, analog magnitude, idle facing, animation states, local input, bindings, and wall collision.")
	quit(0 if failures == 0 else 1)
