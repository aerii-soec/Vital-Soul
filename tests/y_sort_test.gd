extends SceneTree
## Run with a real renderer: verifies depth across the actual room/player containers.
var failures: int = 0

func _initialize() -> void:
	call_deferred("run_checks")

func solid_texture(color: Color, size: Vector2i) -> ImageTexture:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)

func expect_pixel(viewport: SubViewport, point: Vector2i, expected: Color, description: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var actual := viewport.get_texture().get_image().get_pixelv(point)
	if not actual.is_equal_approx(expected):
		failures += 1
		push_error("%s: expected %s, got %s" % [description, expected, actual])

func run_checks() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(160, 160)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_2d = World2D.new()
	root.add_child(viewport)
	var world: Node2D = load("res://scenes/world/world.tscn").instantiate()
	viewport.add_child(world)
	var room: Node2D = load("res://scenes/world/room.tscn").instantiate()
	room.get_node("Camera2D").enabled = false
	world.get_node("Rooms").add_child(room)
	var object := Node2D.new()
	object.position = Vector2(80, 80)
	var object_sprite := Sprite2D.new()
	object_sprite.texture = solid_texture(Color.BLUE, Vector2i(32, 32))
	object_sprite.offset = Vector2(0, -12)
	object.add_child(object_sprite)
	room.get_node("Objects").add_child(object)
	var player: CharacterBody2D = load("res://scenes/player/player.tscn").instantiate()
	player.external_movement_driver = true
	player.position = Vector2(80, 75)
	world.get_node("Players").add_child(player)
	player.get_node("NameLabel").hide()
	var frames := SpriteFrames.new()
	frames.add_frame(&"default", solid_texture(Color.RED, Vector2i(16, 24)))
	var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	sprite.sprite_frames = frames
	sprite.animation = &"default"
	await expect_pixel(viewport, Vector2i(80, 65), Color.BLUE, "Player behind room object")
	player.position.y = 85
	await expect_pixel(viewport, Vector2i(80, 70), Color.RED, "Player in front of room object")
	player.position.y = 100
	sprite.position.y = -30
	await expect_pixel(viewport, Vector2i(80, 65), Color.BLUE, "Rendered feet determine depth during smoothing")
	var other: CharacterBody2D = load("res://scenes/player/player.tscn").instantiate()
	other.external_movement_driver = true
	other.position = Vector2(80, 72)
	world.get_node("Players").add_child(other)
	other.get_node("NameLabel").hide()
	var other_frames := SpriteFrames.new()
	other_frames.add_frame(&"default", solid_texture(Color.GREEN, Vector2i(16, 24)))
	var other_sprite: AnimatedSprite2D = other.get_node("AnimatedSprite2D")
	other_sprite.sprite_frames = other_frames
	other_sprite.animation = &"default"
	object.hide()
	await expect_pixel(viewport, Vector2i(80, 60), Color.GREEN, "Players sort against rendered feet")
	other.position.y = 68
	await expect_pixel(viewport, Vector2i(80, 60), Color.RED, "Player order changes when crossing")
	print("PASS: rendered Y sorting" if failures == 0 else "FAIL: rendered Y sorting")
	quit(0 if failures == 0 else 1)
