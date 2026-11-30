class_name NetworkCitation
extends RefCounted

static func make(code: String, message: String, manual_page: String, target: String = "") -> Dictionary:
	return {
		"code": code,
		"message": message,
		"manual_page": manual_page,
		"target": target
	}

