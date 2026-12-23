extends VBoxContainer
const BUILD_INFO=preload("res://scripts/build_info.gd")
var _loaded := false
func _ready() -> void:
	visibility_changed.connect(_refresh)
	_refresh()
func _refresh() -> void:
	if not is_visible_in_tree() or _loaded: return
	_loaded=true
	$Ownership.text=BUILD_INFO.summary()
	var text: String=Engine.get_license_text()+"\n\nTHIRD-PARTY COMPONENTS\n"
	for entry in Engine.get_copyright_info():
		text+="\n"+String(entry.get("name",""))+"\n"
		for part in entry.get("parts",[]):
			for owner in part.get("copyright",[]): text+=String(owner)+"\n"
			text+="License: "+String(part.get("license",""))+"\n"
	text+="\nLICENSE TEXTS\n"
	var licenses: Dictionary=Engine.get_license_info()
	var keys:=licenses.keys()
	keys.sort()
	for key in keys: text+="\n"+String(key)+"\n"+String(licenses[key])+"\n"
	$EngineNotices.text=text
	$ProjectNotices.text=FileAccess.get_file_as_string("res://THIRD_PARTY_NOTICES.md") if FileAccess.file_exists("res://THIRD_PARTY_NOTICES.md") else "Third-party material retains its original ownership and licenses."
