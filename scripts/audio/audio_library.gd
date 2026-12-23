class_name GameAudioLibrary
extends Resource
## Optional local audio assignments. Null streams are intentionally silent.
@export_group("World Sound Effects")
@export var interaction: AudioStream
@export var room_transition: AudioStream
@export var pulse_hum: AudioStream
@export var pulse_warning: AudioStream
@export_group("Dialogue and UI")
@export var ui_confirm: AudioStream
@export var ui_focus: AudioStream
@export var dialogue_open: AudioStream
@export var dialogue_advance: AudioStream
@export var dialogue_close: AudioStream
@export var choice_select: AudioStream
@export_group("Battle Sound Effects")
@export var battle_start: AudioStream
@export var battle_command: AudioStream
@export var battle_act: AudioStream
@export var battle_enemy_attack: AudioStream
@export var battle_damage: AudioStream
@export var battle_end: AudioStream
@export_group("Emman / DJ Attack Effects")
@export var emman_bass_drop: AudioStream
@export var emman_waveform: AudioStream
@export var emman_spotlight: AudioStream
@export var emman_tentacle_mix: AudioStream
@export var emman_eight_track_grid: AudioStream
@export var emman_warning: AudioStream
@export var emman_finale_start: AudioStream
@export var emman_finale_finish: AudioStream
@export_group("Music")
@export var menu_music: AudioStream
@export var default_battle_music: AudioStream

@export_group("Gamble / Optional")
@export var gamble_spin: AudioStream
@export var gamble_reel_stop: AudioStream
@export var gamble_positive: AudioStream
@export var gamble_negative: AudioStream
@export var gamble_pair: AudioStream
@export var gamble_triple: AudioStream
@export var gamble_jackpot: AudioStream
@export var gamble_bust: AudioStream
