extends SceneTree
## Run after editor import with --headless -s res://tests/battle_fx_test.gd.
## Omit --headless and add -- --fx-preview for 640x360 PNGs in user://vs04.
class LocalWorld extends Node:
	var offline_mode := true

var failures := 0
var frames := 0
var packets := 0
var encounters := 0
var peak := 0
var peak_details := 0
var seen := {}
var rendered := {}
var battle: Node
var controller: Node
var arena: Control
var preview := false
var roster: Array[Dictionary] = []
var timeline := BattleAttackPatterns.Timeline.new()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func publish(phase: BattleModel.Phase) -> void:
	controller.model.phase = phase
	controller._elapsed = 0.0
	controller._publish()
	controller.set_physics_process(false)

func capture(name: String) -> void:
	if not preview: return
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png("user://vs04/" + name + ".png")
	check(error == OK, "Could not capture " + name)

func check_sheets() -> void:
	for key: StringName in PixelSheet.CLIPS:
		var sheet := PixelSheet.new(key)
		check(sheet.cell == sheet.cell.round(), "Noninteger source cell " + key)
		check(sheet.pivot.x <= sheet.cell.x and sheet.pivot.y <= sheet.cell.y, "Source pivot " + key)
		check(sheet.count > 0 and sheet.seconds > 0, "Timing " + key)
	var glyphs := {}
	for key: String in BattleAttackMarks.MARKS:
		var mark: String = BattleAttackMarks.MARKS[key][2]
		check(not glyphs.has(mark) and mark.length() == 29, "Missing or duplicate attack mark " + key)
		glyphs[mark] = key

func visit(id: String) -> void:
	seen[id] = true
	check(BattleAttackMarks.MARKS.has(id), "No effect for " + id)

func prepare(attack: BattleAttackDefinition, final: bool) -> Dictionary:
	var model: BattleModel = controller.model
	model.final_attack_active = final
	var params: Dictionary = controller._attack_parameters(attack)
	return {"pattern_id":String(attack.pattern_id), "params":params, "name":attack.display_name,
		"duration":controller._selected_attack_duration(attack), "seed":controller.battle_id * 10007 + model.turn * 7919}

func sample(packet: Dictionary, time: float) -> void:
	var params: Dictionary = packet.params
	var expected := 0
	var trial := false
	if BattleJherome.enabled(packet):
		var component := BattleJherome.component(packet, time)
		trial = component.pattern == "creator_trials"
		if trial:
			for member in controller.model.members:
				controller._personal.move(member, Vector2.ZERO, 0.016, component.params, component.time, packet.seed, 120.0)
			expected = controller._personal.hazards(1).size()
	if not trial:
		if BattleLance.enabled(packet): timeline.update_arena(BattleArenaMorph.sample(params.get("arena_steps", []), time))
		expected = timeline.evaluate(time).size()
	controller._elapsed = time
	controller._update_positions()
	# Freeze the render clock at the exact sample (including warning thresholds).
	arena._attack_sync_time_msec = 0
	await process_frame
	frames += 1
	var count: int = arena.get_active_hazard_count()
	var fx: BattleAttackFX = arena._effects
	check(count == expected, "%s @ %.3f expected %d hazards, got %d" % [packet.pattern_id, time, expected, count])
	check(is_equal_approx(fx._time, time), "Effect clock missed " + String(packet.pattern_id))
	check(fx._details <= BattleAttackFX.DETAIL_LIMIT and fx._tracked <= BattleAttackFX.TRACK_LIMIT, "Unbounded effects")
	peak = maxi(peak, count)
	peak_details = maxi(peak_details, fx._details)
	rendered[fx._main] = true
	for component in fx._active: rendered[component] = true

func exercise(packet: Dictionary, tag: String) -> void:
	if not packet.has("params"):
		check(false, "Missing attack packet for " + tag)
		return
	packets += 1
	packet.attack_id = "preview-%d" % packets
	var params: Dictionary = packet.params
	var model: BattleModel = controller.model
	# Provide deterministic sample locks just as a synchronized snapshot would.
	for i in range(params.get("targets", []).size()):
		params.targets[i] = model.members[i % roster.size()].position
		if params.has("partner_targets"):
			params.partner_targets[i] = model.members[(i + 1) % roster.size()].position
			params.target_groups[i] = model.members.map(func(m: BattleParticipant) -> Vector2: return m.position)
	controller.attack_state = packet
	var original := packet.duplicate(true)
	controller._personal.clear()
	if BattleJherome.enabled(packet): controller._personal.configure(params.creator_roster)
	timeline.configure(packet.pattern_id, packet.seed, params)
	visit(packet.pattern_id)
	var times: Array[float] = [0.18, 0.75, 1.45, 1.483, 2.18, 2.213, 3.48]
	for segment in params.get("segments", []):
		visit(segment.pattern)
		times.append(float(segment.offset) + 0.1)
		times.append(float(segment.offset) + 1.37)
		times.append(float(segment.offset) + 1.40)
	times.append(float(packet.duration) - 0.15)
	times.sort()
	publish(BattleModel.Phase.DODGE)
	var last := -1.0
	var high := -1
	for time in times:
		if time >= float(packet.duration) or is_equal_approx(last,time): continue
		last = time
		await sample(packet, time)
		var count: int = arena.get_active_hazard_count()
		if preview and count >= high:
			high = count
			await capture(tag)
	check(original == packet, "Modified source packet " + tag)
	controller.attack_state = {}
	model.final_attack_active = false
	publish(BattleModel.Phase.EVALUATE_RESULTS)
	check(arena.get_active_hazard_count() == 0 and not arena.is_processing(), "Effects survived dodge " + tag)

