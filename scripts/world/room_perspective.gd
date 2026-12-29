extends Node2D
## Render an authored 640x360 room as a stage. Never transform gameplay nodes:
## the physics server, interactions and replication all use unprojected feet.
const FLOOR_SHADER := preload("res://scripts/world/room_floor.gdshader")
const SHADOWS := preload("res://scripts/world/room_shadows.gd")
const TOP := 76.0
const BOTTOM := 296.0
const FAR := 0.76
const NEAR := 1.03
const GROUND_Z := -3

var _actors: Array[Node2D] = []
var _labels: Dictionary[Node2D, Array] = {}
var _shadows := SHADOWS.new()
var _focus := 320.0
var _floor := ShaderMaterial.new()

func _ready() -> void:
	z_index = GROUND_Z + 1
	_floor.shader = FLOOR_SHADER
	_floor.set_shader_parameter("plane", Vector4(TOP, BOTTOM, FAR, NEAR))
	_floor.set_shader_parameter("void_color", RenderingServer.get_default_clear_color())
	material = _floor
	_shadows.z_as_relative = false
	_shadows.z_index = GROUND_Z
	add_child(_shadows)
	var room := get_parent()
	room._fx.z_index = GROUND_Z
	_watch(room.get_node("Objects"))
	var puzzle := room.get_node_or_null("Objects/Puzzle")
	if puzzle != null:
		for key in ["Status", "Instructions"]:
			var label := puzzle.get_node_or_null(key) as Label
			if label != null:
				label.position.y = 0.0 if key == "Status" else 52.0
				label.z_index = 100
	for node in room.get_children():
		if node is PlayerController:
			_track(node)
		elif node is Sprite2D and node.name.begins_with("WallPier"):
			node.z_index = -1
			_track(node)
	var players := room.get_node_or_null("../../Players")
	if players != null:
		_watch(players)
	# After movement, tweens and remote interpolation, before the canvas is drawn.
	RenderingServer.frame_pre_draw.connect(_project_actors)

func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_project_actors):
		RenderingServer.frame_pre_draw.disconnect(_project_actors)
	for actor in _actors.duplicate():
		if is_instance_valid(actor):
			_untrack(actor)

func _watch(container: Node) -> void:
	container.child_entered_tree.connect(_track)
	for node in container.get_children():
		_track(node)

func _track(node: Node) -> void:
	if not node is Node2D or node.z_index <= GROUND_Z:
		return
	# Floor-sized collision art and paths drawn in room space go through the
	# same perspective pass as the tiles. Nested puzzle actors stay upright.
	if node is StaticBody2D:
		node.z_index = GROUND_Z
	elif node.position == Vector2.ZERO and not (node is Interactable or node is PlayerController):
		if node.has_method("_draw"):
			node.z_index = GROUND_Z
			for child in node.get_children():
				if child is CanvasItem:
					child.z_as_relative = false
		_watch(node)
	else:
		_actors.append(node)
		_labels[node as Node2D] = node.find_children("*", "Label", false, false)
		node.tree_exiting.connect(_untrack.bind(node), CONNECT_ONE_SHOT)
		_shadows.track(node)

func _untrack(actor: Node2D) -> void:
	_actors.erase(actor)
	for label in _labels.get(actor, []):
		if is_instance_valid(label):
			RenderingServer.canvas_item_set_transform(label.get_canvas_item(), label.get_transform())
	_labels.erase(actor)
	_shadows.untrack(actor)
	RenderingServer.canvas_item_set_transform(actor.get_canvas_item(), actor.transform)

func _process(delta: float) -> void:
	for actor in _actors:
		if actor is PlayerController and actor.peer_id == multiplayer.get_unique_id():
			var x := to_local(actor.animated_sprite.global_position).x
			var target := 320.0 + clampf(x - 320.0, -280.0, 280.0) * 0.16
			_focus = lerpf(_focus, target, 1.0 - exp(-6.0 * delta))
			break
	_floor.set_shader_parameter("focus_x", _focus)

func project_feet(feet: Vector2) -> Transform2D:
	var depth := inverse_lerp(40.0, 320.0, feet.y)
	var size := 1.0 / lerpf(1.0 / FAR, 1.0 / NEAR, depth)
	var point := Vector2(_focus + (feet.x - _focus) * size, lerpf(TOP, BOTTOM, depth * size / NEAR))
	return Transform2D(Vector2.RIGHT * size, Vector2.DOWN * size, point)

func _project_actors() -> void:
	if not is_visible_in_tree(): return
	for actor in _actors:
		var parent := actor.get_parent() as Node2D
		var local := global_transform.affine_inverse() * parent.global_transform
		var pose := local * actor.transform
		var feet := pose.origin
		if actor is PlayerController:
			feet = pose * actor.animated_sprite.position
		pose.origin -= feet
		var projected := local.affine_inverse() * project_feet(feet) * pose
		RenderingServer.canvas_item_set_transform(actor.get_canvas_item(), projected)
		# Keep small pixel fonts at native resolution, centered on their anchor.
		for label: Label in _labels[actor]:
			if not is_instance_valid(label) or not label.is_visible_in_tree(): continue
			var text_pose := projected * label.get_transform()
			var center := text_pose * (label.size * 0.5)
			if actor is PlayerController:
				var sprite: AnimatedSprite2D = actor.animated_sprite
				var height := 2.0 - 2.0 * sprite.offset.y
				center = projected * (sprite.position - Vector2(0, height))
				center.y -= 10.0 if label == actor.name_label else 27.0
				center.x = clampf(center.x, label.size.x * 0.5, 640.0 - label.size.x * 0.5)
			text_pose = actor.transform * label.get_transform()
			text_pose.origin = (center - text_pose.basis_xform(label.size * 0.5)).round()
			RenderingServer.canvas_item_set_transform(label.get_canvas_item(), projected.affine_inverse() * text_pose)

func _draw() -> void:
	# Leave the status strip underneath the floor at its authored resolution.
	draw_rect(Rect2(0, 0, 640, 320), Color.WHITE)
