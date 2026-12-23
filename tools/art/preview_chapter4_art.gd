extends SceneTree
## Art-only contact sheet: no Room, Player, AI, battle or interaction scene is run.
const ROOMS := ["fracture_line","fracture_bridge","emergency_hub","main_repair_road","service_conduit","old_scaffold","stabilizer_yard","lance_court","pulse_analysis","yael_approach"]
const ICONS := ["bridge_anchor","routing_console","foundation","flow_pump","relay"]
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	root.size = Vector2i(640,360)
	root.content_scale_size = Vector2i(640,360)
	DirAccess.make_dir_recursive_absolute("res://docs/previews/chapter4")
	for index in range(ROOMS.size()):
		var name: String = ROOMS[index]
		var art := Node2D.new()
		art.y_sort_enabled = true
		root.add_child(art)
		var terrain: PackedScene = load("res://scenes/art/environments/chapter4/" + name + "_tiles.tscn")
		art.add_child(terrain.instantiate())
		var environment := Node2D.new()
		environment.set_script(load("res://scripts/art/fracture_environment.gd"))
		environment.kind = index
		environment.z_index = -8
		art.add_child(environment)
		var packed: PackedScene = load("res://scenes/world/chapter4/" + name + ".tscn")
		var state := packed.get_state()
		var positions: Dictionary = {".":Vector2.ZERO,"Objects":Vector2.ZERO}
		for node in range(state.get_node_count()):
			var path := String(state.get_node_path(node))
			var parent := path.get_base_dir()
			var properties: Dictionary = {}
			for property in range(state.get_node_property_count(node)):
				properties[String(state.get_node_property_name(node,property))] = state.get_node_property_value(node,property)
			positions[path] = Vector2(positions.get(parent,Vector2.ZERO)) + Vector2(properties.get("position",Vector2.ZERO))
			if state.get_node_type(node) == &"Sprite2D":
				var sprite := Sprite2D.new()
				sprite.texture = properties.get("texture")
				sprite.offset = properties.get("offset",Vector2.ZERO)
				sprite.position = positions[path]
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				art.add_child(sprite)
			elif properties.has("footprint"):
				var stone := Node2D.new()
				stone.set_script(load("res://scripts/art/fracture_obstacle_visual.gd"))
				stone.footprint = properties.footprint
				stone.appearance = int(properties.get("appearance",0))
				stone.position = positions[path]
				art.add_child(stone)
			elif state.get_node_instance(node) != null and state.get_node_instance(node).resource_path.ends_with("fracture_control.tscn"):
				var sprite := Sprite2D.new()
				sprite.texture = load("res://art/environment/props/chapter4/" + ICONS[int(properties.get("control",0))] + ".png")
				sprite.offset.y = 2 - sprite.texture.get_height() / 2
				sprite.position = positions[path]
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				art.add_child(sprite)
		# Static first frame only, to verify scale against the unchanged child player.
		var frames: SpriteFrames = load("res://art/characters/playable/will/will_sprite_frames.tres")
		if frames.get_frame_count(&"idle_down") > 0:
			var child := Sprite2D.new()
			child.texture = frames.get_frame_texture(&"idle_down",0)
			child.position = Vector2(160,220) if name == "fracture_bridge" else Vector2(350,250)
			child.offset.y = 2 - child.texture.get_height() / 2
			child.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			art.add_child(child)
		for frame in range(3): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/previews/chapter4/" + name + ".png")
		art.free()
	print("CH4_ART_PREVIEW frames=10 gameplay_scenes=0")
	quit()
