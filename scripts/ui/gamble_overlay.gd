extends Control
## Three cosmetic reels. Results/effects always arrive in the host battle snapshot.
const RULES=preload("res://scripts/battle/gamble_resolver.gd")
const COLORS := {"HEART":Color("dd8295"),"SHIELD":Color("8ab7d9"),"BLADE":Color("e0b77f"),"SPARK":Color("b4d98d"),"STAR":Color("e8db94"),"SKULL":Color("d78b8c")}
@onready var controller: Node=get_parent().get_parent().get_node("Controller")
@onready var panel: PanelContainer=$SafeArea/Center/Panel
@onready var content: VBoxContainer=$SafeArea/Center/Panel/Content
var _record: Dictionary={}
var _key := ""
var _finished_key := ""
var _received_at := 0
var _elapsed := 0.0
var _resolved_at := -1
var _stopped := 0
var _revealed := false
var _locked := false
var _spin_cued := false
var _panel_origin:=Vector2.ZERO
var _pulse_at := -10.0
var _pulse_tint := Color.WHITE
@onready var _fx := preload("res://scripts/ui/pixel_fx.gd").new()

func _ready() -> void:
	add_child(_fx)
	controller.connect(&"state_changed", _present)
	content.get_node("Spin").pressed.connect(_spin)
	content.get_node("Cancel").pressed.connect(_cancel)
	hide()
	set_process(false)
func _present(state: Dictionary) -> void:
	var member: Dictionary={}
	for candidate in state.get("members",[]):
		if int(candidate.peer_id)==multiplayer.get_unique_id(): member=candidate
	var valid: bool=state.get("active",false) and int(state.get("phase",0)) in [BattleModel.Phase.COMMAND_SELECTION,BattleModel.Phase.RESOLVE_PLAYER_ACTIONS] and int(member.get("command",-1))==BattleModel.Command.GAMBLE and int(member.get("health",0))>0
	var key: String="%s:%s" % [state.get("battle_id",0),state.get("turn",0)]
	if not valid or key==_finished_key:
		hide()
		set_process(false)
		return
	if key!=_key:
		_key=key
		_resolved_at=-1
		_stopped=0
		_revealed=false
		_locked=false
		_spin_cued=false
		panel.modulate=Color.WHITE
		_panel_origin=panel.position
	_record=member.get("gamble",{})
	_elapsed=float(_record.get("elapsed",0))
	_received_at=Time.get_ticks_msec()
	content.get_node("Owner").text="%s - one battle action, no currency" % String(member.get("name","Player")).left(18)
	content.get_node("Spin").visible=not _record.has("symbols")
	content.get_node("Cancel").visible=not _record.has("symbols")
	content.get_node("Spin").disabled=_locked
	content.get_node("Cancel").disabled=_locked
	if not _record.has("symbols"):
		content.get_node("Outcome").text="READY"
		content.get_node("Effects").text="Three independent reels. Luck affects only you."
		for i in range(3): _symbol(i,"?")
	elif not _spin_cued:
		_spin_cued=true
		AudioManager.play_event(&"gamble_spin")
	if _record.get("resolved",false) and _resolved_at<0: _resolved_at=Time.get_ticks_msec()
	var was_visible:=visible
	show()
	set_process(true)
	if not was_visible and not _record.has("symbols"): content.get_node("Spin").grab_focus.call_deferred()
func _symbol(index: int, id: String) -> void:
	var reel:=content.get_node("Reels").get_child(index)
	var label:=reel.get_node("Content/Label") as Label
	label.text=id
	label.modulate=COLORS.get(id,Color("c4b8d3"))
	var icon:=reel.get_node("Content/Icon") as TextureRect
	icon.texture=RULES.CONFIG.icons.get(id,null)
	icon.visible=icon.texture!=null
func _process(_delta: float) -> void:
	if not _record.has("symbols"): return
	var time:=_elapsed+(Time.get_ticks_msec()-_received_at)/1000.0
	var duration:=float(_record.get("duration",1.5))
	var stopped:=0
	for i in range(3):
		if time>=duration*(0.38+i*0.18):
			_symbol(i,String(_record.symbols[i]))
			stopped+=1
		else: _symbol(i,RULES.IDS[posmod(floori(time*22)+i*7,6)])
	if stopped>_stopped:
		_pulse_at=time
		_pulse_tint=COLORS.get(String(_record.symbols[stopped-1]),Color.WHITE)
		for index in range(_stopped,stopped):
			var reel := content.get_node("Reels").get_child(index) as Control
			_fx.play(&"attack-glint", get_global_transform().affine_inverse() * reel.get_global_rect().get_center(), 0.75, _pulse_tint)
			AudioManager.play_event(&"gamble_reel_stop")
			AudioManager.play_event(&"gamble_negative" if _record.symbols[index]=="SKULL" else &"gamble_positive")
	panel.modulate=_pulse_tint.lightened(0.4).lerp(Color.WHITE,clampf((time-_pulse_at)*6,0,1))
	_stopped=stopped
	if stopped<3:
		content.get_node("Outcome").text="SPINNING"
		content.get_node("Effects").text="The host has locked this spin."
	elif time<duration*0.83:
		content.get_node("Outcome").text="..."
	else:
		content.get_node("Outcome").text=String(_record.outcome)
		var lines:=PackedStringArray()
		for effect in _record.get("effects",[]): lines.append(String(effect.get("text","")))
		content.get_node("Effects").text="\n".join(lines)
		if not _revealed:
			_revealed=true
			var burst := &"star-burst-pickup" if _record.outcome == "JACKPOT" else &"death-poof" if _record.outcome == "BUST" else &"click-ripple"
			var center := get_global_transform().affine_inverse() * panel.get_global_rect().get_center()
			for side in [-1.0, 1.0]:
				_fx.play(burst, center + Vector2(float(side) * (panel.size.x * 0.5 - 12), 0))
			_panel_origin=panel.position
			var event: StringName=&"gamble_jackpot" if _record.outcome=="JACKPOT" else &"gamble_bust" if _record.outcome=="BUST" else &"gamble_triple" if _record.get("triple",false) else &"gamble_pair" if not _record.get("pairs",[]).is_empty() else &"gamble_positive"
			AudioManager.play_event(event)
		var age:=maxf(0,time-duration*0.83)
		# A small, bounded whole-pixel warning/celebration. No shader or particles.
		panel.modulate=Color("e6d2ee").lerp(Color.WHITE,minf(1,age*5)) if _record.get("triple",false) else Color.WHITE
		if _record.outcome=="BUST" and age<0.18: panel.position=_panel_origin+Vector2(roundf(sin(age*100)*2),0)
		else: panel.position=_panel_origin
	if time>=duration+0.8 or (_resolved_at>=0 and Time.get_ticks_msec()-_resolved_at>=800):
		_finished_key=_key
		hide()
		set_process(false)
func _spin() -> void:
	if _record.has("symbols") or _locked: return
	_locked=true
	content.get_node("Spin").disabled=true
	content.get_node("Cancel").disabled=true
	controller.call("submit_gamble_spin")
func _cancel() -> void:
	if _record.has("symbols") or _locked: return
	controller.call("cancel_gamble_ready")
func _input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("cancel"):
		_cancel()
		get_viewport().set_input_as_handled()
	elif (event.is_action_pressed("interact") or event.is_action_pressed("action")) and not event.is_echo():
		_spin()
		get_viewport().set_input_as_handled()
