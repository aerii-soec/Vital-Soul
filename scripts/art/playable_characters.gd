class_name PlayableCharacters
extends RefCounted
## Small shared art catalog. Character IDs never replace peer/story identities.
const IDS: Array[String] = ["will", "heart", "mind", "spark"]
const FALLBACK: SpriteFrames = preload("res://art/characters/playable/placeholder_sprite_frames.tres")

static func for_slot(slot: int) -> String:
	return IDS[clampi(slot, 0, IDS.size() - 1)]

static func clean_id(value: String) -> String:
	return value if value in IDS else "will"

static func frames_for(character_id: String) -> SpriteFrames:
	var id := clean_id(character_id)
	var path := "res://art/characters/playable/%s/%s_sprite_frames.tres" % [id, id]
	if not ResourceLoader.exists(path, "SpriteFrames"): return FALLBACK
	var frames := load(path) as SpriteFrames
	return frames if frames != null else FALLBACK
