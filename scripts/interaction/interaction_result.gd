class_name InteractionResult
extends RefCounted

var success: bool
var message: String

func _init(accepted: bool = false, feedback: String = "") -> void:
	success = accepted
	message = feedback

static func accepted(feedback: String = "") -> InteractionResult:
	return InteractionResult.new(true, feedback)

static func rejected(feedback: String = "") -> InteractionResult:
	return InteractionResult.new(false, feedback)
