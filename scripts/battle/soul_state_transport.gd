extends Node
## Position and presentation snapshots. Personal arenas can exceed Godot's
## 1,350 byte synchronization budget. Pack those only when the synchronizer
## samples a frame, never in the host's movement or offline rendering loop.
signal frame_changed(value: Dictionary)
const RAW_BUDGET := 1280
const MAX_EXPANDED := 65536
var frame: Dictionary = {}

var snapshot: Dictionary:
	get:
		var bytes := var_to_bytes(frame)
		if bytes.size() <= RAW_BUDGET: return frame
		return {"size": bytes.size(), "deflated": bytes.compress(FileAccess.COMPRESSION_DEFLATE)}
	set(value):
		if value.has("deflated"):
			var length := int(value.get("size", 0))
			if length <= 0 or length > MAX_EXPANDED or not value.deflated is PackedByteArray: return
			var bytes: PackedByteArray = value.deflated.decompress(length, FileAccess.COMPRESSION_DEFLATE)
			if bytes.size() != length: return
			var decoded: Variant = bytes_to_var(bytes)
			if not decoded is Dictionary: return
			frame = decoded
		else:
			frame = value
		frame_changed.emit(frame)
