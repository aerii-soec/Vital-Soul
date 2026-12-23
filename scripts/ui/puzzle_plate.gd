extends RefCounted
## Native-resolution signs. Break lines with the actual font so the same clues
## fit on a phone, an expanded viewport, and a desktop window.
const UI := preload("res://scripts/ui/midnight_ui.gd")
const LINE := 14
const SMALL := 11


static func wrap_words(value: String, width: int, font: Font = UI.SMALL, size := SMALL) -> String:
	var lines := PackedStringArray()
	for paragraph in value.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var next := word if line.is_empty() else line + " " + word
			if not line.is_empty() and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
				lines.append(line)
				line = word
			else:
				line = next
		lines.append(line)
	return "\n".join(lines)


static func typeset(label: Label, words: String, rect: Rect2, color: Color,
		frame := "", heading := false) -> void:
	var font := UI.FONT if heading else UI.SMALL
	var size := UI.TYPE if heading else SMALL
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", LINE - ceili(font.get_height(size)))
	if not frame.is_empty():
		label.add_theme_stylebox_override("normal", UI.skin().get_stylebox(frame, "PanelContainer"))
	label.text = words
	label.position = rect.position.round()
	label.size = rect.size
	label.z_index = 4


static func badge(label: Label, words: String, center: Vector2, width: int,
		color := UI.PAPER, frame := "status") -> void:
	var lines := wrap_words(words, width - 10)
	var height := (lines.count("\n") + 1) * LINE + 6
	typeset(label, lines, Rect2(center.x - width * 0.5, center.y - height * 0.5, width, height), color, frame)


static func panel(parent: Node2D, id: String) -> Panel:
	var card := Panel.new()
	card.name = id
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card.z_index = 3
	card.add_theme_stylebox_override("panel", UI.skin().get_stylebox("dialogue", "PanelContainer"))
	parent.add_child(card)
	return card


## Keep the top corners clear for the local menu. Give the boss in Wilson's
## workshop a separate lane at the right edge, including his tallest idle pose.
static func header(card: Panel, status: Label, instructions: Label, title: String,
		state: String, hint: String, solved: bool, compact := false) -> void:
	var area := Rect2(44, 9, 348, 0) if compact else Rect2(96, 9, 448, 0)
	var width := int(area.size.x) - 20
	var title_label := card.get_node_or_null("Location") as Label
	if not title_label:
		title_label = Label.new()
		title_label.name = "Location"
		card.add_child(title_label)
	typeset(title_label, title, Rect2(8, 4, width + 4, 18), UI.GOLD, "", true)
	var message := wrap_words(state, width)
	var info := wrap_words(hint, width)
	var at := area.position + Vector2(10, 23)
	var height := (message.count("\n") + 1) * LINE
	typeset(status, message, Rect2(at, Vector2(width, height)), UI.MINT if solved else Color("addef8"))
	# Once solved, the completion text takes the place of the recipe.
	instructions.visible = not solved and not hint.is_empty()
	if instructions.visible:
		at.y += height + 2
		height = (info.count("\n") + 1) * LINE
		typeset(instructions, info, Rect2(at, Vector2(width, height)), UI.PAPER)
	area.end.y = at.y + height + 7
	card.position = area.position
	card.size = area.size
