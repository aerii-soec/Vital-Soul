extends SceneTree
## Run with a rendering driver and -s res://tests/portrait_review.gd.
## This tool only writes review sheets under user://portrait_review/.
const FOLDER := "user://portrait_review/"
const PAGE_SIZE := 6

class Page extends Node2D:
	const ROW := 84
	const WIDTH := 742
	const LEFT := 159
	const STEP := 82
	var actors: Array
	var number: int
	var textures: Array[Texture2D] = []

	func _text(value: String, x: int, y: int, color: Color, width := 0, small := false) -> void:
		var font := MidnightUI.SMALL if small else MidnightUI.FONT
		var px := MidnightUI.DETAIL if small else MidnightUI.TYPE
		if width: x += roundi((width - font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) * 0.5)
		draw_string(font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, WIDTH, 61 + actors.size() * ROW), MidnightUI.INK)
		_text("Vital Soul    /    Dialogue portraits", 12, 20, MidnightUI.GOLD)
		_text("Sheet %02d" % number, WIDTH - 88, 20, MidnightUI.MUTED)
		var headings := ["Sprite", "Neutral", "Happy", "Worried", "Angry", "Sad", "Special"]
		for col in headings.size():
			_text(headings[col], LEFT + col * STEP, 45, MidnightUI.PAPER, STEP)
		for row in actors.size():
			var id: String = actors[row]
			var entry: Dictionary = DialoguePortrait.characters[id]
			var top := 54 + ROW * row
			draw_rect(Rect2(9, top, WIDTH - 18, 1), MidnightUI.SHADOW)
			_text(entry.name, 12, top + 39, MidnightUI.PAPER)
			_text(id, 12, top + 56, MidnightUI.MUTED, 0, true)
			var original: SpriteFrames = load(entry.frames)
			var anim := &"idle_down" if original.has_animation(&"idle_down") else &"idle"
			var sprite: Image = original.get_frame_texture(anim, 0).get_image()
			sprite = sprite.get_region(sprite.get_used_rect())
			var tex := ImageTexture.create_from_image(sprite)
			textures.append(tex)
			var dims := (tex.get_size() * 68.0 / maxf(tex.get_width(), tex.get_height())).round()
			draw_texture_rect(tex, Rect2(Vector2(LEFT + STEP / 2, top + ROW / 2) - (dims * 0.5).floor(), dims), false)
			var sheet: Texture2D = load(DialoguePortrait.DIRECTORY + id + ".png")
			textures.append(sheet)
			for col in DialoguePortrait.expressions(id).size():
				var x := LEFT + (col + 1) * STEP
				var y := top + 6
				MidnightUI.draw_frame(self, Rect2(x + 9, y, 64, 64), "dialogue")
				draw_texture_rect_region(sheet, Rect2(x + 13, y + 4, 56, 56), Rect2(col * 56, 0, 56, 56))
				if col == 5: _text(entry.extra.capitalize(), x, y + 76, MidnightUI.GOLD, STEP, true)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	DialoguePortrait.load_catalogue()
	var ids := DialoguePortrait.characters.keys()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	for first in range(0, ids.size(), PAGE_SIZE):
		var page := Page.new()
		page.actors = ids.slice(first, first + PAGE_SIZE)
		page.number = first / PAGE_SIZE + 1
		page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var viewport := SubViewport.new()
		viewport.size = Vector2i(Page.WIDTH, 61 + page.actors.size() * Page.ROW)
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		root.add_child(viewport)
		viewport.add_child(page)
		await RenderingServer.frame_post_draw
		var result := viewport.get_texture().get_image()
		result.resize(result.get_width() * 2, result.get_height() * 2, Image.INTERPOLATE_NEAREST)
		var path := FOLDER + "portraits-%02d.png" % page.number
		if result.save_png(path) != OK:
			quit(1)
			return
		print("[UI] ", ProjectSettings.globalize_path(path))
		viewport.queue_free()
		await process_frame
	quit()
