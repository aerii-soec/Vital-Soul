extends SceneTree
## Offline asset preparation only: imagegen sources -> native PNGs and TileMap scenes.
const SOURCE := "res://art/environment/sources/chapter4/"
const PROPS := "res://art/environment/props/chapter4/"
const TILES := "res://art/environment/tilesets/chapter4/"
const OBJECTS := [
	["buttress",72,96],["broken_buttress",72,64],["scaffold",96,80],["iron_brace",80,64],
	["bridge_anchor",48,36],["routing_console",48,48],["foundation",56,56],["flow_pump",64,56],
	["relay",48,64],["bridge_deck",60,52],["stone_blocks",72,48],["conduit",64,36],
	["warning_sign",32,40],["analysis_terminal",40,48],["supplies",64,40],["inactive_terminal",40,48]]
const ROOMS := ["fracture_line","fracture_bridge","emergency_hub","main_repair_road","service_conduit","old_scaffold","stabilizer_yard","lance_court","pulse_analysis","yael_approach"]
func _initialize() -> void: call_deferred("prepare")
func prepare() -> void:
	DirAccess.make_dir_recursive_absolute(PROPS)
	DirAccess.make_dir_recursive_absolute(TILES)
	DirAccess.make_dir_recursive_absolute("res://scenes/art/environments/chapter4")
	var sheet := Image.load_from_file(SOURCE + "repair_props_padded.png")
	for index in range(OBJECTS.size()):
		var cell := cell_at(sheet,4,index)
		var bounds := cell.get_used_rect()
		if bounds.size == Vector2i.ZERO: push_error("Empty sprite cell"); quit(1); return
		var image := cell.get_region(bounds)
		var canvas := Vector2i(OBJECTS[index][1],OBJECTS[index][2])
		var factor := minf(float(canvas.x - 4) / image.get_width(),float(canvas.y - 4) / image.get_height())
		image.resize(maxi(1,roundi(image.get_width() * factor)),maxi(1,roundi(image.get_height() * factor)),Image.INTERPOLATE_NEAREST)
		var output := Image.create(canvas.x,canvas.y,false,Image.FORMAT_RGBA8)
		output.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i((canvas.x - image.get_width()) / 2,canvas.y - image.get_height() - 2))
		output.save_png(PROPS + String(OBJECTS[index][0]) + ".png")
	# 16px tiles, 2px edge extrusion on each side, 4px separation between cells.
	var materials := Image.load_from_file(SOURCE + "terrain_materials.png")
	var atlas := Image.create(160,160,false,Image.FORMAT_RGBA8)
	var patches: Array[Image] = []
	for index in range(4):
		var patch := cell_at(materials,2,index)
		patch.resize(64,64,Image.INTERPOLATE_NEAREST)
		patches.append(patch)
		patch.save_png(TILES + ["slate","repaired_road","scaffold_wood","service_stone"][index] + ".png")
	for y in range(8):
		for x in range(8):
			var material := (y / 4) * 2 + x / 4
			var patch: Image = patches[material]
			for py in range(-2,18):
				for px in range(-2,18):
					atlas.set_pixel(x * 20 + 2 + px,y * 20 + 2 + py,patch.get_pixel((x % 4) * 16 + clampi(px,0,15),(y % 4) * 16 + clampi(py,0,15)))
	atlas.save_png(TILES + "fracture_terrain.png")
	var tileset := "[gd_resource type=\"TileSet\" format=3]\n[ext_resource type=\"Texture2D\" path=\"" + TILES + "fracture_terrain.png\" id=\"atlas\"]\n[sub_resource type=\"TileSetAtlasSource\" id=\"Atlas\"]\ntexture = ExtResource(\"atlas\")\nmargins = Vector2i(2,2)\nseparation = Vector2i(4,4)\ntexture_region_size = Vector2i(16,16)\n"
	for y in range(8):
		for x in range(8): tileset += "%d:%d/0 = 0\n" % [x,y]
	tileset += "[resource]\ntile_size = Vector2i(16,16)\nsources/0 = SubResource(\"Atlas\")\n"
	FileAccess.open(TILES + "fracture_environment.tres",FileAccess.WRITE).store_string(tileset)
	# TileSet uses a direct ImageTexture while baking; saved scenes reference the .tres.
	var tile_source := TileSetAtlasSource.new()
	tile_source.texture = ImageTexture.create_from_image(atlas)
	tile_source.texture_region_size = Vector2i(16,16)
	tile_source.margins = Vector2i(2,2)
	tile_source.separation = Vector2i(4,4)
	for y in range(8):
		for x in range(8): tile_source.create_tile(Vector2i(x,y))
	var set := TileSet.new()
	set.tile_size = Vector2i(16,16)
	set.add_source(tile_source,0)
	for index in range(ROOMS.size()): bake_room(String(ROOMS[index]),index,set)
	print("CH4_ART_PREPARED props=16 tiles=64 terrain_scenes=10")
	quit()
func cell_at(sheet: Image, count: int, index: int) -> Image:
	var column := index % count
	var row := index / count
	var start := Vector2i(column * sheet.get_width() / count,row * sheet.get_height() / count)
	var end := Vector2i((column + 1) * sheet.get_width() / count,(row + 1) * sheet.get_height() / count)
	var cell := sheet.get_region(Rect2i(start,end - start))
	cell.convert(Image.FORMAT_RGBA8)
	# Binary alpha and short color ramps are the established environment export profile.
	for y in range(cell.get_height()):
		for x in range(cell.get_width()):
			var color := cell.get_pixel(x,y)
			cell.set_pixel(x,y,Color.TRANSPARENT if color.a < 0.5 else Color(roundf(color.r * 31) / 31,roundf(color.g * 31) / 31,roundf(color.b * 31) / 31,1))
	return cell
func bake_room(name: String, kind: int, tileset: TileSet) -> void:
	var terrain := Node2D.new()
	terrain.name = "FractureTerrain"
	for layer_index in range(2):
		var layer := TileMapLayer.new()
		layer.name = "Ground" if layer_index == 0 else "Road"
		layer.tile_set = tileset
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer.z_index = -19 + layer_index
		terrain.add_child(layer)
		layer.owner = terrain
		for y in range(3,20):
			for x in range(2,38):
				var material := 0
				if layer_index == 1:
					var road := y in range(10,15) and x in range(4,36)
					if kind in [2,6,7,8,9]: road = (x in range(10,30) and y in range(7,17)) or road
					if not road: continue
					material = 2 if kind in [1,5] else 3 if kind in [4,6,8,9] else 1
				layer.set_cell(Vector2i(x,y),0,Vector2i((material % 2) * 4 + posmod(x,4),(material / 2) * 4 + posmod(y,4)))
	var packed := PackedScene.new()
	packed.pack(terrain)
	var path := "res://scenes/art/environments/chapter4/" + name + "_tiles.tscn"
	ResourceSaver.save(packed,path)
	# Inline bake resources are intentionally replaced with the shared editable TileSet.
	var text := FileAccess.get_file_as_string(path)
	var first := text.find("[node ")
	text = "[gd_scene format=3]\n[ext_resource type=\"TileSet\" path=\"" + TILES + "fracture_environment.tres\" id=\"tiles\"]\n\n" + text.substr(first)
	var regex := RegEx.new()
	regex.compile("tile_set = SubResource\\(\"[^\"]+\"\\)")
	text = regex.sub(text,"tile_set = ExtResource(\"tiles\")",true)
	FileAccess.open(path,FileAccess.WRITE).store_string(text)
	terrain.free()
