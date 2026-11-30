extends Node

signal line_requested(speaker: String, text: String)

var queue: Array[Dictionary] = []

func push(speaker: String, text: String) -> void:
	queue.append({"speaker": speaker, "text": text})
	if queue.size() == 1:
		line_requested.emit(speaker, text)

func advance() -> void:
	if not queue.is_empty():
		queue.pop_front()
	if not queue.is_empty():
		line_requested.emit(queue[0].speaker, queue[0].text)

