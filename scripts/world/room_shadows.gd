extends Node2D
## Flatten the current animation frame into the ground pass. The existing
## contact ovals stay at the feet; the silhouette extends away from the light.
const SHADE := Color(0.015, 0.02, 0.04, 0.38)
const CAST := Transform2D(Vector2(1, 0), Vector2(-0.38, -0.36), Vector2.ZERO)
var _sprites: Dictionary[Node2D, Node2D] = {}

func track(actor: Node2D) -> void:
	if actor is Sprite2D or actor is AnimatedSprite2D:
		_sprites[actor] = actor
	else:
		var sprites := actor.find_children("*", "AnimatedSprite2D", true, false)
		if sprites.is_empty():
			sprites = actor.find_children("*", "Sprite2D", true, false)
		if not sprites.is_empty():
			_sprites[actor] = sprites.front()

func untrack(actor: Node2D) -> void:
	_sprites.erase(actor)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	for actor in _sprites:
		var sprite := _sprites[actor]
		if not is_instance_valid(sprite) or not sprite.is_visible_in_tree(): continue
		var texture: Texture2D
		var rect: Rect2
		if sprite is AnimatedSprite2D:
			var frames: SpriteFrames = sprite.sprite_frames
			if frames == null or not frames.has_animation(sprite.animation) or frames.get_frame_count(sprite.animation) <= sprite.frame: continue
			texture = frames.get_frame_texture(sprite.animation, sprite.frame)
			if texture == null: continue
			rect = Rect2(sprite.offset, texture.get_size())
			if sprite.centered: rect.position -= rect.size * 0.5
		elif sprite is Sprite2D:
			texture = sprite.texture
			if texture == null or sprite.region_enabled or sprite.hframes != 1 or sprite.vframes != 1: continue
			rect = sprite.get_rect()
		var pose := global_transform.affine_inverse() * sprite.global_transform
		var feet := to_local(sprite.global_position if actor is PlayerController else actor.global_position)
		pose.origin -= feet
		var shadow := CAST * pose
		shadow.origin += feet
		draw_set_transform_matrix(shadow)
		if sprite.flip_h: rect.size.x *= -1.0
		if sprite.flip_v: rect.size.y *= -1.0
		draw_texture_rect(texture, rect, false, SHADE)
