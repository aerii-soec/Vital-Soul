extends "res://tests/battle_fx_test.gd"
## Run with --headless --audio-driver Dummy --max-fps 120 -s res://tests/vs05_audio_test.gd.
## Real mix frames and production components. Does not require a sound device.
const Catalog := preload("res://scripts/audio/sfx_catalog.gd")
const Cleanup := preload("res://tests/audio_cleanup.gd")
var sound: Node
var mix: Node
var save: Node
var checks := 0

func verify(condition: bool, message: String) -> void:
	checks += 1
	check(condition, message)

func played(id: StringName) -> bool:
	return mix._last.has(id)

func pause_for(seconds: float) -> void:
	var deadline := Time.get_ticks_msec() + roundi(seconds * 1000)
	while Time.get_ticks_msec() < deadline: await process_frame

func inventory() -> void:
	var n := 0
	for bus in ["Master", "Music", "SFX", "UI", "Combat", "Gamble", "Environment", "Footsteps", "Dialogue"]:
		var index := AudioServer.get_bus_index(bus)
		verify(index >= 0, "Missing bus " + bus)
		if index > 0:
			verify(AudioServer.get_bus_send(index) == ("Master" if bus in ["SFX", "Music"] else "SFX"), "Routing " + bus)
	for event in Catalog.EVENTS:
		verify(Catalog.SAMPLES.has(event) and Catalog.SAMPLES[event].size() > 0, "Unassigned " + String(event))
		for stream: AudioStreamWAV in Catalog.SAMPLES[event]:
			verify(stream.get_length() > 0 and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, "Bad WAV " + String(event))
			verify(ResourceLoader.exists(stream.resource_path), "Missing stream " + stream.resource_path)
			n += 1
		if Catalog.SAMPLES[event].size() > 1:
			var previous: AudioStream = mix._sample(event, -1)
			for i in 6:
				var next: AudioStream = mix._sample(event, -1)
				verify(previous != next, "Immediate repeat " + String(event))
				previous = next
	for id in mix.LOOP_IDS:
		var player: AudioStreamPlayer = mix._loops[id]
		verify(player.stream != Catalog.SAMPLES[id][0] and player.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Loop isolation " + String(id))
		verify(player.stream.format == AudioStreamWAV.FORMAT_16_BITS, "Loop PCM " + String(id))
	var feedback := load("res://scripts/audio/battle_sfx.gd")
	for id in BattleAttackMarks.MARKS:
		if id == "boss_final_sequence": continue
		var cue: StringName = feedback.SHOTS.get(id, StringName("emman_" + id))
		verify(Catalog.SAMPLES.has(cue), "No attack group " + id)
	print("VS05 inventory ", n, " samples, ", Catalog.EVENTS.size(), " cues, ", BattleAttackMarks.MARKS.size(), " patterns")

# Measure the loudest 50 ms, so a single loud sample cannot pass for an
# audible attack. Capture Master before the first room or menu starts music.
func strongest_window(frames: PackedVector2Array) -> float:
	var width := roundi(AudioServer.get_mix_rate() * 0.05)
	var energy := 0.0
	var best := 0.0
	for i in frames.size():
		energy += frames[i].length_squared()
		if i >= width: energy -= frames[i - width].length_squared()
		best = maxf(best, energy)
	return linear_to_db(maxf(0.000001, sqrt(best / (2.0 * width))))

func attack_levels() -> void:
	var bus := AudioServer.get_bus_index("SFX")
	var previous := AudioServer.get_bus_volume_db(bus)
	var muted := AudioServer.is_bus_mute(bus)
	AudioServer.set_bus_mute(bus, false)
	AudioServer.set_bus_volume_db(bus, linear_to_db(0.65))
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	var levels := {}
	for event in [&"swing_will", &"swing_heart", &"swing_mind", &"swing_spark", &"impact_hit",
			&"battle_damage", &"warn_wilson", &"shot_scan", &"shot_crockery", &"final_release"]:
		mix.stop_all()
		await pause_for(0.08)
		capture.clear_buffer()
		mix.play(event, 0.0, 1.0, Vector2.INF, 0)
		await pause_for(0.34)
		var level := strongest_window(capture.get_buffer(capture.get_frames_available()))
		levels[event] = snappedf(level, 0.1)
		verify(level >= -29.0 and level < -14.0, "%s at 65%% SFX measured %.1f dBFS" % [event, level])
	mix.stop_all()
	AudioServer.set_bus_mute(bus, true)
	await pause_for(0.12)
	capture.clear_buffer()
	sound.play_event(&"shot_scan")
	await pause_for(0.24)
	var silent := capture.get_buffer(capture.get_frames_available())
	verify(not silent.is_empty() and strongest_window(silent) < -80.0, "Muted attack reached Master")
	mix.stop_all()
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	AudioServer.set_bus_volume_db(bus, previous)
	AudioServer.set_bus_mute(bus, muted)
	print("VS05 attacks at 65% SFX, 50 ms RMS dBFS ", levels)

func warning_edges() -> void:
	var feedback = load("res://scripts/audio/battle_sfx.gd").new()
	var art := BattleAttackFX.new()
	feedback._boss = "wilson"
	feedback._art = art
	art._main = "diagnostic_sweep"
	feedback._begin_dodge({"attack": {"pattern_id": art._main}}, false)
	# Each lock lasts 1.25 s. The next begins less than 1.3 s after the
	# previous lock ends, even though the onsets are two seconds apart.
	for step in [[0.0, -1, &"warn_wilson"], [1.24, -1, &""], [1.25, 1, &"shot_scan"],
			[1.55, 1, &""], [2.0, -1, &"warn_wilson"], [3.24, -1, &""], [3.25, 1, &"shot_scan"]]:
		mix.stop_all()
		art._time = step[0]
		art.sound_groups[art._main] = step[1]
		feedback._groups()
		verify(mix._last.is_empty() if step[2] == &"" else played(step[2]), "Wilson cue at %.2f" % step[0])
	mix.stop_all()
	feedback.free()

func play_mix() -> void:
	var sfx := AudioServer.get_bus_index("SFX")
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(sfx, capture)
	sound.show_menu()
	await pause_for(0.12)
	var music: AudioStreamPlayer = sound._music
	var original := music.stream
	var pos := music.get_playback_position()
	capture.clear_buffer()
	for event in [&"ui_confirm", &"battle_damage", &"blip_warm", &"world_switch", &"gamble_spin"]:
		sound.play_event(event)
	await pause_for(0.31)
	var data := capture.get_buffer(capture.get_frames_available())
	var peak_level := 0.0
	for frame in data: peak_level = maxf(peak_level, maxf(absf(frame.x), absf(frame.y)))
	verify(data.size() > 0 and peak_level > 0.00001 and peak_level < 1.0, "Missing or clipped SFX bus output")
	verify(music.playing and music.stream == original and music.get_playback_position() > pos, "Music stopped or restarted")
	AudioServer.remove_bus_effect(sfx, AudioServer.get_bus_effect_count(sfx) - 1)
	print("VS05 captured ", data.size(), " frames on SFX, peak ", peak_level)
	var button := Button.new()
	root.add_child(button)
	sound._attach_ui(button)
	sound._attach_ui(button)
	var handlers := 0
	for link in button.pressed.get_connections():
		if link.callable.get_object() == sound: handlers += 1
	verify(handlers == 1, "Duplicate UI audio connections")
	mix.stop_all()
	button.pressed.emit()
	verify(played(&"ui_confirm"), "Button event")
	button.queue_free()
	mix.stop_all()
	var original_count: int = mix.get_child_count()
	for i in 400:
		var event: StringName = Catalog.EVENTS.keys()[i % Catalog.EVENTS.size()]
		if event not in mix.LOOP_IDS: mix.play(event, 0.0, 1.0, Vector2.INF, 0)
		mix.play(&"step_wood", -8.0, 1.0, Vector2.ZERO, i % 3)
	verify(mix.get_child_count() == original_count and original_count == mix.SHARED + mix.SPATIAL + 2, "Voice pool grew")
	var tally := {}
	for slot in mix._voices:
		if slot.player.playing: tally[slot.group] = int(tally.get(slot.group, 0)) + 1
	for group in tally: verify(tally[group] <= mix.GROUP_CAP[group], "Bus cap " + group)
	mix.stop_all()
	for player in mix.get_children():
		if player is AudioStreamPlayer or player is AudioStreamPlayer2D: verify(not player.playing, "Orphan voice")

func pulse() -> void:
	mix.end_battle()
	mix.stop_all()
	var heart: AudioStreamPlayer = mix._loops[&"heartbeat"]
	mix.health(0.30)
	verify(played(&"danger") and not heart.playing, "Low HP threshold")
	mix.health(0.20)
	await pause_for(0.52)
	verify(heart.playing and heart.volume_db > -32, "Critical HP start")
	var original := heart.get_stream_playback()
	mix.health(0.21)
	mix.health(0.10)
	await pause_for(0.34)
	verify(heart.pitch_scale > 1.23 and original == heart.get_stream_playback(), "Urgent threshold or pulse restart")
	paused = true
	await process_frame
	verify(heart.stream_paused, "Heartbeat did not pause")
	paused = false
	await process_frame
	verify(not heart.stream_paused, "Heartbeat did not resume")
	mix.suspend(true)
	verify(not heart.playing, "Focus loss did not stop loop")
	mix.suspend(false)
	await pause_for(0.08)
	verify(heart.playing, "Focus regain did not restore pulse")
	mix.health(0.24)
	await pause_for(0.42)
	verify(not heart.playing, "Heartbeat did not fade on recovery")
	mix.health(0.40)
	verify(played(&"recover"), "Recovery event")
	mix.health(0.07)
	await pause_for(0.08)
	mix.health(0)
	verify(not heart.playing, "Death loop")
	mix.end_battle()

func walk() -> void:
	var surfaces := {}
	var player: CharacterBody2D = load("res://scenes/player/player.tscn").instantiate()
	player.external_movement_driver = true
	root.add_child(player)
	var ambient := false
	for path in ["arrival_wake", "chapter1/hearthbeat_road", "chapter1/wilson_workshop", "chapter2/stillwater_crossing",
			"chapter3/old_quarter", "chapter3/renz_approach", "chapter3/rehearsal_hall", "chapter5/nim_chamber"]:
		var room: Node2D = load("res://scenes/world/" + path + ".tscn").instantiate()
		root.add_child(room)
		await process_frame
		var world = sound._world_sound
		if room.background_music:
			ambient = true
			verify(sound._music.stream == room.background_music and sound._music.playing, "Room music " + path)
			var playback = sound._music.get_stream_playback()
			sound.play_event(&"world_save")
			sound.play_event(&"world_load")
			verify(playback == sound._music.get_stream_playback(), "Room playback was replaced")
		for y in range(40, 330, 12):
			for x in range(32, 601, 12):
				var point := room.to_global(Vector2(x, y))
				var surface: String = world.terrain(point)
				if surfaces.has(surface): continue
				surfaces[surface] = true
				var key: StringName = world.SURFACES[surface]
				mix.stop_all()
				world.reset_steps()
				sound.footsteps(player, point - Vector2(22, 0), false)
				sound.footsteps(player, point - Vector2(22, 0), true)
				verify(not played(key), "Blocked movement " + surface)
				sound.footsteps(player, point, true)
				verify(played(key), "Footstep " + surface)
				var positioned := false
				for slot in mix._voices:
					if slot.id == key and slot.player is AudioStreamPlayer2D and slot.player.global_position == point:
						positioned = true
				verify(positioned, "Source position " + surface)
				mix.stop_all()
				sound.footsteps(player, point + Vector2(22, 0), false)
				sound.footsteps(player, point + Vector2(200, 0), true)
				verify(not played(key), "Idle or teleport " + surface)
		sound.cross_room()
		verify(played(&"room_transition") or played(&"world_teleport"), "Room crossing")
		room.queue_free()
		await process_frame
		await process_frame
	verify(ambient, "No environment track exercised")
	verify(surfaces.size() == 8, "Terrain coverage " + str(surfaces.keys()))
	print("VS05 terrain ", surfaces.keys())
	player.queue_free()
	await process_frame

func fight() -> void:
	var world := LocalWorld.new()
	root.add_child(world)
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	world.add_child(battle)
	controller = battle.controller
	arena = battle.arena
	roster.append({"peer_id": 1, "player_id": "1", "slot": 0, "name": "Will", "character_id": "will"})
	var model: BattleModel = controller.model
	var enemy: BattleEnemyDefinition = load("res://data/enemies/leynard.tres")
	controller.enemy = enemy
	controller.battle_id += 1
	verify(model.initialize(roster, enemy), "Battle setup")
	mix.stop_all()
	publish(BattleModel.Phase.START)
	await pause_for(0.14)
	verify(played(&"boss_leynard"), "Boar introduction")
	verify(sound._music.playing and sound._music.stream == enemy.battle_music, "Leynard battle BGM")
	var music = sound._music.get_stream_playback()
	var member: BattleParticipant = model.members[0]
	publish(BattleModel.Phase.COMMAND_SELECTION)
	mix.stop_all()
	member.command = BattleModel.Command.FIGHT
	model.resolve_actions(enemy)
	publish(BattleModel.Phase.RESOLVE_PLAYER_ACTIONS)
	verify(played(&"swing_will") and not played(&"impact_hit"), "Windup before impact")
	await pause_for(0.21)
	verify(played(&"impact_hit") and played(&"wound_leynard"), "Confirmed contact")
	mix.stop_all()
	controller._publish()
	controller.set_physics_process(false)
	await pause_for(0.18)
	verify(not played(&"impact_hit") and not played(&"swing_will"), "Repeated snapshot replayed hit")
	model.next_turn()
	publish(BattleModel.Phase.COMMAND_SELECTION)
	member.command = BattleModel.Command.FIGHT
	member.gamble_status.fight_penalty = member.fight_damage
	model.resolve_actions(enemy)
	publish(BattleModel.Phase.RESOLVE_PLAYER_ACTIONS)
	await pause_for(0.20)
	verify(played(&"impact_miss") and not played(&"impact_hit"), "Zero damage feedback")
	mix.stop_all()
	model.final_attack_pending = true
	publish(BattleModel.Phase.ENEMY_ATTACK)
	verify(played(&"final_warning"), "Ultimate warning")
	await pause_for(1.03)
	verify(played(&"final_charge") and played(&"warn_leynard"), "Ultimate charge")
	model.final_attack_pending = false
	var packet := prepare(enemy.final_attack, true)
	packet.attack_id = "vs05-fixture"
	controller.attack_state = packet
	publish(BattleModel.Phase.DODGE)
	verify(played(&"final_release") and played(&"soul_arrive"), "Final release")
	timeline.configure(packet.pattern_id, packet.seed, packet.params)
	for t in [0.1, 0.37, 0.8, 1.18, 1.54, 1.92, 2.2, 2.95, 3.68, 4.1]:
		await sample(packet, t)
		await process_frame
	verify(played(&"shot_crockery") or played(&"shot_tray"), "No release from actual Leynard hazard batches")
	verify(sound._music.get_stream_playback() == music, "Battle playback restarted")
	member.health = 3
	publish(BattleModel.Phase.DODGE)
	await pause_for(0.14)
	verify(played(&"battle_damage") and mix._loops[&"heartbeat"].playing, "Local damage and critical HP")
	member.health = member.max_health
	publish(BattleModel.Phase.DODGE)
	verify(played(&"battle_heal"), "Healing")
	controller.attack_state = {}
	model.final_attack_active = false
	publish(BattleModel.Phase.EVALUATE_RESULTS)
	verify(played(&"final_fade"), "Final aftermath")
	model.outcome = "peaceful"
	publish(BattleModel.Phase.END)
	verify(played(&"battle_peace"), "Peaceful resolution")
	publish(BattleModel.Phase.IDLE)
	verify(not mix._loops[&"heartbeat"].playing and not mix._loops[&"gamble_reel"].playing, "Loops survived end")
	world.queue_free()
	await process_frame
	print("VS05 combat and boss track exercised in battle.tscn")


func preview_panel() -> void:
	var panel: Control = load("res://tools/audio/SFXPreview.tscn").instantiate()
	root.add_child(panel)
	await process_frame
	var played_count := 0
	for i in 6:
		panel._select_category(i)
		for j in panel._ids.size():
			panel._event.select(j)
			panel._select_event(j)
			var key: StringName = panel._ids[j]
			for v in panel._variant.item_count:
				panel._variant.select(v)
				panel._play()
				if key in mix.LOOP_IDS:
					verify(mix._loops[key].playing, "Preview loop " + String(key))
				else:
					verify(played(key), "Preview " + String(key))
				played_count += 1
				panel._stop()
	for i in range(6, panel._category.item_count):
		panel._select_category(i)
		verify(not panel._ids.is_empty(), "Empty preview filter")
	panel._stop_all()
	panel._spin()
	await pause_for(0.57)
	verify(played(&"gamble_spin") and mix._loops[&"gamble_reel"].playing, "Roll startup")
	await pause_for(1.55)
	for key in [&"gamble_reel_stop", &"gamble_stop_two", &"gamble_stop_three", &"gamble_tick", &"gamble_lock", &"gamble_jackpot", &"gamble_reward"]:
		verify(played(key), "Roll cue " + String(key))
	verify(not mix._loops[&"gamble_reel"].playing, "Loop past last stop")
	if played(&"gamble_reward"):
		verify(mix._last[&"gamble_reward"] >= mix._last.get(&"gamble_jackpot", 0), "Premature reward")
	panel._stop_all()
	panel.queue_free()
	await process_frame
	print("VS05 preview starts ", played_count, " samples")

func outcomes() -> void:
	var game = load("res://scripts/audio/gamble_sfx.gd").new()
	var found := {}
	var member := BattleParticipant.new()
	member.health = 8
	for seed_value in range(12000):
		var roll := BattleModel.GAMBLE.roll(seed_value, member)
		var key: StringName = game.result_event(roll)
		if found.has(key): continue
		found[key] = true
		mix.stop_all()
		var original := roll.duplicate(true)
		game.begin(roll)
		game.spin(roll, 0.02, 1.5, 0)
		game.spin(roll, 0.59, 1.5, 1)
		verify(played(&"gamble_reel_stop"), "First stop")
		mix._last.clear()
		game.spin(roll, 0.60, 1.5, 1)
		verify(not played(&"gamble_reel_stop"), "Double stop on refresh")
		game.spin(roll, 1.12, 1.5, 3)
		verify(not mix._loops[&"gamble_reel"].playing, "Lost stop")
		game.reveal(roll, false)
		verify(played(key) and not played(&"gamble_reward"), "Premature benefit")
		game.reveal(roll, true)
		verify(roll == original, "Mutated host roll")
		if key == &"gamble_bust": verify(not played(&"gamble_reward"), "Rewarded bust")
		game.close()
		verify(played(&"gamble_close"), "Roll close")
		if found.size() == 7: break
	verify(found.size() == 7, "Missing outcome " + str(found))
	mix.stop_all()
	game.begin({})
	verify(played(&"gamble_open"), "Open roll")
	game.close()
	verify(played(&"gamble_close"), "Cancel ready roll")
	game.begin({"symbols":["HEART", "HEART", "STAR"]})
	game.spin({}, 0.12, 1.5, 0)
	mix.end_battle()
	verify(not mix._loops[&"gamble_reel"].playing, "End during spin")
	game.close(false)
	print("VS05 resolver cue classes ", found.keys())

func dialogue() -> void:
	mix.stop_all()
	var voice = load("res://scripts/audio/dialogue_sfx.gd").new()
	sound._dialogue_changed({"active": true, "session_id": 3, "node_id": "one"})
	voice.speaker("leynard", "worried", true)
	voice.tick("Hello", 0, 1)
	verify(not played(&"blip_warm"), "Do not mask the opening cue")
	await pause_for(0.11)
	voice.tick("Hello", 1, 2)
	verify(played(&"blip_warm") and played(&"dialogue_open"), "Dialogue begins")
	var before: float = voice._pitch
	voice.speaker("leynard", "sad", false)
	verify(voice._pitch < before, "Expression inflection")
	sound._dialogue_changed({"active": true, "session_id": 3, "node_id": "two"})
	voice.speaker("wilson", "neutral", false)
	verify(played(&"dialogue_portrait") and played(&"dialogue_advance"), "New speaker and page")
	voice.tick("A whole line", 0, 12)
	verify(not played(&"blip_robot"), "Burst during skip")
	voice.stop()
	sound._dialogue_changed({"active": false})
	verify(played(&"dialogue_close"), "Conversation closed")

func run() -> void:
	sound = root.get_node("AudioManager")
	mix = sound.effects
	save = root.get_node("SaveManager")
	inventory()
	await attack_levels()
	warning_edges()
	await play_mix()
	await pulse()
	await dialogue()
	outcomes()
	await preview_panel()
	await walk()
	await fight()
	await Cleanup.drain(self)
	print("PASS" if failures == 0 else "FAIL", " VS05 ", checks, " checks, ", failures, " failures")
	quit(int(failures > 0))
