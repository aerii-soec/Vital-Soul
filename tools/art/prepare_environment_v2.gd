extends SceneTree
## Offline image import preparation, not gameplay and not a test runner.
## Only reads original generated sheets and writes the versioned v2 art directory.
const SOURCE := "res://art/environment/sources/v2/"
const PROP_DIR := "res://art/environment/props/v2/"
const TILE_DIR := "res://art/environment/tilesets/v2/"
const NPC_DIR := "res://art/characters/monsters/generic_residents/v2/"
const PROPS: Array[Array] = [
	["ruin_column", 0, 0, 32, 72], ["broken_column", 0, 1, 64, 16],
	["tablet", 0, 2, 32, 32], ["basin", 0, 3, 48, 24],
	["pedestal", 0, 4, 40, 32], ["gate", 0, 5, 48, 40],
	["gate_closed", 0, 6, 48, 40], ["mural", 0, 7, 128, 56],
	["tree", 0, 8, 36, 40], ["bush", 0, 9, 32, 24],
	["bench", 0, 10, 56, 18], ["sign", 0, 11, 32, 32],
	["workshop", 0, 12, 96, 56], ["house", 0, 13, 96, 56],
	["stall", 0, 14, 72, 40], ["crates", 1, 0, 80, 32],
	["notice", 1, 1, 32, 40], ["mat", 1, 2, 64, 24],
	["timber_brace", 1, 3, 12, 52], ["coupling", 1, 4, 32, 32],
	["conduit", 1, 5, 48, 16], ["shard", 1, 6, 24, 32],
	["fence", 1, 7, 96, 16], ["mural_covered", 1, 11, 128, 56],
	["rubble", 1, 15, 64, 16]
]

func _initialize() -> void:
	call_deferred("_prepare")

func _cell(sheet: Image, columns: int, rows: int, index: int) -> Image:
	var column := index % columns
	var row := int(index / columns)
	var x0 := int(float(column) * sheet.get_width() / columns)
	var x1 := int(float(column + 1) * sheet.get_width() / columns)
	var y0 := int(float(row) * sheet.get_height() / rows)
	var y1 := int(float(row + 1) * sheet.get_height() / rows)
	return sheet.get_region(Rect2i(x0, y0, x1 - x0, y1 - y0))

func _crisp(image: Image, darken: float = 0.0, desaturate: float = 0.0) -> void:
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a < 0.5:
				image.set_pixel(x, y, Color.TRANSPARENT)
				continue
			var gray := (color.r + color.g + color.b) / 3.0
			color = color.lerp(Color(gray, gray, gray, color.a), desaturate).darkened(darken)
			# Compact RGB ramps and binary alpha; nearest-only, no smoothing pass.
			image.set_pixel(x, y, Color(roundf(color.r * 31.0) / 31.0, roundf(color.g * 31.0) / 31.0, roundf(color.b * 31.0) / 31.0, 1.0))

func _write(path: String, image: Image) -> void:
	var error := image.save_png(path)
	if error != OK: push_error("Art preparation failed: " + path + " " + error_string(error))

func _frames(name: String, directory: String) -> void:
	var frames := "[gd_resource type=\"SpriteFrames\" format=3]\n[ext_resource type=\"Texture2D\" path=\"" + directory + name + ".png\" id=\"1\"]\n[resource]\nanimations = [{\"frames\": [{\"duration\": 1.0, \"texture\": ExtResource(\"1\")}], \"loop\": true, \"name\": &\"idle_down\", \"speed\": 1.0}]\n"
	FileAccess.open(directory + name + "_frames.tres", FileAccess.WRITE).store_string(frames)

