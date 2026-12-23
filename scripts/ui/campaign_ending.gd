extends CanvasLayer
## Ending presentation only. StoryManager holds authoritative progress; the existing
## CutsceneDirector carries montage shots/dialogue. Credits send only phase events.
const INFO=preload("res://scripts/build_info.gd")
const RESOLVER=preload("res://scripts/story/campaign_ending_resolver.gd")
var active: bool:
	get: return blocks_input()
var _montage: Control
var _save_notice: Label
var _caption: Label
var _credits: VBoxContainer
var _scroll: ScrollContainer
var _speed: Button
var _skip: Button
var _notices: ScrollContainer
var _elapsed := 0.0
var _credit_started_msec := 0
var _rate := 1.0
var _phase := ""
var _beat_id := ""
var _confirm_until := 0
var _serial := 0
var _received := -1
var _save_pending := false
@onready var world: Node=get_parent()
func _ready() -> void:
	add_to_group("world_sequence_input")
	add_to_group("campaign_ending")
	_montage=preload("res://scripts/ui/ending_montage.gd").new()
	$Screen.add_child(_montage)
	$Screen.move_child(_montage,1)
	_montage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption=Label.new()
	_caption.position=Vector2(24,18)
	_caption.add_theme_font_size_override("font_size",18)
	$Screen.add_child(_caption)
	_save_notice=Label.new()
	_save_notice.position=Vector2(16,48)
	_save_notice.add_theme_font_size_override("font_size",14)
	_save_notice.modulate=Color("f2b34f")
	_save_notice.hide()
	$Screen.add_child(_save_notice)
	SaveManager.save_failed.connect(func(_message: String) -> void:
		if blocks_input():
			_save_notice.text="Ending is locked. Save failed; retrying at the checkpoint."
			_save_notice.show())
	SaveManager.campaign_saved.connect(func() -> void: _save_notice.hide())
	_build_credits()
	StoryManager.state_changed.connect(_refresh)
	NetworkManager.peer_world_ready.connect(_peer_ready)
	$Screen/Center/Panel/Content/Menu.pressed.connect(_return_requested)
	get_viewport().size_changed.connect(_resize_card)
	_resize_card()
	_refresh(0)
func _resize_card() -> void:
	var panel: Control=$Screen/Center/Panel
	panel.custom_minimum_size.x=minf(400.0, maxf(180.0,MobileSafeArea.viewport_safe_rect(get_viewport()).size.x-24.0))
func blocks_input() -> bool: return bool(StoryManager.get_global("game_complete",false))
func blocks_checkpoint() -> bool: return false # Only committed presentation state is saved.
func _refresh(_revision: int) -> void:
	var done: bool=StoryManager.get_global("game_complete",false)
	$Screen.visible=done
	if not done:
		if not _phase.is_empty(): AudioManager.clear_ending_audio()
		set_process(false)
		_phase=""
		_beat_id=""
		_credits.hide()
		_montage.clear()
		return
	var ending:=String(StoryManager.get_global("campaign_ending",""))
	if ending not in RESOLVER.IDS: return
	var phase:=String(StoryManager.get_global("ending_checkpoint",""))
	set_process(phase=="credits")
	# Compatibility with Step 25F completed saves.
	if phase.is_empty() and StoryManager.get_global("vital_ending_presented",false): phase="complete"
	$Screen/Center.visible=phase=="complete"
	_credits.visible=phase=="credits"
	_caption.visible=phase not in ["credits","complete"]
	if phase!=_phase:
		_phase=phase
		if phase=="credits":
			_montage.hide()
			_elapsed=0
			_credit_started_msec=Time.get_ticks_msec()
			_rate=1
			_confirm_until=0
			_notices.hide()
			_scroll.show()
			_skip.text="SKIP CREDITS"
			_speed.grab_focus.call_deferred()
			AudioManager.present_ending_audio(ending,true)
		elif phase=="complete":
			_montage.clear()
			_montage.hide()
			_notices.hide()
			$Screen/Center/Panel/Content/Menu.grab_focus.call_deferred()
			SaveManager.record_unlocked_ending(ending)
	$Screen/Center/Panel/Content/Ending.text=ending.replace("_"," ").to_upper()
	$Screen/Center/Panel/Content/Note.text="CAMPAIGN COMPLETE" + (" - TRUE ENDING" if ending=="vital_soul" else "")
	get_tree().call_group("gameplay_navigation","refresh_gameplay_controls")
func present_beat(beat: Dictionary) -> void:
	if not blocks_input() or beat.is_empty() or _phase in ["credits","complete"]: return
	if String(beat.get("id",""))==_beat_id: return
	_beat_id=String(beat.get("id",""))
	_montage.show()
	_montage.present(beat)
	_caption.text=String(beat.get("caption",""))
	if beat.get("title",false):
		_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		_caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		_caption.add_theme_font_size_override("font_size",28)
	else:
		_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_caption.position=Vector2(24,18)
		_caption.size=Vector2(560,28)
		_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		_caption.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		_caption.add_theme_font_size_override("font_size",18)
