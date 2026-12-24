extends Node2D
## One local illustration per puzzle socket. The controller supplies settings
## and the replicated light index. Animation never advances a puzzle timer.
const Art := preload("res://scripts/art/room_art.gd")
const Plate := preload("res://scripts/ui/puzzle_plate.gd")
const UI := preload("res://scripts/ui/midnight_ui.gd")
const Kind := PulsePuzzleDefinition.Kind
const SEA := Color("72eed6")
const DIM := Color("9e94ad")
const AMBER := Color("ffd579")
const PARTS := {
	Kind.ROUTING: [Art.BEND_PIPE, Art.BEND_PIPE, Art.BEND_PIPE],
	Kind.SIGNAL: [Art.BULB, Art.BULB, Art.BULB, Art.BULB],
	Kind.CALIBRATION: [Art.HOUSING, Art.HOUSING, Art.HOUSING],
	Kind.BEAT_ALIGNMENT: [Art.RECORD, Art.RECORD, Art.RECORD],
	Kind.LAYER_MIX: [Art.SPEAKER, Art.FORK, Art.MIXER],
	Kind.LINKED_NODES: [Art.SOCKET, Art.SOCKET, Art.SOCKET],
	Kind.ECHO_BRIDGE: [Art.LILY, Art.STAGE_MIRROR, Art.BRIDGE],
	Kind.SHARED_RESONANCE: [Art.CRYSTAL, Art.COIL, Art.CRYSTAL],
	Kind.ROOT_CONNECTIONS: [Art.OAK, Art.PETAL, Art.BELL],
	Kind.MEMORY_PAIRS: [Art.HOUSE, Art.JOURNAL, Art.PHONOGRAPH],
	Kind.ONE_MANY: [Art.LILY, Art.ROOTS, Art.PETAL],
}

var kind: int
var channel: int
var operation: int
var part: int
var setting := 0
var active := false
var solved := false
var output := 0
var goal := 0
var _steps := 3
var _tick := 0
var _pulse := 0
var _previous := 0
var _caption: Label
var _rest := Vector2.ZERO
var prompt_title := ""


func bind(definition: PulsePuzzleDefinition) -> void:
	var device := get_parent()
	kind = definition.kind
	channel = device.channel
	operation = device.operation
	_caption = device.get_node("Label")
	# Preserve the authored artwork on its editable scene and retain its
	# physical socket. The visible instrument is rendered by this layer.
	device.get_node("Art").hide()
	texture_filter = TEXTURE_FILTER_NEAREST
	if operation > 0:
		part = Art.REPLAY if operation == 1 else Art.RESET
		var side := global_position.x < 125
		Plate.badge(_caption, "Replay" if operation == 1 else "Reset",
				Vector2(75, 5) if side else Vector2(0, 13), 64, AMBER)
		_rest = _caption.position
		return
	part = PARTS[kind][channel]
	if kind == Kind.CALIBRATION:
		_steps = definition.cycle_size if definition.cycle_size > 0 else 5
	if kind != Kind.SIGNAL:
		goal = definition.target[channel]


func sync(definition: PulsePuzzleDefinition, number: int, gauge: int, lit: bool,
		complete: bool, animate: bool) -> void:
	if animate:
		_previous = setting
	setting = number
	solved = complete
	output = gauge
	active = lit
	if animate:
		_pulse = 6
	queue_redraw()
	if operation > 0:
		return
	var title := ""
	var detail := ""
	var width := 116
	var center := Vector2(0, 21)
	var color := SEA if active else UI.PAPER
	match kind:
		Kind.ROUTING:
			title = "Relay " + "ABC"[channel]
			detail = ["OFF", "SOUTH", "EAST"][posmod(setting, 3)]
			width = 76
			# Keep the south branch exposed at the second relay.
			if channel == 1:
				center = Vector2(61, -31)
		Kind.SIGNAL:
			title = "ABCD"[channel]
			detail = "SCAN" if active else ("SYNC" if complete else "Ready")
			width = 70
			color = AMBER if active else (SEA if solved else UI.PAPER)
		Kind.CALIBRATION:
			var mixed := not definition.value_labels.is_empty()
			title = definition.control_labels[channel] if mixed else ["Frequency", "Amplitude", "Phase"][channel]
			title += " " + definition.value_labels[setting] if mixed else " " + str(setting)
			detail = "%d / Target %d" % [output, goal]
			width = 124
		Kind.ECHO_BRIDGE:
			title = ["Source", "Mirror", "Trim"][channel]
			detail = definition.value_labels[setting]
			width = 72
		_:
			title = definition.control_labels[channel]
			detail = definition.value_labels[setting]
			width = 132 if kind in [Kind.MEMORY_PAIRS, Kind.ONE_MANY, Kind.SHARED_RESONANCE] else 110
			if kind == Kind.MEMORY_PAIRS:
				# Keep each phrase on two lines above the paired response.
				title = Plate.wrap_words(title, 98)
				center.y = 29
	prompt_title = title.replace("\n", " ")
	Plate.badge(_caption, title + "\n" + detail, center, width, color, "keycap" if active else "status")
	_rest = _caption.position


