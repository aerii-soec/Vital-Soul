@tool
extends RefCounted
## Resolve only shipped legacy props. Keep the original texture if a custom sprite,
## different dimensions, a new animation, or a story-specific mural was assigned.
const BASE := "res://art/environment/props/"
const SET := BASE + "midnight/"


static func texture(original: Texture2D) -> Texture2D:
	if not original:
		return null
	var path := original.resource_path
	if not (path.begins_with(BASE + "v3/") or path.begins_with(BASE + "chapter4/")):
		return original
	var key := path.trim_prefix(BASE)
	if key == "v3/lamp_warm.png":
		key = "v3/lamp.png"
	if not ResourceLoader.exists(SET + key):
		return original
	var painted: Texture2D = load(SET + key)
	return painted if painted.get_size() == original.get_size() else original


static func frames(original: SpriteFrames) -> SpriteFrames:
	if not original or not original.resource_path.begins_with(BASE + "v3/"):
		return original
	var copy: SpriteFrames = original
	for animation in original.get_animation_names():
		if original.get_frame_count(animation) != 1:
			continue
		var first := original.get_frame_texture(animation, 0)
		var painted := texture(first)
		if painted == first:
			continue
		if copy == original:
			copy = original.duplicate()
		copy.set_frame(animation, 0, painted, original.get_frame_duration(animation, 0))
	return copy
