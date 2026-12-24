extends Node2D
## Read-only view of the shared puzzle. Panel positions are taken from the
## authored control nodes. A late join draws the current state without bursts.
const Art := preload("res://scripts/art/room_art.gd")
const Plate := preload("res://scripts/ui/puzzle_plate.gd")
const Kind := PulsePuzzleDefinition.Kind
const Fx := preload("res://scripts/ui/pixel_fx.gd")
const SEA := Color("83f5d8")
const WARM := Color("ffcb72")

var _definition: PulsePuzzleDefinition
var _instruments: Array[Node2D] = []
var _points := PackedVector2Array()
var _card: Panel
var _title: String
var _compact := false
var _effects := Fx.new()
var _values: Array[int] = []
var _done := false
var _pending := false
var _power := 0
var _time := 0.0
var _tick := 0
var _exit_point := Vector2.ZERO
var _monuments := PackedVector2Array()


func prepare(puzzle: Node2D, definition: PulsePuzzleDefinition) -> void:
	name = "PulsePresentation"
	puzzle.add_child(self)
	z_index = -1
	texture_filter = TEXTURE_FILTER_NEAREST
	_definition = definition
	var room := puzzle.get_parent().get_parent()
	_title = String(room.room_id).capitalize()
	_compact = room.room_id == &"WilsonWorkshop"
	var title := room.get_node_or_null("RoomTitle") as Label
	if title:
		_title = title.text
		title.hide()
	_card = Plate.panel(puzzle, "PuzzlePlaque")
	for device in puzzle.get_children():
		if not device is Interactable or not device.has_node("Indicator"):
			continue
		var instrument: Node2D = device.get_node("Indicator")
		instrument.bind(definition)
		_instruments.append(instrument)
		if device.operation == 0:
			if device.channel >= _points.size():
				_points.resize(device.channel + 1)
			_points[device.channel] = device.position + Vector2(0, -17)
	if definition.kind == Kind.ROUTING:
		Plate.badge(puzzle.get_node("SourceLabel"), "Source", Vector2(119, 132), 58, WARM)
		_exit_point = puzzle.to_local(room.get_node("Objects/Forward").global_position) - Vector2(8, 24)
	if definition.kind == Kind.ROOT_CONNECTIONS:
		for i in 3:
			var label: Label = puzzle.get_node("Monument%d" % i)
			var pos := Vector2(_points[i].x, 112)
			_monuments.append(pos + Vector2(0, 16))
			Plate.badge(label, label.text, pos + Vector2(0, -13), 60, WARM)
	_effects.name = "PanelEffects"
	_effects.z_index = 2
	puzzle.add_child(_effects)
	visibility_changed.connect(_visibility)
	_visibility()


func _visibility() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_time += delta
	if _time < 0.08333333:
		return
	var frames := maxi(1, floori(_time * 12))
	_time = maxf(0.0, _time - frames / 12.0)
	_tick = (_tick + frames) % 5040
	var occupied: Array[Rect2] = []
	var hide_header := false
	var world := get_tree().get_first_node_in_group("active_game_world")
	if world and "players" in world:
		for actor in world.players.get_children():
			var actor_area := Rect2(actor.global_position - Vector2(15, 46), Vector2(30, 50))
			if actor.name_label.visible:
				actor_area = actor_area.merge(actor.name_label.get_global_rect())
			occupied.append(actor_area)
			if actor.get_node("Interactor").is_local_player():
				hide_header = _card.get_global_rect().intersects(actor_area)
	_card.visible = not hide_header
	var puzzle := get_parent()
	puzzle.get_node("Status").visible = not hide_header
	puzzle.get_node("Instructions").visible = not hide_header and not _done and not _definition.instructions.is_empty()
	if not hide_header:
		occupied.append(_card.get_global_rect())
	if _definition.kind == Kind.ROUTING:
		occupied.append(puzzle.get_node("SourceLabel").get_global_rect())
	for socket in _monuments:
		occupied.append(Rect2(socket - Vector2(32, 40), Vector2(64, 48)))
	for device in _instruments:
		var size := Vector2(24, 27) if device.operation else Vector2(39, 41)
		occupied.append(Rect2(device.global_position - Vector2(size.x * 0.5, size.y), size))
	for device in _instruments:
		device.place_caption(occupied)
		device.advance(_tick)
	if _definition.kind in [Kind.ROUTING, Kind.ROOT_CONNECTIONS, Kind.LINKED_NODES,
			Kind.ECHO_BRIDGE, Kind.SHARED_RESONANCE, Kind.ONE_MANY]:
		queue_redraw()


