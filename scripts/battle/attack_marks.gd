class_name BattleAttackMarks
extends RefCounted
## A motion, highlight, five-pixel stamp, sprite and surface for every attack.
## Each '/' starts the next row of a stamp. Keep them legible in small chambers.
## Single nearest-filtered atlas for the entire campaign, including final-only moves.
enum Motion { BEAD, BOLT, RIPPLE, SHARD, CINDER, STRING, PETAL, PAGE, BEAM }
const I := BattleAttackArt.Icon
const S := BattleAttackArt.Surface
const MARKS := {
	# Practice
	"falling": [Motion.BEAD, Color("ffcd78"), "..#../..#../#.#.#/.###./..#..", I.EMBER, S.IRON],
	"horizontal": [Motion.BOLT, Color("89dcfa"), "...#./....#/#####/....#/...#.", I.BOLT, S.CIRCUIT],
	"expanding": [Motion.RIPPLE, Color("f58c7c"), ".###./#...#/#.#.#/#...#/.###.", I.BEAD, S.DREAM],
	# Leynard - plate, cloche, table
	"plate_drop": [Motion.SHARD, Color("fff3ce"), "..#../.#.#./...../#####/.###.", I.PLATE, S.CROCKERY],
	"rolling_servings": [Motion.BEAD, Color("ffc972"), "..#../.###./#...#/#####/.....", I.CLOCHE, S.LINEN],
	"table_rush": [Motion.CINDER, Color("e5ae80"), "...../#####/.#.#./.#.#./##.##", I.POT, S.OAK],
	# Wilson - sweep, space, component, crosshairs
	"scanline": [Motion.BOLT, Color("7ffafe"), "#...#/#..../#####/....#/#...#", I.BOLT, S.CIRCUIT],
	"calibration_grid": [Motion.SHARD, Color("d2b2ff"), ".#.#./#####/.#.#./#####/.#.#.", I.CHIP, S.SENSOR],
	"loose_components": [Motion.CINDER, Color("9de6ca"), ".#.#./#####/#...#/#####/.#.#.", I.NUT, S.CIRCUIT],
	"diagnostic_sweep": [Motion.BEAD, Color("ffac80"), "#...#/.#.#./..#../.#.#./#...#", I.OPTIC, S.SENSOR],
	# Rjay
	"resonance_rings": [Motion.RIPPLE, Color("c2a7ff"), ".###./#...#/#...#/#...#/.###.", I.VINYL, S.VOLT],
	"relay_rail": [Motion.BOLT, Color("78eaff"), "#...#/##.##/#.#.#/##.##/#...#", I.BOLT, S.CIRCUIT],
	"phase_break": [Motion.SHARD, Color("e4a3ff"), "##..#/##.#./#.#.#/.#.##/#..##", I.GEM, S.VOLT],
	"orbital_interference": [Motion.BEAD, Color("9ee4ef"), ".###./#..##/#.#.#/##..#/.###.", I.BEAD, S.DREAM],
	"echo_cross": [Motion.BOLT, Color("fddd89"), "..#../..#../#####/..#../..#..", I.OPTIC, S.VOLT],
	# Emman
	"bass_drop": [Motion.BEAD, Color("f9b77f"), "..###/..#.#/..#../###../###..", I.SPEAKER, S.SOUND],
	"waveform": [Motion.RIPPLE, Color("ffff93"), "...../.#.../#.#.#/...#./.....", I.NOTE, S.SOUND],
	"spotlight": [Motion.BOLT, Color("f6daaa"), ".###./..#../.#.#./#...#/#####", I.BULB, S.STAGE],
	"tentacle_mix": [Motion.STRING, Color("eca4db"), ".##../#..#./...#./..#.#/.###.", I.COIL, S.SUCKER],
	"eight_track_grid": [Motion.BOLT, Color("f891b5"), ".#.../.#.#./.#.##/#####/#####", I.VINYL, S.BEAT],
	# Janella
	"gentle_current": [Motion.RIPPLE, Color("8aecda"), "...../.##.#/#..#./.##.#/#..#.", I.BEAD, S.WATER],
	"ripple_path": [Motion.BEAD, Color("91bbf8"), "..#../...../.###./#...#/.###.", I.BUBBLE, S.WATER],
	"drift_orbs": [Motion.RIPPLE, Color("b9f7ea"), ".##../#..#./.##.#/..#.#/...#.", I.BUBBLE, S.WATER],
	"undertow": [Motion.STRING, Color("88d0e1"), "#...#/.#.#./..#../.#.#./..#..", I.TEAR, S.WATER],
	"still_point": [Motion.SHARD, Color("acf5c4"), "..#../.#.#./#...#/.#.#./..#..", I.LOTUS, S.WATER],
	# Jhanell
	"mothers_thread": [Motion.STRING, Color("e9d4a2"), "#...#/.#.#./..#../..#../..#..", I.LOTUS, S.VINE],
	"shared_burden": [Motion.BEAD, Color("f9afc3"), ".#.#./#####/#####/.###./..#..", I.HEART, S.TWINE],
	"separate_paths": [Motion.STRING, Color("a5ecbe"), ".#.#./#...#/#...#/.#.#./.#.#.", I.ROSE, S.TWINE],
	"memory_bloom": [Motion.PETAL, Color("fbd881"), ".#.#./#.#.#/.#.#./#.#.#/.#.#.", I.FLOWER, S.VINE],
	"gather_release": [Motion.RIPPLE, Color("beffc0"), "#...#/.#.#./#.#.#/.#.#./#...#", I.ROSE, S.VINE],
	# James
	"fox_pack": [Motion.CINDER, Color("e7b383"), "#...#/##.##/#####/.#.#./..#..", I.FOX, S.MIRAGE],
	"false_memory": [Motion.SHARD, Color("eec19c"), ".###./#...#/...#./...../..#..", I.MIRROR, S.MIRAGE],
	"vanishing_act": [Motion.PETAL, Color("cda0ef"), "..#../.#..#/#.#../...#./..#..", I.GHOST, S.MIRAGE],
	"memory_maze": [Motion.PAGE, Color("d8b1a0"), "####./#..#./#.##./#...#/###.#", I.NIB, S.MIRAGE],
	"copycat": [Motion.STRING, Color("fbd998"), "###../#.#../#####/..#.#/..###", I.FOX, S.MIRAGE],
	# Stanly
	"feather_fan": [Motion.PETAL, Color("f5b9e8"), "...##/..###/.##.#/.###./#....", I.FEATHER, S.STAGE],
	"spotlight_sweep": [Motion.BEAM, Color("f9da98"), ".###./.###./..#../.#.#./#...#", I.BULB, S.STAGE],
	"charm_parade": [Motion.RIPPLE, Color("f593d8"), ".#.#./#.#.#/#...#/.#.#./..#..", I.EYE, S.STAGE],
	"center_stage": [Motion.CINDER, Color("ffe1c6"), "#.#.#/#####/.###./...../.###.", I.CROWN, S.STAGE],
	"eyes_on_me": [Motion.BEAD, Color("f6b7ce"), "...../.###./#.#.#/.###./.....", I.EYE, S.STAGE],
	# Renz
	"iron_rush": [Motion.CINDER, Color("ffca88"), "#...#/#...#/.###./..#../.###.", I.HORN, S.IRON],
	"groundbreaker": [Motion.SHARD, Color("e3a470"), "...#./..#../.###./..#../.#...", I.ROCK, S.IRON],
	"relentless_combo": [Motion.BEAM, Color("eec9a4"), "#.#../.#.#./..#.#/.#.#./#.#..", I.BLADE, S.IRON],
	"horn_lock": [Motion.STRING, Color("e6afb3"), "#...#/#...#/##.##/.###./.#.#.", I.HORN, S.IRON],
	"breaking_line": [Motion.BOLT, Color("f6bf7e"), ".#.#./.#.#./#.#.#/.#.#./.#.#.", I.SPIKE, S.IRON],
	# Lance
	"fracture_thrust": [Motion.BEAM, Color("fbb875"), "..#../.###./..#../..#../..#..", I.BLADE, S.LANCE],
	"shatter_drive": [Motion.SHARD, Color("f89575"), "#..#./..#../#.###/.#.../#...#", I.ROCK, S.LAVA],
	"cracked_guard": [Motion.CINDER, Color("fac387"), "#####/#.#.#/#..##/.#.#./..#..", I.SPIKE, S.IRON],
	"winged_lunge": [Motion.PETAL, Color("fbac79"), "#...#/##.##/.###./#.#.#/..#..", I.WING, S.LANCE],
	"rupture_spiral": [Motion.BEAD, Color("efbd8e"), ".####/#..../#.###/#...#/.###.", I.FIRE, S.LAVA],
	"molten_fracture": [Motion.CINDER, Color("ff804f"), "...#./.#.#./.##.#/#.###/.###.", I.FIRE, S.LAVA],
	"stone_impale": [Motion.SHARD, Color("ffd2a7"), "..#../..##./.###./.####/#####", I.SPIKE, S.IRON],
	# Yael
	"lazy_orbit": [Motion.BEAD, Color("f4d7ff"), ".##../##.../##.../##..#/.###.", I.MOON, S.DREAM],
	"gravity_nap": [Motion.STRING, Color("c8b3ff"), ".###./#...#/..###/#...#/.###.", I.STAR, S.DREAM],
	"cant_be_bothered": [Motion.SHARD, Color("96edff"), ".#.#./#.#.#/#...#/#.#.#/.#.#.", I.GEM, S.DREAM],
	"snooze_button": [Motion.RIPPLE, Color("d8b1f7"), "#####/...#./..#../.#.../#####", I.BELL, S.DREAM],
	"dream_drizzle": [Motion.PETAL, Color("eac9ff"), ".#.#./...../#.#.#/...../.#.#.", I.CLOUD, S.DREAM],
	"accidental_apocalypse": [Motion.CINDER, Color("fda4da"), "...##/..###/.###./###../##...", I.ROCK, S.DREAM],
	# Yhuan
	"puppets_lament": [Motion.STRING, Color("a1d2fc"), "#####/.#.#./.#.#./..#../.#.#.", I.PUPPET, S.TWINE],
	"porcelain_tears": [Motion.SHARD, Color("bae8ff"), "..#../..#../.###./#..##/.###.", I.TEAR, S.PORCELAIN],
	"desperate_grasp": [Motion.BEAD, Color("aed9f7"), "..#.#/.##.#/#####/####./.##..", I.PUPPET, S.PORCELAIN],
	"forgotten_audience": [Motion.PAGE, Color("b4bee7"), ".###./##.##/#...#/##.##/.###.", I.GHOST, S.DREAM],
	"empty_stage": [Motion.RIPPLE, Color("b8e2fd"), "##.##/#...#/#...#/#...#/#####", I.BULB, S.PORCELAIN],
	"broken_music_box": [Motion.BOLT, Color("d5d4ff"), ".##.#/.#.../.#.##/##..#/...##", I.GEAR, S.PORCELAIN],
	# Jherome
	"inkstroke_barrage": [Motion.PAGE, Color("d1baff"), "...##/..##./.###./.##../#....", I.NIB, S.INK],
	"unfinished_manuscript": [Motion.PAGE, Color("f0d8ab"), "##.##/#.#.#/#.#.#/#.#.#/##.##", I.BOOK, S.PAPER],
	"corrupted_paragraph": [Motion.SHARD, Color("f1a3c8"), "####./###.#/.##../..#.#/..#..", I.PAGE, S.PAPER],
	"authors_decree": [Motion.BEAM, Color("ffeeaa"), "..#../#####/#.#.#/#.#.#/..#..", I.CROWN, S.PAPER],
	"redacted_reality": [Motion.BOLT, Color("e995b1"), "...../#####/####./#####/.....", I.INK, S.INK],
	"echoes_of_the_written": [Motion.STRING, Color("c397e2"), "#...#/.#..#/..#.#/.#..#/#...#", I.NIB, S.INK],
	"creator_racetrack": [Motion.CINDER, Color("e0c4fa"), "##.##/#.#.#/##.##/#..../#....", I.PAGE, S.INK],
	"creator_trials": [Motion.BEAD, Color("f7db93"), "##.##/##.##/...../##.##/##.##", I.PRISM, S.PAPER],
	"the_final_sentence": [Motion.RIPPLE, Color("fbe7a1"), "#####/...../###../...../....#", I.BOOK, S.INK],
	# Nim
	"nim_soulbound_threads": [Motion.STRING, Color("ffc4e5"), "#...#/##..#/.###./#..##/#...#", I.HEART, S.VEIL],
	"nim_moonveil_waltz": [Motion.PETAL, Color("ffdbff"), "..##./.#.../##..#/.#.#./..###", I.MOON, S.VEIL],
	"nim_four_separate_lives": [Motion.CINDER, Color("bfcaef"), "#...#/.#.#./...../.#.#./#...#", I.PRISM, S.VEIL],
	"nim_echoes_of_vital": [Motion.RIPPLE, Color("e7badd"), "#..#./.#..#/#..#./.#..#/#..#.", I.WING, S.CRYSTAL],
	"nim_the_convergence": [Motion.BEAD, Color("e8a8ff"), "#.#.#/.###./#####/.###./#.#.#", I.PRISM, S.VEIL],
	"nim_shattered_reflection": [Motion.SHARD, Color("c2a8fa"), "##.##/#..##/.#.#./##..#/##.##", I.MIRROR, S.CRYSTAL],
	"nim_void_opening": [Motion.BEAM, Color("f6e2fe"), "#...#/##.##/#.#.#/.###./.#.#.", I.GEM, S.VEIL],
	"nim_intervention": [Motion.PETAL, Color("fef3db"), "#...#/.###./#####/.#.#./..#..", I.WING, S.VEIL],
	# Vital - pacifist
	"vital_return_protocol": [Motion.RIPPLE, Color("f4ecbc"), ".###./#...#/##..#/#...#/..##.", I.PRISM, S.CRYSTAL],
	"vital_original_shape": [Motion.SHARD, Color("fed3b4"), "..#../.###./..#../.#.#./.#.#.", I.GEM, S.CRYSTAL],
	"vital_memory_tide": [Motion.PETAL, Color("acf1ff"), "....#/.##.#/#..#./#.##./.##..", I.TEAR, S.WATER],
	"vital_four_names": [Motion.BEAM, Color("d2ffa8"), ".#.#./.#.#./...../.#.#./.#.#.", I.WING, S.CRYSTAL],
	"vital_heart_of_veyra": [Motion.BEAD, Color("ffe9a8"), ".#.#./##.##/#.#.#/.###./..#..", I.HEART, S.TWINE],
	"vital_recombination": [Motion.STRING, Color("d2cffc"), "#...#/..#../.###./..#../#...#", I.PRISM, S.VEIL],
	"vital_five_connection": [Motion.STRING, Color("fbdfc0"), "..#../#...#/.###./.#.#./#...#", I.LOTUS, S.TWINE],
	"vital_five_end": [Motion.BEAD, Color("fbf0cf"), "..#../...../#...#/...../.#.#.", I.STAR, S.DREAM],
	# Vital - neutral
	"vital_one_before_four": [Motion.BEAD, Color("ebcbff"), "..#../..#../...../.###./#.#.#", I.PRISM, S.CRYSTAL],
	"vital_claim_of_will": [Motion.BEAM, Color("ffbd55"), "#.#.#/#.#.#/#.#.#/#####/.#.#.", I.BLADE, S.LANCE],
	"vital_claim_of_heart": [Motion.RIPPLE, Color("82dae9"), "#...#/#...#/#####/#...#/#...#", I.HEART, S.WATER],
	"vital_claim_of_mind": [Motion.SHARD, Color("ce9ade"), "#...#/##.##/#.#.#/#...#/#...#", I.GEM, S.CRYSTAL],
	"vital_claim_of_spark": [Motion.BOLT, Color("a8e58a"), ".####/#..../.###./....#/####.", I.SPARK, S.CIRCUIT],
	"vital_remember_me": [Motion.PAGE, Color("f2c4ef"), ".###./#...#/#.###/#.#../.##..", I.PAGE, S.INK],
	"vital_original_claim": [Motion.CINDER, Color("dec6fd"), "..#../.###./#####/..#../..#..", I.CROWN, S.VEIL],
	"vital_lost_climax": [Motion.PETAL, Color("f6d5ed"), ".#.#./#.#.#/#.#.#/.#.../..#..", I.WING, S.DREAM],
	# Vital - genocide
	"vital_keep_away": [Motion.CINDER, Color("ff9c9b"), ".#.#./#...#/#.#.#/#...#/.#.#.", I.VOID, S.VOID],
	"vital_cut_the_thread": [Motion.SHARD, Color("f792a5"), "#.#.#/.#.#./...../.#.#./#.#.#", I.SHARD, S.VOID],
	"vital_not_my_memory": [Motion.PAGE, Color("ee9eba"), "####./#..#./..#../.###./....#", I.BROKEN, S.INK],
	"vital_empty_names": [Motion.BOLT, Color("d3b9cd"), "...../####./...../##.##/.....", I.GHOST, S.VOID],
	"vital_dead_world": [Motion.SHARD, Color("bdaad4"), "#####/#.#.#/#####/#..##/#####", I.VOID, S.VOID],
	"vital_refusal": [Motion.BEAM, Color("f8878f"), "#...#/##.##/.#.#./##.##/#...#", I.SHARD, S.VOID],
	"vital_final_disconnection": [Motion.CINDER, Color("ef97ab"), "##..#/..#../...../..#../#..##", I.BROKEN, S.VOID],
	"vital_no_connection": [Motion.PAGE, Color("b4aab6"), "...../#...#/##.##/#...#/.....", I.INK, S.INK],
	"vital_dead_pulse": [Motion.STRING, Color("c5b8c8"), "...../...../#####/...../.....", I.VOID, S.VOID],
	"vital_final_refusal": [Motion.SHARD, Color("d6bdc5"), "..#../..#../..#../...../..#..", I.SHARD, S.VOID],
	# Shared ultimate prelude
	"boss_final_sequence": [Motion.CINDER, Color("ffe3b1"), "..#../#.#.#/#####/.###./..#..", I.CROWN, S.CRYSTAL],
}

const CELL := 7
var _texture: ImageTexture
var _sources: Dictionary[String, Rect2] = {}

func _init() -> void:
	var sheet := Image.create_empty(MARKS.size() * CELL, CELL, false, Image.FORMAT_RGBA8)
	var column := 0
	for id: String in MARKS:
		var pixels: String = MARKS[id][2]
		_sources[id] = Rect2(column, 0, CELL, CELL)
		for y in range(5):
			for x in range(5):
				if pixels[y * 6 + x] != "#": continue
				# A dark lower edge keeps a white core legible over light hazards.
				sheet.set_pixel(column + 1 + x, 1 + y, Color.WHITE)
				sheet.set_pixel(column + 1 + x, 2 + y, Color("252038"))
		column += CELL
	_texture = ImageTexture.create_from_image(sheet)

func draw(canvas: CanvasItem, pattern: String, at: Vector2, zoom: int, color: Color) -> void:
	var extent := Vector2.ONE * (CELL * zoom)
	var target := Rect2((at - extent * 0.5).round(), extent)
	canvas.draw_texture_rect_region(_texture, target, _sources[pattern], color)
