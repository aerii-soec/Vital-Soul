extends Node
## Client-side visual interpolation; replicated body/collision position stays exact.

class MotionSample:
	var time: float
	var position: Vector2
	func _init(at_time: float, at_position: Vector2) -> void:
		time = at_time
		position = at_position

@export_range(0.02, 0.25, 0.01) var interpolation_delay: float = 0.1
@export var snap_distance: float = 96.0
@onready var player: PlayerController = get_parent()
@onready var synchronizer: MultiplayerSynchronizer = player.get_node("StateSynchronizer")
@onready var _sprite: Node2D = player.get_node("AnimatedSprite2D")
@onready var _label: Control = player.get_node("NameLabel")
@onready var _indicator: Control = player.get_node("InteractionIndicator")
var _lead := Vector2.ZERO
var rendered_position := Vector2.ZERO
var _samples: Array[MotionSample] = []
var _sprite_origin: Vector2
var _label_origin: Vector2
var _indicator_origin: Vector2

func _ready() -> void:
	_sprite_origin = _sprite.position
	_label_origin = _label.position
	_indicator_origin = _indicator.position
	rendered_position = player.global_position
	if multiplayer.is_server():
		set_process(false)
		return
	synchronizer.synchronized.connect(_capture_snapshot)
	_capture_snapshot()

# Called from the local input adapter in the physics tick. Limit prediction
# to a few pixels, test walls, and ease back on release or direction change.
func predict_local_input(movement: Vector2, delta: float) -> void:
	var target := movement.limit_length(1.0) * minf(4.0, player.movement_speed * 0.04)
	_lead = _lead.move_toward(target, player.movement_speed * delta)
	if not _lead.is_zero_approx() and player.test_move(player.global_transform, _lead):
		_lead = Vector2.ZERO

func _capture_snapshot() -> void:
	var now := Time.get_ticks_usec() / 1000000.0
	if rendered_position.distance_to(player.global_position) > snap_distance:
		_lead = Vector2.ZERO
		_samples.clear()
		rendered_position = player.global_position
	# Only confirmed travel counts. Local prediction can move against a wall.
	AudioManager.footsteps(player, player.global_position, player.movement_state)
	_samples.append(MotionSample.new(now, player.global_position))
	while _samples.size() > 12:
		_samples.pop_front()

func _process(_delta: float) -> void:
	if _samples.is_empty():
		return
	# Local players already wait for the host round trip. Smooth over one
	# replication interval, keeping the larger jitter buffer for teammates.
	var delay := interpolation_delay
	if player.peer_id == multiplayer.get_unique_id():
		delay = minf(delay, synchronizer.replication_interval)
	var render_time := Time.get_ticks_usec() / 1000000.0 - delay
	while _samples.size() > 2 and _samples[1].time <= render_time:
		_samples.pop_front()
	if _samples.size() == 1:
		rendered_position = _samples[0].position
	else:
		var first := _samples[0]
		var second := _samples[1]
		var fraction := clampf((render_time - first.time) / maxf(second.time - first.time, 0.0001), 0.0, 1.0)
		rendered_position = first.position.lerp(second.position, fraction)
	if Time.get_ticks_usec() / 1000000.0 - _samples.back().time < 0.15:
		rendered_position += _lead
	# Offset visuals only. Never write interpolated values into synced properties.
	var offset := player.to_local(rendered_position)
	_sprite.position = _sprite_origin + offset
	_label.position = _label_origin + offset
	_indicator.position = _indicator_origin + offset
	player.refresh_replica_visuals()

func get_render_position() -> Vector2:
	return player.global_position if multiplayer.is_server() else rendered_position

func reset_after_teleport() -> void:
	AudioManager.footsteps(player, player.global_position, false)
	_lead = Vector2.ZERO
	_samples.clear()
	rendered_position = player.global_position
	_sprite.position = _sprite_origin
	_label.position = _label_origin
	_indicator.position = _indicator_origin
	if not multiplayer.is_server(): _capture_snapshot()

