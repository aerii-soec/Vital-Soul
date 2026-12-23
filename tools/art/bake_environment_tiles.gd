extends SceneTree
## Editor authoring command, never a runtime dependency or test runner.
## godot --headless --editor --path . --script tools/art/bake_environment_tiles.gd
const ROOMS: Array[Dictionary] = [
	{"scene": "res://scenes/world/arrival_wake.tscn", "name": "arrival_wake", "row": 0, "terrain": {}},
	{"scene": "res://scenes/world/arrival_hall.tscn", "name": "arrival_hall", "row": 1, "terrain": {}},
	{"scene": "res://scenes/world/arrival_sanctum.tscn", "name": "arrival_sanctum", "row": 2, "terrain": {}},
	{"scene": "res://scenes/world/chapter1/pulsewake_exterior.tscn", "name": "pulsewake_exterior", "row": 3, "terrain": {"RepairedRoad": 6, "Terrace": 7, "Hills": 9}},
	{"scene": "res://scenes/world/chapter1/hearthbeat_road.tscn", "name": "hearthbeat_road", "row": 4, "terrain": {"WindingTrail": 6, "WaterChannel": 8, "HighBank": 9}},
	{"scene": "res://scenes/world/chapter1/hearthbeat_gate.tscn", "name": "hearthbeat_gate", "row": 5, "terrain": {"MaintainedStreet": 10, "TownTerrace": 7}},
	{"scene": "res://scenes/world/chapter1/hearthbeat_square.tscn", "name": "hearthbeat_square", "row": 5, "terrain": {"MainStreet": 10, "TownTerrace": 7}},
	{"scene": "res://scenes/world/chapter1/hearthbeat_market.tscn", "name": "hearthbeat_market", "row": 5, "terrain": {"MainStreet": 10, "TownTerrace": 7}},
	{"scene": "res://scenes/world/chapter1/hearthbeat_regulator.tscn", "name": "hearthbeat_regulator", "row": 5, "terrain": {"MainStreet": 10, "TownTerrace": 7}}
]

func _initialize() -> void:
	call_deferred("_author")

func _layer(root: Node2D, tiles: TileSet, layer_name: String, depth: int) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tiles
	layer.z_index = depth
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.collision_enabled = false
	layer.navigation_enabled = false
	root.add_child(layer)
	layer.owner = root
	return layer

func _author() -> void:
	await create_timer(3.0).timeout # Allow the editor to import source PNGs first.
	var tile_path := "res://art/environment/tilesets/v2/veyra_environment.tres" if ResourceLoader.exists("res://art/environment/tilesets/v2/veyra_environment.tres") else "res://art/environment/tilesets/veyra_environment.tres"
	var tiles := load(tile_path) as TileSet
	if tiles == null:
		push_error("Environment TileSet could not load.")
		quit(1)
		return
	for room in ROOMS:
		if "--chapter1b-only" in OS.get_cmdline_user_args() and String(room.name) not in ["hearthbeat_square", "hearthbeat_market", "hearthbeat_regulator"]: continue
		var visual := Node2D.new()
		visual.name = "EnvironmentTiles"
		var ground := _layer(visual, tiles, "Ground", -19)
		for y in range(3, 19):
			for x in range(2, 38):
				var variant := (x * 17 + y * 31) % 8
				if variant == 6 and (x + y) % 4 != 0: variant = 0
				ground.set_cell(Vector2i(x, y), 0, Vector2i(variant, int(room.row)))
		var packed_room := load(String(room.scene)) as PackedScene
		var state := packed_room.get_state()
		for index in range(state.get_node_count()):
			var node_name := String(state.get_node_name(index))
			if not room.terrain.has(node_name): continue
			var polygon := PackedVector2Array()
			for property in range(state.get_node_property_count(index)):
				if state.get_node_property_name(index, property) == &"polygon":
					polygon = state.get_node_property_value(index, property)
			var cells: Dictionary[Vector2i, bool] = {}
			for y in range(3, 19):
				for x in range(2, 38):
					if Geometry2D.is_point_in_polygon(Vector2(x * 16 + 8, y * 16 + 8), polygon): cells[Vector2i(x, y)] = true
			# Presentation-only widening: retain triggers, room geometry and collisions.
			if node_name in ["RepairedRoad", "WindingTrail", "MaintainedStreet"]:
				var original_cells := cells.keys()
				for cell in original_cells:
					for offset in [Vector2i.UP, Vector2i.DOWN]:
						var expanded: Vector2i = cell + offset
						if expanded.x >= 2 and expanded.x < 38 and expanded.y >= 3 and expanded.y < 19:
							cells[expanded] = true
			var terrain := _layer(visual, tiles, node_name, -14)
			for cell in cells:
				var mask := 0
				var neighbors: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
				for side in range(4):
					if not cells.has(cell + neighbors[side]): mask |= 1 << side
				terrain.set_cell(cell, 0, Vector2i(mask, int(room.terrain[node_name])))
		var packed := PackedScene.new()
		var error := packed.pack(visual)
		if error == OK: error = ResourceSaver.save(packed, "res://scenes/art/environments/" + String(room.name) + "_tiles.tscn")
		print("Environment authoring: ", room.name, " status ", error)
		visual.free()
	quit()