func _prepare() -> void:
	var sheets: Array[Image] = [Image.load_from_file(SOURCE + "ruins_and_settlement.png"), Image.load_from_file(SOURCE + "utility_and_residents.png")]
	for sheet in sheets:
		if sheet == null or sheet.is_empty() or sheet.get_pixel(0, 0).a > 0.5:
			push_error("Transparent generated source is missing or has no alpha background.")
			quit(1)
			return
	for record in PROPS:
		var cell := _cell(sheets[int(record[1])], 4, 4, int(record[2]))
		_crisp(cell)
		var image := cell.get_region(cell.get_used_rect())
		image.resize(int(record[3]), int(record[4]), Image.INTERPOLATE_NEAREST)
		_crisp(image, 0.03, 0.08)
		_write(PROP_DIR + String(record[0]) + ".png", image)
		_frames(String(record[0]), PROP_DIR)
	# Three lamp states share one crop, so their bases stay registered when fading.
	var lamp_cells: Array[Image] = []
	var bounds := Rect2i()
	for index in range(8, 11):
		var cell := _cell(sheets[1], 4, 4, index)
		_crisp(cell)
		bounds = cell.get_used_rect() if index == 8 else bounds.merge(cell.get_used_rect())
		lamp_cells.append(cell)
	for index in range(3):
		var image := lamp_cells[index].get_region(bounds)
		image.resize(16, 56, Image.INTERPOLATE_NEAREST)
		_crisp(image, 0.03, 0.08)
		_write(PROP_DIR + ["lamp", "lamp_weak", "lamp_active"][index] + ".png", image)
		_frames(["lamp", "lamp_weak", "lamp_active"][index], PROP_DIR)
		if index == 2:
			var warm := image.duplicate() as Image
			for y in warm.get_height():
				for x in warm.get_width():
					var color := warm.get_pixel(x, y)
					if color.a > 0.0 and color.g > color.r * 1.12 and color.b > color.r * 1.12:
						warm.set_pixel(x, y, Color(maxf(color.g, color.b), color.g * 0.88, color.r * 0.7, color.a))
			_crisp(warm)
			_write(PROP_DIR + "lamp_warm.png", warm)
			_frames("lamp_warm", PROP_DIR)
	# Static townsfolk need idle only. Preserve aspect and place feet at canvas bottom.
	for index in range(3):
		var cell := _cell(sheets[1], 4, 4, index + 12)
		_crisp(cell)
		var image := cell.get_region(cell.get_used_rect())
		var scale := minf(32.0 / image.get_width(), 48.0 / image.get_height())
		image.resize(maxi(1, roundi(image.get_width() * scale)), maxi(1, roundi(image.get_height() * scale)), Image.INTERPOLATE_NEAREST)
		_crisp(image, 0.02, 0.05)
		var frame := Image.create(32, 48, false, Image.FORMAT_RGBA8)
		frame.fill(Color.TRANSPARENT)
		frame.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(int((32 - image.get_width()) / 2), 48 - image.get_height()))
		var npc: String = ["apron", "worker", "courier"][index]
		_write(NPC_DIR + npc + ".png", frame)
		_frames(npc, NPC_DIR)
	_terrain()
	print("V2 original generated art prepared; existing art files left untouched.")
	quit()

func _terrain() -> void:
	var sheet := Image.load_from_file(SOURCE + "terrain_materials.png")
	var materials: Array[Image] = []
	for index in range(12):
		var image := _cell(sheet, 4, 3, index)
		image.resize(64, 64, Image.INTERPOLATE_NEAREST)
		_crisp(image, 0.23 if index < 3 else 0.14, 0.15 if index >= 3 else 0.08)
		materials.append(image)
		_write(TILE_DIR + "material_%02d.png" % index, image)
	var atlas := Image.create(256, 176, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for row in range(11):
		for column in range(8 if row < 6 else 16):
			var source := materials[row]
			var tile := source.get_region(Rect2i((column % 4) * 16, (int(column / 4) % 4) * 16, 16, 16))
			if row >= 6:
				# Preserve atlas edge-mask addresses, blending against adjoining material.
				var verge := materials[3 if row == 6 else 4 if row == 8 else 5]
				for y in range(16):
					for x in range(16):
						var rim := 1 + ((x * 7 + y * 3) % 2)
						if (column & 1 and y < rim) or (column & 2 and x >= 16 - rim) or (column & 4 and y >= 16 - rim) or (column & 8 and x < rim):
							tile.set_pixel(x, y, verge.get_pixel(x, y).darkened(0.12))
			atlas.blit_rect(tile, Rect2i(0, 0, 16, 16), Vector2i(column * 16, row * 16))
	_write(TILE_DIR + "veyra_terrain.png", atlas)
	var wall := materials[11].get_region(Rect2i(8, 8, 16, 16))
	_write(TILE_DIR + "ruin_wall.png", wall)
	var hedge := wall.duplicate() as Image
	for y in range(4):
		for x in range(16): hedge.set_pixel(x, y, materials[9].get_pixel(x, y).darkened(0.08))
	_write(TILE_DIR + "boundary_hedge.png", hedge)
