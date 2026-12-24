class_name PlayerController
extends CharacterBody2D
## Movement consumes a vector from an input adapter, without reading devices.

@export_range(0.0, 500.0, 1.0) var movement_speed: float = 100.0
@export var display_name: String = "Player"
@export var input_source_path: NodePath = ^"LocalInput"
@export var external_movement_driver: bool = false
@export_enum("Profile", "will", "heart", "mind", "spark") var character_id: String = "Profile"

var peer_id: int = 1
var movement_state: bool = false

var last_facing_direction: Vector2 = Vector2.DOWN
var facing_animation: StringName = &"down"

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var name_label: Label = $NameLabel
@onready var input_source: Node = get_node_or_null(input_source_path)

func _ready() -> void:
	if character_id == "Profile": character_id = PlayableCharacters.clean_id(SaveManager.get_selected_character())
	animated_sprite.character_frames = PlayableCharacters.frames_for(character_id)
	set_physics_process(not external_movement_driver)
	name_label.text = display_name
	# Keep network names above the tallest frame, including the taller
	# production sprites. A single offline player needs no identity tag.
	name_label.visible = external_movement_driver or display_name != "Player"
	var frame := animated_sprite.sprite_frames.get_frame_texture(&"idle_down", 0)
	if frame:
		name_label.position.y = -frame.get_height() - name_label.size.y - 1
	name_label.add_theme_color_override("font_outline_color", Color("080912"))
	name_label.add_theme_constant_override("outline_size", 3)
	_update_facing_visuals()
	update_animation(false)

func _physics_process(_delta: float) -> void:
	if external_movement_driver:
		return
	var movement := Vector2.ZERO
	if input_source != null and input_source.has_method("get_movement_vector"):
		movement = input_source.get_movement_vector()
	apply_movement(movement)

## Shared controller entry point: local, AI, or future network input uses this.
func apply_movement(movement: Vector2) -> void:
	# Limit diagonals to unit length while preserving analog stick magnitude.
	var direction := movement.limit_length(1.0)
	var is_moving := not direction.is_zero_approx()
	movement_state = is_moving
	velocity = direction * movement_speed
	if is_moving:
		last_facing_direction = direction.normalized()
		_update_facing_visuals()
		# Idle top-down bodies stay put; collision recovery must not push them.
		move_and_slide()
	update_animation(is_moving)
	AudioManager.footsteps(self, global_position, is_moving)

func update_animation(is_moving: bool) -> void:
	var state := "walk" if is_moving else "idle"
	var animation_name := StringName(state + "_" + String(facing_animation))
	if animated_sprite.animation != animation_name:
		animated_sprite.play(animation_name)

func refresh_replica_visuals() -> void:
	_update_facing_visuals()
	update_animation(movement_state)

func _update_facing_visuals() -> void:
	# Four-way art for eight-way facing; vertical wins exact diagonal ties.
	if absf(last_facing_direction.x) > absf(last_facing_direction.y):
		facing_animation = &"right" if last_facing_direction.x > 0.0 else &"left"
	else:
		facing_animation = &"down" if last_facing_direction.y > 0.0 else &"up"
	interaction_area.position = last_facing_direction * 16.0
