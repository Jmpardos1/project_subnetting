extends Node

var current_day := 1
var current_ticket := 0
var score := 1000
var hints_used := 0
var attempts := 0
var tutorial_complete := false

func reset() -> void:
	current_day = 1
	current_ticket = 0
	score = 1000
	hints_used = 0
	attempts = 0
	tutorial_complete = false

func to_dictionary() -> Dictionary:
	return {
		"current_day": current_day,
		"current_ticket": current_ticket,
		"score": score,
		"tutorial_complete": tutorial_complete
	}

func load_dictionary(data: Dictionary) -> void:
	current_day = int(data.get("current_day", 1))
	current_ticket = int(data.get("current_ticket", 0))
	score = int(data.get("score", 1000))
	tutorial_complete = bool(data.get("tutorial_complete", false))

