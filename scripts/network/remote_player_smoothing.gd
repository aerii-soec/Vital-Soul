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
var rendered_position := Vector2.ZERO
var _samples: Array[MotionSample] = []
var _sprite_origin: Vector2
var _label_origin: Vector2
var _indicator_origin: Vector2

func _ready() -> void:
	_sprite_origin = player.get_node("AnimatedSprite2D").position
	_label_origin = player.get_node("NameLabel").position
	_indicator_origin = player.get_node("InteractionIndicator").position
	rendered_position = player.global_position
	if multiplayer.is_server():
		set_process(false)
		return
	synchronizer.synchronized.connect(_capture_snapshot)
	_capture_snapshot()

func _capture_snapshot() -> void:
	var now := Time.get_ticks_usec() / 1000000.0
	if rendered_position.distance_to(player.global_position) > snap_distance:
		_samples.clear()
		rendered_position = player.global_position
	_samples.append(MotionSample.new(now, player.global_position))
	while _samples.size() > 12:
		_samples.pop_front()

func _process(_delta: float) -> void:
	if _samples.is_empty():
		return
	var render_time := Time.get_ticks_usec() / 1000000.0 - interpolation_delay
	while _samples.size() > 2 and _samples[1].time <= render_time:
		_samples.pop_front()
	if _samples.size() == 1:
		rendered_position = _samples[0].position
	else:
		var first := _samples[0]
		var second := _samples[1]
		var fraction := clampf((render_time - first.time) / maxf(second.time - first.time, 0.0001), 0.0, 1.0)
		rendered_position = first.position.lerp(second.position, fraction)
	# Offset visuals only. Never write interpolated values into synced properties.
	var offset := player.to_local(rendered_position)
	player.get_node("AnimatedSprite2D").position = _sprite_origin + offset
	player.get_node("NameLabel").position = _label_origin + offset
	player.get_node("InteractionIndicator").position = _indicator_origin + offset
	player.refresh_replica_visuals()

func get_render_position() -> Vector2:
	return player.global_position if multiplayer.is_server() else rendered_position

func reset_after_teleport() -> void:
	_samples.clear()
	rendered_position = player.global_position
	player.get_node("AnimatedSprite2D").position = _sprite_origin
	player.get_node("NameLabel").position = _label_origin
	player.get_node("InteractionIndicator").position = _indicator_origin
	if not multiplayer.is_server(): _capture_snapshot()