func place_caption(occupied: Array[Rect2]) -> void:
	var origin := get_parent().global_position as Vector2
	var preferred := Rect2(origin + _rest, _caption.size)
	var above := preferred
	var gap := 65 if kind in [Kind.CALIBRATION, Kind.BEAT_ALIGNMENT] else 47
	above.position.y = origin.y - _caption.size.y - gap
	if kind == Kind.ROUTING and channel == 0:
		above.position.x += 21
	var below := preferred
	below.position.y = origin.y + 36
	var options: Array[Rect2] = [preferred, above, below]
	if kind == Kind.ROOT_CONNECTIONS:
		options = [preferred, below, above]
	if operation > 0:
		options = [preferred]
		for offset in [21, -85, 48]:
			options.append(Rect2(origin + Vector2(offset, -18), _caption.size))
	var best := preferred
	var score := INF
	for box in options:
		if box.end.y > 310 or box.position.y < 88 or box.position.x < 12:
			continue
		var area := 0.0
		for obstacle in occupied:
			area += box.intersection(obstacle).get_area()
		if area < score:
			best = box
			score = area
		if is_zero_approx(area):
			break
	_caption.global_position = best.position
	_caption.modulate.a = 1.0 if score < 12 else 0.55
	occupied.append(best.grow(2))


func advance(tick: int) -> void:
	_tick = tick
	if _pulse > 0:
		_pulse -= 1
	elif operation > 0 or (kind == Kind.SIGNAL and not active and not solved):
		return
	queue_redraw()


func _draw() -> void:
	var pulse := sin((_tick + 3 * channel) * 0.47)
	var brightness := 0.51 + pulse * 0.11
	var warm := AMBER if kind == Kind.SIGNAL else SEA
	Art.shadow(self, 0, -1, 52)
	if active or (solved and operation == 0):
		Art.light(self, Vector2(0, -18), 60, 57, Color(warm, brightness * 0.68))
		Art.light(self, Vector2(0, -4), 58, 12, Color(warm, brightness))
	var lift := -roundi(sin(_pulse * PI / 6.0) * 3.0)
	if operation > 0:
		Art.place(self, part, 0, lift, 25, 28, DIM if solved else Color.WHITE)
		return
	match kind:
		Kind.SIGNAL:
			Art.place(self, part, 0, 0, 23, 40, Color("adc8ea") if not active else Color(2.2, 1.8, 1.0))
			if active:
				Art.light(self, Vector2(0, -25), 66, 67, Color(AMBER, 0.93))
				Art.light(self, Vector2(0, -26), 32, 30, Color(1.0, 0.98, 0.76, 1.0))
		Kind.ROUTING:
			Art.place(self, Art.SOCKET, 0, 1, 33, 30, DIM if setting == 0 else Color.WHITE)
			if setting != 0:
				draw_set_transform(Vector2(0, -16), PI * 0.5 if setting == 1 else 0.0)
				Art.place(self, part, 0, 12, 24, 24)
				draw_set_transform(Vector2.ZERO)
			if active:
				Art.light(self, Vector2(0, -14), 27, 27, Color(SEA, brightness))
		Kind.CALIBRATION:
			Art.place(self, part, 0, 0, 38, 36)
			var progress := smoothstep(0.0, 1.0, 1.0 - _pulse / 6.0)
			var angle := lerp_angle(TAU * _previous / _steps, TAU * setting / _steps, progress)
			Art.hand(self, Vector2(0, -17), angle, 13)
			_meter()
		Kind.BEAT_ALIGNMENT:
			Art.place(self, part, 0, lift, 39, 40)
			var angle := _tick * TAU / 14
			Art.light(self, Vector2(cos(angle) * 10, -11 + sin(angle) * 3 + lift), 7, 3, AMBER)
		Kind.ROOT_CONNECTIONS, Kind.MEMORY_PAIRS:
			Art.place(self, Art.TABLET, 0, 1, 39, 43, Color("afb1bf"))
			Art.place(self, part, 0, -9 + lift, 24, 23)
			if active:
				Art.light(self, Vector2(0, -10), 44, 15, Color(SEA, brightness))
		_:
			var size := Vector2(35, 38)
			if part == Art.BRIDGE:
				size = Vector2(41, 29)
			elif part in [Art.LILY, Art.ROOTS, Art.PETAL]:
				size = Vector2(37, 33)
			elif part in [Art.SPEAKER, Art.FORK]:
				size = Vector2(27, 40 + (2 if setting > 0 and pulse > 0.6 else 0))
			Art.place(self, part, 0, lift, int(size.x), int(size.y), DIM if setting == 0 and not solved else Color.WHITE)
			if setting > 0:
				for i in mini(3, setting):
					var age := (_tick + i * 8) % 15
					var point := Vector2(sin((age + channel) * 0.47) * 8, -13 - age * 1.7)
					Art.light(self, point, 9, 10, Color(SEA if active else AMBER, 1.0 - age / 16.0))


func _meter() -> void:
	# Twelve live segments with a single separate mark over the target.
	# Each segment belongs to a gauge, including both coupled side dials.
	for i in 12:
		var x := -42 + i * 7
		var tint := Color("443f55") if i >= output else (SEA if active else AMBER)
		draw_texture_rect_region(Art.RIBBONS, Rect2(x, -54, 7, 15), Rect2(70, 35, 31, 26), tint)
		if i + 1 == goal:
			Art.place(self, Art.CRYSTAL, x + 4, -50, 10, 12)
