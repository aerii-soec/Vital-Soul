extends SceneTree
## Real Area2D detection with renamed/nested objects and generic handler dispatch.

var failures: int = 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func settle() -> void:
	await physics_frame
	await physics_frame
	await physics_frame
	await process_frame

func run_checks() -> void:
	var room: Node2D = load("res://scenes/world/room.tscn").instantiate()
	var objects: Node = room.get_node("Objects")
	var lever: Node2D = load("res://scenes/world/objects/switch.tscn").instantiate()
	lever.name = "AnyLeverName"
	lever.interaction_id = &"lever_id"
	lever.position = Vector2(225, 180)
	var gate: Node2D = load("res://scenes/world/objects/door.tscn").instantiate()
	gate.name = "AnyGateName"
	gate.interaction_id = &"gate_id"
	gate.position = Vector2(270, 180)
	lever.linked_state_paths.append(NodePath("../AnyGateName"))
	gate.linked_state_paths.append(NodePath("../AnyLeverName"))
	objects.add_child(lever)
	objects.add_child(gate)
	var nested := Node2D.new()
	nested.name = "Scenery"
	objects.add_child(nested)
	var sign: Node2D = load("res://scenes/world/objects/sign.tscn").instantiate()
	sign.name = "Placard"
	sign.interaction_id = &"notes_id"
	sign.position = Vector2(225, 180)
	nested.add_child(sign)
	var actor: CharacterBody2D = load("res://scenes/player/player.tscn").instantiate()
	actor.position = Vector2(200, 180)
	actor.last_facing_direction = Vector2.RIGHT
	actor.set_physics_process(false)
	room.add_child(actor)
	root.add_child(room)
	actor._update_facing_visuals()
	var feedback: Node = load("res://scenes/ui/interaction_feedback.tscn").instantiate()
	root.add_child(feedback)
	await settle()
	var interactor: Node = actor.get_node("Interactor")
	lever.target_priority = 2
	interactor.refresh_target()
	check(interactor.current_target == lever, "Priority selection failed")
	check(actor.get_node("InteractionIndicator").visible, "Nearby interaction indicator missing")
	check(room.get_interactable(&"notes_id") == sign, "Nested/renamed sign was not registered")
	interactor.try_interact()
	check(gate.active and lever.active and gate.revision == 1 and lever.revision == 1, "Generic offline linked transaction failed")
	sign.target_priority = 3
	interactor.refresh_target()
	check(interactor.current_target == sign, "Higher-priority target was not selected")
	interactor.try_interact()
	check(feedback.panel.visible, "Sign did not display its local text")
	check(actor.input_source.is_input_blocked(), "Sign panel did not block only local input")
	feedback.close_message()
	await settle()
	sign.enabled = false
	interactor.refresh_target()
	check(interactor.current_target == lever, "Disabled target was still selected")
	actor.position = Vector2(400, 220)
	await settle()
	interactor.refresh_target()
	check(interactor.current_target == null and not actor.get_node("InteractionIndicator").visible, "Leaving the area kept a target/indicator")
	# An occluding body prevents both targeting and reach validation.
	actor.position = Vector2(200, 180)
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(4, 32)
	shape.shape = rectangle
	wall.add_child(shape)
	wall.position = Vector2(212, 180)
	room.add_child(wall)
	await settle()
	check(not interactor.can_reach(lever), "Interaction ignored line-of-sight collision")
	wall.queue_free()
	await settle()
	sign.enabled = true
	interactor.refresh_target()
	check(interactor.current_target == sign, "Re-enabled sign was not discovered")
	sign.queue_free()
	await settle()
	check(room.get_interactable(&"notes_id") == null, "Freed interactable remained registered")
	check(interactor.current_target == lever, "Freed target did not select the next eligible object")
	room.queue_free()
	feedback.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: Area2D discovery, priorities, indicator lifecycle, nested/renamed objects, generic links, sign feedback and occlusion.")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(0 if failures == 0 else 1)
