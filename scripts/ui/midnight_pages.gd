class_name MidnightPages
extends RefCounted
## Keep source offsets, including spaces and mandatory line breaks. Resizing can
## then find the same text in the new layout without touching a story revision.
var source := ""
var starts := PackedInt32Array([0])
var index := 0

func reflow(text: String, box: Label, anchor := 0) -> void:
	source = text
	index = 0
	starts = PackedInt32Array([0])
	if text.is_empty() or box.size.x <= 0 or box.size.y <= 0: return
	var font := box.get_theme_font("font")
	var pixels := box.get_theme_font_size("font_size")
	var spacing := box.get_theme_constant("line_spacing")
	var paragraph := TextParagraph.new()
	paragraph.width = floorf(box.size.x)
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(text, font, pixels)
	var height := 0.0
	var base_height := ceilf(font.get_height(pixels))
	for line in range(paragraph.get_line_count()):
		var line_height := maxf(base_height, ceilf(paragraph.get_line_size(line).y))
		# Label reserves a final empty line that TextParagraph excludes. Keep
		# it with its preceding line to avoid an empty page at the end.
		if line == paragraph.get_line_count() - 1 and text.ends_with("\n"):
			line_height += spacing + base_height
		var start := paragraph.get_line_range(line).x
		if height > 0 and height + line_height > box.size.y and start > starts[-1]:
			starts.append(start)
			if anchor >= start: index = starts.size() - 1
			height = 0
		height += line_height + spacing

func page() -> String:
	if last(): return source.substr(starts[index])
	# A mandatory break at the boundary already starts the next page.
	return source.substr(starts[index], starts[index + 1] - starts[index]).trim_suffix("\n")

func last() -> bool:
	return index == starts.size() - 1

func advance() -> void:
	if not last(): index += 1