func _build_credits() -> void:
	var safe:=MobileSafeArea.new()
	$Screen.add_child(safe)
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_credits=VBoxContainer.new()
	_credits.add_theme_constant_override("separation",8)
	safe.add_child(_credits)
	_scroll=ScrollContainer.new()
	_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_credits.add_child(_scroll)
	var text:=Label.new()
	text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size",20)
	text.text="\n\nVITAL SOUL\n\nCreated by Aerii\n\nGame Design\nAerii\n\nStory & Characters\nAerii\n\nProgramming\nAerii\n\n"+INFO.COPYRIGHT+"\n\nMade with Godot Engine\nGodot contributors - MIT License\n\nOriginal work and third-party material retain their respective ownership.\nFull engine/component notices are available below and from Credits / About on the title screen.\n\nVersion "+INFO.version()+" | Build "+INFO.build_version()+"\n\nThank you for playing.\n\n\n"
	_scroll.add_child(text)
	_notices=ScrollContainer.new()
	_notices.hide() # Keep the existing engine-notice page lazy until requested.
	_notices.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_notices.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_credits.add_child(_notices)
	var page:=VBoxContainer.new()
	page.set_script(preload("res://scripts/ui/credits_page.gd"))
	page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for key in ["Ownership","ThirdPartyHeading","ProjectNotices","EngineNotices"]:
		var label:=Label.new()
		label.name=key
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		page.add_child(label)
	_notices.add_child(page)
	_notices.hide()
	var row:=HBoxContainer.new()
	_credits.add_child(row)
	_speed=_button("SPEED UP",row,func() -> void: _request_credit_action("speed"))
	_skip=_button("SKIP CREDITS",row,_skip_pressed)
	_button("NOTICES",row,func() -> void:
		_notices.visible=not _notices.visible
		_scroll.visible=not _notices.visible)
	_credits.hide()
func _button(text: String, row: Container, callback: Callable) -> Button:
	var button:=Button.new()
	button.text=text
	button.custom_minimum_size.y=48
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(callback)
	row.add_child(button)
	return button
func _skip_pressed() -> void:
	if Time.get_ticks_msec()-_credit_started_msec<3000: return
	if Time.get_ticks_msec()>_confirm_until:
		_confirm_until=Time.get_ticks_msec()+4000
		_skip.text="CONFIRM SKIP"
		return
	_request_credit_action("skip")
func _process(delta: float) -> void:
	if not is_inside_tree() or _phase!="credits" or NetworkManager.is_disconnecting: return
	_elapsed+=delta*_rate
	_skip.disabled=Time.get_ticks_msec()-_credit_started_msec<3000
	if _confirm_until>0 and Time.get_ticks_msec()>_confirm_until:
		_confirm_until=0
		_skip.text="SKIP CREDITS"
	var bar:=_scroll.get_v_scroll_bar()
	_scroll.scroll_vertical=int(maxf(0,bar.max_value-bar.page)*clampf(_elapsed/65.0,0,1))
	if multiplayer.is_server() and _elapsed>=68.0 and not _save_pending: _finish_credits()
func _request_credit_action(action: String) -> void:
	if multiplayer.is_server(): _accept_credit_action(1,action)
	else: _credit_action.rpc_id(1,action)
@rpc("any_peer","call_remote","reliable")
func _credit_action(action: String) -> void:
	if multiplayer.is_server(): _accept_credit_action(multiplayer.get_remote_sender_id(),action)
func _accept_credit_action(peer: int, action: String) -> void:
	if peer not in world.loaded_peer_ids() or _phase!="credits": return
	if action=="speed":
		if _rate==3.0: return
		_rate=3.0
		_publish_clock()
	elif action=="skip" and Time.get_ticks_msec()-_credit_started_msec>=3000: _finish_credits()
func _finish_credits() -> void:
	if _save_pending: return
	_save_pending=true
	if not SaveManager.save_campaign(true):
		_elapsed=65.0 # Retry the existing atomic save; never return with an unsaved ending.
	_save_pending=false
func _publish_clock(peer: int = 0) -> void:
	_serial+=1
	if peer>1: _credit_clock.rpc_id(peer,_serial,_elapsed,_rate)
	elif not world.offline_mode:
		for remote in world.loaded_peer_ids():
			if remote!=1: _credit_clock.rpc_id(remote,_serial,_elapsed,_rate)
@rpc("authority","call_remote","reliable")
func _credit_clock(serial: int, elapsed: float, rate: float) -> void:
	if serial<=_received: return
	_received=serial
	_elapsed=elapsed
	_rate=rate
func _peer_ready(peer: int) -> void:
	if multiplayer.is_server() and _phase=="credits": _publish_clock(peer)
func _return_requested() -> void:
	if _phase!="complete": return
	if multiplayer.is_server(): _return_all(1)
	else: _return_title.rpc_id(1)
@rpc("any_peer","call_remote","reliable")
func _return_title() -> void:
	if multiplayer.is_server(): _return_all(multiplayer.get_remote_sender_id())
func _return_all(peer: int) -> void:
	if _save_pending or _phase!="complete" or peer not in world.loaded_peer_ids(): return
	if not SaveManager.save_campaign():
		$Screen/Center/Panel/Content/Note.text="SAVE FAILED - RETURN AGAIN TO RETRY"
		return
	# Existing host disconnect closes all peers, choices, battle, input and world.
	get_tree().call_group("gameplay_navigation","return_to_menu")
func _exit_tree() -> void:
	AudioManager.clear_ending_audio()
