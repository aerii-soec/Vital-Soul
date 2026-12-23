extends RefCounted
# Vital Soul - © 2026 Aerii. All rights reserved.
# Informational identification only; never a startup gate or proof of authenticity.
const GAME_TITLE := "Vital Soul"
const GAME_ID := "vital_soul"
const CREATOR := "Aerii"
const COPYRIGHT := "© 2026 Aerii. All rights reserved."
const BUILD_LABEL := "Official Vital Soul Build"
static func version() -> String:
	return String(ProjectSettings.get_setting("application/config/version","development"))
static func build_version() -> String:
	return String(ProjectSettings.get_setting("ownership/build_version","development"))
static func summary() -> String:
	return "%s\nCreated by %s\n%s\n%s\nVersion: %s | Build: %s" % [GAME_TITLE,CREATOR,COPYRIGHT,BUILD_LABEL,version(),build_version()]
static func save_metadata(schema: int) -> Dictionary:
	return {"game_id":GAME_ID,"creator":CREATOR,"save_schema_version":schema,"game_version":version(),"build_version":build_version()}