func encounter(file: String, variant := "") -> void:
	encounters += 1
	var enemy: BattleEnemyDefinition = load("res://data/enemies/" + file + ".tres")
	var model: BattleModel = controller.model
	controller.enemy = enemy
	controller.battle_id += 1
	check(model.initialize(roster, enemy), "Initialize " + file)
	if enemy.enemy_id == &"jherome":
		model.enemy_state.route_variant = "pacifist" if file.ends_with("pacifist") else variant
		if variant == "genocide": file += "_genocide"
	model.enemy_state.opening_done = true
	publish(BattleModel.Phase.START)
	await process_frame
	await process_frame
	check(String(arena.fx_theme.id) == file, "Encounter theme " + file)
	var fight: Node2D = battle.portrait._fight
	if enemy.enemy_id == &"dummy":
		for member in model.members: member.command = BattleModel.Command.FIGHT
		model.resolve_actions(enemy)
		publish(BattleModel.Phase.RESOLVE_PLAYER_ACTIONS)
		await process_frame
		check(fight._hits == 3 and fight._fighters.size() == 4, "Confirmed hits and four player trails")
		var previous_age: float = fight._age
		publish(BattleModel.Phase.RESOLVE_PLAYER_ACTIONS)
		check(fight._age == previous_age, "Snapshot replayed impacts")
		check(battle.ui.get_global_rect().end.y <= root.get_visible_rect().size.y, "Portrait pushed commands out of bounds")
		model.initialize(roster, enemy)
		for i in range(3):
			model.turn = i + 1
			await exercise(controller._create_attack_state(), file + str(i))
	else:
		if enemy.enemy_id == &"jherome" and enemy.opening_attack != null:
			model.enemy_state.opening_done = false
			await exercise(controller._create_attack_state(), file + "_opening")
			model.enemy_state.opening_done = true
		for aggressive in [false, true]:
			model.turn = 7 if aggressive else 1
			model.enemy_health = roundi(model.enemy_max_health * 0.46) if aggressive else model.enemy_max_health
			for attack in (enemy.aggressive_attacks if aggressive else enemy.attacks):
				await exercise(prepare(attack, false), file + "_" + String(attack.pattern_id) + ("_hard" if aggressive else ""))
		check(enemy.final_attack != null and enemy.final_sequence != null, "Final sequence " + file)
		model.final_attack_pending = true
		publish(BattleModel.Phase.ENEMY_ATTACK)
		await process_frame
		check(battle.portrait._charge._final, "Ultimate charge " + file)
		model.final_attack_pending = false
		for clip in enemy.final_sequence.clips:
			for entry in clip.attacks: visit(entry.pattern)
		await exercise(prepare(enemy.final_attack, true), file + "_final")
	publish(BattleModel.Phase.IDLE)
	await process_frame
	check(arena.fx_theme == null and not fight.is_processing(), "Ended encounter retained effects")

func run() -> void:
	preview = "--fx-preview" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if preview: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://vs04"))
	check_sheets()
	for i in range(4):
		roster.append({"peer_id":i + 1, "player_id":str(i + 1), "slot":i, "name":PlayableCharacters.for_slot(i).capitalize()})
	var world := LocalWorld.new()
	root.add_child(world)
	# Keep streamed music out of an accelerated graphics-only test. The dummy
	# audio thread can otherwise still be decoding a loop at SceneTree.quit().
	root.get_node("AudioManager")._ending = "fx_test"
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	world.add_child(battle)
	controller = battle.controller
	arena = battle.arena
	for file in ResourceLoader.list_directory("res://data/enemies/"):
		if not file.ends_with(".tres"): continue
		await encounter(file.get_basename(), "neutral")
	await encounter("jherome", "genocide")
	check(seen.size() == BattleAttackMarks.MARKS.size(), "Unreferenced or missing pattern definition")
	for id in seen:
		check(rendered.has(id), "Never rendered " + id)
	check(peak > 0 and peak_details > 0, "No rendered coverage")
	world.queue_free()
	await process_frame
	for child in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer: child.stop()
	await create_timer(0.5).timeout
	print("[VS04] %d definitions/routes, %d patterns, %d packets, %d samples, %d rendered patterns, peak %d hazards / %d decorated" % [
		encounters, seen.size(), packets, frames, rendered.size(), peak, peak_details])
	print("PASS: battle FX coverage and presentation isolation" if failures == 0 else "FAIL: %d battle FX checks" % failures)
	quit(0 if failures == 0 else 1)