func display(values: Array[int], done: bool, light: int, state: String) -> void:
	var puzzle := get_parent()
	var kind := _definition.kind
	var initial := _values.is_empty()
	var completed := done and not _done and not initial
	_pending = kind == Kind.ECHO_BRIDGE and int(StoryManager.get_global(_definition.auxiliary_keys[0], -1)) >= 0
	Plate.header(_card, puzzle.get_node("Status"), puzzle.get_node("Instructions"),
			_title, state, _definition.instructions, done, _compact)
	var gauges := values.duplicate()
	if kind == Kind.CALIBRATION:
		gauges[0] = values[0] * 2 + values[2]
		gauges[1] = values[1] * 2
		gauges[2] = values[2] * 2 + values[0]
	_power = 0
	if kind == Kind.ROUTING:
		for i in 3:
			if values[i] != _definition.target[i]:
				break
			_power += 1
	for device in _instruments:
		if device.operation > 0:
			device.sync(_definition, 0, 0, false, done, false)
			continue
		var index: int = device.channel
		if kind == Kind.SIGNAL:
			device.sync(_definition, 0, 0, light == index, done, false)
			if completed:
				_effects.play(&"star-burst-pickup", _points[index], 0.78, SEA)
			continue
		var changed := not initial and _values[index] != values[index]
		var lit: bool = gauges[index] == _definition.target[index]
		if kind == Kind.ROUTING:
			lit = index < _power
		elif kind == Kind.ECHO_BRIDGE and index == 1 and _pending:
			lit = false
		elif kind == Kind.MEMORY_PAIRS:
			# A partial answer never discloses whether a memory pair is correct.
			lit = done
		device.sync(_definition, values[index], gauges[index], lit, done, changed)
		if completed:
			_effects.play(&"holy-cast", _points[index], 0.68, SEA)
		elif changed:
			_effects.play(_family(), _points[index], 0.54, SEA if lit else WARM)
	_values.assign(values)
	_done = done
	queue_redraw()


func _family() -> StringName:
	match _definition.kind:
		Kind.ROUTING, Kind.SIGNAL, Kind.CALIBRATION:
			return &"music-notes" if _definition.cycle_size == 3 else &"lightning-cast"
		Kind.BEAT_ALIGNMENT, Kind.LAYER_MIX:
			return &"music-notes"
		Kind.LINKED_NODES, Kind.ECHO_BRIDGE, Kind.SHARED_RESONANCE:
			return &"water-cast"
		Kind.MEMORY_PAIRS:
			return &"attack-glint"
		_:
			return &"nature-cast"


func _flow(a: Vector2, b: Vector2, on: bool, strand: Art.Strand, offset: int,
		shade := SEA, width := 14) -> void:
	Art.strand(self, strand, a, b, width, Color.WHITE if on else Color("867991"))
	if on:
		var at := a.lerp(b, ((_tick + offset) % 18) / 18.0)
		Art.light(self, at, 21, 21, Color(shade, 0.74))
		Art.light(self, at, 7, 7, Color.WHITE)


func _routing() -> void:
	var a := _points[0]
	var b := _points[1]
	var c := _points[2]
	var source := Vector2(117, a.y)
	var elbow := Vector2(b.x, c.y)
	var bend := Vector2(_exit_point.x - 43, c.y)
	var rise := Vector2(bend.x, _exit_point.y)
	_flow(source, a, true, Art.Strand.CURRENT, 0)
	Art.place(self, Art.SOURCE, source.x, source.y + 12, 27, 37)
	Art.light(self, source - Vector2(0, 5), 27, 34, Art.FROST)
	var paths := [[a, b], [b, elbow, c], [c, bend, rise, _exit_point]]
	for i in 3:
		var live := _power > i
		for n in range(1, paths[i].size()):
			var start: Vector2 = paths[i][n - 1]
			var end: Vector2 = paths[i][n]
			_flow(start, end, live, Art.Strand.CURRENT if live else Art.Strand.PIPE, n * 7)
			if n > 1:
				Art.place(self, Art.GEARS, start.x, start.y + 5, 15, 10)
		if _values[i] != 0 and _values[i] != _definition.target[i]:
			var point := _points[i]
			var dir := Vector2.DOWN if _values[i] == 1 else Vector2.RIGHT
			_flow(point, point + dir * 23, _power == i, Art.Strand.ARC, 0, WARM, 11)


func _draw() -> void:
	if _values.is_empty():
		return
	match _definition.kind:
		Kind.ROUTING:
			_routing()
		Kind.ROOT_CONNECTIONS:
			var motifs := [Art.BELL, Art.PETAL, Art.OAK]
			for i in 3:
				var v := _values[i]
				if v == 0:
					continue
				var correct := v == _definition.target[i]
				var socket := _monuments[(v + 1) % 3]
				_flow(_points[i], socket, correct,
						Art.Strand.BLOOM if correct else Art.Strand.ROOT, i * 7, WARM, 13)
			for i in 3:
				var pos := _monuments[i]
				Art.place(self, motifs[i], pos.x, pos.y + 6, 29, 24)
		Kind.LINKED_NODES, Kind.ECHO_BRIDGE, Kind.SHARED_RESONANCE, Kind.ONE_MANY:
			for i in 2:
				var a := _points[i]
				var b := _points[i + 1]
				if _definition.kind == Kind.SHARED_RESONANCE and i == 1:
					a = _points[2]
					b = _points[1]
				var lit := _values[i] > 0 or (_pending and i == 0)
				_flow(a, b, lit, Art.Strand.BLOOM if _definition.kind == Kind.ONE_MANY else Art.Strand.WATER, i * 9)
			if _pending:
				Art.place(self, Art.HOURGLASS, _points[1].x, _points[1].y - 22, 16, 22)
