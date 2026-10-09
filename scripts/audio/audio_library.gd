class_name GameAudioLibrary
extends Resource
## Optional local audio assignments. Null streams are intentionally silent.
@export_group("World Sound Effects")
@export var interaction: AudioStream
@export var room_transition: AudioStream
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
@export_group("Music")
@export var menu_music: AudioStream
@export var default_battle_music: AudioStream
