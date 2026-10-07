extends SceneTree
## Regression: foot contact must not turn another Player into a moving floor.

var failures: int = 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func run_checks() -> void:
	for scene_path in ["res://scenes/player/player.tscn", "res://scenes/player/network_player.tscn"]:
		var scene: PackedScene = load(scene_path)
		var lower: CharacterBody2D = scene.instantiate()
		var upper: CharacterBody2D = scene.instantiate()
		# Drive the exact controller manually, as the host does for network Players.
		for player in [lower, upper]:
			player.external_movement_driver = true
			var network_input: Node = player.get_node_or_null("NetworkInput")
			if network_input != null:
				network_input.process_mode = Node.PROCESS_MODE_DISABLED
		lower.position = Vector2(320, 188.2)
		upper.position = Vector2(320, 180)
		root.add_child(lower)
		root.add_child(upper)
		await physics_frame
		await physics_frame
		# Establish a collision beneath the upper Player's feet.
		upper.apply_movement(Vector2.DOWN)
		check(upper.get_slide_collision_count() > 0, "Bottom collision not established: " + scene_path)
		var origin := upper.position
		for frame in range(12):
			await physics_frame
			lower.apply_movement(Vector2.RIGHT)
			upper.apply_movement(Vector2.ZERO)
		var displacement := upper.position.distance_to(origin)
		print(scene_path, ": idle displacement after bottom contact = ", displacement)
		check(displacement < 0.2, "Idle Player was carried after bottom collision: " + scene_path)
		check(upper.velocity.is_zero_approx(), "Player inherited platform velocity: " + scene_path)
		# Player bodies must still block each other, including from below.
		lower.position = Vector2(320, 196)
		upper.position = Vector2(320, 180)
		await physics_frame
		for frame in range(20):
			await physics_frame
			lower.apply_movement(Vector2.UP)
			upper.apply_movement(Vector2.ZERO)
		check(lower.position.y - upper.position.y >= 7.9, "Player passed through another Player: " + scene_path)
		check(upper.position.distance_to(Vector2(320, 180)) < 1.0, "Collision pushed idle Player: " + scene_path)
		# Allow subpixel contact recovery, but sustained contact must not drag.
		var resting_position := upper.position
		for frame in range(30):
			await physics_frame
			lower.apply_movement(Vector2.UP)
			upper.apply_movement(Vector2.ZERO)
		check(upper.position.distance_to(resting_position) < 0.2, "Sustained contact dragged the idle Player: " + scene_path)
		lower.queue_free()
		upper.queue_free()
		await process_frame
	if failures == 0:
		print("PASS: bottom contact does not carry idle Players; player blocking remains intact for offline and network scenes.")
	quit(0 if failures == 0 else 1)